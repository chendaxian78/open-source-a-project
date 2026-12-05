#!/usr/bin/env bash
# fetch_license.sh — 获取许可证官方全文
# 用法: ./fetch_license.sh <SPDX-ID> [输出路径，默认 ./LICENSE] [--year 2026] [--author "名字"]
# 支持: MIT / BSD-3-Clause / Apache-2.0 / MPL-2.0 / LGPL-3.0 / GPL-3.0 / AGPL-3.0
# 退出码: 0 成功 | 2 参数错误 | 3 下载失败
set -uo pipefail

ID="${1:-}"
OUT="./LICENSE"
YEAR="$(date +%Y)"
AUTHOR=""
shift 1 2>/dev/null || true
if [ -n "${1:-}" ] && [ "${1#--}" = "$1" ]; then OUT="$1"; shift; fi
while [ $# -gt 0 ]; do
  case "$1" in
    --year)   YEAR="${2:-$YEAR}"; shift 2 ;;
    --author) AUTHOR="${2:-}"; shift 2 ;;
    *) shift ;;
  esac
done

if [ -z "$ID" ]; then
  echo "用法: $0 <SPDX-ID> [输出路径] [--year 2026] [--author \"名字\"]" >&2
  echo "支持: MIT BSD-3-Clause Apache-2.0 MPL-2.0 LGPL-3.0 GPL-3.0 AGPL-3.0" >&2
  exit 2
fi

SKILL_DIR=$(cd "$(dirname "$0")/.." && pwd)

if [ "$ID" = "MIT" ]; then
  SRC="$SKILL_DIR/assets/LICENSE-MIT.txt"
  [ -f "$SRC" ] || { echo "模板缺失: $SRC" >&2; exit 3; }
  sed -e "s/{YEAR}/$YEAR/" -e "s/{AUTHOR}/${AUTHOR:-Copyright Holder}/" "$SRC" > "$OUT"
  echo "已写入 $OUT（MIT，$YEAR，${AUTHOR:-Copyright Holder}）"
  exit 0
fi

BASE="https://raw.githubusercontent.com/spdx/license-list-data/main/text"
URL="$BASE/$ID.txt"
echo "获取 $ID 官方全文 ..."
if command -v curl >/dev/null 2>&1; then
  if curl -fsSL --max-time 25 "$URL" -o "$OUT"; then
    echo "已写入 $OUT（来源: $URL）"
    echo "提醒: BSD/Apache 等许可证的版权行需自行补充到文件顶部或 NOTICE。"
    exit 0
  fi
fi
if command -v wget >/dev/null 2>&1; then
  if wget -q --timeout=25 -O "$OUT" "$URL"; then
    echo "已写入 $OUT（来源: $URL）"
    exit 0
  fi
fi

echo "下载失败：网络不可达或 SPDX ID 拼写有误（区分大小写）。" >&2
echo "可手动从 https://spdx.org/licenses/$ID.html 复制官方全文到 $OUT。" >&2
exit 3
