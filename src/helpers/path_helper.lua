local path = {}

local function get_current_dir()
    local success, dir = pcall(function()
        return require("iDar.Shell.src.shell_programs.builtins").get_directory()
    end)

    return success and dir or "/iDar"
end

function path.resolve_path(input_path)
    local target
    if input_path:sub(1, 1) == "/" then
        target = fs.combine("/iDar", input_path)
    else
        target = fs.combine(get_current_dir(), input_path)
    end

    if not string.find(target, "^iDar") then
        target = "/iDar"
    end

    return target
end

return path