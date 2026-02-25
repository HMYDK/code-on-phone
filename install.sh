#!/bin/bash

# Claude Code Phone Remote - 安装脚本
# 支持 macOS 和 Linux

set -e

echo "🚀 Claude Code Phone Remote 安装脚本"
echo "======================================"
echo ""

# 颜色定义
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

# 检测操作系统
OS=""
if [[ "$OSTYPE" == "linux-gnu"* ]]; then
    OS="linux"
    if command -v apt-get &> /dev/null; then
        DISTRO="debian"
    elif command -v yum &> /dev/null; then
        DISTRO="rhel"
    elif command -v pacman &> /dev/null; then
        DISTRO="arch"
    else
        DISTRO="unknown"
    fi
elif [[ "$OSTYPE" == "darwin"* ]]; then
    OS="macos"
else
    echo -e "${RED}❌ 不支持的操作系统: $OSTYPE${NC}"
    exit 1
fi

echo "📋 检测到操作系统: $OS"
echo ""

# ==================== 函数定义 ====================

install_homebrew() {
    if ! command -v brew &> /dev/null; then
        echo -e "${YELLOW}⏳ 正在安装 Homebrew...${NC}"
        /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"

        # 添加 Homebrew 到 PATH
        if [[ -f ~/.zshrc ]]; then
            echo 'eval "$(/opt/homebrew/bin/brew shellenv)"' >> ~/.zshrc
            eval "$(/opt/homebrew/bin/brew shellenv)"
        elif [[ -f ~/.bashrc ]]; then
            echo 'eval "$(/opt/homebrew/bin/brew shellenv)"' >> ~/.bashrc
            eval "$(/opt/homebrew/bin/brew shellenv)"
        fi
        echo -e "${GREEN}✅ Homebrew 安装完成${NC}"
    else
        echo -e "${GREEN}✅ Homebrew 已安装${NC}"
    fi
}

install_tmux() {
    if command -v tmux &> /dev/null; then
        echo -e "${GREEN}✅ tmux 已安装 (版本: $(tmux -V))${NC}"
        return
    fi

    echo -e "${YELLOW}⏳ 正在安装 tmux...${NC}"

    case $OS in
        macos)
            brew install tmux
            ;;
        linux)
            case $DISTRO in
                debian)
                    sudo apt-get update
                    sudo apt-get install -y tmux
                    ;;
                rhel)
                    sudo yum install -y tmux
                    ;;
                arch)
                    sudo pacman -S --noconfirm tmux
                    ;;
                *)
                    echo -e "${RED}❌ 无法自动安装 tmux，请手动安装${NC}"
                    exit 1
                    ;;
            esac
            ;;
    esac

    echo -e "${GREEN}✅ tmux 安装完成${NC}"
}

install_tailscale() {
    if command -v tailscale &> /dev/null; then
        echo -e "${GREEN}✅ Tailscale 已安装${NC}"
        return
    fi

    echo -e "${YELLOW}⏳ 正在安装 Tailscale...${NC}"

    case $OS in
        macos)
            brew install tailscale
            echo -e "${YELLOW}⚠️  请在系统偏好设置中启动 Tailscale${NC}"
            ;;
        linux)
            curl -fsSL https://tailscale.com/install.sh | sh
            ;;
    esac

    echo -e "${GREEN}✅ Tailscale 安装完成${NC}"
}

configure_ssh() {
    echo -e "${YELLOW}⏳ 检查 SSH 配置...${NC}"

    # 检查 SSH 服务
    if [[ "$OS" == "macos" ]]; then
        if ! sudo systemsetup -getremotelogin | grep -q "On"; then
            echo -e "${YELLOW}⚠️  正在启用远程登录 (SSH)...${NC}"
            sudo systemsetup -setremotelogin on
        fi
    elif [[ "$OS" == "linux" ]]; then
        if command -v systemctl &> /dev/null; then
            if ! systemctl is-active --quiet sshd; then
                echo -e "${YELLOW}⚠️  正在启动 SSH 服务...${NC}"
                sudo systemctl enable sshd
                sudo systemctl start sshd
            fi
        fi
    fi

    # 检查 SSH 密钥
    if [[ ! -f ~/.ssh/id_rsa && ! -f ~/.ssh/id_ed25519 ]]; then
        echo -e "${YELLOW}⚠️  未检测到 SSH 密钥，建议生成一个：${NC}"
        echo "   ssh-keygen -t ed25519 -C \"your_email@example.com\""
        echo ""
        read -p "是否现在生成 SSH 密钥? (y/n) " -n 1 -r
        echo
        if [[ $REPLY =~ ^[Yy]$ ]]; then
            ssh-keygen -t ed25519 -C "claude-code-remote"
            echo -e "${GREEN}✅ SSH 密钥已生成${NC}"
        fi
    else
        echo -e "${GREEN}✅ SSH 密钥已存在${NC}"
    fi

    echo -e "${GREEN}✅ SSH 配置完成${NC}"
}

configure_tmux() {
    echo -e "${YELLOW}⏳ 配置 tmux...${NC}"

    # 备份现有配置
    if [[ -f ~/.tmux.conf ]]; then
        cp ~/.tmux.conf ~/.tmux.conf.backup.$(date +%Y%m%d_%H%M%S)
        echo -e "${YELLOW}⚠️  已备份现有 tmux 配置${NC}"
    fi

    # 创建新配置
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
set -g window-status-current-bg colour238
set -g window-status-current-fg colour81
set -g window-status-current-format ' #I:#W '

# 消息样式
set -g message-bg colour235
set -g message-fg colour166

# 滚动和复制模式
setw -g mode-keys vi
bind-key -T copy-mode-vi v send-keys -X begin-selection
bind-key -T copy-mode-vi y send-keys -X copy-selection-and-cancel

# 其他设置
set -g base-index 1
setw -g pane-base-index 1
set -g renumber-windows on
EOF

    echo -e "${GREEN}✅ tmux 配置完成${NC}"
}

setup_aliases() {
    echo -e "${YELLOW}⏳ 设置快捷命令...${NC}"

    SHELL_RC=""
    if [[ -f ~/.zshrc ]]; then
        SHELL_RC="$HOME/.zshrc"
    elif [[ -f ~/.bashrc ]]; then
        SHELL_RC="$HOME/.bashrc"
    elif [[ -f ~/.bash_profile ]]; then
        SHELL_RC="$HOME/.bash_profile"
    fi

    if [[ -z "$SHELL_RC" ]]; then
        SHELL_RC="$HOME/.zshrc"
        touch "$SHELL_RC"
    fi

    # 检查是否已存在别名
    if ! grep -q "# Claude Code Phone Remote" "$SHELL_RC"; then
        cat >> "$SHELL_RC" << 'EOF'

# ============================================
# Claude Code Phone Remote - 快捷命令
# ============================================

# 启动 Claude Code（tmux 会话）
alias ccr='tmux new-session -A -s claude-code -c ~ "claude"'
alias claude-code-remote='ccr'

# tmux 常用快捷命令
alias tma='tmux attach -t'           # 连接会话: tma claude-code
alias tmn='tmux new-session -s'      # 新建会话: tmn mysession
alias tml='tmux list-sessions'       # 列出会话
alias tmk='tmux kill-session -t'     # 结束会话: tmk claude-code

# 快速连接到 claude-code 会话
alias cc-connect='tmux attach -t claude-code'
EOF
        echo -e "${GREEN}✅ 快捷命令已添加到 $SHELL_RC${NC}"
    else
        echo -e "${GREEN}✅ 快捷命令已存在${NC}"
    fi
}

print_next_steps() {
    echo ""
    echo "======================================"
    echo -e "${GREEN}🎉 安装完成！${NC}"
    echo "======================================"
    echo ""
    echo "📱 接下来请在手机上操作："
    echo ""
    echo "1. 安装 Tailscale 应用并登录"
    echo "   - iOS: App Store 搜索 Tailscale"
    echo "   - Android: Google Play 搜索 Tailscale"
    echo ""
    echo "2. 安装 Termius 应用"
    echo "   - iOS/Android: 搜索 Termius"
    echo ""
    echo "3. 在电脑上启动 Tailscale："
    echo -e "   ${YELLOW}tailscale up${NC}"
    echo ""
    echo "4. 获取电脑 IP 地址："
    echo -e "   ${YELLOW}tailscale ip -4${NC}"
    echo ""
    echo "5. 在 Termius 中添加主机："
    echo "   - 主机名: 上面获取的 IP"
    echo "   - 用户名: $(whoami)"
    echo "   - 密码: 你的电脑密码"
    echo ""
    echo "💻 在电脑上使用："
    echo "   ${YELLOW}ccr${NC}          - 启动 Claude Code 远程会话"
    echo "   ${YELLOW}tml${NC}          - 列出所有 tmux 会话"
    echo "   ${YELLOW}cc-connect${NC}   - 连接到已有会话"
    echo ""
    echo "📖 更多详情请查看 README.md"
    echo ""

    # 显示 Tailscale IP
    if command -v tailscale &> /dev/null; then
        echo "🌐 你的 Tailscale IP："
        tailscale ip -4 2>/dev/null || echo "   (请先运行: tailscale up)"
    fi

    echo ""
    echo -e "${GREEN}祝你使用愉快！🚀${NC}"
}

# ==================== 主程序 ====================

# 检查 Claude Code 是否安装
if ! command -v claude &> /dev/null; then
    echo -e "${RED}❌ 未检测到 Claude Code CLI${NC}"
    echo "请先安装 Claude Code: https://github.com/anthropics/claude-code"
    exit 1
fi

echo -e "${GREEN}✅ Claude Code 已安装${NC}"
echo ""

# macOS 需要安装 Homebrew
if [[ "$OS" == "macos" ]]; then
    install_homebrew
fi

# 安装必要软件
install_tmux
install_tailscale
configure_ssh
configure_tmux
setup_aliases

# 完成
print_next_steps
