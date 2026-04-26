local args = {...}

if #args == 0 then
    sys.write(1, "Use: mkdir [-p] <directory>\n")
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
    if sys.exists(arg) then
        if not parents then
            sys.write(2, "mkdir: '" .. arg .. "' already exist\n")
        end
    else
        sys.mkdir(arg)
    end
end