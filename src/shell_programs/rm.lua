local args = {...}

if #args == 0 then
    sys.write(1, "Use: rm [-rf] <path>\n")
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
    sys.write(2, "rm: missing operant\n")
    return
end

local function rm(path)
    if not sys.exists(path) then
        if not force then
            sys.write(2, "rm: don't exists '" .. path .. "'\n")
        end
        return
    end

    if sys.is_dir(path) then
        if not recursive then
            sys.write(2, "rm: '" .. path .. "' is a directory, try with flag -r\n")
            return
        end
        for _, child in ipairs(sys.list(path)) do
            rm(path .. "/" .. child)
        end
        sys.delete(path)
    else
        sys.delete(path)
    end
end

for _, target in ipairs(targets) do
    rm(target)
end