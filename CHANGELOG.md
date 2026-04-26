# Changelog

All notable changes to the **iDar-Shell** project will be documented in this file.

## Alpha

### v1.0.0

### Added

#### Core Shell & Input Management

- **Custom Input Reader:** Implemented `idar_read` to handle user input with advanced support for cursor manipulation and prompt rendering.
- **Unix-style Shortcuts:** Added support for essential keybindings (`Ctrl+L` to clear screen, `Ctrl+A`/`Ctrl+E` for jumping to the start/end of a line, `Ctrl+K` to clear text to the end of the line, and `Ctrl+D` to safely exit the shell).
- **Persistent History:** Built a command history buffer (up to 50 entries) that saves state to `/iDar/etc/.dsh_history` and allows seamless navigation via up/down arrow keys.

#### Architecture & Execution

- **Modular Command Resolution:** Created `command_helper.lua` to dynamically locate, validate, and execute programs from the `/iDar/bin/` directory instead of relying on hardcoded built-ins.
- **Pointer Files:** Added support for `.ptr` files to act as lightweight symlinks, allowing commands to point to executable `.lua` files located in different directories.
- **Process Management:** Integrated with the underlying OS (e.g., `iDar-Loom`) using syscalls like `sys.spawn` and `sys.wait` to run commands as independent, yielding processes.

#### I/O Redirection & Sandboxing

- **Virtual Terminal Redirection:** Engineered a `fake_term` object that intercepts standard `write` and `print` calls, routing standard output directly to files using `>` (overwrite) and `>>` (append) without drawing to the physical screen.
- **Chroot Environment:** Implemented `path_helper.lua` to lock user navigation and file manipulation strictly within the `/iDar/` directory tree, preventing accidental modification of host files.

#### Built-ins & Utilities

- **Internal Commands:** Added core internal shell routines (`cd`, `pwd`, `which`, `echo`) directly into the shell's memory space for instant execution and state management.
- **Standalone Programs:** Developed foundational Unix-like binaries, including `ls` (with basic directory color-coding), `cat`, `touch`, `mkdir` (supporting the `-p` parent flag), and `rm` (supporting `-r` recursive and `-f` force flags).
- **Integrated Text Editor (`vi`):** Developed a fully functional `vi` clone featuring Normal, Insert, and Command modes, along with responsive scrolling, bounds clamping, and file modification tracking (`:w`, `:q`, `:wq`).

### v2.0.0

### Added

#### Core Shell & Input Management

- **Smart Tab Autocompletion:** Introduced a context-aware completion engine (`shell_completer`). Pressing `TAB` intelligently suggests shell built-ins, executable binaries from `/bin/`, or local file/directory paths depending on the cursor's context.
- **Command Substitution:** Implemented support for the `$(...)` syntax. The shell can now spawn recursive subshells, capture their standard output, and dynamically inject it as arguments into the parent command.

#### Architecture & Execution

- **True IPC Pipes:** Implemented native in-memory piping using Loom's `sys.pipe()`. The `|` operator now directly streams standard output to standard input between parallel processes without touching the physical disk.
- **Background I/O Isolation:** Processes spawned in the background using `&` now automatically have their standard output bound to `/dev/null` to prevent them from printing text over the active terminal.

#### Built-ins & Utilities

- **`fastfetch`:** Added a system information tool that displays the OS, kernel version, memory, disk usage, and hardware details alongside an ASCII logo.
- **`lua`:** Added a fully interactive, sandboxed Lua REPL and script executor.
- **`grep`:** Added a utility to search for string patterns within files or standard input.
- **`type`:** Added a new built-in command to identify whether a command is a built-in, a `.ptr` shortcut, or a standard binary.

### Changed

- **Native VFS Redirection:** Completely removed the legacy `fake_term` hack. Output redirection (`>` and `>>`) now opens actual file descriptors via the kernel and passes them directly to `sys.spawn`, allowing native OS-level routing.
- **Process Spawning:** Refactored execution pipelines to natively inject the isolated Current Working Directory (`cwd`) and File Descriptor (`fds`) tables into child processes.
- **Pipe Buffer Removal:** Removed the reliance on the temporary `/tmp/.pipe_buffer` file for command chaining, drastically improving performance and security.
