#!/bin/bash
# ============================================
# Claude Code Phone Remote - Common Library
# ============================================

set -euo pipefail

# 版本信息
readonly CCR_VERSION="1.1.0"
readonly CCR_CONFIG_FILE="${HOME}/.ccr-projects"
readonly CCR_LOG_DIR="${HOME}/.ccr/logs"
readonly CCR_BACKUP_DIR="${HOME}/.ccr/backups"

# 颜色定义
readonly RED='\033[0;31m'
readonly GREEN='\033[0;32m'
readonly YELLOW='\033[1;33m'
readonly BLUE='\033[0;34m'
readonly CYAN='\033[0;36m'
readonly NC='\033[0m'

# ============================================
# 日志功能
# ============================================

init_logging() {
    mkdir -p "$CCR_LOG_DIR"
    readonly LOG_FILE="${CCR_LOG_DIR}/ccr-$(date +%Y%m%d).log"
}

log() {
    local level="$1"
    shift
    local message="$*"
    local timestamp
    timestamp=$(date '+%Y-%m-%d %H:%M:%S')
    echo "[$timestamp] [$level] $message" >> "$LOG_FILE"
}

log_info() { log "INFO" "$@"; }
log_warn() { log "WARN" "$@"; }
log_error() { log "ERROR" "$@"; }
log_debug() { log "DEBUG" "$@"; }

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
        if "$@"; then
            return 0
        fi

        if [[ $attempt -lt $retries ]]; then
            warn "命令失败，${delay}秒后重试 (尝试 $attempt/$retries)..."
            sleep "$delay"
        fi
        ((attempt++))
    done

    error "命令在 $retries 次尝试后仍然失败"
    return 1
}

# ============================================
# 网络请求带校验
# ============================================

download_with_verify() {
    local url="$1"
    local output="$2"
    local checksum="${3:-}"

    if ! curl -fsSL --connect-timeout 30 --max-time 300 "$url" -o "$output"; then
        error "下载失败: $url"
        return 1
    fi

    if [[ -n "$checksum" ]]; then
        if ! echo "$checksum  $output" | sha256sum -c - &>/dev/null; then
            error "校验和验证失败"
            rm -f "$output"
            return 1
        fi
    fi

    return 0
}

# ============================================
# 操作系统检测
# ============================================

detect_os() {
    local os=""
    local distro=""

    if [[ "$OSTYPE" == "linux-gnu"* ]]; then
        os="linux"
        if command -v apt-get &> /dev/null; then
            distro="debian"
        elif command -v yum &> /dev/null; then
            distro="rhel"
        elif command -v dnf &> /dev/null; then
            distro="rhel"
        elif command -v pacman &> /dev/null; then
            distro="arch"
        elif command -v zypper &> /dev/null; then
            distro="suse"
        else
            distro="unknown"
        fi
    elif [[ "$OSTYPE" == "darwin"* ]]; then
        os="macos"
        distro="macos"
    else
        error "不支持的操作系统: $OSTYPE"
        return 1
    fi

    echo "$os:$distro"
}

# ============================================
# 配置校验
# ============================================

validate_project_config() {
    local file="${1:-$CCR_CONFIG_FILE}"
    local line_num=0
    local errors=0

    if [[ ! -f "$file" ]]; then
        return 0
    fi

    while IFS= read -r line || [[ -n "$line" ]]; do
        ((line_num++))

        # 跳过空行和注释
        [[ -z "$line" ]] && continue
        [[ "$line" =~ ^[[:space:]]*# ]] && continue

        # 检查格式
        if [[ ! "$line" =~ ^[a-zA-Z0-9_-]+=.+$ ]]; then
            error "配置文件第 $line_num 行格式错误: $line"
            error "正确格式: projectname=/path/to/project"
            ((errors++))
        fi
    done < "$file"

    return $errors
}

# ============================================
# 备份管理
# ============================================

cleanup_old_backups() {
    local pattern="$1"
    local max_count="${2:-5}"

    if [[ ! -d "$CCR_BACKUP_DIR" ]]; then
        return 0
    fi

    local count
    count=$(find "$CCR_BACKUP_DIR" -name "$pattern" -type f 2>/dev/null | wc -l)

    if [[ $count -gt $max_count ]]; then
        find "$CCR_BACKUP_DIR" -name "$pattern" -type f -printf '%T@ %p\n' 2>/dev/null | \
            sort -n | head -n -$max_count | cut -d' ' -f2- | xargs -r rm -f
        log_info "清理了旧备份文件，保留最新的 $max_count 个"
    fi
}

backup_file() {
    local file="$1"
    local basename
    basename=$(basename "$file")

    if [[ -f "$file" ]]; then
        mkdir -p "$CCR_BACKUP_DIR"
        local backup_path="${CCR_BACKUP_DIR}/${basename}.backup.$(date +%Y%m%d_%H%M%S)"
        cp "$file" "$backup_path"
        log_info "已备份 $file 到 $backup_path"
        echo "$backup_path"

        # 清理旧备份
        cleanup_old_backups "${basename}.backup.*" 5
    fi
}

# ============================================
# 进度指示
# ============================================

spinner() {
    local pid=$1
    local message="${2:-Loading...}"
    local delay=0.1
    local spinstr='|/-\'

    while ps -p $pid &>/dev/null; do
        for (( i=0; i<${#spinstr}; i++ )); do
            printf "\r%s %s" "$message" "${spinstr:$i:1}"
            sleep $delay
        done
    done
    printf "\r%s ✓\n" "$message"
}

run_with_spinner() {
    local message="$1"
    shift
    "$@" &
    local pid=$!
    spinner $pid "$message"
    wait $pid
    return $?
}
