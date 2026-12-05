# 维护：Issue、PR、发版与协作

## 一、Issue 运营

**分级标签**（首次建立仓库时通过 `gh label create` 一次性创建）：

| 标签 | 含义 | 处理时限 |
|---|---|---|
| `bug` | 可复现的缺陷 | 48 小时内首次回应 |
| `enhancement` | 新功能或改进 | 7 天内给结论（接受/拒绝/排期） |
| `question` | 使用问题 | 48 小时内回应，能转文档就补文档 |
| `good first issue` | 适合新人 | 补充足够的上下文与文件指引 |
| `duplicate` / `wontfix` | 重复 / 不处理 | 关闭时说明理由并指路 |

**标准处理流**：

1. 打标签 + 复现：要求提供版本、系统、复现步骤、日志。缺信息就用模板追问，不要凭猜测修。
2. 定位：先在本地复现，`git bisect` 找引入点。
3. 修复：从 `main` 拉 `fix/<issue号>-<简述>`，提交信息带 `fix: ... (#12)`。
4. 验证：补一个能失败的测试，修完让它通过。
5. 关闭：PR 合并后 Issue 自动关闭（提交信息写 `closes #12`）；无法复现则说明环境差异后再关闭。

**批量盘点**（交给 AI 时给这段）：

```bash
gh issue list --state open --limit 100 --json number,title,labels,createdAt
gh pr list --state open --limit 100 --json number,title,files,additions,deletions,statusCheckRollup
```

判断优先级：崩溃/数据丢失 > 安全问题 > 影响面大的功能缺陷 > 体验问题 > 新功能。

## 二、PR 处理

**评审顺序**（不要跳）：

1. CI 是否全绿；红则先让作者修，不做人工评审。
2. 改动是否单一主题；混杂重构与功能就要求拆分。
3. 是否含测试；无测试的功能 PR 要求补。
4. 是否触碰敏感面（认证、权限、文件系统、外部请求）；这类必须逐行看。
5. 本地复跑：`gh pr checkout <号>` 后跑测试与手动验证。

**合并策略**：

- `Squash and merge`：默认。把分支压成一个提交，保持 `main` 线性，适合绝大多数场景。
- `Merge commit`：需要保留分支内提交粒度时用。
- `Rebase and merge`：要求每个提交都干净且可独立构建时用。

合并后删除分支：`git push origin --delete <branch>`，或在仓库设置开启自动删除。

**拒绝的话术要具体**：指出问题所在文件与行、给出替代方案、说明是否接受后续 PR。不要只说“不合适”。

## 三、发版节奏

- `PATCH`：安全修复与缺陷修复，随时发。
- `MINOR`：向后兼容的新功能，按里程碑发（如每 2–4 周）。
- `MAJOR`：破坏性变更，提前一个版本在 README 与 Release 中预告迁移路径。

发布前检查：`main` 上的 CI 绿、`CHANGELOG.md` 已更新、版本号在三处一致（代码常量 / 包元数据 / tag）。

```bash
scripts/release.sh . 0.2.0 CHANGELOG.md
```

## 四、分支保护（推荐配置）

仓库 `Settings → Branches → Add branch protection rule`，对 `main`：

- 要求 PR 才能合并（Require a pull request before merging）
- 要求至少 1 个 approve
- 要求状态检查通过（Require status checks to pass）
- 禁止 force push 与删除分支
- 管理员可选择是否豁免

个人小项目可只开“要求状态检查通过”，避免自己把自己卡住。

## 五、CI 最小配置

`assets/ci.yml` 提供 Python 与 Node 两段模板，复制到 `.github/workflows/ci.yml` 后按项目删减。要点：

- 触发：`push` 到 `main` 与所有 `pull_request`
- 矩阵：主版本 ± 1，不要追所有版本
- 缓存依赖，避免每次全量安装
- 只跑必要步骤：安装 → lint → test；部署另开 workflow

## 六、向他人项目贡献（上游 PR）

1. fork 上游 → clone 自己的副本 → `git remote add upstream <上游地址>`
2. 从最新 `upstream/main` 拉分支：`git checkout -b fix/xxx upstream/main`
3. 小步提交，每个提交可独立解释
4. 推送自己的 fork，开 PR 到上游 `main`
5. PR 描述三段：**动机**（解决什么问题、关联 Issue 号）、**改动**（改了哪些文件、为什么这样改）、**验证**（怎么测的、截图或日志）
6. 响应 review：逐条回复，改完在评论里说明改了什么；不对已 review 的分支 force push
7. 上游合并后删除分支，同步 `main`

## 七、长期维护的现实预期

- 单维护者项目平均每周投入 2–5 小时处理 Issue 与 PR；超过 50 个 open issue 后建议引入模板与自动回复。
- 明确写“维护范围”与“不承诺响应时间”，比失联更负责。
- 无人维护时，在 README 顶部标注 `Status: unmaintained` 并推荐 fork 或替代方案，不要留着误导使用者。
- 接受“不合并”：不符合项目方向的功能 PR 可以礼貌拒绝，并把实现方式建议给对方自行维护分支。
