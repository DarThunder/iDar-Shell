return {
    directory = "Shell",

    files = {
        ["src"] = {
            ["helpers"] = {
                "command_helper.lua",
                "path_helper.lua"
            },
            ["shell_programs"] = {
                "builtins.lua",
                "cat.lua",
                "ls.lua",
                "mkdir.lua",
                "rm.lua",
                "touch.lua",
                "vi.lua"
            },
            "shell.lua"
        }
    },

    dependencies = nil,

    bin = {
        ["vi"]    = "src/shell_programs/vi.lua",
        ["cat"]   = "src/shell_programs/cat.lua",
        ["rm"]    = "src/shell_programs/rm.lua",
        ["touch"] = "src/shell_programs/touch.lua",
        ["mkdir"] = "src/shell_programs/mkdir.lua",
        ["ls"]    = "src/shell_programs/ls.lua",
    }
}