#!/usr/bin/env bash

# 检查是否已加载过
[[ -n "$set_env" ]] && return

# 设置环境变量到 ~/.bashrc
function set_env {
  name=$1
  hint=$2
  [[ ! -z "${!name}" ]] && return
  while [ -z "${!name}" ]; do
    [[ ! -z "$hint" ]] && echo "> 请输入 $name: $hint" || echo "> 请输入 $name:"
    read $name
  done
  sed -i "1s/^/export $name=${!name}\n/" ~/.bashrc
  echo "${name} 已保存至 ~/.bashrc"
}

# 导入工具脚本 获取当前脚本所在的绝对路径
# SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# source "$SCRIPT_DIR/tool_scripts/set_env.sh"
