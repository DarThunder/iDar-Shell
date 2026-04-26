local command_solver = require("opt.Shell.helpers.command_helper")

local builtins = {}

builtins["echo"] = function (args, sys)
    if #args == 0 then
        sys.write(1, "\n")
        return
    end

    sys.write(1, table.concat(args, " ") .. "\n")
end

builtins["cd"] = function(args, sys)
    local target = (args and #args > 0) and args[1] or "/"

    if sys.exists(target) and sys.is_dir(target) then
        sys.set_cwd(target)
    else
        sys.write(2, "cd: " .. target .. ": No such directory\n")
    end
end

builtins["pwd"] = function(args, sys)
    if args and #args > 0 then
        sys.write(2, "pwd: too many arguments\n")
        return
    end

    sys.write(1, sys.get_cwd() .. "\n")
end

builtins["which"] = function(args, sys)
    if not args or #args == 0 then
        sys.write(2, "which: missing arguments\n")
        return
    end

    for _, cmd in ipairs(args) do
        if type(builtins[cmd]) == "function" then
            sys.write(1, cmd .. ": builtin\n")
            return
        end

        local program_path = command_solver.resolve_command("/bin/", cmd, sys)

        if program_path then
            sys.write(1, program_path .. "\n")

            if program_path:match("%.ptr$") then
                local fd = sys.open(program_path, "r")
                if fd then
                    local content = sys.read(fd)
                    sys.close(fd)

                    if content then
                        local target = content:match("^%s*(.-)%s*$")
                        if target and target ~= "" then
                            sys.write(1, target .. "\n")
                        end
                    end
                end
            end
        else
            sys.write(2, cmd .. ": Command not found\n")
        end
    end
end

builtins["type"] = function(args, sys)
    if not args or #args == 0 then
        sys.write(2, "type: missing arguments\n")
        return
    end

    for _, cmd in ipairs(args) do
        if type(builtins[cmd]) == "function" then
            sys.write(1, cmd .. " is a shell builtin\n")
        else
            local program_path = command_solver.resolve_command("/bin/", cmd, sys)
            if program_path then
                if program_path:match("%.ptr$") then
                    local fd = sys.open(program_path, "r")
                    if fd then
                        local target = sys.read(fd):match("^%s*(.-)%s*$")
                        sys.close(fd)
                        sys.write(1, cmd .. " is " .. target .. "\n")
                    end
                else
                    sys.write(1, cmd .. " is " .. program_path .. "\n")
                end
            else
                sys.write(2, "type: " .. cmd .. ": not found\n")
            end
        end
    end
end

return builtins