# 开源前 40 项检查清单

按阶段勾选。任一 `[ ]` 出现在“阻断项”分组时，不得推送公开仓库。

## A. 项目可用性（6 项，阻断）

- [ ] 依赖清单完整，含版本约束，无隐式全局依赖
- [ ] 一条命令可运行，入口唯一且已写入 README
- [ ] 有最小可复现示例（输入 + 预期输出）
- [ ] 在干净环境（新虚拟环境或容器）按 README 跑通
- [ ] 无硬编码的本机路径、端口、账号、数据集位置
- [ ] 有可执行的测试或自检脚本，且当前通过

## B. 密钥与隐私（8 项，阻断）

- [ ] 无云厂商 AccessKey、GitHub Token、OpenAI/Anthropic Key、Slack Token
- [ ] 无私钥文件（`id_rsa`、`.pem`、`.p12`、`keystore`）
- [ ] 无带明文密码的连接串（数据库、Redis、消息队列）
- [ ] 无 `.env`、`config.local.*`、`credentials.*` 被跟踪
- [ ] 无真实姓名 + 手机号 + 住址组合的个人信息
- [ ] 无身份证号、银行卡号、员工工号等敏感标识
- [ ] 无内网域名、内网 IP、内部系统截图
- [ ] 无“仅内部使用”“客户数据”等标注的文件

## C. 仓库卫生（6 项，阻断）

- [ ] `.gitignore` 覆盖语言产物（`__pycache__`、`node_modules`、`dist`、`target`、`.venv`）
- [ ] 无 `.DS_Store`、`Thumbs.db`、`*.log`、`*.tmp`、`*.bak`
- [ ] 无编辑器配置残留（`.idea/`、`.vscode/settings.json` 中的本地路径）
- [ ] 单文件不超过 100MB；大二进制改用 LFS 或外链
- [ ] 无本地绝对路径（`/Users/xxx`、`/home/xxx`、`C:\Users\xxx`）
- [ ] 无构建产物与缓存目录被跟踪

## D. 许可证与合规（6 项，阻断）

- [ ] 根目录存在 `LICENSE`，使用官方全文
- [ ] 版权行年份与署名正确
- [ ] README、`package.json`、`pyproject.toml` 中的 license 字段与 LICENSE 一致
- [ ] 第三方代码/模型/字体/图片的许可证已核对且兼容
- [ ] 无 Copyleft 依赖混入宽松许可项目而未处理
- [ ] 需要时已生成 `NOTICE`，保留上游声明

## E. 文档（7 项，阻断）

- [ ] README 有一句话定位（是什么、给谁用）
- [ ] README 有主要功能列表
- [ ] README 有安装与快速开始，命令可直接复制
- [ ] README 有使用示例与配置项说明
- [ ] README 写明许可证
- [ ] README 写明贡献方式（或链接到 CONTRIBUTING.md）
- [ ] 涉及数据采集/上传时写明隐私边界

## F. Git 与发布（4 项，非阻断）

- [ ] `git config user.name` / `user.email` 已设置
- [ ] 默认分支为 `main`
- [ ] 首次提交信息符合 Conventional Commits
- [ ] 提交内容经 `git diff --cached --stat` 核对，无多余文件

## G. 发布后（3 项，非阻断）

- [ ] 仓库可见性与预期一致（public）
- [ ] README 与 LICENSE 在网页端正常渲染
- [ ] 已创建首个 Release，版本号符合语义化规则

## 快速自检命令

```bash
# 已跟踪文件里是否还有敏感配置
git ls-files | grep -Ei '\.env|credential|secret|\.pem$|id_rsa'

# 历史中是否出现过疑似密钥
git log -p --all | grep -Ein 'api[_-]?key|secret|password|token' | head -50

# 最大的 10 个已跟踪文件
git ls-files -z | xargs -0 du -h 2>/dev/null | sort -rh | head -10

# 绝对路径残留
grep -rInE '(/Users/|/home/|[A-Z]:\\\\Users\\\\)' --exclude-dir=.git .
```
