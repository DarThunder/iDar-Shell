local args = {...}

if #args == 0 then
    sys.write(1, "Use: vi <file>\n")
    return
end

local target_path = args[1]
local buffer = {}
local mode = "normal"
local cursor_x, cursor_y = 1, 1
local scroll_x, scroll_y = 0, 0
local command_text = ""
local running = true
local modified = false

local function load_file()
    if sys.exists(target_path) and not sys.is_dir(target_path) then
        local fd = sys.open(target_path, "r")
        if fd then
            for line in sys.lines(fd) do
                table.insert(buffer, line)
            end
            sys.close(fd)
        end
    end
    if #buffer == 0 then
        table.insert(buffer, "")
    end
end

local function save_file()
    local fd = sys.open(target_path, "w")
    if fd then
        for _, line in ipairs(buffer) do
            sys.write(fd, line .. "\n")
        end
        sys.close(fd)
        modified = false
        return true
    end
    return false
end

load_file()

local function clamp_cursor()
    cursor_y = math.max(1, math.min(cursor_y, #buffer))
    local line_len = #buffer[cursor_y] or 0
    cursor_x = math.max(1, math.min(cursor_x, line_len + 1))
end

local function adjust_scroll()
    local w, h = term.getSize()
    local view_height = h - 2

    if cursor_y <= scroll_y then
        scroll_y = cursor_y - 1
    elseif cursor_y > scroll_y + view_height then
        scroll_y = cursor_y - view_height
    end

    if cursor_x <= scroll_x then
        scroll_x = cursor_x - 1
    elseif cursor_x > scroll_x + w - 1 then
        scroll_x = cursor_x - w + 1
    end
    scroll_y = math.max(0, scroll_y)
    scroll_x = math.max(0, scroll_x)
end

local function draw()
    term.clear()
    local w, h = term.getSize()

    for i = 1, h - 2 do
        local buf_line = i + scroll_y
        term.setCursorPos(1, i)
        term.clearLine()

        if buffer[buf_line] then
            local line = buffer[buf_line]
            term.setTextColor(colors.white)
            local visible_text = line:sub(scroll_x + 1, scroll_x + w)
            sys.write(1, visible_text)
        else
            term.setTextColor(colors.blue)
            sys.write(1, "~")
        end
    end

    term.setCursorPos(1, h - 1)
    term.clearLine()
    if mode == "command" then
        term.setTextColor(colors.white)
        sys.write(1, ":" .. command_text)
    elseif mode == "insert" then
        term.setTextColor(colors.green)
        sys.write(1, "-- INSERT --")
    else
        term.setTextColor(colors.yellow)
        local status = modified and "[Modified]" or ""
        sys.write(1, '"' .. args[1] .. '"  ' .. #buffer .. " lines  " .. status)
    end

    if mode == "command" then
        term.setCursorPos(#command_text + 2, h - 1)
    else
        term.setCursorPos(cursor_x - scroll_x, cursor_y - scroll_y)
    end
    term.setCursorBlink(true)
end

while running do
    draw()
    local event, p1 = sys.pull_input()

    if event == "key" then

        if mode == "normal" then

            if p1 == keys.h or p1 == keys.left then
                cursor_x = math.max(1, cursor_x - 1)
            elseif p1 == keys.l or p1 == keys.right then
                cursor_x = math.min(#(buffer[cursor_y] or "") + 1, cursor_x + 1)
            elseif p1 == keys.j or p1 == keys.down then
                cursor_y = math.min(#buffer, cursor_y + 1)
                clamp_cursor()
                adjust_scroll()
            elseif p1 == keys.k or p1 == keys.up then
                cursor_y = math.max(1, cursor_y - 1)
                clamp_cursor()
                adjust_scroll()
            elseif p1 == keys.x then
                local line = buffer[cursor_y]
                if #line >= cursor_x then
                    buffer[cursor_y] = line:sub(1, cursor_x-1) .. line:sub(cursor_x+1)
                    modified = true
                end
            elseif p1 == keys.i then
                mode = "insert"
            elseif p1 == keys.a then
                cursor_x = math.min(#(buffer[cursor_y] or "") + 1, cursor_x + 1)
                mode = "insert"
            elseif p1 == keys.colon then
                mode = "command"
                command_text = ""
            end

        elseif mode == "insert" then

            if p1 == keys.tab then
            mode = "normal"
            command_text = ""
            clamp_cursor()

            elseif p1 == keys.left then
                cursor_x = math.max(1, cursor_x - 1)
            elseif p1 == keys.right then
                cursor_x = math.min(#(buffer[cursor_y] or "") + 1, cursor_x + 1)
            elseif p1 == keys.up then
                cursor_y = math.max(1, cursor_y - 1)
                clamp_cursor()
                adjust_scroll()
            elseif p1 == keys.down then
                cursor_y = math.min(#buffer, cursor_y + 1)
                clamp_cursor()
                adjust_scroll()

            elseif p1 == keys.backspace then
                if cursor_x > 1 then
                    local line = buffer[cursor_y]
                    buffer[cursor_y] = line:sub(1, cursor_x-2) .. line:sub(cursor_x)
                    cursor_x = cursor_x - 1
                    modified = true
                elseif cursor_y > 1 then
                    local prev = buffer[cursor_y-1]
                    local curr = buffer[cursor_y]
                    cursor_x = #prev + 1
                    buffer[cursor_y-1] = prev .. curr
                    table.remove(buffer, cursor_y)
                    cursor_y = cursor_y - 1
                    modified = true
                end
            elseif p1 == keys.enter then
                local line = buffer[cursor_y]
                local before = line:sub(1, cursor_x-1)
                local after = line:sub(cursor_x)
                buffer[cursor_y] = before
                table.insert(buffer, cursor_y + 1, after)
                cursor_y = cursor_y + 1
                cursor_x = 1
                modified = true
                adjust_scroll()
            end

        elseif mode == "command" then

            if p1 == keys.backspace then
                if #command_text > 0 then
                    command_text = command_text:sub(1, -2)
                else
                    mode = "normal"
                end
            elseif p1 == keys.enter then
                if command_text == "w" then
                    if save_file() then
                        sys.write(1, "Saved.")
                    else
                        sys.write(1, "Error to save.")
                    end
                    mode = "normal"
                elseif command_text == "q" then
                    if not modified then
                        running = false
                    else
                        sys.write(1, "File modified. Use :q! to exit without saving.")
                        mode = "normal"
                    end
                elseif command_text == "q!" then
                    running = false
                elseif command_text == "wq" then
                    if save_file() then
                        running = false
                    else
                        sys.write(1, "Error to save.")
                    end
                end
                command_text = ""
                if mode == "command" then mode = "normal" end
            end
        end

    elseif event == "char" then

        if mode == "normal" then
            if p1 == "i" then
                mode = "insert"
            elseif p1 == "a" then
                cursor_x = math.min(#(buffer[cursor_y] or "") + 1, cursor_x + 1)
                mode = "insert"
            elseif p1 == ":" then
                mode = "command"
                command_text = ""
            end

        elseif mode == "insert" then
            local line = buffer[cursor_y]
            buffer[cursor_y] = line:sub(1, cursor_x-1) .. p1 .. line:sub(cursor_x)
            cursor_x = cursor_x + 1
            modified = true

        elseif mode == "command" then
            command_text = command_text .. p1
        end
    end

    clamp_cursor()
end

term.setCursorBlink(false)
term.clear()
term.setCursorPos(1, 1)