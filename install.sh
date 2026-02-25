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

setup_project_config() {
    echo -e "${YELLOW}⏳ 创建项目配置文件...${NC}"

    if [[ ! -f ~/.ccr-projects ]]; then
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
        echo -e "${GREEN}✅ 项目配置文件已创建: ~/.ccr-projects${NC}"
    else
        echo -e "${GREEN}✅ 项目配置文件已存在${NC}"
    fi
}

setup_ccr_script() {
    echo -e "${YELLOW}⏳ 安装 ccr 命令脚本...${NC}"

    # 创建 ccr 脚本
    cat > /tmp/ccr << 'EOF'
#!/bin/bash

# Claude Code Phone Remote - 主启动脚本
# 支持多项目管理

set -e

CONFIG_FILE="$HOME/.ccr-projects"

# 颜色定义
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'

# 显示帮助
show_help() {
    cat << 'HELP'
Claude Code Phone Remote - 多项目启动工具

用法: ccr [选项] [项目名称|路径]

选项:
  -h, --help          显示帮助信息
  -l, --list          列出所有配置的项目
  -a, --add <名称> <路径>  添加项目到配置
  -r, --remove <名称>      从配置中删除项目
  -c, --connect <名称>     连接到指定项目的会话（从手机恢复时使用）

参数:
  项目名称             在 ~/.ccr-projects 中配置的项目名称
  路径                直接指定项目路径

示例:
  ccr                          启动默认项目（home 目录）
  ccr myproject               启动名为 myproject 的项目
  ccr /path/to/project        启动指定路径的项目
  ccr --add myproject ~/projects/myproject   添加项目配置
  ccr --list                  列出所有配置的项目
  ccr --connect myproject     连接到 myproject 的现有会话

HELP
}

# 加载项目配置
load_projects() {
    declare -gA PROJECTS
    PROJECTS["default"]="~"

    if [[ -f "$CONFIG_FILE" ]]; then
        while IFS='=' read -r name path; do
            # 跳过注释和空行
            [[ "$name" =~ ^[[:space:]]*# ]] && continue
            [[ -z "$name" ]] && continue
            # 去除首尾空格
            name=$(echo "$name" | xargs)
            path=$(echo "$path" | xargs)
            [[ -n "$name" && -n "$path" ]] && PROJECTS["$name"]="$path"
        done < "$CONFIG_FILE"
    fi
}

# 列出所有项目
list_projects() {
    echo -e "${BLUE}已配置的项目:${NC}"
    echo ""
    printf "  %-20s %s\n" "名称" "路径"
    printf "  %-20s %s\n" "--------------------" "------------------------------"
    for name in "${!PROJECTS[@]}"; do
        printf "  %-20s %s\n" "$name" "${PROJECTS[$name]}"
    done
    echo ""
    echo -e "${YELLOW}提示: 编辑 ~/.ccr-projects 添加更多项目${NC}"
}

# 添加项目
add_project() {
    local name="$1"
    local path="$2"

    if [[ -z "$name" || -z "$path" ]]; then
        echo -e "${RED}❌ 错误: 请提供项目名称和路径${NC}"
        echo "用法: ccr --add <名称> <路径>"
        exit 1
    fi

    # 展开路径中的 ~
    path="${path/#\~/$HOME}"

    if [[ ! -d "$path" ]]; then
        echo -e "${YELLOW}⚠️  警告: 路径不存在: $path${NC}"
        read -p "是否继续添加? (y/n) " -n 1 -r
        echo
        if [[ ! $REPLY =~ ^[Yy]$ ]]; then
            exit 1
        fi
    fi

    # 添加到配置文件
    echo "$name=$path" >> "$CONFIG_FILE"
    echo -e "${GREEN}✅ 已添加项目: $name -> $path${NC}"
}

# 删除项目
remove_project() {
    local name="$1"

    if [[ -z "$name" ]]; then
        echo -e "${RED}❌ 错误: 请提供项目名称${NC}"
        exit 1
    fi

    if [[ "$name" == "default" ]]; then
        echo -e "${RED}❌ 不能删除默认项目${NC}"
        exit 1
    fi

    if grep -q "^$name=" "$CONFIG_FILE" 2>/dev/null; then
        # 使用 sed 删除对应行
        sed -i.bak "/^$name=/d" "$CONFIG_FILE" && rm -f "$CONFIG_FILE.bak"
        echo -e "${GREEN}✅ 已删除项目: $name${NC}"
    else
        echo -e "${RED}❌ 项目不存在: $name${NC}"
        exit 1
    fi
}

# 启动 Claude Code
launch_ccr() {
    local project="$1"
    local dir=""
    local session_name=""

    # 确定项目目录和会话名
    if [[ -z "$project" ]]; then
        dir="${PROJECTS[\"default\"]}"
        session_name="claude-code"
    elif [[ -d "$project" ]]; then
        # 直接指定了路径
        dir="$project"
        session_name="claude-code-$(basename "$project")"
    elif [[ -n "${PROJECTS[$project]}" ]]; then
        # 使用配置的项目
        dir="${PROJECTS[$project]}"
        session_name="claude-code-$project"
    else
        echo -e "${RED}❌ 未知项目: $project${NC}"
        echo "运行 'ccr --list' 查看可用项目"
        exit 1
    fi

    # 展开路径中的 ~
    dir="${dir/#\~/$HOME}"

    # 检查目录是否存在
    if [[ ! -d "$dir" ]]; then
        echo -e "${RED}❌ 目录不存在: $dir${NC}"
        exit 1
    fi

    # 启动 tmux 会话
    echo -e "${GREEN}🚀 启动 Claude Code: $project${NC}"
    echo -e "${BLUE}📂 项目目录: $dir${NC}"
    echo -e "${YELLOW}📱 会话名称: $session_name${NC}"
    echo ""

    tmux new-session -A -s "$session_name" -c "$dir" "claude"
}

# 连接到现有会话
connect_session() {
    local project="$1"
    local session_name=""

    if [[ -z "$project" ]]; then
        session_name="claude-code"
    elif [[ -n "${PROJECTS[$project]}" ]]; then
        session_name="claude-code-$project"
    else
        # 尝试直接作为会话名
        session_name="claude-code-$project"
    fi

    echo -e "${GREEN}🔗 连接到会话: $session_name${NC}"
    tmux attach -t "$session_name" 2>/dev/null || {
        echo -e "${RED}❌ 会话不存在: $session_name${NC}"
        echo "运行 'ccr $project' 先创建会话"
        exit 1
    }
}

# 主程序
main() {
    # 加载项目配置
    load_projects

    # 解析参数
    case "${1:-}" in
        -h|--help)
            show_help
            exit 0
            ;;
        -l|--list)
            list_projects
            exit 0
            ;;
        -a|--add)
            add_project "$2" "$3"
            exit 0
            ;;
        -r|--remove)
            remove_project "$2"
            exit 0
            ;;
        -c|--connect)
            connect_session "$2"
            exit 0
            ;;
        "")
            launch_ccr ""
            ;;
        -*)
            echo -e "${RED}❌ 未知选项: $1${NC}"
            show_help
            exit 1
            ;;
        *)
            launch_ccr "$1"
            ;;
    esac
}

main "$@"
EOF

    # 安装脚本到 /usr/local/bin
    chmod +x /tmp/ccr
    sudo mv /tmp/ccr /usr/local/bin/ccr

    echo -e "${GREEN}✅ ccr 命令已安装到 /usr/local/bin/ccr${NC}"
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
    echo ""
    echo "   ${YELLOW}ccr${NC}                          启动默认项目（home 目录）"
    echo "   ${YELLOW}ccr --add myproject ~/projects/myproject${NC}  添加新项目"
    echo "   ${YELLOW}ccr --list${NC}                     列出所有配置的项目"
    echo "   ${YELLOW}ccr myproject${NC}                  启动指定项目"
    echo "   ${YELLOW}ccr --connect myproject${NC}        从手机连接到项目会话"
    echo "   ${YELLOW}tml${NC}                            列出所有 tmux 会话"
    echo ""
    echo "📝 配置文件："
    echo "   项目配置: ~/.ccr-projects"
    echo "   编辑此文件可手动添加/修改项目"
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
setup_project_config
setup_ccr_script
setup_aliases

# 完成
print_next_steps
