#!/usr/bin/env bash
# release.sh — 打标签并创建 GitHub Release
# 用法: ./release.sh <项目目录> <版本号> [发布说明文件]
# 退出码: 0 成功 | 2 参数错误 | 3 前置条件不满足 | 4 标签冲突 | 5 发布失败
set -uo pipefail

DIR="${1:-}"; VER="${2:-}"; NOTES="${3:-}"

if [ -z "$DIR" ] || [ -z "$VER" ] || [ ! -d "$DIR" ]; then
  echo "用法: $0 <项目目录> <版本号，如 0.1.0> [发布说明文件]" >&2
  exit 2
fi
if ! printf '%s' "$VER" | grep -Eq '^[0-9]+\.[0-9]+\.[0-9]+$'; then
  echo "版本号不符合语义化格式 MAJOR.MINOR.PATCH: $VER" >&2
  exit 2
fi
DIR=$(cd "$DIR" && pwd)
TAG="v$VER"

command -v gh >/dev/null 2>&1 || { echo "未安装 gh" >&2; exit 3; }
gh auth status >/dev/null 2>&1 || { echo "未登录 GitHub，先由本人执行 gh auth login" >&2; exit 3; }
[ -d "$DIR/.git" ] || { echo "不是 Git 仓库" >&2; exit 3; }

if [ -n "$(git -C "$DIR" status --porcelain)" ]; then
  echo "工作区不干净，发布前请先提交或还原改动：" >&2
  git -C "$DIR" status --short >&2
  exit 3
fi

if git -C "$DIR" rev-parse -q --verify "refs/tags/$TAG" >/dev/null 2>&1; then
  echo "本地已存在标签 $TAG，换一个版本号" >&2
  exit 4
fi
if git -C "$DIR" ls-remote --tags origin "$TAG" 2>/dev/null | grep -q "$TAG"; then
  echo "远程已存在标签 $TAG，换一个版本号" >&2
  exit 4
fi

# 发布说明
TMP_NOTES=""
if [ -n "$NOTES" ] && [ -f "$NOTES" ]; then
  TMP_NOTES="$NOTES"
  echo "使用发布说明: $NOTES"
else
  TMP_NOTES=$(mktemp)
  PREV=$(git -C "$DIR" describe --tags --abbrev=0 2>/dev/null || true)
  {
    echo "## 变更"
    echo
    if [ -n "$PREV" ]; then
      git -C "$DIR" log --no-merges --pretty='- %s (%h)' "$PREV..HEAD"
    else
      git -C "$DIR" log --no-merges --pretty='- %s (%h)' | head -n 50
    fi
    echo
    echo "## 说明"
    echo
    echo "首个公开发布版本。" 
  } > "$TMP_NOTES"
  echo "已根据提交历史生成发布说明"
fi

echo "== 发布 $TAG =="
git -C "$DIR" tag -a "$TAG" -m "Release $TAG" || exit 5
echo "已创建附注标签 $TAG"

if ! git -C "$DIR" push origin "$TAG"; then
  echo "标签推送失败，检查远程与权限" >&2
  exit 5
fi
echo "已推送标签"

if ! gh release create "$TAG" --title "$TAG" --notes-file "$TMP_NOTES" --repo "$(git -C "$DIR" remote get-url origin | sed -E 's#.*github.com[:/]([^/]+/[^/.]+)(\.git)?#\1#')"; then
  echo "Release 创建失败；标签已推送，可稍后重试 gh release create $TAG" >&2
  exit 5
fi

echo
echo "完成。发布页：$(gh release view "$TAG" --json url -q .url 2>/dev/null || echo "见仓库 Releases")"
