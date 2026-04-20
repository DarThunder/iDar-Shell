local path = require("iDar.Shell.src.helpers.path_helper")
local command_solver = require("iDar.Shell.src.helpers.command_helper")

local builtins = {}
local current_dir = "/iDar"

builtins["echo"] = function (args)
    if #args == 0 then
        print("")
        return
    end

    print(table.concat(args, " "))
end

builtins["cd"] = function(args)
    if not args or #args == 0 then args = {"/"} end
    local target = path.resolve_path(args[1])
    if fs.exists(target) and fs.isDir(target) then
        builtins.set_directory(target)
    else
        print("Doesn't exist directory: " .. (args[1] or ""))
    end
end

builtins["pwd"] = function(args)
    if args and #args > 0 then
        print("pwd: too many arguments")
        return
    end

    print("/" .. builtins.get_directory():sub(6))
end

builtins["which"] = function(args)
    if not args or #args == 0 then
        print("which: missing argumentos")
        return
    end

    if #args > 1 then
        print("which: too many arguments")
        return
    end

    local cmd = args[1]

    if type(builtins[cmd]) == "function" then
        print(cmd .. ": builtin")
        return
    end

    local program_path = command_solver.resolve_command("/iDar/bin/", cmd)

    if program_path then
        print(program_path)

        if program_path:match("%.ptr$") then
            local file = io.open(program_path, "r")
            if file then
                local target = file:read("*a"):match("^%s*(.-)%s*$")
                file:close()
                if target and target ~= "" then
                    print(target)
                end
            end
        end
    else
        print(cmd .. ": Command not found")
    end
end

function builtins.set_directory(new_path)
    current_dir = new_path
end

function builtins.get_directory()
    return current_dir
end

return builtins