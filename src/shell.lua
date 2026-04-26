local builtins = require("opt.Shell.shell_programs.builtins")
local command_solver = require("opt.Shell.helpers.command_helper")

local PROGRAMS_DIR = "/bin/"
local HISTORY_FILE = "/etc/.dsh_history"
local history = {}
local MAX_HISTORY = 50

local function load_history()
    local fd = sys.open(HISTORY_FILE, "r")
    if fd then
        local content = sys.read(fd)
        if content then
            for line in string.gmatch(content, "[^\r\n]+") do
                table.insert(history, line)
            end
        end
        sys.close(fd)
    end
end

local function add_to_history(cmd)
    if cmd == "" or history[#history] == cmd then return end

    table.insert(history, cmd)

    if #history > MAX_HISTORY then
        table.remove(history, 1)
    end

    local fd = sys.open(HISTORY_FILE, "w")
    if fd then
        for _, line in ipairs(history) do
            sys.write(fd, line .. "\n")
        end
        sys.close(fd)
    end
end

load_history()

local function get_common_prefix(matches)
    if #matches == 0 then return "" end
    if #matches == 1 then return matches[1] end

    local prefix = ""
    local first = matches[1]
    for i = 1, #first do
        local char = first:sub(i, i)
        for j = 2, #matches do
            if matches[j]:sub(i, i) ~= char then
                return prefix
            end
        end
        prefix = prefix .. char
    end
    return prefix
end

local function get_completions(text_before_cursor)
    local is_first_word = not text_before_cursor:find("%s")
    local last_word_start = text_before_cursor:match(".*%s()") or 1
    local partial_word = text_before_cursor:sub(last_word_start)

    local matches = {}

    if is_first_word then
        for cmd, _ in pairs(builtins) do
            if cmd:sub(1, #partial_word) == partial_word then
                table.insert(matches, cmd:sub(#partial_word + 1) .. " ")
            end
        end
        if sys.exists(PROGRAMS_DIR) then
            for _, file in ipairs(sys.list(PROGRAMS_DIR)) do
                local clean_name = file:gsub("%.ptr$", ""):gsub("%.lua$", "")
                if clean_name:sub(1, #partial_word) == partial_word then
                    local completion = clean_name:sub(#partial_word + 1) .. " "
                    local already_added = false
                    for _, m in ipairs(matches) do
                        if m == completion then already_added = true; break end
                    end
                    if not already_added then
                        table.insert(matches, completion)
                    end
                end
            end
        end
    else
        local dir_path, file_prefix = partial_word:match("^(.*)/([^/]*)$")
        if not dir_path then
            dir_path = ""
            file_prefix = partial_word
        else
            dir_path = dir_path .. "/"
        end

        local search_dir = sys.get_cwd()
        if dir_path ~= "" then
            search_dir = sys.combine(search_dir, dir_path)
        end

        if sys.exists(search_dir) and sys.is_dir(search_dir) then
            for _, file in ipairs(sys.list(search_dir)) do
                if file:sub(1, #file_prefix) == file_prefix then
                    local completion = file:sub(#file_prefix + 1)

                    if sys.is_dir(sys.combine(search_dir, file)) then
                        completion = completion .. "/"
                    else
                        completion = completion .. " "
                    end
                    table.insert(matches, completion)
                end
            end
        end
    end

    return matches, partial_word
end

local function shell_completer(text_before_cursor)
    local matches, partial = get_completions(text_before_cursor)
    local common = ""

    if matches and #matches > 1 then
        common = get_common_prefix(matches)
    end

    return matches, partial, common
end

local function execute_and_capture(inner_command)
    local fd_read, fd_write = sys.pipe()

    local child_pid = sys.spawn("/opt/Shell/shell.lua", {
        fds = {[0] = 0, [1] = fd_write, [2] = 2}
    }, "-c", inner_command)

    if not child_pid then return "" end

    sys.wait(child_pid)
    sys.close(fd_write)

    local output = sys.read(fd_read) or ""
    sys.close(fd_read)

    return output:gsub("%s+$", "")
end

local function extract_subshell(input, start_idx, len)
    local sub_cmd = ""
    local open_parens = 1
    local i = start_idx + 2

    while i <= len do
        local c = input:sub(i, i)
        if c == '(' then
            open_parens = open_parens + 1
        elseif c == ')' then
            open_parens = open_parens - 1
            if open_parens == 0 then
                i = i + 1
                break
            end
        end
        sub_cmd = sub_cmd .. c
        i = i + 1
    end
    return sub_cmd, i
end

local function parse_input(input)
    input = input:match("^%s*(.-)%s*$")

    local commands = {}

    local args = {}
    local redirect_file = nil
    local redirect_mode = nil
    local background = false

    local i = 1
    local len = #input

    while i <= len do
        local c = input:sub(i, i)

        if c:match("%s") then
            i = i + 1
            goto continue
        end

        if c == "&" and input:sub(i+1, i+1) == "&" then
            if #args > 0 then
                table.insert(commands, {
                    args = args,
                    redirect_file = redirect_file,
                    redirect_mode = redirect_mode,
                    background = background
                })
            end

            args = {}
            redirect_file = nil
            redirect_mode = nil
            background = false

            i = i + 2
            goto continue
        end

        if c == ">" then
            if input:sub(i+1, i+1) == ">" then
                redirect_mode = "a"
                i = i + 2
            else
                redirect_mode = "w"
                i = i + 1
            end

            while i <= len and input:sub(i,i):match("%s") do i = i + 1 end

            local start = i
            while i <= len and not input:sub(i,i):match("%s") do i = i + 1 end
            redirect_file = input:sub(start, i-1)
            goto continue
        elseif c == "&" and (i == len or input:sub(i+1, i+1):match("%s") and not input:find("[^%s]", i+1)) then
            background = true
            i = i + 1
            goto continue
        elseif c == "|" then
            if #args > 0 then
                table.insert(commands, {
                    args = args,
                    redirect_file = redirect_file,
                    redirect_mode = redirect_mode,
                    background = background,
                    pipe_to_next = true
                })
            end

            args = {}
            redirect_file = nil
            redirect_mode = nil
            background = false
            i = i + 1
            goto continue
        end

        local arg = ""

        if c == '"' then
            i = i + 1
            while i <= len do
                c = input:sub(i, i)
                if c == '"' then
                    i = i + 1
                    break
                elseif c == '$' and input:sub(i+1, i+1) == '(' then
                    local sub_cmd, next_i = extract_subshell(input, i, len)
                    arg = arg .. execute_and_capture(sub_cmd)
                    i = next_i
                else
                    arg = arg .. c
                    i = i + 1
                end
            end
        else
            while i <= len do
                c = input:sub(i, i)

                if c:match("%s") or c == "&" or c == ">" or c == "|" then
                    break
                end

                if c == '$' and input:sub(i+1, i+1) == '(' then
                    local sub_cmd, next_i = extract_subshell(input, i, len)
                    arg = arg .. execute_and_capture(sub_cmd)
                    i = next_i
                else
                    arg = arg .. c
                    i = i + 1
                end
            end
        end

        if arg ~= "" then
            table.insert(args, arg)
        end

        ::continue::
    end

    if #args > 0 then
        table.insert(commands, {
            args = args,
            redirect_file = redirect_file,
            redirect_mode = redirect_mode,
            background = background
        })
    end

    return commands
end

local function execute_pipeline(pipeline)
    local prev_pipe_read = nil

    for _, process in ipairs(pipeline) do
        local current_cmd = process
        local command = table.remove(current_cmd.args, 1)

        local current_stdin = prev_pipe_read or 0
        local current_stdout = 1
        local next_pipe_read = nil

        if current_cmd.pipe_to_next then
            local fd_read, fd_write = sys.pipe()
            current_stdout = fd_write
            next_pipe_read = fd_read
        end

        local child_fds = {[0] = current_stdin, [1] = current_stdout, [2] = 2}
        local out_fd = nil

        if current_cmd.redirect_file then
            out_fd = sys.open(current_cmd.redirect_file, current_cmd.redirect_mode)
            if out_fd then
                child_fds[1] = out_fd
            else
                sys.write(2, "Error: cannot open '" .. current_cmd.redirect_file .. "'\n")
                command = nil
            end
        elseif current_cmd.background then
            out_fd = sys.open("/dev/null", "w")
            if out_fd then
                child_fds[1] = out_fd
            else
                sys.write(2, "Error: Cannot open '/dev/null'\n")
                command = nil
            end
        end

        if command then
            if builtins[command] then
                local proxy_sys = setmetatable({
                    write = function(fd, data)
                        local target_fd = child_fds[fd] or fd
                        return sys.write(target_fd, data)
                    end,
                    read = function(fd)
                        local target_fd = child_fds[fd] or fd
                        return sys.read(target_fd)
                    end,
                    read_line = function(fd)
                        local target_fd = child_fds[fd] or fd
                        return sys.read_line(target_fd)
                    end
                }, { __index = sys })
                builtins[command](current_cmd.args, proxy_sys)
                sys.set_foreground(sys.get_pid()) -- just in case
            else
                local program_path = command_solver.resolve_command(PROGRAMS_DIR, command, sys)
                if program_path then
                    local pid = sys.spawn(program_path, { fds = child_fds, cwd = sys.get_cwd() }, table.unpack(current_cmd.args))

                    if not current_cmd.background then
                        sys.set_foreground(pid)
                        sys.wait(pid)
                        sys.set_foreground(sys.get_pid())
                    end
                else
                    sys.write(2, "Command not found: " .. command .. "\n")
                end
            end
        end

        if current_stdin ~= 0 then
            sys.close(current_stdin)
        end
        if current_stdout ~= 1 then
            sys.close(current_stdout)
        end
        if out_fd then
            sys.close(out_fd)
        end

        prev_pipe_read = next_pipe_read
    end
end

local args = {...}
if args and args[1] == "-c" and args[2] then
    local pipeline = parse_input(args[2])
    execute_pipeline(pipeline)
    return
end

sys.write(1, "iDar Shell v0.2\n")
sys.write(1, "--------------------------------------\n")

while true do
    local display_dir = sys.get_cwd()

    local input = read(
        string.format("%s@%s %s %% ",
        iDarBoot.getHardware().computer_label or "computer",
        "user", -- To Do: Let the actual user put his username or something here
        display_dir),
        colors.yellow,
        history,
        shell_completer
    )

    if input == "exit" or input == nil then
        break
    end

    add_to_history(input)
    input = input:gsub("\n$", "")

    if input ~= "" then
        execute_pipeline(parse_input(input))
    end
end