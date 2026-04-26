return {
    directory = "Shell",

    files = {
        ["shell_programs/builtins.lua"] = "src/shell_programs/builtins.lua",
        ["shell_programs/cat.lua"] = "src/shell_programs/cat.lua",
        ["shell_programs/fastfetch.lua"] = "src/shell_programs/fastfetch.lua",
        ["shell_programs/grep.lua"] = "src/shell_programs/grep.lua",
        ["shell_programs/ls.lua"] = "src/shell_programs/ls.lua",
        ["shell_programs/lua.lua"] = "src/shell_programs/lua.lua",
        ["shell_programs/mkdir.lua"] = "src/shell_programs/mkdir.lua",
        ["shell_programs/rm.lua"] = "src/shell_programs/rm.lua",
        ["shell_programs/touch.lua"] = "src/shell_programs/touch.lua",
        ["shell_programs/vi.lua"] = "src/shell_programs/vi.lua",
        ["helpers/command_helper.lua"] = "src/helpers/command_helper.lua",
        ["shell.lua"] = "src/shell.lua"
    },

    dependencies = nil,

    bin = {
        ["cat"] = "/opt/Shell/shell_programs/cat.lua",
        ["fastfetch"] = "/opt/Shell/shell_programs/fastfetch.lua",
        ["grep"] = "/opt/Shell/shell_programs/grep.lua",
        ["ls"] = "src/shell_programs/ls.lua",
        ["lua"] = "/opt/Shell/shell_programs/lua.lua",
        ["mkdir"] = "src/shell_programs/mkdir.lua",
        ["rm"] = "src/shell_programs/rm.lua",
        ["touch"] = "src/shell_programs/touch.lua",
        ["vi"] = "src/shell_programs/vi.lua",
    }
}