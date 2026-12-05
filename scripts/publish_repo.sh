#!/usr/bin/env bash
# publish_repo.sh — 在 GitHub 创建仓库并推送当前分支
# 用法: ./publish_repo.sh <项目目录> <仓库名> [--public|--private] [--org 组织名] [--desc "描述"]
# 退出码: 0 成功 | 2 参数错误 | 3 环境未就绪 | 4 仓库冲突 | 5 创建或推送失败
set -uo pipefail

DIR="${1:-}"; REPO="${2:-}"
shift 2 2>/dev/null || true
VIS="--public"; ORG=""; DESC=""

while [ $# -gt 0 ]; do
  case "$1" in
    --public)  VIS="--public"; shift ;;
    --private) VIS="--private"; shift ;;
    --org)     ORG="${2:-}"; shift 2 ;;
    --desc)    DESC="${2:-}"; shift 2 ;;
    *) shift ;;
  esac
done

if [ -z "$DIR" ] || [ -z "$REPO" ] || [ ! -d "$DIR" ]; then
  echo "用法: $0 <项目目录> <仓库名> [--public|--private] [--org 组织名] [--desc \"描述\"]" >&2
  exit 2
fi
DIR=$(cd "$DIR" && pwd)

# 1. 环境
command -v git >/dev/null 2>&1 || { echo "未安装 git" >&2; exit 3; }
command -v gh  >/dev/null 2>&1 || { echo "未安装 gh：https://cli.github.com" >&2; exit 3; }
if ! gh auth status >/dev/null 2>&1; then
  echo "未登录 GitHub。请由你本人在终端执行：" >&2
  echo "  gh auth login    # GitHub.com → HTTPS → Login with a web browser" >&2
  echo "完成后重跑本脚本。脚本不会读取、不回显任何凭据。" >&2
  exit 3
fi

# 2. 仓库状态
[ -d "$DIR/.git" ] || { echo "目标目录不是 Git 仓库，先运行 bootstrap_git.sh" >&2; exit 3; }
git -C "$DIR" rev-parse --verify HEAD >/dev/null 2>&1 || { echo "仓库还没有任何提交，先完成首次提交" >&2; exit 3; }
if [ -n "$(git -C "$DIR" status --porcelain)" ]; then
  echo "警告: 工作区有未提交改动，它们不会被推送。" >&2
fi

CURRENT=$(git -C "$DIR" symbolic-ref --short HEAD 2>/dev/null || echo "HEAD")
echo "当前分支: $CURRENT"

# 3. 远程检查
if git -C "$DIR" remote get-url origin >/dev/null 2>&1; then
  EXIST=$(git -C "$DIR" remote get-url origin)
  echo "已存在 origin: $EXIST"
  echo "为避免覆盖他人仓库，脚本不自动改写 origin。如需更换，请先 git remote remove origin" >&2
  exit 4
fi

# 4. 目标仓库
ACCOUNT=$(gh api user -q .login 2>/dev/null || true)
if [ -n "$ORG" ]; then TARGET="$ORG/$REPO"; TARGET_CHECK="$TARGET"; else TARGET="$ACCOUNT/$REPO"; TARGET_CHECK="$TARGET"; fi

if gh repo view "$TARGET_CHECK" >/dev/null 2>&1; then
  echo "仓库 $TARGET_CHECK 已存在，换一个名字或改用 --org" >&2
  exit 4
fi

echo "即将创建 $TARGET（${VIS#--}），并推送分支 $CURRENT"
if [ "$VIS" = "--public" ]; then
  echo "注意: public 意味着代码立即对全网可见且可能被镜像，请确认已完成 P2 审计"
fi

# 5. 创建并推送
set +e
if gh repo create "$TARGET" "$VIS" --source="$DIR" --remote=origin --push --description "$DESC" 2>/tmp/gh_create_err; then
  :
else
  RC=$?
  ERR=$(cat /tmp/gh_create_err 2>/dev/null)
  echo "gh repo create 失败（退出码 $RC）：$ERR" >&2
  if printf '%s' "$ERR" | grep -qiE 'unknown flag|unknown shorthand'; then
    echo "检测到 gh 版本过旧，改用 git 兜底推送" >&2
    gh repo create "$TARGET" "$VIS" --description "$DESC" >/dev/null 2>&1
    git -C "$DIR" remote add origin "https://github.com/$TARGET.git"
    git -C "$DIR" push -u origin "$CURRENT"
  else
    exit 5
  fi
fi
set -e

# 6. 回读校验
echo
echo "== 校验 =="
git -C "$DIR" remote -v
git -C "$DIR" branch -vv | sed -n '1,5p'
if command -v python3 >/dev/null 2>&1; then
  gh repo view "$TARGET" --json nameWithOwner,isPrivate,defaultBranchRef,url 2>/dev/null \
    | python3 -c 'import json,sys; d=json.load(sys.stdin); print("仓库:",d.get("nameWithOwner")); print("可见性:","private" if d.get("isPrivate") else "public"); print("默认分支:",(d.get("defaultBranchRef") or {}).get("name")); print("URL:",d.get("url"))' 2>/dev/null || gh repo view "$TARGET"
else
  gh repo view "$TARGET"
fi

echo
echo "完成。请打开网页确认 README、LICENSE 正常渲染，且 Issue/PR 模板已就位。"
