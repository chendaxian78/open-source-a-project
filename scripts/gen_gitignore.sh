#!/usr/bin/env bash
# gen_gitignore.sh — 生成或补齐 .gitignore
# 用法: ./gen_gitignore.sh <项目目录>
# 退出码: 0 成功 | 2 参数错误
set -uo pipefail

DIR="${1:-}"
if [ -z "$DIR" ] || [ ! -d "$DIR" ]; then
  echo "用法: $0 <项目目录>" >&2
  exit 2
fi
SKILL_DIR=$(cd "$(dirname "$0")/.." && pwd)
TPL="$SKILL_DIR/assets/gitignore/generic.gitignore"
GI="$DIR/.gitignore"

if [ ! -f "$TPL" ]; then
  echo "模板缺失: $TPL" >&2
  exit 2
fi

if [ ! -f "$GI" ]; then
  cp "$TPL" "$GI"
  echo "已创建 .gitignore（通用模板，含 Python/Node/数据/产物规则）"
  exit 0
fi

MARK="# --- added by open-source-a-project ---"
CRITICAL=(
  ".env"
  ".env.*"
  "!.env.example"
  ".opensource/"
  ".DS_Store"
  "Thumbs.db"
  "__pycache__/"
  "node_modules/"
  ".venv/"
  "*.log"
  "*.tmp"
  "dist/"
  "build/"
)

added=0
for p in "${CRITICAL[@]}"; do
  if ! grep -qxF -- "$p" "$GI"; then
    if [ "$added" -eq 0 ]; then
      printf '\n%s\n' "$MARK" >> "$GI"
    fi
    printf '%s\n' "$p" >> "$GI"
    added=$((added+1))
  fi
done

if [ "$added" -eq 0 ]; then
  echo ".gitignore 已包含全部关键规则，未改动"
else
  echo "已向 .gitignore 追加 $added 条关键规则（原有内容未改动）"
fi
