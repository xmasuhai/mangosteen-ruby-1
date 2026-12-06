#!/usr/bin/env bash

# timer.sh - 独立 Bash 计时工具库
# 用法: source /path/to/timer.sh
# timer.start "总部署流程"
# timer.end "总部署流程"

# 防重复加载保护（避免多个模块互相 source 时重置计时状态）
[[ -n "${_TIMER_LIB_LOADED:-}" ]] && return 0
readonly _TIMER_LIB_LOADED=1

# 根据 Bash 版本自动选择存储策略（Bash 4.0+ 支持关联数组，可并行/嵌套多标签计时）
if (( BASH_VERSINFO[0] >= 4 )); then
    declare -A _TIMER_STORE
    _TIMER_HAS_ASSOC=1
else
    _TIMER_FALLBACK_START=""
    _TIMER_FALLBACK_TAG=""
    _TIMER_HAS_ASSOC=0
fi

# 获取当前高精度或秒级时间戳
_timer.now() {
    if [[ -n "${EPOCHREALTIME:-}" ]]; then
        printf '%s' "$EPOCHREALTIME"
    else
        printf '%s' "$SECONDS"
    fi
}

# 开始计时：timer.start [标签名，默认 default]
timer.start() {
    local tag="${1:-default}"
    local now
    now=$(_timer.now)

    if (( _TIMER_HAS_ASSOC )); then
        _TIMER_STORE["$tag"]="$now"
    else
        _TIMER_FALLBACK_TAG="$tag"
        _TIMER_FALLBACK_START="$now"
    fi
}

# 结束计时并打印：timer.end [标签名，默认 default]
timer.end() {
    local tag="${1:-${_TIMER_FALLBACK_TAG:-default}}"
    local start=""

    if (( _TIMER_HAS_ASSOC )); then
        start="${_TIMER_STORE[$tag]:-}"
        unset "_TIMER_STORE[$tag]"
    else
        start="${_TIMER_FALLBACK_START:-}"
        _TIMER_FALLBACK_START=""
        _TIMER_FALLBACK_TAG=""
    fi

    if [[ -z "$start" ]]; then
        echo "⚠️ [Timer] 未找到对应的计时器: ${tag}" >&2
        return 1
    fi

    local end elapsed
    end=$(_timer.now)

    if [[ -n "${EPOCHREALTIME:-}" ]]; then
        elapsed=$(awk -v s="$start" -v e="$end" 'BEGIN { printf "%.3f 秒", e - s }')
    else
        elapsed="$(( end - start )) 秒"
    fi

    echo "⏱️ [${tag}] 耗时: ${elapsed}"
}

# 导入工具脚本 获取当前脚本所在的绝对路径
# SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# source "$SCRIPT_DIR/tool_scripts/timer.sh"
