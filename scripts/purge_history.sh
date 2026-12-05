#!/usr/bin/env bash
# purge_history.sh — 从 Git 全历史中彻底移除文件或目录（破坏性）
# 用法: ./purge_history.sh <项目目录> <路径> [--yes]
# 退出码: 0 成功 | 2 参数错误 | 3 缺少工具 | 4 未确认
set -uo pipefail

DIR="${1:-}"; TARGET_PATH="${2:-}"; CONFIRM="${3:-}"

if [ -z "$DIR" ] || [ -z "$TARGET_PATH" ] || [ ! -d "$DIR/.git" ]; then
  echo "用法: $0 <项目目录> <要移除的路径> [--yes]" >&2
  echo "示例: $0 . config/.env" >&2
  exit 2
fi
DIR=$(cd "$DIR" && pwd)

if ! command -v git-filter-repo >/dev/null 2>&1; then
  echo "缺少 git-filter-repo，安装：" >&2
  echo "  pipx install git-filter-repo   或   pip install git-filter-repo" >&2
  echo "安装后重跑。不要用 git rm 代替——它无法清除历史。" >&2
  exit 3
fi

echo "将要执行（不可逆）："
echo "  在 $DIR 的全部历史中移除路径: $TARGET_PATH"
echo "  这会重写所有提交哈希，团队成员必须重新克隆。"
echo "  如果该路径曾包含真实凭证：请先在对应平台吊销，再执行本脚本。"

if [ "$CONFIRM" != "--yes" ]; then
  echo
  echo "未执行。确认无误后加 --yes 重跑。"
  exit 4
fi

# 备份提示
BACKUP="$DIR/.git.filter-repo-backup-$(date +%Y%m%d%H%M%S).bundle"
if git -C "$DIR" bundle create "$BACKUP" --all >/dev/null 2>&1; then
  echo "已生成备份: $BACKUP（确认无误后可删除）"
else
  echo "备份失败，但继续执行（如担心可先 Ctrl+C）"
fi

git -C "$DIR" filter-repo --path "$TARGET_PATH" --invert-paths --force || {
  echo "filter-repo 执行失败" >&2
  exit 5
}

echo
echo "历史已重写。后续步骤："
echo "  1) git remote add origin <仓库地址>（filter-repo 会移除 origin）"
echo "  2) git push --force-with-lease origin --all"
echo "  3) git push --force-with-lease origin --tags"
echo "  4) 通知所有协作者重新克隆"
echo "  5) 到 GitHub 提交敏感信息移除申请（如已公开）"
