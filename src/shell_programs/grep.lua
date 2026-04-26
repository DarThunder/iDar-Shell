local args = {...}

if #args < 1 then
    sys.write(2, "Use: grep <pattern> [file]\n")
    return false
end

local pattern = args[1]
local target_file = args[2]

local lines_iterator = nil
local fd_to_close = nil

if target_file then
    if not sys.exists(target_file) then
        sys.write(2, "grep: " .. target_file .. ": File does not exist\n")
        return false
    end

    local fd = sys.open(target_file, "r")
    if not fd then
        sys.write(2, "grep: Failed to read " .. target_file .. "\n")
        return false
    end

    lines_iterator = sys.lines(fd)
    fd_to_close = fd
else
    lines_iterator = sys.lines(0)
end

local count = 0
for line in lines_iterator do
    if string.find(line, pattern) then
        sys.write(1, line .. "\n")
        count = count + 1
    end
end

if fd_to_close then
    sys.close(fd_to_close)
end

return count > 0