# 开源项目全流程 · open-source-a-project

> 一个给 AI Agent 用的技能包：把本地项目从「能跑」推到「在 GitHub 上公开可用」，九个阶段、八条脚本、每步有判据。

大多数人第一次开源，卡的不是写代码，而是这些事：README 该写什么、许可证选哪个、`.env` 有没有被提交、密钥泄漏了怎么处理、`git` 和 `gh` 怎么配、第一个版本号怎么定。这个技能把这些流程固化成一条可执行的流水线，让 AI 按阶段推进，而不是凭印象给你一堆命令。

## 它解决什么问题

- **防事故**：公开前强制审计，密钥、隐私、本地绝对路径、大文件在推送前拦下来。公开仓库会被抓取和镜像，删了也收不回。
- **防漏项**：README 五项必备、LICENSE 与元数据一致、`.gitignore` 覆盖产物与密钥，都有检查点。
- **防漂移**：确定性动作写成脚本，不靠模型每次重新拼命令，换一个会话结果也一致。
- **划清边界**：账号授权、2FA、敏感信息取舍显式交还给人，AI 不碰凭据。

## 九个阶段

| 阶段 | 做什么 | 通过判据 |
|---|---|---|
| P0 立项 | 锁定 7 个参数：路径、仓库名、可见性、许可证、版本号、账号、交付形态 | 参数无空缺 |
| P1 可用性 | 依赖完整、入口唯一、最小示例、干净环境复跑 | 陌生人按 README 能跑通 |
| P2 审计 | 扫密钥、私钥、`.env`、身份证/手机号、绝对路径、内网地址、缓存、大文件 | BLOCKER = 0 |
| P3 许可 | 三问选型（能否商用 / 是否要求衍生开源 / 是否覆盖网络服务），落盘官方全文 | LICENSE 与元数据一致 |
| P4 文档 | README + 贡献指南 + Issue/PR 模板 + CI | 五项必备齐全 |
| P5 版本库 | `.gitignore` → `git init` → 核对暂存 → 首次提交 | 分支 main，无多余文件 |
| P6 上云 | `gh` 登录检查 → 建仓库 → 推送 → 回读校验 | 仓库可访问、可见性正确 |
| P7 发版 | 语义化版本 → 附注标签 → Release 说明 | Release 页可访问 |
| P8 维护 | 标签体系、分支保护、Issue/PR 闭环 | 模板与 CI 就位 |
| P9 报告 | 仓库 URL、版本、审计结论、未决事项 | 报告落盘 |

## 快速开始

把 `open-source-a-project/` 放进目标 Agent 的技能目录：

```text
<workspace>/.user_skills/open-source-a-project/
```

然后点名调用：

```text
使用 $open-source-a-project 把 /path/to/project 开源，MIT 协议，0.1.0
```

自然语言也能触发：

```text
帮我把这个项目上传到 GitHub
开源前先帮我做一次安全和隐私检查
我要给上游项目提 PR，帮我走完整流程
```

不在支持技能的 Agent 里？用 [`docs/portable-instruction.md`](docs/portable-instruction.md) 的整段指令，粘贴即用，不依赖本技能。

## 一次真实的交互

```text
你：用 $open-source-a-project 把 ~/work/kb-cards 开源

AI：P0 立项 —— 3 件事需要你定，其余我已探测到
    1. 仓库名：kb-cards（默认）／自定义
    2. 许可证：MIT（推荐）／Apache-2.0／AGPL-3.0
    3. 首个版本：0.1.0（默认）／1.0.0
    探测结果：Python 3.11，入口 main.py，有 requirements.txt，无 LICENSE

你：默认，MIT

AI：P0 PASS — 参数已写入 .opensource/plan.md
    P1 PASS — python main.py --demo，输出 12 张卡片
    P2 发现阻断项：[BLOCKER] src/config.py:7 硬编码模型 Key（sk-[REDACTED]）
    处置：1) 吊销并改读环境变量（推荐） 2) 仅移入 .env 3) 停止开源

你：1

AI：已改为读 OPENAI_API_KEY，.env 已加入 .gitignore。
    请到平台吊销旧 Key 并生成新的（我不接触凭据）。
    P2 PASS — BLOCKER=0，WARN=2
    P6 前确认：将创建 public 仓库 kb-cards，公开后不可撤回。确认？
```

## 脚本

| 脚本 | 作用 | 退出码 |
|---|---|---|
| `env_check.sh` | 体检 git / gh / 登录 / 身份 / 网络 | 0 就绪 / 1 缺 git / 2 缺 gh 或未登录 |
| `repo_audit.sh` | 密钥·隐私·卫生审计，输出已脱敏 | 0 通过 / 1 有 BLOCKER |
| `gen_gitignore.sh` | 生成或补齐忽略规则 | 0 成功 |
| `bootstrap_git.sh` | 初始化仓库 + 首次提交（幂等） | 0 成功 / 3 缺身份 |
| `publish_repo.sh` | 创建仓库并推送，回读校验 | 0 成功 / 4 仓库冲突 / 5 失败 |
| `release.sh` | 打标签 + 创建 Release | 0 成功 / 4 标签冲突 |
| `purge_history.sh` | 从全历史移除敏感文件 | 需 `--yes`，缺 `git-filter-repo` 时退出 |
| `fetch_license.sh` | 取许可证官方全文 | 0 成功 / 3 下载失败 |

```bash
bash scripts/env_check.sh
bash scripts/repo_audit.sh /path/to/project
bash scripts/bootstrap_git.sh /path/to/project main --name "你的名字" --email "you@users.noreply.github.com"
bash scripts/publish_repo.sh /path/to/project my-project --public --desc "一句话描述"
bash scripts/release.sh /path/to/project 0.1.0
```

## 目录结构

```text
open-source-a-project/
├── SKILL.md                          # 主流程 P0–P9、铁律、交互协议、故障表
├── agents/                           # 技能面板显示配置
├── references/
│   ├── licenses.md                   # 7 种许可证对照 + 选型决策树
│   ├── github-anatomy.md             # 页面元素、commit/branch/PR/tag、四种获取方式
│   ├── open-source-checklist.md      # 开源前 40 项清单
│   └── maintenance.md                # Issue/PR/发版/协作规范
├── assets/
│   ├── README.template.md
│   ├── LICENSE-MIT.txt
│   ├── ci.yml
│   └── gitignore/generic.gitignore
├── docs/portable-instruction.md      # 不依赖技能包的独立指令
└── scripts/                          # 8 个可执行脚本
```

## 交互模式

| 模式 | 停下来等的节点 |
|---|---|
| 逐步确认 | 每阶段结束都停 |
| 关键确认（默认） | P0 参数、P2 出现 BLOCKER、P6 建 public 仓库前、P7 发版前 |
| 全自动 | 仅登录授权与无法自动处置的 BLOCKER |

不可逆动作必须复述「账号 / 命令 / 影响范围 / 是否可撤销」，等到明确「确认」才执行。

## 边界

- 需要本人完成：注册账号与 2FA、`gh auth login` 浏览器授权、判断哪些内部信息可公开、定许可证与商业化策略、确认转 public 的时点。
- 脚本面向 Linux/macOS/WSL，Windows 需 Git Bash。
- 审计基于正则，存在误报；WARN 级需人工判断。
- 未内置 SBOM 与依赖漏洞扫描，大型项目建议追加 `pip-audit` / `npm audit`。

## 许可证

MIT，详见 [LICENSE](LICENSE)。
