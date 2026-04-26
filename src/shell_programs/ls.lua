local args = {...}

local target = args[1] or sys.get_cwd()

if sys.exists(target) and sys.is_dir(target) then
    local files = sys.list(target)
    for _, f in ipairs(files) do
        if sys.is_dir(sys.combine(target, f)) then
            term.setTextColor(colors.blue)
            sys.write(1, f .. "  ")
        else
            term.setTextColor(colors.white)
            sys.write(1, f .. "  ")
        end
    end
    sys.write(1, "\n")
    term.setTextColor(colors.white)
else
    sys.write(2, "ls: Cannot access '" .. target .. "': No such file or directory\n")
end