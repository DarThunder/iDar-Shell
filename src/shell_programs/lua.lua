local args = {...}

if #args > 0 then
    local target = args[1]
    if not sys.exists(target) then
        sys.write(2, "lua: no se puede abrir '" .. args[1] .. "': No existe el archivo\n")
        return
    end
    if sys.is_dir(target) then
        sys.write(2, "lua: '" .. args[1] .. "' es un directorio\n")
        return
    end

    local fd = sys.open(target, "r")
    if not fd then
        sys.write(2, "lua: Permiso denegado para leer '" .. args[1] .. "'\n")
        return
    end

    local content = sys.read(fd)
    sys.close(fd)

    local func, err = load(content, args[1], "t", _ENV)
    if not func then
        sys.write(2, "Error de sintaxis: " .. tostring(err) .. "\n")
        return
    end

    local ok, res = pcall(func, table.unpack(args, 2))
    if not ok then
        sys.write(2, "Error de ejecucion: " .. tostring(res) .. "\n")
    end
    return
end

sys.write(1, "iDar OS Lua REPL (Loom Sandbox)\n")
sys.write(1, "Escribe 'exit' para salir.\n")

local lua_history = {}
while true do
    local input = read("> ", colors.white, lua_history)
    table.insert(lua_history, input)

    if not input or input == "exit" or input == "exit()" then
        break
    end

    if input ~= "" then
        local func, err = load("return " .. input, "=stdin", "t", _ENV)

        if not func then
            func, err = load(input, "=stdin", "t", _ENV)
        end

        if func then
            local results = table.pack(pcall(func))
            local success = table.remove(results, 1)

            if success then
                if #results > 0 then
                    local output = {}
                    for i = 1, #results do
                        table.insert(output, tostring(results[i]))
                    end
                    sys.write(1, table.concat(output, "\t") .. "\n")
                end
            else
                term.setTextColor(colors.red)
                sys.write(2, tostring(results[1]) .. "\n")
                term.setTextColor(colors.white)
            end
        else
            term.setTextColor(colors.red)
            sys.write(2, "Error de sintaxis: " .. tostring(err) .. "\n")
            term.setTextColor(colors.white)
        end
    end
end