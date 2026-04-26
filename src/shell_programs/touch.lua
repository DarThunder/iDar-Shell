local args = {...}

if #args == 0 then
    sys.write(1, "Use: touch <file>\n")
    return
end

for _, arg in ipairs(args) do
    local path = arg
    if sys.exists(path) then
        -- Nothing, doesn't have timestamp to update
    else
        local fd = sys.open(path, "w")
        if fd then
            sys.close(fd)
        else
            sys.write(2, "touch: Can't create '" .. arg .. "'\n")
        end
    end
end