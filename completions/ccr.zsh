#compdef ccr
# ============================================
# ccr Zsh 自动补全
# ============================================

_ccr() {
    local curcontext="$curcontext" state line
    typeset -A opt_args

    local -a options
    options=(
        '(-h --help)'{-h,--help}'[显示帮助信息]'
        '(-l --list)'{-l,--list}'[列出所有配置的项目]'
        '(-a --add)'{-a,--add}'[添加项目到配置]:项目名称: :项目路径:_directories'
        '(-r --remove)'{-r,--remove}'[从配置中删除项目]:项目名称:_ccr_projects'
        '(-c --connect)'{-c,--connect}'[连接到指定项目的会话]:项目名称:_ccr_projects'
        '(-u --update)'{-u,--update}'[检查并更新 ccr]'
        '(-v --version)'{-v,--version}'[显示版本信息]'
        '(-s --sessions)'{-s,--sessions}'[列出所有 tmux 会话]'
        '(-k --kill)'{-k,--kill}'[结束指定项目的会话]:项目名称:_ccr_projects'
    )

    _arguments -C \
        "$options[@]" \
        '1: :_ccr_projects' \
        && return 0
}

_ccr_projects() {
    local -a projects
    if [[ -f ~/.ccr-projects ]]; then
        projects=(${(f)"$(grep -v '^#' ~/.ccr-projects | grep -v '^$' | cut -d'=' -f1)"})
    fi
    _describe -t projects 'projects' projects
}

_ccr "$@"
