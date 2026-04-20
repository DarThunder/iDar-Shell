local command = {}

function command.resolve_command(PROGRAMS_DIR, cmd)
    if string.find(cmd, "/") or string.find(cmd, "\\") then
        if fs.exists(cmd) and not fs.isDir(cmd) then
            return cmd
        end
        return nil
    end

    local ptr_path = fs.combine(PROGRAMS_DIR, cmd .. ".ptr")
    
    if fs.exists(ptr_path) and not fs.isDir(ptr_path) then
        local file = io.open(ptr_path, "r")
        if file then
            local target_path = file:read("*a")
            file:close()
            
            target_path = target_path:match("^%s*(.-)%s*$")
            
            if target_path and target_path ~= "" and fs.exists(target_path) and not fs.isDir(target_path) then
                return target_path
            else
                print("Error: '" .. cmd .. ".ptr' refers to an invalid or missing path (" .. tostring(target_path) .. ")")
                return nil
            end
        end
    end

    local lua_path = fs.combine(PROGRAMS_DIR, cmd .. ".lua")
    if fs.exists(lua_path) and not fs.isDir(lua_path) then
        return lua_path
    end

    return nil
end

return command