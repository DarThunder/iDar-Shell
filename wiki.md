# Shell Architecture Wiki

## Introduction

**iDar-Shell** (`dsh`) is the modular, extensible, POSIX-compliant command-line environment that powers user interactions within the iDar Ecosystem. It acts as the primary interface to the **iDar-Loom** microkernel, managing input parsing, command execution, true in-memory IPC redirection, and providing a sandboxed environment to safely navigate and modify files without interfering with the host system.

## Core Concepts

### The Three Pillars of the Shell

1. **The Core Loop & Parser (`shell.lua`)** - The main interface. It handles user input via a highly advanced reader with tab-autocompletion and history, parses complex command pipelines (including `|`, `>`, `&&`, and `$(...)`), and orchestrates process execution via Loom's syscalls.
2. **The Command Solver (`command_helper.lua`)** - The execution router. Instead of a monolithic structure, it dynamically resolves user inputs to `.ptr` shortcut files within the binary directory.
3. **The Builtins (`builtins.lua`)** - Internal commands (like `cd`, `pwd`, `which`, `type`) that are integrated directly into the shell's memory space, allowing them to instantly modify the current session's state without spawning a new process.

## Execution Guide

### Launching Programs

Unlike traditional monolithic CC:T shells, iDar-Shell delegates execution to standalone scripts. When a user types a command, the shell parses the input, prepares the File Descriptors (FDs), and relies on the **iDar-Loom** kernel to spawn and isolate the process.

```lua
-- How the shell spawns external programs using Loom's syscalls
local program_path = command_solver.resolve_command(PROGRAMS_DIR, command, sys)

if program_path then
    -- Spawns the process, injecting inherited File Descriptors and the isolated CWD
    local child_fds = {[0] = current_stdin, [1] = current_stdout, [2] = 2}

    local pid = sys.spawn(program_path, {
        cwd = sys.get_cwd(),
        fds = child_fds
    }, table.unpack(args))

    -- Brings the process to the foreground and blocks until it finishes
    sys.set_foreground(pid)
    sys.wait(pid)
    sys.set_foreground(sys.get_pid())
else
    sys.write(2, "Command not found: " .. command .. "\n")
end
```

## System Configuration

The shell includes several configurable constants at the top of the `shell.lua` file to define its default behavior within the chroot environment.

| Parameter      | Default Value       | Description                                                      |
| -------------- | ------------------- | ---------------------------------------------------------------- |
| `PROGRAMS_DIR` | `/bin/`             | The directory where the Command Solver looks for `.ptr` files.   |
| `HISTORY_FILE` | `/etc/.dsh_history` | The file where the user's command history is persistently saved. |
| `MAX_HISTORY`  | `50`                | The maximum number of commands retained in the history buffer.   |

## Core Mechanics

To replicate a true Unix-like experience, the Shell abandons standard CC:T behavior and leverages Loom's kernel-level features:

### True I/O Redirection (`>` and `>>`)

Older iterations of the shell relied on injecting a `fake_term` object to intercept `print()` calls. This is no longer the case.

- When the shell detects a redirect operator, it calls `sys.open()` on the target file in write (`w`) or append (`a`) mode.
- The resulting File Descriptor is passed directly to the child process as its `stdout` (`[1]`).
- The child process writes blindly to standard output, and the Loom kernel automatically routes the bytes to the file at the system level.

### True IPC Pipes (`|`)

iDar-Shell natively supports chaining commands together in memory without touching the physical disk.

- When `cmd1 | cmd2` is executed, the shell calls `sys.pipe()`, which returns a read FD and a write FD.
- `cmd1` is spawned with its `stdout` bound to the pipe's write FD.
- `cmd2` is spawned with its `stdin` bound to the pipe's read FD.
- The two processes run asynchronously and data flows seamlessly through kernel memory.

### Command Substitution (`$(...)`)

The shell can execute subshells and capture their output dynamically.

- During the parsing phase, any string inside `$(...)` is extracted.
- The shell opens a pipe and spawns a recursive instance of `shell.lua` to execute the sub-command, routing its output back to the parent shell.
- The captured text replaces the `$(...)` block before the main command is executed.

### Smart Tab Autocompletion

The shell features a highly context-aware completion engine (`shell_completer`).

- If you are typing the first word, hitting `TAB` will autocomplete shell built-ins or binaries found in `/bin/`.
- If you are typing subsequent arguments, it dynamically scans your Current Working Directory (CWD) to autocomplete file and directory paths.

### Background Execution (`&`)

Appending `&` to a command tells the shell not to call `sys.wait(pid)`.
To prevent background tasks from randomly printing over your active terminal session, the shell automatically binds the background process's `stdout` to `/dev/null`.

### Path Sandboxing (Chroot)

Through `path_helper.lua` and Loom's VFS, the shell enforces a strict directory jail.

- Absolute paths starting with `/` are interpreted relative to the process's designated root (usually `/iDar/`).
- This ensures that users and applications cannot accidentally break root-level CC:T files or host computer files.

## Included Utilities (Coreutils)

To guarantee a fully functional environment out-of-the-box, iDar-Shell ships with essential standalone utilities in its `/shell_programs/` folder:

- **`vi`**: A fully functional, integrated text editor featuring Normal, Insert, and Command modes, with responsive scrolling and line-clamping.
- **`lua`**: A fully sandboxed interactive REPL and script executor.
- **`fastfetch`**: A system information tool displaying hardware, OS version, kernel data, memory, and disk usage alongside the iDar logo.
- **`ls`, `cat`, `rm`, `mkdir`, `touch`**: Core Unix-style utilities for file management. Supports advanced flags like recursive deletion (`rm -r`) and parent directory creation (`mkdir -p`).
- **`grep`**: Search through files or standard input using Lua string patterns.
- **`which` / `type`**: Introspection tools to locate binaries and resolve `.ptr` shortcuts.
