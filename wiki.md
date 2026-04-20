# Shell Architecture Wiki

## Introduction

**iDar-Shell** is the modular, extensible command-line environment and interpreter that powers user interactions within the iDar Ecosystem. It manages input parsing, command execution, I/O redirection, and provides a sandboxed environment to safely navigate and modify files on a CC: Tweaked computer without interfering with the host system.

## Core Concepts

### The Three Pillars of the Shell

1. **The Core Loop (`shell.lua`)** - The main interface of the system. It handles user input via a custom reader (`idar_read`), parses arguments, manages the persistent history, and intercepts I/O redirection.
2. **The Command Solver (`command_helper.lua`)** - The execution router. Instead of a monolithic structure, it dynamically resolves user inputs to executable `.lua` files or `.ptr` shortcut files within the binary directory.
3. **The Builtins (`builtins.lua`)** - Internal commands (like `cd`, `pwd`, `which`) that are integrated directly into the shell's memory space, allowing them to instantly modify the current session's state (such as the working directory).

## Execution Guide

### Launching Programs

Unlike traditional shells where every command is hardcoded, iDar-Shell delegates execution to standalone scripts. When a user types a command, the shell parses the input and relies on the underlying OS (like **iDar-Loom**) to spawn the process.

```lua
-- How the shell spawns external programs using Loom's syscalls
local program_path = command_solver.resolve_command(PROGRAMS_DIR, command)

if program_path then
    -- Spawns the process and waits for it to finish
    local pid = sys.spawn(program_path, nil, table.unpack(args))
    sys.wait(pid)
else
    print("Command not found: " .. command)
end
```

## System Configuration

The shell includes several configurable constants at the top of the `shell.lua` file to define its default behavior and file locations within the chroot environment.

| Parameter      | Default Value            | Description                                                               |
| -------------- | ------------------------ | ------------------------------------------------------------------------- |
| `PROGRAMS_DIR` | `/iDar/bin/`             | The directory where the Command Solver looks for `.lua` and `.ptr` files. |
| `HISTORY_FILE` | `/iDar/etc/.dsh_history` | The file where the user's command history is persistently saved.          |
| `MAX_HISTORY`  | `50`                     | The maximum number of commands retained in the history buffer.            |

## Core Mechanics

To replicate a true Unix-like experience, the Shell implements specialized mechanics that override standard CC:T behavior:

### Virtual I/O Redirection (`>` and `>>`)

When the shell detects a redirect operator, it completely isolates the application's output.

- It dynamically generates a `fake_term` object that mimics the standard CC:T terminal API.
- All `write()` and `print()` calls from the child process are intercepted.
- The output is seamlessly written to the target file (`io.open` in `w` or `a` mode) without ever being drawn to the physical screen.
- Once the process exits, the original terminal object is safely restored.

### Path Sandboxing (Chroot)

Through the `path_helper.lua`, the shell enforces a strict directory jail.

- Absolute paths starting with `/` are automatically re-routed to `/iDar/`.
- Relative paths are combined with the current working directory, which is also locked within `/iDar`.
- This ensures that users and user-level applications cannot accidentally delete or modify root-level CC:T files or OS bootloaders.

## Built-in Utilities

To guarantee a fully functional environment out-of-the-box, iDar-Shell ships with essential standalone utilities in its `/bin/` folder:

- **`vi`**: A fully functional, integrated text editor featuring Normal, Insert, and Command modes, with responsive scrolling and line-clamping.
- **`ls`, `cat`, `rm`, `mkdir`, `touch`**: Core Unix-style utilities for file management, featuring recursive deletion (`rm -r`) and parent directory creation (`mkdir -p`).
