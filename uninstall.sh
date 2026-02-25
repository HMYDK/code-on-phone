#!/bin/bash
# ============================================
# Claude Code Phone Remote - 卸载脚本
# ============================================

set -euo pipefail

# 颜色
readonly RED='\033[0;31m'
readonly GREEN='\033[0;32m'
readonly YELLOW='\033[1;33m'
readonly BLUE='\033[0;34m'
readonly CYAN='\033[0;36m'
readonly NC='\033[0m'

# 配置
REMOVE_CONFIG=false
REMOVE_BACKUPS=false
FORCE=false

# 颜色函数
info() { echo -e "${BLUE}ℹ️  $*${NC}"; }
success() { echo -e "${GREEN}✅ $*${NC}"; }
warn() { echo -e "${YELLOW}⚠️  $*${NC}"; }
error() { echo -e "${RED}❌ $*${NC}" >&2; }
header() { echo -e "${CYAN}$*${NC}"; }

# ============================================
# 帮助
# ============================================

show_help() {
    cat << 'EOF'
Claude Code Phone Remote 卸载脚本

用法: ./uninstall.sh [选项]

选项:
  -h, --help      显示帮助信息
  -c, --config    同时删除配置文件 (~/.ccr-projects, ~/.ccr/)
  -b, --backups   同时删除备份文件
  -f, --force     强制卸载，不提示确认

示例:
  ./uninstall.sh           卸载程序（保留配置）
  ./uninstall.sh --config  完全卸载（包括配置）
  ./uninstall.sh --force   强制卸载，不提示

EOF
}

# ============================================
# 卸载步骤
# ============================================

remove_ccr_command() {
    info "移除 ccr 命令..."

    if [[ -f /usr/local/bin/ccr ]]; then
        sudo rm -f /usr/local/bin/ccr
        success "已移除 /usr/local/bin/ccr"
    else
        warn "ccr 命令不存在"
    fi
}

remove_completions() {
    info "移除自动补全..."

    # Bash
    if [[ -f /etc/bash_completion.d/ccr ]]; then
        sudo rm -f /etc/bash_completion.d/ccr
        success "已移除 Bash 补全"
    fi

    # Zsh
    if [[ -f /usr/local/share/zsh/site-functions/_ccr ]]; then
        sudo rm -f /usr/local/share/zsh/site-functions/_ccr
        success "已移除 Zsh 补全"
    fi

    # 从 shell 配置中移除
    remove_from_shell_rc ~/.zshrc
    remove_from_shell_rc ~/.bashrc
    remove_from_shell_rc ~/.bash_profile
}

remove_from_shell_rc() {
    local rc_file="$1"

    if [[ ! -f "$rc_file" ]]; then
        return 0
    fi

    if grep -q "# Claude Code Phone Remote" "$rc_file" 2>/dev/null; then
        # 创建临时文件
        local temp_file
        temp_file=$(mktemp)

        # 删除相关行
        awk '/# Claude Code Phone Remote/{found=1} found && /^$/{found=0; next} !found' "$rc_file" > "$temp_file"

        # 检查是否还有其他相关行
        if grep -q "ccr" "$temp_file" 2>/dev/null; then
            # 移除包含 ccr 的行
            grep -v "ccr" "$temp_file" > "${temp_file}.2"
            mv "${temp_file}.2" "$temp_file"
        fi

        mv "$temp_file" "$rc_file"
        success "已清理 $rc_file"
    fi
}

remove_config() {
    info "检查配置文件..."

    if [[ "$REMOVE_CONFIG" == true ]]; then
        if [[ -f ~/.ccr-projects ]]; then
            rm -f ~/.ccr-projects
            success "已移除 ~/.ccr-projects"
        fi

        if [[ -d ~/.ccr ]]; then
            rm -rf ~/.ccr
            success "已移除 ~/.ccr/ 目录"
        fi

        warn "项目配置已删除，数据无法恢复"
    else
        info "保留配置文件（使用 --config 删除配置）"
        info "  配置文件: ~/.ccr-projects"
        info "  数据目录: ~/.ccr/"
    fi
}

remove_backups() {
    info "检查备份文件..."

    if [[ "$REMOVE_BACKUPS" == true ]]; then
        if [[ -d ~/.ccr/backups ]]; then
            rm -rf ~/.ccr/backups
            success "已移除备份文件"
        fi
    else
        info "保留备份文件（使用 --backups 删除备份）"
    fi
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
            -c|--config)
                REMOVE_CONFIG=true
                shift
                ;;
            -b|--backups)
                REMOVE_BACKUPS=true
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

    header "🗑️  Claude Code Phone Remote 卸载脚本"
    echo "======================================"
    echo ""

    # 确认卸载
    if [[ "$FORCE" != true ]]; then
        warn "这将卸载 Claude Code Phone Remote"
        echo ""
        echo "将要移除:"
        echo "  - ccr 命令 (/usr/local/bin/ccr)"
        echo "  - 自动补全脚本"
        echo "  - shell 别名"
        echo ""

        if [[ "$REMOVE_CONFIG" == true ]]; then
            warn "同时将删除:"
            echo "  - ~/.ccr-projects (项目配置)"
            echo "  - ~/.ccr/ (日志和库文件)"
            echo ""
        fi

        read -p "确定要卸载吗? (y/n) " -n 1 -r
        echo
        if [[ ! $REPLY =~ ^[Yy]$ ]]; then
            info "已取消卸载"
            exit 0
        fi
    fi

    echo ""
    info "开始卸载..."
    echo ""

    # 执行卸载
    remove_ccr_command
    remove_completions
    remove_backups
    remove_config

    echo ""
    header "======================================"
    success "卸载完成！"
    header "======================================"
    echo ""

    info "请重新加载 shell 配置或重新打开终端:"
    echo "  source ~/.zshrc  或  source ~/.bashrc"
    echo ""

    if [[ "$REMOVE_CONFIG" != true ]]; then
        info "配置文件已保留:"
        echo "  ~/.ccr-projects"
        echo "  ~/.ccr/"
        echo ""
        info "如需完全删除，请运行: ./uninstall.sh --config --backups"
    fi

    echo ""
    success "感谢使用 Claude Code Phone Remote！"
}

main "$@"
