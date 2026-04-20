local args = {...}
local path_helper = require("iDar.Shell.src.helpers.path_helper")

if #args == 0 then
    print("Use: vi <file>")
    return
end

local target_path = path_helper.resolve_path(args[1])
local buffer = {}
local mode = "normal"
local cursor_x, cursor_y = 1, 1
local scroll_y = 0
local command_text = ""
local running = true
local modified = false

local function load_file()
    if fs.exists(target_path) and not fs.isDir(target_path) then
        local file = io.open(target_path, "r")
        if file then
            for line in file:lines() do
                table.insert(buffer, line)
            end
            file:close()
        end
    end
    if #buffer == 0 then
        table.insert(buffer, "")
    end
end

local function save_file()
    local file = io.open(target_path, "w")
    if file then
        for _, line in ipairs(buffer) do
            file:write(line .. "\n")
        end
        file:close()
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
    local _, h = term.getSize()
    local view_height = h - 2

    if cursor_y <= scroll_y then
        scroll_y = cursor_y - 1
    elseif cursor_y > scroll_y + view_height then
        scroll_y = cursor_y - view_height
    end
    scroll_y = math.max(0, scroll_y)
end

local function draw()
    term.clear()
    local w, h = term.getSize()

    for i = 1, h - 2 do
        local buf_line = i + scroll_y
        term.setCursorPos(1, i)

        if buffer[buf_line] then
            local line = buffer[buf_line]
            term.setTextColor(colors.white)
            write(line)
        else
            term.setTextColor(colors.blue)
            write("~")
        end
    end

    term.setCursorPos(1, h - 1)
    term.clearLine()
    if mode == "command" then
        term.setTextColor(colors.white)
        write(":" .. command_text)
    elseif mode == "insert" then
        term.setTextColor(colors.green)
        write("-- INSERT --")
    else
        term.setTextColor(colors.yellow)
        local status = modified and "[Modified]" or ""
        write('"' .. args[1] .. '"  ' .. #buffer .. " lines  " .. status)
    end

    if mode == "insert" then
        term.setCursorPos(cursor_x, cursor_y - scroll_y)
    else
        term.setCursorPos(1, h)
    end
    term.setCursorBlink(true)
end

while running do
    draw()
    local event, p1 = os.pullEvent()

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

            if p1 == keys.leftShift and (mode ~= "normal" or mode ~= "command") then
            mode = "normal"
            command_text = ""
            clamp_cursor()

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
                        print("Saved.")
                    else
                        print("Error to save.")
                    end
                    mode = "normal"
                elseif command_text == "q" then
                    if not modified then
                        running = false
                    else
                        print("File modified. Use :q! to exit without saving.")
                        mode = "normal"
                    end
                elseif command_text == "q!" then
                    running = false
                elseif command_text == "wq" then
                    if save_file() then
                        running = false
                    else
                        print("Error to save.")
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