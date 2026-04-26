local command = {}

function command.resolve_command(PROGRAMS_DIR, cmd, sys)
    if string.find(cmd, "/") or string.find(cmd, "\\") then
        if sys.exists(cmd) and not sys.is_dir(cmd) then
            return cmd
        end
        return nil
    end

    local ptr_path = "/" .. sys.combine(PROGRAMS_DIR, cmd .. ".ptr")

    if sys.exists(ptr_path) and not sys.is_dir(ptr_path) then
        local fd = sys.open(ptr_path, "r")
        if fd then
            local target_path = sys.read(fd)
            sys.close(fd)

            target_path = target_path:match("^%s*(.-)%s*$")

            if target_path and target_path ~= "" and sys.exists(target_path) and not sys.is_dir(target_path) then
                return target_path
            else
                sys.write(2, "Error: '" .. cmd .. ".ptr' refers to an invalid or missing path (" .. tostring(target_path) .. ")\n")
                return nil
            end
        end
    end

    return nil
end

return command