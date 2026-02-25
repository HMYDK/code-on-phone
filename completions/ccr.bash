#!/bin/bash
# ============================================
# ccr Bash 自动补全
# ============================================

_ccr_complete() {
    local cur prev opts projects
    COMPREPLY=()
    cur="${COMP_WORDS[COMP_CWORD]}"
    prev="${COMP_WORDS[COMP_CWORD-1]}"

    # 选项
    opts="-h --help -l --list -a --add -r --remove -c --connect -u --update -v --version -s --sessions -k --kill"

    # 加载项目列表
    projects=""
    if [[ -f ~/.ccr-projects ]]; then
        projects=$(grep -v '^#' ~/.ccr-projects | grep -v '^$' | cut -d'=' -f1 | tr '\n' ' ')
    fi

    case "$prev" in
        -c|--connect|-r|--remove|-k|--kill)
            # 补全项目名称
            COMPREPLY=( $(compgen -W "$projects" -- "$cur") )
            return 0
            ;;
        -a|--add)
            # add 需要名称和路径，不自动补全
            return 0
            ;;
    esac

    # 如果当前是选项
    if [[ "$cur" == -* ]]; then
        COMPREPLY=( $(compgen -W "$opts" -- "$cur") )
        return 0
    fi

    # 默认补全项目名称
    COMPREPLY=( $(compgen -W "$projects" -- "$cur") )
}

complete -F _ccr_complete ccr
