# GitHub 仓库页面与版本模型

用于向用户解释界面，也用于执行时快速定位元素。以网页端 2026 年布局为准，字段名保持英文原文。

## 一、仓库页面的信息结构

进入任意仓库（`github.com/<owner>/<repo>`），自上而下分四块。

**1. 身份区**：`owner/repo`。项目名可重名，加作者名才能唯一定位。对外分享时永远给“作者/项目”全名。

**2. 一级导航**：`Code` / `Issues` / `Pull requests` / `Actions` / `Projects` / `Wiki` / `Security` / `Insights` / `Settings`。

- `Code`：文件树、提交历史、分支标签切换、克隆入口
- `Issues`：问题与需求池，分 `Open` / `Closed`
- `Pull requests`：待合并的改动，同样分 Open / Closed
- `Actions`：CI/CD 运行记录
- `Security`：依赖漏洞、密钥扫描告警
- `Insights`：流量、克隆数、贡献者统计

**3. 三个核心指标**：

| 指标 | 语义 | 谁用 |
|---|---|---|
| Watch | 订阅该仓库全部动态（新 Issue、新 PR、新 Release）并接收通知 | 深度参与者、维护者 |
| Fork | 在**自己的账号下**创建一份含全部提交历史的完整副本 | 要二次开发或向上游提 PR 的人 |
| Star | 收藏（进入个人 Stars 列表）+ 点赞，是热度与认可度的公开信号 | 所有使用者 |

**4. 右侧栏**：`About`（一句话描述 + 官网链接 + Topics 标签）、`Releases`（正式版本）、`Packages`、`Contributors`、`Languages`、`License`。

## 二、版本模型：commit / branch / PR / tag

### commit

一次代码快照。包含作者、时间、变更内容、父提交指针、提交信息。它是历史的最小单位，**不可修改**，只能被新提交覆盖或通过改写历史重建。

### branch

指向某个 commit 的可移动指针。`main` 是默认分支，不是特殊分支，只是约定。

并行开发的机制：从 `main` 当前 commit 拉出 `fix/login` 分支，该分支在创建瞬间复制了当时 `main` 的全部内容；之后两条线各自新增 commit，互不影响。完成后再合回 `main`。

命名约定（非强制，但行业通用）：

- `feat/<简述>`：开发新功能
- `fix/<简述>`：修复缺陷
- `docs/<简述>`：修改文档
- `chore/<简述>`：构建、依赖、配置
- `refactor/<简述>`：不改变行为的重构

### Pull Request（PR）

“请把我的分支合并进目标分支”的正式请求。它同时是**代码评审场所**与**自动化检查入口**。

流程：推送分支 → 开 PR → CI 跑测试 → 评审（Approve / Request changes / Comment）→ 合并（Merge commit / Squash and merge / Rebase and merge）→ 删除分支。

两种结局：合并（Merge）或关闭（Close，不合并）。评审意见未解决时不应合并。

### tag

给某个 commit 起的固定别名，用于标记版本，如 `v2.5.23`。tag 指向的 commit 永远不变，因此用户下载到的是可复现的固定版本。

语义化版本 `MAJOR.MINOR.PATCH`：`2.5.23` = 第 2 个大版本、第 5 个功能版本、第 23 个修复版本。`0.x` 表示 API 未稳定。

### Release

基于 tag 的发布页。包含发布说明与附件（各平台安装包、源码包）。`Releases` 页面按时间倒序列出所有版本。

## 三、四种获取代码的方式

| 方式 | 操作 | 拿到什么 | 适用场景 | 后续更新 |
|---|---|---|---|---|
| Release | 右侧 `Releases` → 选版本 → `Assets` 下载对应后缀 | 作者编译好的成品安装包（.exe / .dmg / .AppImage / .tar.gz） | 只想用软件，不碰代码 | 手动下载新版本 |
| Download ZIP | `Code` → `Download ZIP` | 当前快照的源码压缩包，**无 .git 目录** | 临时阅读、比对、一次性取用 | 需重新下载 |
| git clone | `Code` → 复制 HTTPS/SSH 地址 → `git clone <url>` | 完整本地仓库：源码 + 全部提交历史 + 全部分支 | 长期开发、二次开发、跟随上游更新 | `git pull` 拉取新提交 |
| fork | 右上 `Fork` → `Create fork` | 自己账号下的云端完整副本，含 Issues 与历史 | 要改代码并向原项目贡献 | 用 upstream 远程同步 |

**fork 后与上游同步**：

```bash
git remote add upstream https://github.com/<原作者>/<项目>.git
git fetch upstream
git checkout main
git merge upstream/main
git push origin main
```

**判断该用哪种**：装软件 → Release；只看代码 → ZIP；要长期改 → clone；要回馈上游 → fork + clone 自己的副本。

## 四、README 与 License 的位置

- README 默认渲染在仓库首页（`Code` 页下方）。优先找 `简体中文` / `English` 语言切换链接；中文社区项目大多提供中文版。
- `License` 在右侧栏，点击跳到 `LICENSE` 文件；也可直接在文件树根目录查看。
- 项目的“文档站”通常在 About 的 Website 链接或 README 的 Documentation 段。

## 五、找项目的四条路径

1. **Trending**：`github.com/trending`，按 Today / This week / This month 切换，可按语言与说话语言过滤。反映当下社区注意力。
2. **关键词搜索**：`github.com/search`，支持 `language:`、`stars:>1000`、`topic:`、`pushed:>2026-01-01` 等限定符。适合已知名称或精确技术栈。
3. **问 AI**：描述需求而非名称（如“实时语音转文字的开源软件”），让 AI 给出候选并说明适用场景与取舍。
4. **第三方榜单与自媒体**：Awesome 系列、Hacker News、周刊、垂直社区。适合发现长尾与新兴项目。

评估一个项目是否值得用，看五项：最近提交时间（是否活跃）、License（能否商用）、Issue 响应速度、Release 频率、README 是否可复现。
