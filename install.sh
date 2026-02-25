#!/bin/bash
# ============================================
# Claude Code Phone Remote - 安装脚本
# ============================================

set -euo pipefail

# 版本
readonly VERSION="1.1.0"
readonly SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# 颜色
readonly RED='\033[0;31m'
readonly GREEN='\033[0;32m'
readonly YELLOW='\033[1;33m'
readonly BLUE='\033[0;34m'
readonly CYAN='\033[0;36m'
readonly NC='\033[0m'

# 配置
DRY_RUN=false
INSTALL_DIR="/usr/local/bin"
LIB_DIR="${HOME}/.ccr"
FORCE=false

# ============================================
# 输出函数
# ============================================

info() { echo -e "${BLUE}ℹ️  $*${NC}"; }
success() { echo -e "${GREEN}✅ $*${NC}"; }
warn() { echo -e "${YELLOW}⚠️  $*${NC}"; }
error() { echo -e "${RED}❌ $*${NC}" >&2; }
header() { echo -e "${CYAN}$*${NC}"; }

# ============================================
# 重试机制
# ============================================

retry() {
    local retries="${1:-3}"
    local delay="${2:-2}"
    shift 2
    local attempt=1

    while [[ $attempt -le $retries ]]; do
        if "$@" 2>/dev/null; then
            return 0
        fi

        if [[ $attempt -lt $retries ]]; then
            warn "命令失败，${delay}秒后重试 (尝试 $attempt/$retries)..."
            sleep "$delay"
        fi
        ((attempt++))
    done

    return 1
}

# ============================================
# 操作系统检测
# ============================================

detect_os() {
    if [[ "$OSTYPE" == "linux-gnu"* ]]; then
        echo "linux"
    elif [[ "$OSTYPE" == "darwin"* ]]; then
        echo "macos"
    else
        echo "unknown"
    fi
}

detect_distro() {
    if [[ "$OSTYPE" == "linux-gnu"* ]]; then
        if command -v apt-get &> /dev/null; then
            echo "debian"
        elif command -v dnf &> /dev/null; then
            echo "rhel"
        elif command -v yum &> /dev/null; then
            echo "rhel"
        elif command -v pacman &> /dev/null; then
            echo "arch"
        elif command -v zypper &> /dev/null; then
            echo "suse"
        else
            echo "unknown"
        fi
    else
        echo "macos"
    fi
}

OS=$(detect_os)
DISTRO=$(detect_distro)

# ============================================
# Dry-run 执行
# ============================================

run() {
    if [[ "$DRY_RUN" == true ]]; then
        echo "[DRY-RUN] $*"
    else
        "$@"
    fi
}

run_sudo() {
    if [[ "$DRY_RUN" == true ]]; then
        echo "[DRY-RUN] sudo $*"
    else
        sudo "$@"
    fi
}

# ============================================
# 安装步骤
# ============================================

install_homebrew() {
    if [[ "$OS" != "macos" ]]; then
        return 0
    fi

    if command -v brew &> /dev/null; then
        success "Homebrew 已安装"
        return 0
    fi

    info "正在安装 Homebrew..."

    if [[ "$DRY_RUN" == true ]]; then
        echo "[DRY-RUN] 安装 Homebrew"
        return 0
    fi

    if retry 3 5 /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"; then
        # 添加 Homebrew 到 PATH
        if [[ -f ~/.zshrc ]]; then
            echo 'eval "$(/opt/homebrew/bin/brew shellenv)"' >> ~/.zshrc
            eval "$(/opt/homebrew/bin/brew shellenv)"
        elif [[ -f ~/.bashrc ]]; then
            echo 'eval "$(/opt/homebrew/bin/brew shellenv)"' >> ~/.bashrc
            eval "$(/opt/homebrew/bin/brew shellenv)"
        fi
        success "Homebrew 安装完成"
    else
        error "Homebrew 安装失败"
        return 1
    fi
}

install_tmux() {
    if command -v tmux &> /dev/null; then
        success "tmux 已安装 ($(tmux -V))"
        return 0
    fi

    info "正在安装 tmux..."

    case $OS in
        macos)
            if [[ "$DRY_RUN" == true ]]; then
                echo "[DRY-RUN] brew install tmux"
            else
                retry 3 2 brew install tmux
            fi
            ;;
        linux)
            case $DISTRO in
                debian)
                    if [[ "$DRY_RUN" == true ]]; then
                        echo "[DRY-RUN] apt-get update && apt-get install -y tmux"
                    else
                        run_sudo apt-get update
                        run_sudo apt-get install -y tmux
                    fi
                    ;;
                rhel)
                    if [[ "$DRY_RUN" == true ]]; then
                        echo "[DRY-RUN] yum install -y tmux"
                    else
                        run_sudo yum install -y tmux || run_sudo dnf install -y tmux
                    fi
                    ;;
                arch)
                    if [[ "$DRY_RUN" == true ]]; then
                        echo "[DRY-RUN] pacman -S --noconfirm tmux"
                    else
                        run_sudo pacman -S --noconfirm tmux
                    fi
                    ;;
                *)
                    error "不支持的 Linux 发行版，请手动安装 tmux"
                    return 1
                    ;;
            esac
            ;;
        *)
            error "不支持的操作系统"
            return 1
            ;;
    esac

    success "tmux 安装完成"
}

install_tailscale() {
    if command -v tailscale &> /dev/null; then
        success "Tailscale 已安装"
        return 0
    fi

    info "正在安装 Tailscale..."

    case $OS in
        macos)
            if [[ "$DRY_RUN" == true ]]; then
                echo "[DRY-RUN] brew install tailscale"
            else
                retry 3 2 brew install tailscale
                warn "请在系统偏好设置中启动 Tailscale"
            fi
            ;;
        linux)
            if [[ "$DRY_RUN" == true ]]; then
                echo "[DRY-RUN] curl -fsSL https://tailscale.com/install.sh | sh"
            else
                if retry 3 5 sh -c 'curl -fsSL https://tailscale.com/install.sh | sh'; then
                    success "Tailscale 安装完成"
                else
                    error "Tailscale 安装失败"
                    return 1
                fi
            fi
            ;;
    esac
}

configure_ssh() {
    info "检查 SSH 配置..."

    if [[ "$DRY_RUN" == true ]]; then
        echo "[DRY-RUN] 配置 SSH"
        return 0
    fi

    # 检查 SSH 服务
    if [[ "$OS" == "macos" ]]; then
        if ! sudo systemsetup -getremotelogin 2>/dev/null | grep -q "On"; then
            warn "正在启用远程登录 (SSH)..."
            run_sudo systemsetup -setremotelogin on 2>/dev/null || true
        fi
    elif [[ "$OS" == "linux" ]]; then
        if command -v systemctl &> /dev/null; then
            if ! systemctl is-active --quiet sshd 2>/dev/null; then
                warn "正在启动 SSH 服务..."
                run_sudo systemctl enable sshd 2>/dev/null || true
                run_sudo systemctl start sshd 2>/dev/null || true
            fi
        fi
    fi

    # 检查 SSH 密钥
    if [[ ! -f ~/.ssh/id_rsa && ! -f ~/.ssh/id_ed25519 ]]; then
        warn "未检测到 SSH 密钥，建议生成一个:"
        info "ssh-keygen -t ed25519 -C \"your_email@example.com\""

        if [[ -t 0 ]]; then
            read -p "是否现在生成 SSH 密钥? (y/n) " -n 1 -r
            echo
            if [[ $REPLY =~ ^[Yy]$ ]]; then
                ssh-keygen -t ed25519 -C "claude-code-remote"
                success "SSH 密钥已生成"
            fi
        fi
    else
        success "SSH 密钥已存在"
    fi

    success "SSH 配置完成"
}

backup_file() {
    local file="$1"
    if [[ -f "$file" ]]; then
        local backup_dir="${HOME}/.ccr/backups"
        mkdir -p "$backup_dir"
        local backup="${backup_dir}/$(basename "$file").backup.$(date +%Y%m%d_%H%M%S)"
        cp "$file" "$backup"

        # 清理旧备份（保留最近5个）
        find "$backup_dir" -name "$(basename "$file").backup.*" -type f | sort -r | tail -n +6 | xargs -r rm -f

        info "已备份 $file"
    fi
}

configure_tmux() {
    info "配置 tmux..."

    backup_file ~/.tmux.conf

    if [[ "$DRY_RUN" == true ]]; then
        echo "[DRY-RUN] 写入 ~/.tmux.conf"
        success "tmux 配置完成"
        return 0
    fi

    # 使用 cat 和 EOF 避免引号转义问题
    cat > ~/.tmux.conf << 'EOF'
# ============================================
# Claude Code Phone Remote - tmux 配置
# ============================================

# 基础设置
set -g mouse on
set -g history-limit 50000
set -g default-terminal "screen-256color"

# 前缀键改为 Ctrl+a（手机端更容易操作）
unbind C-b
set -g prefix C-a
bind C-a send-prefix

# 窗口切换快捷键
bind -n C-Left previous-window
bind -n C-Right next-window
bind -n S-Left swap-window -t -1
bind -n S-Right swap-window -t +1

# 窗格分割
bind | split-window -h
bind - split-window -v
unbind '"'
unbind %

# 窗格导航
bind h select-pane -L
bind j select-pane -D
bind k select-pane -U
bind l select-pane -R

# 重新加载配置
bind r source-file ~/.tmux.conf \; display "配置已重新加载!"

# 状态栏样式
set -g status-bg colour235
set -g status-fg colour136
set -g status-interval 5
set -g status-left-length 30
set -g status-right-length 90
set -g status-left '#[fg=green](#S) #(whoami)@#H#[default]'
set -g status-right '#[fg=yellow]%H:%M %d-%b-%y#[default]'

# 窗口样式
set -g window-status-current-style bg=colour238,fg=colour81
set -g window-status-current-format ' #I:#W '

# 消息样式
set -g message-style bg=colour235,fg=colour166

# 滚动和复制模式
setw -g mode-keys vi
bind-key -T copy-mode-vi v send-keys -X begin-selection
bind-key -T copy-mode-vi y send-keys -X copy-selection-and-cancel

# 其他设置
set -g base-index 1
setw -g pane-base-index 1
set -g renumber-windows on

# ============================================
# Claude Code 集成
# ============================================

# 快速发送命令到 Claude Code
bind-key C-c send-keys 'claude ' \; send-keys C-a

# 显示 Tailscale IP
bind-key C-t run-shell 'tmux display-message "Tailscale IP: $(tailscale ip -4 2>/dev/null || echo N/A)"'
EOF

    success "tmux 配置完成"
}

setup_project_config() {
    info "创建项目配置文件..."

    if [[ -f ~/.ccr-projects ]] && [[ "$FORCE" != true ]]; then
        success "项目配置文件已存在"
        return 0
    fi

    if [[ "$DRY_RUN" == true ]]; then
        echo "[DRY-RUN] 创建 ~/.ccr-projects"
        return 0
    fi

    mkdir -p "$LIB_DIR"

    cat > ~/.ccr-projects << 'EOF'
# ============================================
# Claude Code Phone Remote - 项目配置
# ============================================
# 格式: 项目名称=项目路径
# 示例:
# myproject=/Users/username/projects/myproject
# work=/Users/username/work/project

# 默认项目（当不指定项目名称时使用）
default=~

# 在此添加你的项目:
EOF

    success "项目配置文件已创建: ~/.ccr-projects"
}

setup_ccr() {
    info "安装 ccr 命令..."

    if [[ "$DRY_RUN" == true ]]; then
        echo "[DRY-RUN] 安装 ccr 到 $INSTALL_DIR"
        return 0
    fi

    # 创建 lib 目录
    mkdir -p "$LIB_DIR/lib"

    # 复制 lib/common.sh
    if [[ -f "${SCRIPT_DIR}/lib/common.sh" ]]; then
        cp "${SCRIPT_DIR}/lib/common.sh" "$LIB_DIR/lib/common.sh"
    fi

    # 复制 ccr 脚本
    if [[ -f "${SCRIPT_DIR}/bin/ccr" ]]; then
        cp "${SCRIPT_DIR}/bin/ccr" /tmp/ccr
        chmod +x /tmp/ccr
        run_sudo mv /tmp/ccr "$INSTALL_DIR/ccr"
    else
        # 下载最新版本
        warn "本地 ccr 脚本不存在，尝试下载..."
        local download_url="https://raw.githubusercontent.com/hmydk/claude-code-phone-remote/main/bin/ccr"
        if curl -fsSL "$download_url" -o /tmp/ccr 2>/dev/null; then
            chmod +x /tmp/ccr
            run_sudo mv /tmp/ccr "$INSTALL_DIR/ccr"
        else
            error "无法下载 ccr 脚本"
            return 1
        fi
    fi

    success "ccr 命令已安装到 $INSTALL_DIR/ccr"
}

setup_completions() {
    info "安装自动补全..."

    if [[ "$DRY_RUN" == true ]]; then
        echo "[DRY-RUN] 安装自动补全脚本"
        return 0
    fi

    # Bash 补全
    local bash_completion_dir="/etc/bash_completion.d"
    if [[ -d "$bash_completion_dir" ]]; then
        if [[ -f "${SCRIPT_DIR}/completions/ccr.bash" ]]; then
            run_sudo cp "${SCRIPT_DIR}/completions/ccr.bash" "$bash_completion_dir/ccr"
        fi
    fi

    # 添加到 ~/.bashrc
    if [[ -f ~/.bashrc ]]; then
        if ! grep -q "ccr completion" ~/.bashrc 2>/dev/null; then
            echo "" >> ~/.bashrc
            echo "# ccr completion" >> ~/.bashrc
            echo "source <(ccr --help 2>/dev/null | head -1 >/dev/null && complete -F _ccr_complete ccr 2>/dev/null || true)" >> ~/.bashrc
        fi
    fi

    # Zsh 补全
    local zsh_completion_dir="/usr/local/share/zsh/site-functions"
    if [[ -d "$zsh_completion_dir" ]]; then
        if [[ -f "${SCRIPT_DIR}/completions/ccr.zsh" ]]; then
            run_sudo cp "${SCRIPT_DIR}/completions/ccr.zsh" "$zsh_completion_dir/_ccr"
        fi
    fi

    success "自动补全安装完成"
}

setup_aliases() {
    info "设置快捷命令..."

    local shell_rc=""
    if [[ -f ~/.zshrc ]]; then
        shell_rc="$HOME/.zshrc"
    elif [[ -f ~/.bashrc ]]; then
        shell_rc="$HOME/.bashrc"
    elif [[ -f ~/.bash_profile ]]; then
        shell_rc="$HOME/.bash_profile"
    fi

    if [[ -z "$shell_rc" ]]; then
        shell_rc="$HOME/.zshrc"
        touch "$shell_rc"
    fi

    if [[ "$DRY_RUN" == true ]]; then
        echo "[DRY-RUN] 添加别名到 $shell_rc"
        return 0
    fi

    # 检查是否已存在
    if grep -q "# Claude Code Phone Remote" "$shell_rc" 2>/dev/null; then
        success "快捷命令已存在"
        return 0
    fi

    cat >> "$shell_rc" << 'EOF'

# ============================================
# Claude Code Phone Remote - 快捷命令
# ============================================

# Claude Code 多项目远程启动工具
# 使用: ccr [项目名称] 或 ccr --help 查看帮助

# tmux 常用快捷命令
alias tma='tmux attach -t'           # 连接会话: tma claude-code
alias tmn='tmux new-session -s'      # 新建会话: tmn mysession
alias tml='tmux list-sessions'       # 列出会话
alias tmk='tmux kill-session -t'     # 结束会话: tmk claude-code

# 快速连接到项目的会话
alias cc-connect='ccr --connect'
EOF

    success "快捷命令已添加到 $shell_rc"
}

# ============================================
# 帮助和用法
# ============================================

show_help() {
    cat << 'EOF'
Claude Code Phone Remote 安装脚本

用法: ./install.sh [选项]

选项:
  -h, --help      显示帮助信息
  -v, --version   显示版本
  -d, --dry-run   预览将要执行的操作，不实际执行
  -f, --force     强制重新安装（覆盖现有配置）

示例:
  ./install.sh           正常安装
  ./install.sh --dry-run 预览安装步骤
  ./install.sh --force   强制重新安装

EOF
}

show_version() {
    echo "Claude Code Phone Remote 安装脚本版本 $VERSION"
}

# ============================================
# 主程序
# ============================================

main() {
    # 解析参数
    while [[ $# -gt 0 ]]; do
        case $1 in
            -h|--help)
                show_help
                exit 0
                ;;
            -v|--version)
                show_version
                exit 0
                ;;
            -d|--dry-run)
                DRY_RUN=true
                shift
                ;;
            -f|--force)
                FORCE=true
                shift
                ;;
            *)
                error "未知选项: $1"
                show_help
                exit 1
                ;;
        esac
    done

    header "🚀 Claude Code Phone Remote 安装脚本"
    echo "======================================"
    echo ""

    if [[ "$DRY_RUN" == true ]]; then
        warn "DRY-RUN 模式：只预览操作，不实际执行"
        echo ""
    fi

    info "检测到操作系统: $OS ($DISTRO)"
    echo ""

    # 检查 Claude Code
    if ! command -v claude &> /dev/null; then
        error "未检测到 Claude Code CLI"
        info "请先安装 Claude Code: https://github.com/anthropics/claude-code"
        exit 1
    fi
    success "Claude Code 已安装"
    echo ""

    # 执行安装步骤
    if [[ "$OS" == "macos" ]]; then
        install_homebrew
    fi

    install_tmux
    install_tailscale
    configure_ssh
    configure_tmux
    setup_project_config
    setup_ccr
    setup_completions
    setup_aliases

    echo ""
    header "======================================"
    success "安装完成！"
    header "======================================"
    echo ""

    if [[ "$DRY_RUN" == true ]]; then
        info "DRY-RUN 模式完成，没有实际执行任何更改"
        echo ""
        info "运行以下命令进行实际安装:"
        echo "  ./install.sh"
    else
        cat << 'EOF'
📱 接下来请在手机上操作：

1. 安装 Tailscale 应用并登录
   - iOS: App Store 搜索 Tailscale
   - Android: Google Play 搜索 Tailscale

2. 安装 Termius 应用
   - iOS/Android: 搜索 Termius

3. 在电脑上启动 Tailscale：
   tailscale up

4. 获取电脑 IP 地址：
   tailscale ip -4

5. 在 Termius 中添加主机：
   - 主机名: 上面获取的 IP
   - 用户名: $(whoami)
   - 密码/密钥: 你的电脑密码

💻 在电脑上使用：

   ccr                          启动默认项目（home 目录）
   ccr --add myproject ~/projects/myproject  添加新项目
   ccr --list                   列出所有配置的项目
   ccr myproject                启动指定项目
   ccr --connect myproject      从手机连接到项目会话
   ccr --help                   查看所有命令

📝 配置文件：
   项目配置: ~/.ccr-projects
   日志目录: ~/.ccr/logs/
   备份目录: ~/.ccr/backups/

📖 更多详情请查看 README.md

EOF

        # 显示 Tailscale IP
        if command -v tailscale &> /dev/null; then
            echo "🌐 你的 Tailscale IP："
            tailscale ip -4 2>/dev/null || echo "   (请先运行: tailscale up)"
        fi

        echo ""
        success "祝你使用愉快！🚀"
    fi
}

main "$@"
