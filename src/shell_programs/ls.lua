local args = {...}
local path = require("iDar.Shell.src.helpers.path_helper")

local target_path = args[1] or "."
local target = path.resolve_path(target_path)

if fs.exists(target) and fs.isDir(target) then
    local files = fs.list(target)
    for _, f in ipairs(files) do
        if fs.isDir(fs.combine(target, f)) then
            term.setTextColor(colors.blue)
            write(f .. "  ")
        else
            term.setTextColor(colors.white)
            write(f .. "  ")
        end
    end
    print()
    term.setTextColor(colors.white)
else
    print("ls: Cannot access '" .. target_path .. "': No such file or directory")
end