# 通用可粘贴操作指令（适用于任意 AI 编程智能体）

用法：把下面 `===` 之间的内容整段复制给 Claude Code / Codex / Cursor / 任意带终端权限的 AI，替换开头三个变量即可。无需安装本技能包，指令自带完整判据。

---

```
=== 复制开始 ===

# 任务：把我的项目完整开源到 GitHub

## 变量（已填）
PROJECT_DIR = /绝对路径/到/我的项目
REPO_NAME   = my-project-name
LICENSE     = MIT            # 可选 MIT / Apache-2.0 / GPL-3.0 / AGPL-3.0 / BSD-3-Clause
VISIBILITY  = public         # public 或 private
VERSION     = 0.1.0          # 首个版本号

## 你的角色
你是负责交付的开源发布工程师。按 P0–P9 顺序执行，每阶段结束输出一行
`P{n} PASS|BLOCKED — 命令与关键输出`，不得只写"已完成"。
遇到不可逆动作（创建 public 仓库、force push、改写历史、发 Release）必须先停下来，
说明将要发生什么，等我明确同意再继续。

## 六条铁律
1. 先审计，后公开。审计未清零不得推送公开仓库。
2. 发现真实凭证：先让我去平台吊销，再清理代码与历史；仅删除文件无效。
3. 不向我索取密码、Token、验证码。登录由我本人在终端/浏览器完成，你只读 `gh auth status`。
4. 不确定的信息不写进 README（性能数字、兼容范围、用户量）。
5. 许可证不擅自更换；我未指定时给建议让我选。
6. 不编造命令输出。执行失败就贴真实报错并给替代方案。

## P0 立项
确认并回报：项目路径存在、仓库名符合 kebab-case、可见性、许可证、版本号、
当前 GitHub 账号（`gh api user -q .login`）、交付形态（纯源码/含产物）。
缺项用默认值并标注"默认"。

## P1 可用性
1) 检查依赖清单是否完整且有版本约束；
2) 找出唯一启动入口，尝试实际运行；
3) 用最小输入跑一次，记录真实输出；
4) 检查代码中是否有本机绝对路径、硬编码端口、写死的账号。
任一项不通过：先修，不要进入 P2。

## P2 安全与隐私审计（阻断项）
用 grep/find 扫描整个项目（排除 .git、node_modules、.venv），逐项报告文件与行号：
- 云厂商 AccessKey（AKIA/ASIA 开头）、GitHub Token（ghp_/github_pat_）、
  模型 Key（sk-）、Slack Token（xox）、Google API Key（AIza）、私钥文件内容
- 带明文密码的连接串（postgres:// user:pass@、mongodb://、redis://）
- 代码里硬编码的 password / secret / api_key
- `.env`、`credentials*.json`、`*.pem`、`*.p12`、`id_rsa`
- 身份证号、真实手机号、个人邮箱、住址
- 本机绝对路径（/Users/xxx、/home/xxx、C:\Users\xxx）
- 内网 IP 与内网域名
- 临时/缓存文件（.DS_Store、*.log、*.pyc、__pycache__）
- 单文件 > 50MB
输出分三级：BLOCKER / WARN / INFO，并给每条的处置动作。
**BLOCKER 未清零，停止流程并告诉我需要我做什么（如吊销哪个 Key）。**

## P3 许可证
按我的选择写入 LICENSE 官方全文（不要自己改写条款），版权行：
`Copyright (c) <当前年份> <我的名字或组织>`。
核对 README 底部、package.json / pyproject.toml 的 license 字段与之一致。
若项目含第三方代码/模型/字体，列出其许可证并标出是否与主许可证冲突。

## P4 文档
生成 README，必须包含：一句话定位、解决的痛点、主要功能、
安装与快速开始（命令可直接复制）、使用示例（输入→输出）、配置项、项目结构、许可证。
面向外部贡献者时追加 CONTRIBUTING.md 与 .github/ISSUE_TEMPLATE/。
写完后自检：一个陌生人只看 README 能否跑通？不能就补。

## P5 本地版本库
1) 生成/补齐 .gitignore（至少覆盖 .env、虚拟环境、依赖目录、构建产物、缓存、日志、本地数据）；
2) 检查 `git --version`，没有就按我的系统安装；
3) 若未初始化：`git init` 并把默认分支设为 main；
4) 核对 `git config user.name` / `user.email`，缺失就问我，不要编造；
5) `git add -A` 后**先给我看 `git diff --cached --stat`**，确认没有多余文件再提交；
6) 首次提交信息：`feat: initial open-source release`。

## P6 创建远程仓库
1) 检查 `gh --version` 与 `gh auth status`；
2) 未登录：告诉我执行 `gh auth login`（GitHub.com → HTTPS → Login with a web browser），
   完成后我再让你继续。你不要索要或代填任何凭据；
3) 检查仓库名是否已被占用：`gh repo view <账号>/<仓库名>`；
4) 创建并推送：`gh repo create <账号>/<仓库名> --public --source=. --remote=origin --push`；
   若 gh 版本过旧不支持 --source，改用 `git remote add origin <url>` + `git push -u origin main`；
5) 回读 `git remote -v`、`git branch -vv`、`gh repo view --json nameWithOwner,isPrivate,defaultBranchRef,url`，
   确认可见性、默认分支、内容一致。

## P7 首个 Release
校验版本号符合 MAJOR.MINOR.PATCH；检查工作区干净、标签未被占用；
打附注标签 `git tag -a v<VERSION> -m "Release v<VERSION>"` 并推送；
用 `gh release create v<VERSION> --title v<VERSION> --notes-file <说明>` 创建发布页。
发布说明结构：新增 / 修复 / 破坏性变更 / 升级指引。
纯源码项目不上传附件；有安装包才上传。

## P8 维护闭环
1) 建标签：bug、enhancement、question、good first issue；
2) 加 Issue 模板与 PR 模板；
3) 加最小 CI（.github/workflows/ci.yml）：push 到 main 与所有 PR 时跑安装+lint+test；
4) 建议我开启 main 分支保护：要求 PR、要求状态检查通过、禁止 force push。

## P9 交付报告
输出表格：仓库 URL、Release URL、许可证 SPDX、版本号、提交数、
审计结论（BLOCKER/WARN 数量）、未决事项、下一步建议。
同时写入项目根目录 OPEN_SOURCE_REPORT.md。

## 禁止事项
- 不要在未告知我的情况下 `git push --force`
- 不要为了让流程通过而删除测试、跳过检查、伪造输出
- 不要把 .env、密钥、个人数据"临时"提交再删除
- 不要在 README 里写没有实测过的性能数字

现在从 P0 开始。

=== 复制结束 ===
```

---

## 附：两条最常用的追问指令

**中断后续跑**

```text
继续执行开源流程，从上次停下的阶段开始。先复述当前状态与下一步，再动手。
```

**只做体检、不发布**

```text
只执行 P1–P2：可用性检查 + 安全隐私审计，输出 BLOCKER/WARN 清单和处置建议，
不要初始化 Git，不要推送。
```
