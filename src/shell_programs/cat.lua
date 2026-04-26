local args = {...}

local fd = 0

if #args > 0 then
    local target_path = args[1]

    if not sys.exists(target_path) or sys.is_dir(target_path) then
        sys.write(2, "cat: " .. args[1] .. ": Doesn't exists file or is directory\n")
        return
    end

    fd = sys.open(target_path, "r")

    if not fd then
        sys.write(2, "cat: " .. target_path .. ": Permission denied\n")
    end
end

local content = sys.read(fd)
if content then
    sys.write(1, content)
    sys.write(1, "\n")
else
    sys.write(1, "\n")
end
sys.close(fd)