# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Project Overview

This project provides a remote control solution for Claude Code CLI from mobile phones. It uses tmux sessions, Tailscale VPN, and SSH (via Termius) to enable mobile coding.

**Key Components:**
- `bin/ccr` - Main command script for managing Claude Code sessions
- `lib/common.sh` - Shared library with logging, retry logic, and utilities
- `completions/` - Bash and Zsh auto-completion scripts
- `install.sh` - Installation script with dry-run support
- `uninstall.sh` - Uninstallation script

**Version:** 1.1.0

## Development Commands

Since this is a shell script project, there is no build system or test suite. Use these commands for validation:

```bash
# Syntax check scripts
bash -n install.sh
bash -n uninstall.sh
bash -n bin/ccr
bash -n lib/common.sh

# Run shellcheck if available (static analysis)
shellcheck install.sh
shellcheck bin/ccr

# Test installation with dry-run
./install.sh --dry-run

# Test uninstallation with dry-run
./uninstall.sh --dry-run
```

## Architecture

### Directory Structure

```
.
├── bin/
│   └── crc                 # Main command (installed to /usr/local/bin/)
├── lib/
│   └── common.sh           # Shared library (installed to ~/.ccr/lib/)
├── completions/
│   ├── ccr.bash           # Bash completion
│   └── ccr.zsh            # Zsh completion
├── install.sh             # Main installer
├── uninstall.sh           # Uninstaller
└── README.md
```

### The `ccr` Command System

The `ccr` command is a standalone script that uses `lib/common.sh` for shared functionality:

**Session Naming Convention:**
- Default project: `claude-code`
- Named projects: `claude-code-<projectname>`

**Configuration File (`~/.ccr-projects`):**
```
# Format: name=path
default=~
myproject=/Users/username/projects/myproject
```

**Data Directories:**
- `~/.ccr/logs/` - Operation logs (rotated daily)
- `~/.ccr/backups/` - Configuration backups (5 most recent)
- `~/.ccr/lib/common.sh` - Shared library

**Key Functions in ccr:**
- `load_projects()` - Parses ~/.ccr-projects into associative array
- `launch_ccr()` - Creates/attaches tmux session with Claude Code
- `connect_session()` - Attaches to existing session (used from mobile)
- `add_project()` / `remove_project()` - Project management
- `check_update()` - Checks GitHub for updates

### Shared Library (lib/common.sh)

**Logging:**
- `init_logging()` - Creates ~/.ccr/logs/ directory
- `log_info()`, `log_warn()`, `log_error()`, `log_debug()` - Log levels

**Utilities:**
- `retry()` - Retry failed commands with exponential backoff
- `detect_os()` / `detect_distro()` - OS detection
- `validate_project_config()` - Validates ~/.ccr-projects format
- `backup_file()` - Creates timestamped backups with cleanup
- `run_with_spinner()` - Shows progress indicator for long operations

**Output Helpers:**
- `info()`, `success()`, `warn()`, `error()`, `header()` - Colored output

### Installation Script Features

**Command-line Options:**
- `--dry-run` - Preview operations without executing
- `--force` - Overwrite existing configurations
- `--version` - Show version
- `--help` - Show help

**Installation Steps:**
1. OS detection (macOS/Linux, distro detection)
2. Dependency installation (tmux, Tailscale) with retry logic
3. SSH configuration check
4. tmux configuration (phone-optimized)
5. Project config setup (~/.ccr-projects)
6. ccr command installation
7. Auto-completion setup (Bash/Zsh)
8. Shell aliases setup

### Uninstallation Script

**Options:**
- `--config` - Also remove ~/.ccr-projects and ~/.ccr/
- `--backups` - Also remove backup files
- `--force` - Skip confirmation prompt

## Code Style

- Bash scripts use `set -euo pipefail` for strict error handling
- Color codes defined as readonly variables (RED, GREEN, YELLOW, etc.)
- Functions grouped by purpose with separator comments
- User-facing output uses emojis and color coding for clarity
- All operations support `--dry-run` mode

### Error Handling Pattern

```bash
if ! some_command; then
    error "Descriptive error message"
    return 1
fi
```

### Retry Pattern

```bash
if retry 3 2 some_network_command; then
    success "Command succeeded"
else
    error "Command failed after retries"
    return 1
fi
```

## Important Implementation Details

### OS-Specific Handling

**macOS:**
- Uses `brew` for package installation
- SSH enabled via `systemsetup -setremotelogin`
- Homebrew PATH setup in ~/.zshrc or ~/.bashrc

**Linux:**
- Supports Debian/Ubuntu (apt), RHEL/CentOS (yum/dnf), Arch (pacman)
- SSH managed via systemd when available
- Uses sudo for system-wide changes

### sed Compatibility

The scripts avoid `sed -i` without extension for cross-platform compatibility. Use temp files instead:

```bash
temp_file=$(mktemp)
grep -v "pattern" file > "$temp_file"
mv "$temp_file" file
```

### Session Detection

ccr uses `tmux has-session` to check if sessions exist before attempting to connect:

```bash
if ! tmux has-session -t "$session_name" 2>/dev/null; then
    error "Session does not exist"
    return 1
fi
```
