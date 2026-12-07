# AI 协作规范（AGENTS.md）

> 本项目是 HeiQiaoBa 基于 uptime-kuma 的二次开发 fork，托管于
> `https://github.com/Heiqiaoba/heiqiaoba-status`。本文件供 AI 助手与人类协作者共同遵守。

## 项目定位

- 这是 HeiQiaoBa 的个人项目，用于监控其个人站点与服务，并对外展示状态页。
- 与原上游仓库无协作关系：**不向上游提 PR / issue**。
- fork 改写、品牌替换、功能增删均可正常进行，无需套用上游贡献规范。

## Commit Message 规范（中英双语，强制）

每条提交信息必须是中英双语，格式如下：

```
<type>: <中文一句话概述> / <English one-line summary>

[可选的正文，同样中英对照；每条要点一行]
```

- `type` 使用英文约定词：`feat` / `fix` / `docs` / `chore` / `refactor` / `test` / `perf` / `style`
- 主题行中文在前、英文在后，用 ` / ` 分隔；两边说同一件事；每边建议不超过 72 字符，不加句号
- 正文多条改动时逐行列出，每条中英对照；引用文件/模块名保持原样不翻译
- 禁止：只有中文或只有英文；`update code` / `修改代码` 这类无信息量主题；一次提交混合多个不相关改动

## 其它约定

- **分支**：功能开发在 `feature/<主题>` 分支，验证通过后合并回 `main`
- **验证**：提交前 `npm run build`、`npm run lint:js`，核心改动补跑 `npm run test-backend`
- **环境**：Node.js >= 26.2.0（`scripts/start.sh` 会自动选用 nvm 下的 Node 26+）
- **启动**：`./scripts/start.sh` / `./scripts/stop.sh`（见 README）
- **许可证**：保留上游 MIT LICENSE 与版权声明；本文件仅约束协作方式，不改变许可证
- **品牌**：界面/文案/通知模板统一使用 `HeiQiaoBa Status`，不要回退为 `Uptime Kuma`
