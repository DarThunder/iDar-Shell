local args = {...}
local path_helper = require("iDar.Shell.src.helpers.path_helper")

if #args == 0 then
    print("Use: rm [-rf] <path>")
    return
end

local recursive = false
local force = false
local targets = {}

for _, arg in ipairs(args) do
    if arg:sub(1,1) == "-" then
        local flags = arg:sub(2)
        if flags:find("r") then recursive = true end
        if flags:find("f") then force = true end
    else
        table.insert(targets, arg)
    end
end

if #targets == 0 then
    print("rm: missing operant")
    return
end

local function rm(path)
    if not fs.exists(path) then
        if not force then
            print("rm: don't exists '" .. path .. "'")
        end
        return
    end

    if fs.isDir(path) then
        if not recursive then
            print("rm: '" .. path .. "' is a directory, try with flag -r")
            return
        end
        for _, child in ipairs(fs.list(path)) do
            rm(path .. "/" .. child)
        end
        fs.delete(path)
    else
        fs.delete(path)
    end
end

for _, target in ipairs(targets) do
    rm(path_helper.resolve_path(target))
end