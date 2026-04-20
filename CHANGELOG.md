# Changelog

All notable changes to the **iDar-Shell** project will be documented in this file.

## Alpha

### V1.0.0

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
