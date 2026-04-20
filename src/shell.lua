local builtins = require("iDar.Shell.src.shell_programs.builtins")
local command_solver = require("iDar.Shell.src.helpers.command_helper")

local PROGRAMS_DIR = "/iDar/bin/"
local HISTORY_FILE = "/iDar/etc/.dsh_history"
local history = {}
local MAX_HISTORY = 50

local function load_history()
    if fs.exists(HISTORY_FILE) then
        local file = io.open(HISTORY_FILE, "r")
        if file then
            for line in file:lines() do
                table.insert(history, line)
            end
            file:close()
        end
    end
end

local function add_to_history(cmd)
    if cmd == "" or history[#history] == cmd then return end

    table.insert(history, cmd)

    if #history > MAX_HISTORY then
        table.remove(history, 1)
    end

    local file = io.open(HISTORY_FILE, "w")
    if file then
        for _, line in ipairs(history) do
            file:write(line .. "\n")
        end
        file:close()
    end
end

load_history()

local function idar_read(prompt_text, prompt_color, history_table)
    local input = ""
    local cursor_pos = 1
    local ctrl_held = false
    local history_index = #history_table + 1
    local draft_input = ""

    local function redraw()
        local x, y = term.getCursorPos()
        term.setCursorPos(1, y)
        term.clearLine()

        term.setTextColor(prompt_color or colors.yellow)
        write(prompt_text)

        term.setTextColor(colors.white)
        write(input)

        term.setCursorPos(#prompt_text + cursor_pos, y)
        term.setCursorBlink(true)
    end

    redraw()

    while true do
        local event, param = os.pullEvent()

        if event == "key" then
            if param == keys.leftCtrl or param == keys.rightCtrl then
                ctrl_held = true

            elseif param == keys.l and ctrl_held then
                term.clear()
                term.setCursorPos(1, 1)
                redraw()

            elseif param == keys.d and ctrl_held then
                term.setCursorBlink(false)
                return "exit"

            elseif param == keys.a and ctrl_held then
                cursor_pos = 1
                redraw()

            elseif param == keys.e and ctrl_held then
                cursor_pos = #input + 1
                redraw()

            elseif param == keys.k and ctrl_held then
                input = input:sub(1, cursor_pos - 1)
                redraw()

            elseif param == keys.left then
                if cursor_pos > 1 then
                    cursor_pos = cursor_pos - 1
                    redraw()
                end

            elseif param == keys.right then
                if cursor_pos <= #input then
                    cursor_pos = cursor_pos + 1
                    redraw()
                end

            elseif param == keys.backspace then
                if cursor_pos > 1 then
                    input = input:sub(1, cursor_pos - 2) .. input:sub(cursor_pos)
                    cursor_pos = cursor_pos - 1
                    redraw()
                end

            elseif param == keys.enter then
                term.setCursorBlink(false)
                print()
                return input

            elseif param == keys.up then
                if history_index > 1 then
                    if history_index == #history_table + 1 then
                        draft_input = input
                    end
                    history_index = history_index - 1
                    input = history_table[history_index]
                    cursor_pos = #input + 1
                    redraw()
                end

            elseif param == keys.down then
                if history_index < #history_table then
                    history_index = history_index + 1
                    input = history_table[history_index]
                    cursor_pos = #input + 1
                    redraw()
                elseif history_index == #history_table then
                    history_index = history_index + 1
                    input = draft_input
                    cursor_pos = #input + 1
                    redraw()
                end

            end

        elseif event == "char" then
            input = input:sub(1, cursor_pos - 1) .. param .. input:sub(cursor_pos)
            cursor_pos = cursor_pos + 1
            redraw()

        elseif event == "key_up" then
            if param == keys.leftCtrl or param == keys.rightCtrl then
                ctrl_held = false
            end
        end
    end
end

local function parse_input(input)
    local args = {}
    local redirect_file = nil
    local redirect_mode = nil

    local i = 1
    local len = #input

    while i <= len do
        local c = input:sub(i, i)

        if c:match("%s") then
            i = i + 1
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
        end

        local arg = ""
        if c == '"' then
            i = i + 1
            while i <= len do
                c = input:sub(i, i)
                if c == '"' then
                    i = i + 1
                    break
                end
                arg = arg .. c
                i = i + 1
            end
        else
            while i <= len and not input:sub(i,i):match("%s") do
                arg = arg .. input:sub(i, i)
                i = i + 1
            end
        end

        if arg ~= "" then
            table.insert(args, arg)
        end

        ::continue::
    end

    return args, redirect_file, redirect_mode
end

term.clear()
term.setCursorPos(1, 1)
term.setTextColor(colors.cyan)
print("iDar Shell v0.1")
print("--------------------------------------")

while true do
    local display_dir = builtins.get_directory():sub(6)
    if display_dir == "" then display_dir = "/" end

    local input = idar_read(
        string.format("%s@%s %s %% ", 
        iDarBoot.getHardware().computer_label or "computer",
        "user", -- To Do: Let the actual user put his username or something here
        display_dir),
        colors.yellow,
        history
    )

    local args, redirect_file, redirect_mode = parse_input(input)

    if #args > 0 then
        local command = table.remove(args, 1)
        add_to_history(input)

        local function run_command()
            if command == "exit" then
                return "exit"
            elseif type(builtins[command]) == "function" then
                builtins[command](args)
            else
                local program_path = command_solver.resolve_command(PROGRAMS_DIR, command)
                if program_path then
                    local pid = sys.spawn(program_path, nil, table.unpack(args))
                    sys.wait(pid)
                else
                    print("Comando no encontrado: " .. command)
                end
            end
        end

        if redirect_file then
            local path = require("iDar.Shell.src.helpers.path_helper").resolve_path(redirect_file)
            local file = io.open(path, redirect_mode)

            if file then
                local old_term = term.current()
                local fake_term = {}

                for k, v in pairs(old_term) do
                    fake_term[k] = v
                end

                function fake_term.write(text)
                    file:write(text)
                end

                function fake_term.setCursorPos() end
                function fake_term.clearLine() end
                function fake_term.clear() end
                function fake_term.scroll() end
                function fake_term.setTextColor() end
                function fake_term.setBackgroundColor() end

                term.redirect(fake_term)
                
                local status = run_command()
                
                term.redirect(old_term)
                file:close()
                
                if status == "exit" then break end
            else
                print("Error: no se pudo abrir '" .. redirect_file .. "'")
            end
        else
            local status = run_command()
            if status == "exit" then break end
        end
    end
end