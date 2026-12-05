#!/usr/bin/env bash
# env_check.sh — 开源发布前的环境体检
# 用法: ./env_check.sh
# 退出码: 0 全部就绪 | 1 缺少 git | 2 缺少 gh 或未登录
set -uo pipefail

ok()   { printf '  [OK]   %s\n' "$*"; }
warn() { printf '  [WARN] %s\n' "$*"; }
bad()  { printf '  [FAIL] %s\n' "$*"; }
head_() { printf '\n== %s ==\n' "$*"; }

RC=0

head_ "基础工具"
if command -v git >/dev/null 2>&1; then
  ok "git $(git --version | awk '{print $3}')"
else
  bad "未安装 git — macOS: brew install git; Ubuntu: apt install git; Windows: winget install Git.Git"
  RC=1
fi

if command -v gh >/dev/null 2>&1; then
  GH_VER=$(gh --version 2>/dev/null | head -1 | awk '{print $3}')
  ok "gh $GH_VER"
  GH_MAJOR=$(printf '%s' "${GH_VER%%.*}")
  if [ "${GH_MAJOR:-0}" -lt 2 ] 2>/dev/null; then
    warn "gh 版本过旧，建议升级到 2.20+（否则 --source 可能不可用）"
  fi
else
  bad "未安装 gh — macOS: brew install gh; Ubuntu: apt install gh; Windows: winget install GitHub.cli"
  RC=2
fi

command -v curl >/dev/null 2>&1 && ok "curl 可用" || warn "curl 不可用，fetch_license.sh 将无法联网取许可证全文"

head_ "GitHub 登录"
if command -v gh >/dev/null 2>&1; then
  if gh auth status >/dev/null 2>&1; then
    ACCOUNT=$(gh api user -q .login 2>/dev/null || echo "未知")
    ok "已登录，账号: $ACCOUNT"
    SCOPES=$(gh auth status 2>&1 | grep -i "scopes" | head -1 | sed 's/^[[:space:]]*//')
    [ -n "$SCOPES" ] && printf '         %s\n' "$SCOPES"
    printf '         提示: 创建仓库需要 repo 权限；组织仓库还需 SSO 授权\n'
  else
    bad "未登录。请在终端执行: gh auth login"
    printf '         选择 GitHub.com → HTTPS → Login with a web browser，由你本人完成授权与 2FA\n'
    RC=2
  fi
else
  warn "跳过登录检查"
fi

head_ "Git 身份"
UNAME=$(git config --global user.name 2>/dev/null || true)
UMAIL=$(git config --global user.email 2>/dev/null || true)
if [ -n "$UNAME" ]; then ok "user.name = $UNAME"; else warn "未设置 user.name — git config --global user.name \"你的名字\""; fi
if [ -n "$UMAIL" ]; then
  ok "user.email = $UMAIL"
  case "$UMAIL" in
    *"@users.noreply.github.com") : ;;
    *) warn "建议公开项目使用 GitHub noreply 邮箱，避免真实邮箱进入提交历史" ;;
  esac
else
  warn "未设置 user.email — git config --global user.email \"you@example.com\""
fi

head_ "网络可达性"
if command -v curl >/dev/null 2>&1; then
  CODE=$(curl -sS -m 12 -o /dev/null -w '%{http_code}' https://api.github.com 2>/dev/null || echo "000")
  case "$CODE" in
    2*|3*|4*|5*) ok "api.github.com 可达（HTTP $CODE）" ;;
    *) warn "api.github.com 不可达或超时，推送可能失败（检查代理/DNS）" ;;
  esac
  CODE2=$(curl -sS -m 12 -o /dev/null -w '%{http_code}' https://github.com 2>/dev/null || echo "000")
  case "$CODE2" in
    2*|3*|4*|5*) : ;;
    *) warn "github.com 不可达，网页端与 git 推送都会失败" ;;
  esac
fi

printf '\n== 结论 ==\n'
case "$RC" in
  0) printf '环境就绪，可进入 P5/P6。\n' ;;
  1) printf '缺少 git，无法进行版本管理。\n' ;;
  2) printf 'GitHub CLI 未就绪，请完成安装与登录后重跑。\n' ;;
esac
exit "$RC"
