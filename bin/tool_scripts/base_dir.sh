#!/usr/bin/env bash

# 检查是否已加载过
[[ -n "$BASE_DIR" ]] && return

# 检查目标目录并动态设置基础路径
if [ -d "/IdeaProjects" ]; then
  readonly BASE_DIR="/IdeaProjects"
elif [ -d "/workspaces" ]; then
  readonly BASE_DIR="/workspaces"
else
  echo "错误: 未找到 /workspaces 或 /IdeaProjects 目录，脚本退出。"
  exit 1
fi

echo "检测到有效目录，使用基础路径: ${BASE_DIR}"

# 导入工具脚本 获取当前脚本所在的绝对路径
# SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# source "$SCRIPT_DIR/tool_scripts/base_dir.sh"
