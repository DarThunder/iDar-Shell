local args = {...}
local path = require("iDar.Shell.src.helpers.path_helper")

if #args == 0 then
    print("Use: cat <file>")
    return
end

local target_path = path.resolve_path(args[1])

if not fs.exists(target_path) then
    print("cat: " .. args[1] .. ": Doesn't exists file or is directory")
    return
end

if fs.isDir(target_path) then
    print("cat: " .. args[1] .. ": It's a directory")
    return
end

local file = io.open(target_path, "r")
if file then
    local content = file:read("*a")
    if content then
        write(content)

        if content:sub(-1) ~= "\n" then
            print()
        end
    end
    file:close()
else
    print("cat: " .. args[1] .. ": Permission denied")
end