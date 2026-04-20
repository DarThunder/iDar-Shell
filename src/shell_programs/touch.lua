local args = {...}
local path_helper = require("iDar.Shell.src.helpers.path_helper")

if #args == 0 then
    print("Use: touch <file>")
    return
end

for _, arg in ipairs(args) do
    local path = path_helper.resolve_path(arg)
    if fs.exists(path) then
        -- Nothing, doesn't have timestamp to update
    else
        local file = io.open(path, "w")
        if file then
            file:close()
        else
            print("touch: Can't create '" .. arg .. "'")
        end
    end
end