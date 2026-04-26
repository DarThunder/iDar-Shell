# iDar-Shell (dsh)

**The modular, extensible, POSIX-compliant command-line environment for ComputerCraft.**

**iDar-Shell** (`dsh`) is a robust, heavily optimized command interpreter designed to organize and interact with the iDar ecosystem. What started as a temporary solution has evolved into a full-featured Unix-like shell utilizing the advanced IPC and process management capabilities of the **iDar-Loom** microkernel.

Instead of being a monolithic console, iDar-Shell delegates its operations to independent binaries (`ls`, `cat`, `rm`, `mkdir`, `grep`), allowing the system to scale naturally without modifying the core shell.

## Table of Contents

- [Features](#features)
- [Installation](#installation)
- [Usage](#usage)
  - [Basic Examples](#basic-examples)
  - [Keyboard Shortcuts](#keyboard-shortcuts)
- [Included Utilities (Coreutils)](#included-utilities-coreutils)
- [How It Works](#how-it-works)
- [FAQ](#faq)
- [License](#license)

## Features

- **Pipes (`|`) & Command Chaining (`&&`)**: Chain commands together natively. The output of one program can be routed seamlessly into the input of the next using Loom's true in-memory IPC pipes (`sys.pipe`).
- **Command Substitution (`$(...)`)**: Capture the standard output of a command and use it directly as an argument for another command.
- **Tab Autocompletion**: The prompt features smart `TAB` autocompletion. It intelligently suggests built-in commands, `.ptr` binaries, or filesystem paths depending on your cursor's context.
- **I/O Redirection**: Native support for redirecting any command's output to a file using `>` (overwrite) or `>>` (append).
- **Background Execution (`&`)**: Run a program as a background process and return to the prompt immediately. The shell delegates this to the kernel and frees your terminal.
- **Persistent History**: Browse your last 50 commands using the up/down arrow keys. History persists across reboots in `/etc/.dsh_history`.
- **Built-in `vi` Clone**: Includes a functional text editor with classic modes (Normal, Insert, Command), intuitive navigation, and quick saving via `:wq`.
- **Pointer Files (`.ptr`)**: A lightweight alternative to symbolic links for creating aliases or shortcuts to executables.
- **Secure Environment (Chroot)**: The shell and its utilities are restricted to the `/iDar` directory through the kernel's Virtual File System, protecting the rest of your computer.

## Installation

Assuming you are using **iDar-Pacman** to manage your ecosystem, installation is as simple as:

```bash
pacman -S idar-shell
```

_(Alternatively, you can manually clone the files from the `/src/` directory into your project.)_

## Usage

Once started, iDar-Shell will present its custom prompt showing the machine name, user, and current directory.

### Basic Examples

```bash
# Navigate the system and list contents (supports colored output)
cd src/shell_programs/
ls

# Chain commands (second runs only if first succeeds)
mkdir -p logs/system && echo "Directory created" > logs/system/init.txt

# Pipe output into grep
cat logs/system/init.txt | grep "Directory"

# Command Substitution: Use the output of `pwd` inside an echo
echo "I am currently working in $(pwd)"

# Check system info (iDar's built-in neofetch equivalent)
fastfetch

# Drop into the interactive Lua REPL
lua

# Run a heavy task in the background
heavy_miner &
```

### Keyboard Shortcuts

The iDar-Shell command line supports classic key combinations to boost productivity:

- `TAB`: Autocomplete command, binary, or path.
- `Up/Down Arrows`: Navigate command history.
- `Ctrl + L`: Clears the screen.
- `Ctrl + A`: Moves the cursor to the beginning of the line.
- `Ctrl + E`: Moves the cursor to the end of the line.
- `Ctrl + K`: Deletes text from the cursor to the end of the line.
- `Ctrl + D`: Exits the shell.

## Included Utilities (Coreutils)

iDar-Shell ships with a standard set of POSIX-like utilities written from scratch to leverage the Loom kernel:

- **Filesystem**: `ls` (colored), `cd`, `pwd`, `mkdir` (supports `-p`), `rm` (supports `-rf`), `touch`.
- **Text Processing**: `cat`, `grep`.
- **System & Utils**: `fastfetch` (system information), `lua` (sandboxed REPL and script executor), `which`, `type`.
- **Editor**: `vi`.

## How It Works

When you enter a command, iDar-Shell parses the string into a pipeline. It first checks if the command is a built-in function (like `cd` or `echo`). If not, it searches the binaries directory (`/iDar/bin/`) for a matching `.lua` executable or a `.ptr` shortcut file.

For piping and redirection, `dsh` relies entirely on the underlying **Loom Kernel**. If you use `|` or `>`, the shell requests the kernel to spawn the child processes with modified file descriptors (e.g., swapping `stdout` for a `sys.pipe()` write descriptor). This ensures standard I/O streams are handled efficiently in memory without the shell having to manually intercept `print` calls.

## FAQ

**Q: Can I create my own custom commands?**
A: Yes! The shell resolves commands by looking up `/iDar/bin/` for a matching `.ptr` file.
A `.ptr` file is a plain text file containing the absolute path to the actual Lua script:

`/iDar/bin/mycommand.ptr` → contains `/my/scripts/mycommand.lua`

Once the `.ptr` is in place, the shell will recognize and autocomplete your command immediately.
Your script can accept arguments via `local args = {...}` and write output via `sys.write(1, "text")`.

**Q: Why does the `cd /` command take me to `/iDar` instead of the real CC:T root?**
A: By design. iDar-Shell relies on the kernel's Virtual File System (VFS). The shell is sandboxed to ensure applications operate safely within the iDar ecosystem without interfering with the game's native configuration files.

**Q: Does iDar-Shell require iDar-Loom?**
A: **Yes.** iDar-Shell is a true POSIX-like shell that relies heavily on kernel-level system calls (`sys.spawn`, `sys.wait`, `sys.pipe`, `sys.set_foreground`). It cannot run on a vanilla CC:Tweaked computer without the Loom execution engine.

## License

This project is licensed under the MIT License. See the [LICENSE](LICENSE) file for more details.
