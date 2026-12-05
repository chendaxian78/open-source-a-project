#!/usr/bin/env bash
# bootstrap_git.sh — 初始化本地仓库并完成首次提交（幂等）
# 用法: ./bootstrap_git.sh <项目目录> [分支名] [--name 姓名] [--email 邮箱] [--commit] [--rename]
# 退出码: 0 成功 | 2 参数错误 | 3 缺少 Git 身份 | 4 非 Git 仓库异常
set -uo pipefail

DIR="${1:-}"
BRANCH="${2:-main}"
shift 2 2>/dev/null || true

NAME=""; EMAIL=""; FORCE_COMMIT=0; RENAME=0
while [ $# -gt 0 ]; do
  case "$1" in
    --name)   NAME="${2:-}"; shift 2 ;;
    --email)  EMAIL="${2:-}"; shift 2 ;;
    --commit) FORCE_COMMIT=1; shift ;;
    --rename) RENAME=1; shift ;;
    *) shift ;;
  esac
done

if [ -z "$DIR" ] || [ ! -d "$DIR" ]; then
  echo "用法: $0 <项目目录> [分支名] [--name 姓名] [--email 邮箱] [--commit] [--rename]" >&2
  exit 2
fi
DIR=$(cd "$DIR" && pwd)
SKILL_DIR=$(cd "$(dirname "$0")/.." && pwd)

command -v git >/dev/null 2>&1 || { echo "未安装 git" >&2; exit 3; }

# 1. 忽略规则
bash "$SKILL_DIR/scripts/gen_gitignore.sh" "$DIR" || true

# 2. 初始化
if [ -d "$DIR/.git" ]; then
  echo "已是 Git 仓库，跳过 init"
else
  if git init -b "$BRANCH" "$DIR" >/dev/null 2>&1; then
    echo "已初始化仓库，默认分支 $BRANCH"
  else
    git init "$DIR" >/dev/null 2>&1
    git -C "$DIR" symbolic-ref HEAD "refs/heads/$BRANCH"
    echo "已初始化仓库（兼容模式），默认分支 $BRANCH"
  fi
fi

# 3. 身份
if [ -n "$NAME" ]; then git -C "$DIR" config user.name "$NAME"; fi
if [ -n "$EMAIL" ]; then git -C "$DIR" config user.email "$EMAIL"; fi
GNAME=$(git -C "$DIR" config user.name || true)
GMAIL=$(git -C "$DIR" config user.email || true)
if [ -z "$GNAME" ] || [ -z "$GMAIL" ]; then
  echo "缺少 Git 身份。请先设置后重跑：" >&2
  echo "  git config --global user.name \"你的名字\"" >&2
  echo "  git config --global user.email \"you@example.com\"" >&2
  echo "  或使用 --name / --email 参数指定" >&2
  exit 3
fi
echo "提交身份: $GNAME <$GMAIL>"

# 4. 分支
HAS_COMMIT=0
git -C "$DIR" rev-parse --verify HEAD >/dev/null 2>&1 && HAS_COMMIT=1
CURRENT=$(git -C "$DIR" symbolic-ref --short HEAD 2>/dev/null || echo "")
if [ "$HAS_COMMIT" -eq 0 ]; then
  git -C "$DIR" checkout -B "$BRANCH" >/dev/null 2>&1
  echo "当前分支: $BRANCH（尚无提交）"
else
  echo "当前分支: $CURRENT"
  if [ "$CURRENT" != "$BRANCH" ]; then
    if [ "$RENAME" -eq 1 ]; then
      git -C "$DIR" branch -m "$CURRENT" "$BRANCH" && echo "已重命名为 $BRANCH"
    else
      echo "提示: 当前分支不是 $BRANCH。如需改名加 --rename，或手动 git branch -m $BRANCH"
    fi
  fi
fi

# 5. 暂存与提交
git -C "$DIR" add -A
STAGED=$(git -C "$DIR" diff --cached --name-only | wc -l | tr -d ' ')
echo
echo "待提交文件: $STAGED 个"
git -C "$DIR" diff --cached --stat | tail -n 20
echo

if [ "$STAGED" -eq 0 ]; then
  echo "工作区无变更，无需提交"
  exit 0
fi

if [ "$HAS_COMMIT" -eq 0 ]; then
  git -C "$DIR" commit -q -m "feat: initial open-source release" && echo "已完成首次提交"
elif [ "$FORCE_COMMIT" -eq 1 ]; then
  git -C "$DIR" commit -q -m "chore: update before release" && echo "已提交变更"
else
  echo "仓库已有提交，未自动提交。确认上面文件无误后执行："
  echo "  git -C \"$DIR\" commit -m \"<type>(<scope>): <subject>\""
  echo "或加 --commit 由脚本提交"
fi
