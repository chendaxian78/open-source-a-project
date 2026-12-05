---
name: open-source-a-project
display_name: "开源项目全流程"
description: 把一个本地项目从“能跑”推进到“在 GitHub 上公开可用”的完整执行流水线：可交付性检查、隐私与密钥审计、许可证选型、README 与贡献文档、Git 初始化与首次提交、仓库创建与推送、首个语义化版本 Release、Issue/PR 维护闭环。当用户提出“把我这个项目开源”“上传到 GitHub”“发布第一个版本”“准备 README/LICENSE”“开源前做一次安全检查”“接手维护一个开源仓库”，或要把本地改动以 Pull Request 回馈上游项目时使用。
---

# 开源项目全流程

目标：在不可逆动作（创建公开仓库、推送代码、发布版本）之前，把所有可预防的事故消灭在本地；把必须由人完成的动作（账号授权、二次验证、敏感信息的取舍）明确交还用户。

## 铁律

1. **先审计，后公开。** 任何推送到公开仓库的动作之前，必须完成 P2 审计且 BLOCKER 清零。公开仓库的每个字节都可能被永久抓取、镜像、索引，删除也无法收回。
2. **密钥一律作废，而不是删除。** 发现真实凭证：先到对应平台吊销或轮换，再清理代码与提交历史。仅 `git rm` 无法消除历史中的泄漏。
3. **凭据不过手。** 不向用户索取密码、PAT、验证码；登录由用户本人在浏览器或终端完成，AI 只读取 `gh auth status` 的结果。
4. **不可逆动作前必须确认。** 创建 public 仓库、强制推送、改写历史、发布 Release、合并 PR 前，先向用户复述将要发生什么并取得明确同意。
5. **不确定就不写。** README 中的性能数字、兼容范围、功能承诺必须来自实际测试或用户确认；不得编造用户量、基准数据、star 数。
6. **许可证不猜。** 用户未指定时给出选型建议并让其确认；不得默认套用 GPL/AGPL 这类强传染协议。

## 阶段总览

| 阶段 | 目标 | 完成判据 | 失败即停 |
|---|---|---|---|
| P0 立项 | 锁定项目边界与发布参数 | 开工单无空项 | 是 |
| P1 可用性 | 陌生环境能跑起来 | 按 README 步骤跑通最小示例 | 是 |
| P2 审计 | 密钥/隐私/垃圾文件清零 | BLOCKER = 0 | 是 |
| P3 许可 | 选定并落盘 LICENSE | LICENSE 存在且与声明一致 | 是 |
| P4 文档 | 对外文档齐备 | 五项必备信息齐全 | 是 |
| P5 版本库 | 本地 Git 就绪 | 首次提交完成，分支为 main | 是 |
| P6 上云 | 仓库创建并推送 | 远程可访问、内容一致 | 是 |
| P7 发版 | 首个语义化版本 | Release 页面可访问 | 否，可延后 |
| P8 维护 | Issue/PR/CI 闭环 | 模板与标签就位 | 否 |

每阶段结束输出一行状态：`P{n} PASS|BLOCKED — 关键证据`。禁止只写“已完成/已验证”，必须给命令与输出片段。全部结束后按 P9 出报告。

## 交互协议：什么时候停下来问

默认模式为 **关键确认**。开工时说一句即可切换：「逐步确认」「关键确认」「全自动」。

| 模式 | 停下来等的节点 | 适合 |
|---|---|---|
| 逐步确认 | 每阶段结束都停，等用户说「继续」 | 首次使用、项目敏感、要全程掌控 |
| 关键确认（默认） | P0 参数、P2 出现 BLOCKER、P6 创建 public 仓库前、P7 发版前，共 4 处 | 大多数场景 |
| 全自动 | 只在必须本人操作（登录/2FA）与 BLOCKER 无法自动处置时停 | 参数已明确、批量处理多个项目 |

**提问格式**（所有模式通用）：

- 一次最多 3 个问题，每问给 2–3 个具体候选，标出推荐项与默认值
- 用选择式而非开放式：「许可证用 MIT / Apache-2.0 / AGPL-3.0？」不要问「你想怎么开源？」
- 能从项目里探测到的信息不问（语言、依赖、入口、体积），自己读
- 一次问完，禁止挤牙膏式逐条追问

**不可逆动作的确认格式**（四要素缺一不可）：

1. 对哪个账号、哪个仓库
2. 具体执行什么命令
3. 影响范围，以及是否可撤销
4. 等用户明确回复「确认」才执行；沉默、反问、部分回答都不算同意

**缺省处理**：用户未回答时不得推进到不可逆步骤；非阻断项按默认值继续，并在开工单标注「默认」。

**每次交互的输出格式**：一行阶段状态 + 一段证据（命令与关键输出）+ 一个明确的下一步问题。不复述已完成的长篇内容。

## P0 立项：锁定参数

P0 是全程唯一一次集中提问，之后按交互协议只在关键节点停。确认下列 7 项，缺项取默认值并在开工单标注“默认”：

1. 项目路径（绝对路径）
2. 仓库名（kebab-case，全小写，不含中文与空格）
3. 可见性 public / private（开源即 public）
4. 许可证（不确定则按 `references/licenses.md` 决策树给建议后确认）
5. 首个版本号：默认 `0.1.0`；已有稳定 API 与外部使用者才用 `1.0.0`
6. 目标账号或组织：`gh api user -q .login` 取当前登录账号
7. 交付形态：纯源码 / 含构建产物 / 含安装包

把参数与阶段结果写入 `.opensource/plan.md`。**该目录不得提交**，写入 `.gitignore`。

## P1 可用性：让陌生人跑起来

按序验证，任一步失败先修项目，不要进入 P2：

1. 依赖声明完整且有版本约束（`requirements.txt` / `pyproject.toml` / `package.json` / `go.mod`）。
2. 存在唯一入口：一条命令即可运行，如 `python -m app`、`npm run dev`、`bash run.sh`。
3. 有最小可复现示例：一段输入 + 预期输出，最终写进 README 的 Quick Start。
4. 干净环境复跑：新建临时虚拟环境或容器，只按 README 步骤操作。
5. 无本地硬编码：路径、端口、账号、数据位置均可配置。

产出证据 = 实际执行的命令 + 关键输出，而非结论。

## P2 审计：公开前最后一道闸

```bash
scripts/repo_audit.sh <项目目录>
```

脚本按 BLOCKER / WARN / INFO 三级输出，退出码 1 表示存在 BLOCKER。覆盖：真实凭证（云厂商 AccessKey、GitHub Token、OpenAI Key、Slack Token、私钥、带密码的连接串）、`.env` 与本地配置、个人隐私（邮箱/手机号/身份证）、本地绝对路径、临时与缓存文件、大文件、内网地址、注释中的敏感备注、第三方代码的许可证冲突。

处置规则：

- **BLOCKER** 必须处理。凭证先吊销再清理；已进入提交历史的用 `scripts/purge_history.sh` 改写历史或重建仓库。
- **WARN** 逐条判断，在开工单记录“保留理由”。
- **INFO** 可忽略，但需确认不是误报掩盖了真实问题。

补齐忽略规则：

```bash
scripts/gen_gitignore.sh <项目目录>
```

## P3 许可证：选型与落盘

读 `references/licenses.md` 的决策树，用三问定位：是否允许商用 / 是否要求衍生作品开源 / 是否覆盖网络服务。

落盘要求：

1. `LICENSE` 放仓库根目录，使用官方全文，不改写条款。
2. 版权行：`Copyright (c) <年份> <作者或组织>`，年份用当前年或起止年。
3. README 底部、`package.json` 的 `license`、`pyproject.toml` 的 `license` 必须与 LICENSE 一致。
4. MIT 用 `assets/LICENSE-MIT.txt`；Apache-2.0 / GPL-3.0 / AGPL-3.0 / MPL-2.0 / LGPL-3.0 / BSD-3-Clause 用 `scripts/fetch_license.sh <SPDX-ID>` 从官方源取，不手打。
5. 项目内含第三方代码、模型、字体、图片时，逐一核对上游许可证兼容性，在 `NOTICE` 或 README 致谢区声明。

## P4 文档：README 是门面

以 `assets/README.template.md` 为骨架，五项必备：

1. 一句话定位：这是什么、给谁用
2. 解决的痛点与主要功能（可配截图或 GIF）
3. 安装与快速开始（复制即可运行的命令）
4. 使用示例（输入 → 输出，含配置项说明）
5. 许可证与贡献方式

按需追加项目结构、路线图、FAQ、致谢、免责声明。涉及数据采集或上传的项目必须写明隐私边界：是否上传、是否留存、留存多久。

自查标准：**陌生人只看 README，能否在不问你任何问题的情况下跑通？** 不能就补。

面向外部贡献者时追加：`CONTRIBUTING.md`、`CODE_OF_CONDUCT.md`、`CHANGELOG.md`、`.github/ISSUE_TEMPLATE/`、`.github/PULL_REQUEST_TEMPLATE.md`、`.github/workflows/ci.yml`（模板见 `assets/`）。

## P5 本地版本库

```bash
scripts/bootstrap_git.sh <项目目录> [分支名，默认 main]
```

脚本幂等：已初始化则只补 `.gitignore` 与分支名，不重复 init。执行前确认：

- `git config user.name` / `user.email` 已设置；公开提交建议用 GitHub noreply 邮箱，避免暴露真实邮箱。
- 首次提交信息遵循 Conventional Commits：`feat: initial open-source release` 或 `chore: initial commit`。
- 一个逻辑变更一个提交；不要 `git add -A` 把无关文件卷进去。
- 提交前核对 `git status` 与 `git diff --cached --stat`，确认没有 `.opensource/`、构建产物、本地数据。

## P6 发布到 GitHub

```bash
scripts/env_check.sh
scripts/publish_repo.sh <项目目录> <仓库名> --public
```

`publish_repo.sh` 的行为：校验登录 → 校验仓库名未被占用 → `gh repo create --source=. --remote=origin --push` → 回读 `git remote -v`、`git branch -vv`、`gh repo view --json` 核对可见性与默认分支。

登录失败时的处理（**不得代填凭据**）：

1. 请用户在终端执行 `gh auth login`，选择 `GitHub.com` → `HTTPS` → `Login with a web browser`，在浏览器完成授权与 2FA。
2. 用户确认完成后重跑 `gh auth status`。
3. 无浏览器或远程主机场景，改用 `gh auth login --with-token`，由用户自己在终端粘贴 PAT；AI 不读取、不回显、不记录。
4. 组织仓库需要 SSO 授权；权限不足时报告具体错误码，不反复重试。

推送后核对四件事：仓库 URL、可见性为 public、默认分支为 main、README 与 LICENSE 在网页端正常渲染。

## P7 首个 Release

版本号语义 `MAJOR.MINOR.PATCH`：

- `0.x.y`：API 未稳定，允许破坏性变更
- `x.0.0`：对外承诺兼容性
- PATCH 修缺陷；MINOR 加功能且向后兼容；MAJOR 破坏性变更

```bash
scripts/release.sh <项目目录> <版本号> [发布说明文件]
```

脚本执行：校验工作区干净 → 校验 `v<版本号>` 未被占用 → 打附注标签 → 推送标签 → `gh release create` 并附发布说明。

发布说明结构：新增（feat）/ 修复（fix）/ 破坏性变更（BREAKING）/ 升级指引 / 校验和（如有二进制产物）。仅在确实提供安装包时上传附件，纯源码项目无需附件。

## P8 维护闭环

读 `references/maintenance.md`。核心约定：

- 分支命名：`feat/<简述>`、`fix/<简述>`、`docs/<简述>`、`chore/<简述>`；`main` 受保护，禁止直接推送。
- 提交信息：`<type>(<scope>): <subject>`，type 取 feat/fix/docs/refactor/test/chore/perf/build/ci。
- Issue 分级：`bug` / `enhancement` / `question` / `good first issue`；48 小时内给首次回应，哪怕只是“已收到，正在复现”。
- PR 处理：CI 是否通过 → 改动是否单一 → 本地复跑测试 → Squash merge 保持线性历史 → 合并后删分支。
- 向他人项目提 PR：fork → 建分支 → 小步提交 → 描述写清动机/改动/验证方式 → 响应 review，不对已 review 的分支 force push。

## P9 交付报告

输出一张表：仓库 URL、Release URL、许可证 SPDX ID、版本号、提交数、审计结论（BLOCKER/WARN 计数）、未决事项与下一步建议。同时写入项目目录 `OPEN_SOURCE_REPORT.md`（默认不提交，除非用户要求）。

## 人工必做清单（AI 不得代劳）

- 注册 GitHub 账号、开启 2FA
- 浏览器内完成 OAuth 授权、验证码、SSO
- 决定敏感信息的取舍：哪些内部信息可以公开
- 决定许可证与商业化策略
- 确认 private 转 public 的最终时点
- 对外发布（社区、社交媒体）前的最终审阅

## 常见故障

| 现象 | 处置 |
|---|---|
| `gh: command not found` | macOS `brew install gh`；Ubuntu `apt install gh`；Windows `winget install GitHub.cli` |
| 推送被拒 non-fast-forward | 先 `git fetch` 比对；公开仓库禁用 `--force`，必要时用 `--force-with-lease` 且需用户确认 |
| 单文件超 100MB 推送失败 | 用 Git LFS，或 `git filter-repo` 从历史移除 |
| 密钥已泄漏 | 吊销 → 清理工作区 → 改写历史 → 强制推送 → 通知协作者重新克隆 |
| README 中文乱码 | 确认 UTF-8 无 BOM，文件末尾留空行 |
| 许可证与依赖冲突 | 停止发布，列出冲突依赖，由用户决定替换或调整许可证 |
| `gh` 版本过旧不支持 `--source` | 升级 gh 到 2.20 以上，或改用 `git remote add` + `git push -u` 兜底 |

## 资源索引

- `references/licenses.md` — 7 种主流许可证对照与选型决策树
- `references/github-anatomy.md` — 仓库页面元素、commit/branch/PR/tag 模型、四种获取方式
- `references/open-source-checklist.md` — 开源前 40 项可勾选清单
- `references/maintenance.md` — Issue/PR/发版/协作规范
- `assets/README.template.md`、`assets/LICENSE-MIT.txt`、`assets/gitignore/`、`assets/ci.yml`
- `scripts/` — env_check / repo_audit / gen_gitignore / bootstrap_git / publish_repo / release / purge_history / fetch_license
