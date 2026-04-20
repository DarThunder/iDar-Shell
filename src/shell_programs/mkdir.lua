local args = {...}
local path_helper = require("iDar.Shell.src.helpers.path_helper")

if #args == 0 then
    print("Use: mkdir [-p] <directory>")
    return
end

local parents = false
local targets = {}

for _, arg in ipairs(args) do
    if arg == "-p" then
        parents = true
    else
        table.insert(targets, arg)
    end
end

for _, arg in ipairs(targets) do
    local path = path_helper.resolve_path(arg)
    if fs.exists(path) then
        if not parents then
            print("mkdir: '" .. arg .. "' already exist")
        end
    else
        fs.makeDir(path)
    end
end