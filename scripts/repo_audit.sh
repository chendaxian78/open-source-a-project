#!/usr/bin/env bash
# repo_audit.sh — 开源前的密钥 / 隐私 / 卫生审计
# 用法: ./repo_audit.sh <项目目录> [--verbose]
# 退出码: 0 无阻断项 | 1 存在 BLOCKER | 2 参数或目录错误
set -uo pipefail

TARGET="${1:-}"
VERBOSE="${2:-}"
if [ -z "$TARGET" ] || [ ! -d "$TARGET" ]; then
  echo "用法: $0 <项目目录> [--verbose]" >&2
  exit 2
fi
TARGET=$(cd "$TARGET" && pwd)
MAX_PER_RULE=12

BLOCKER=0; WARN=0; INFO=0

C_RED=$'\033[31m'; C_YEL=$'\033[33m'; C_GRN=$'\033[32m'; C_DIM=$'\033[2m'; C_OFF=$'\033[0m'
if [ ! -t 1 ]; then C_RED=""; C_YEL=""; C_GRN=""; C_DIM=""; C_OFF=""; fi

printf '审计目录: %s\n' "$TARGET"
printf '时间: %s\n' "$(date '+%Y-%m-%d %H:%M:%S')"
printf '%s\n' "----------------------------------------------------------------"

# 需要跳过的目录：依赖、缓存、产物、IDE
EXARGS=()
for d in .git node_modules .venv venv env __pycache__ dist build out .next .nuxt target vendor .idea .vscode .pytest_cache .mypy_cache .ruff_cache .cache coverage htmlcov; do
  EXARGS+=("--exclude-dir=$d")
done
# 需要跳过的文件：锁文件与压缩包噪声
for f in "*.lock" "package-lock.json" "pnpm-lock.yaml" "yarn.lock" "*.min.js" "*.map"; do
  EXARGS+=("--exclude=$f")
done

mask() {
  sed -E \
    -e 's#://[^:/@[:space:]]+:[^@/[:space:]]+@#://[CREDENTIALS]@#g' \
    -e 's/(sk-ant-|sk-proj-|sk-|ghp_|gho_|ghs_|ghu_|github_pat_|xox[baprs]-|AKIA|ASIA)[A-Za-z0-9_-]{6,}/\1[REDACTED]/g' \
    -e 's/[A-Za-z0-9_+/=-]{40,}/[REDACTED]/g' \
    -e 's/[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}/[EMAIL]/g' \
    -e 's/(1[3-9][0-9])[0-9]{4}([0-9]{4})/\1****\2/g'
}

# scan <级别> <类别> <正则> <说明> [排除正则]
scan() {
  local level="$1" cat="$2" pattern="$3" note="$4" exclude="${5:-}"
  local out count
  out=$(grep -rInE --binary-files=without-match "${EXARGS[@]}" -- "$pattern" "$TARGET" 2>/dev/null \
        | { if [ -n "$exclude" ]; then grep -vE -- "$exclude"; else cat; fi; } \
        | head -n "$MAX_PER_RULE")
  [ -z "$out" ] && return 0
  count=$(printf '%s\n' "$out" | wc -l | tr -d ' ')
  case "$level" in
    BLOCKER) BLOCKER=$((BLOCKER+count)); color="$C_RED" ;;
    WARN)    WARN=$((WARN+count));    color="$C_YEL" ;;
    *)       INFO=$((INFO+count));    color="$C_DIM" ;;
  esac
  printf '%s[%s]%s %s — %s（%s 处）\n' "$color" "$level" "$C_OFF" "$cat" "$note" "$count"
  printf '%s\n' "$out" | while IFS= read -r line; do
    loc="${line%%:*}"; rest="${line#*:}"; no="${rest%%:*}"; body="${rest#*:}"
    printf '        %s:%s:%s\n' "${loc#$TARGET/}" "$no" "$(printf '%s' "$body" | mask)"
  done
}

echo
echo "### A. 密钥与凭据"
scan BLOCKER "云厂商 AccessKey" 'AKIA[0-9A-Z]{16}|ASIA[0-9A-Z]{16}' "AWS 密钥，立即吊销"
scan BLOCKER "GitHub Token" 'gh[pousr]_[A-Za-z0-9]{30,}|github_pat_[A-Za-z0-9_]{30,}' "GitHub 令牌，立即吊销"
scan BLOCKER "OpenAI/Anthropic Key" 'sk-ant-[A-Za-z0-9_-]{20,}|sk-proj-[A-Za-z0-9_-]{20,}|sk-[A-Za-z0-9]{24,}' "模型 API Key"
scan BLOCKER "Slack Token" 'xox[baprs]-[A-Za-z0-9-]{10,}' "Slack 令牌"
scan BLOCKER "Google API Key" 'AIza[0-9A-Za-z_-]{35}' "Google 服务密钥"
scan BLOCKER "私钥文件内容" '\-\-\-\-\-BEGIN ([A-Z]+ )?PRIVATE KEY\-\-\-\-\-' "私钥不得公开"
scan BLOCKER "带密码的连接串" '(postgres|postgresql|mysql|mongodb|mongodb\+srv|redis|amqp)://[^ :/@]+:[^ @/]+@' "数据库/中间件凭据"
scan BLOCKER "硬编码密码" '(password|passwd|pwd)[[:space:]]*[=:][[:space:]]*["'\''][^"'\'']{6,}["'\'']' "明文密码"
scan BLOCKER "硬编码密钥" '(secret|api[_-]?key|access[_-]?key|private[_-]?key|auth[_-]?token)[[:space:]]*[=:][[:space:]]*["'\''][^"'\'']{8,}["'\'']' "明文密钥"
scan WARN    "Bearer 令牌" 'Bearer [A-Za-z0-9._-]{20,}' "确认是否为示例值"

echo
echo "### B. 隐私信息"
scan WARN    "邮箱地址" '[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}' "确认是否需公开" '://'
scan WARN    "手机号" '(^|[^0-9])1[3-9][0-9]{9}([^0-9]|$)' "确认是否为真实号码"
scan BLOCKER "身份证号" '(^|[^0-9])[1-9][0-9]{5}(19|20)[0-9]{2}(0[1-9]|1[0-2])(0[1-9]|[12][0-9]|3[01])[0-9]{3}[0-9Xx]([^0-9]|$)' "高危个人信息"
scan WARN    "本地绝对路径(macOS/Linux)" '(/Users/[A-Za-z0-9._-]+|/home/[A-Za-z0-9._-]+)' "会泄漏用户名且他人无法运行"
scan WARN    "本地绝对路径(Windows)" '[A-Za-z]:\\\\Users\\\\[^\\\\]+' "会泄漏用户名"
scan WARN    "内网地址" '(10\.[0-9]{1,3}\.[0-9]{1,3}\.[0-9]{1,3}|192\.168\.[0-9]{1,3}\.[0-9]{1,3}|172\.(1[6-9]|2[0-9]|3[01])\.[0-9]{1,3}\.[0-9]{1,3})' "内部网络拓扑"
scan WARN    "内网域名" '[A-Za-z0-9.-]+\.(internal|corp|intra|local)\b' "内部系统地址"

echo
echo "### C. 敏感文件"
SENSITIVE=$(find "$TARGET" \( -path '*/.git' -o -path '*/node_modules' -o -path '*/.venv' \) -prune -o -type f \
  \( -name '.env' -o -name '.env.*' -o -name '*.pem' -o -name '*.p12' -o -name '*.keystore' -o -name 'id_rsa*' \
     -o -name 'credentials*.json' -o -name 'service-account*.json' -o -name '*.jks' \) -print 2>/dev/null | head -n 30)
if [ -n "$SENSITIVE" ]; then
  FILTERED=$(printf '%s\n' "$SENSITIVE" | grep -vE '\.env\.example$|\.env\.sample$|\.env\.template$' || true)
  if [ -n "$FILTERED" ]; then
    N=$(printf '%s\n' "$FILTERED" | wc -l | tr -d ' ')
    BLOCKER=$((BLOCKER+N))
    printf '%s[BLOCKER]%s 敏感配置/密钥文件（%s 个）\n' "$C_RED" "$C_OFF" "$N"
    printf '%s\n' "$FILTERED" | sed "s|$TARGET/||; s|^|        |"
  fi
fi

echo
echo "### D. 仓库卫生"
JUNK=$(find "$TARGET" \( -path '*/.git' -o -path '*/node_modules' -o -path '*/.venv' \) -prune -o -type f \
  \( -name '.DS_Store' -o -name 'Thumbs.db' -o -name '*.log' -o -name '*.tmp' -o -name '*.bak' -o -name '*.pyc' -o -name '*.swp' \) -print 2>/dev/null | head -n 20)
if [ -n "$JUNK" ]; then
  N=$(printf '%s\n' "$JUNK" | wc -l | tr -d ' ')
  WARN=$((WARN+N))
  printf '%s[WARN]%s 临时/缓存文件（%s 个）— 应加入 .gitignore\n' "$C_YEL" "$C_OFF" "$N"
  printf '%s\n' "$JUNK" | sed "s|$TARGET/||; s|^|        |"
fi

LARGE=$(find "$TARGET" \( -path '*/.git' -o -path '*/node_modules' -o -path '*/.venv' \) -prune -o -type f -size +5M -print 2>/dev/null | head -n 20)
if [ -n "$LARGE" ]; then
  printf '%s[WARN]%s 大于 5MB 的文件 — GitHub 单文件上限 100MB，超过 50MB 建议用 LFS\n' "$C_YEL" "$C_OFF"
  printf '%s\n' "$LARGE" | while IFS= read -r f; do
    printf '        %-60s %s\n' "$(printf '%s' "$f" | sed "s|$TARGET/||")" "$(du -h "$f" | awk '{print $1}')"
  done
  BIG=$(find "$TARGET" \( -path '*/.git' -o -path '*/node_modules' \) -prune -o -type f -size +50M -print 2>/dev/null | head -n 5)
  if [ -n "$BIG" ]; then
    BLOCKER=$((BLOCKER+1))
    printf '%s[BLOCKER]%s 存在超过 50MB 的文件，直接推送大概率失败\n' "$C_RED" "$C_OFF"
  fi
fi

if [ -f "$TARGET/.gitignore" ]; then
  printf '  [OK]   .gitignore 存在\n'
else
  WARN=$((WARN+1))
  printf '%s[WARN]%s 缺少 .gitignore — 运行 scripts/gen_gitignore.sh 生成\n' "$C_YEL" "$C_OFF"
fi

echo
echo "### E. 提交历史"
if [ -d "$TARGET/.git" ]; then
  TRACKED_SENSITIVE=$(cd "$TARGET" && git ls-files 2>/dev/null | grep -Ei '(^|/)\.env($|\.)|credential|secret|\.pem$|id_rsa' | head -n 10 || true)
  if [ -n "$TRACKED_SENSITIVE" ]; then
    BLOCKER=$((BLOCKER+1))
    printf '%s[BLOCKER]%s 以下敏感文件已被 Git 跟踪（需 git rm --cached 并改写历史）\n' "$C_RED" "$C_OFF"
    printf '%s\n' "$TRACKED_SENSITIVE" | sed 's|^|        |'
  fi
  HIST=$(cd "$TARGET" && git log -p --all 2>/dev/null | grep -Eic 'api[_-]?key|secret[_-]?key|password[[:space:]]*=' || true)
  if [ "${HIST:-0}" -gt 0 ]; then
    WARN=$((WARN+1))
    printf '%s[WARN]%s 提交历史中出现 %s 处疑似密钥关键字，需人工确认（git log -p --all | grep -i key）\n' "$C_YEL" "$C_OFF" "$HIST"
  fi
  COMMITS=$(cd "$TARGET" && git rev-list --count HEAD 2>/dev/null || echo 0)
  printf '  提交数: %s\n' "$COMMITS"
else
  printf '  尚未初始化 Git 仓库（P5 处理）\n'
fi

printf '\n%s\n' "----------------------------------------------------------------"
printf '结论: BLOCKER=%s  WARN=%s  INFO=%s\n' "$BLOCKER" "$WARN" "$INFO"
if [ "$BLOCKER" -gt 0 ]; then
  printf '%s阻断：存在 %s 个必须处理的问题，禁止推送到公开仓库。%s\n' "$C_RED" "$BLOCKER" "$C_OFF"
  printf '处置：凭证先在平台吊销，再清理工作区；已进入历史的用 scripts/purge_history.sh。\n'
  exit 1
fi
printf '%s通过：无阻断项。WARN 项请逐条判断并在开工单记录保留理由。%s\n' "$C_GRN" "$C_OFF"
exit 0
