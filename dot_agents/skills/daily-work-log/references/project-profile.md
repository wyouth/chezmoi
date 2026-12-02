# 项目与数据配置

## 人员与时间

- 人员：王伟
- 时区：Asia/Shanghai
- 工作日提醒时间：18:00

## Notion

- 数据库：https://app.notion.com/p/2f7e878d0ab1425f9f04921f4bfcb342
- 数据源：`collection://f14b79be-75da-4ffc-8d8d-8f3c01bca561`
- 已知字段：记录、日期、项目、类型、完成内容、产出/结果、问题/阻塞、下一步

每次先读取当前结构并复用现有字段。使用“日期”筛选目标日并遍历分页，不以创建或修改时间代替工作日期。

## 飞书

取数说明见 [feishu.md](feishu.md)。鉴权从安全配置读取，不写进本文件。

- 启用的来源：`（空 — 待用户指定 bitable/doc/calendar/im/todo）`
- bitable：`app_token=` / `table_id=` / 筛选字段约定：待定
- doc：`document_id=` 或知识库节点：待定
- calendar：日历 ID：待定
- im：`chat_id=` 列表：待定（外发群不等同于取数会话，除非用户写明）
- todo：是否启用：否

启用任一来源后，把对应 ID 与筛选约定写在上列，并将「启用的来源」改成实际键列表。

## Git 补充证据

- 仓库：`/home/ticp/develop/631/project`
- 仓库：`/home/ticp/develop/631/resona_ai_core`
- 已知本人作者标识：`wangwei`、`wyouth`、`wyouth@outlook.com`

### 取证顺序（必须）

对每个仓库先同步远端，再查提交：

1. `git fetch --all --prune`（失败则开代理重试一次；仍失败记入缺失说明，用现有本地历史继续）。
2. 当前分支若跟踪远端：优先 `git pull --ff-only`；无法快进时不要 rebase/merge 强行合入，记入待核实并用 fetch 后的远端引用补查本人提交。
3. 再按 Asia/Shanghai 目标日范围查询本人提交（必要时只读看 diff）。

作者标识不明确、共同作者归属不清或提交与当天工作无关时，不归入本人日报。除上述 fetch/ff-only pull 外，不执行 commit、push、reset、强制改写或其它工作树修改。

## 当前项目口径

- 当前项目名称：`631智能审查项目`
- 条目前缀：`【631智能审查项目｜模块名】`
- 1023、1028 等是版本或交付范围，不代表工具整体进度。分别记录项目整体、各版本和各环境的状态。

以后出现其他项目时，按事实使用对应项目名，不沿用当前项目名称。
