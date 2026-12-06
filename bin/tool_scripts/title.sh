#!/usr/bin/env bash

# 检查是否已加载过
[[ -n "$title" ]] && return

function title {
  echo
  echo "###############################################################################"
  echo "## $1"
  echo "###############################################################################"
  echo
}

# 导入工具脚本 获取当前脚本所在的绝对路径
# SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# source "$SCRIPT_DIR/tool_scripts/title.sh"
