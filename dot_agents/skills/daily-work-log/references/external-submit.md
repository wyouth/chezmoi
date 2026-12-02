# 显式外发流程（本机 Hermes）

仅当用户明确要求发送当前日期、当前完整版本（如「确认发送」）时读取本文件。定时触发、生成草稿、保存 Notion、一般确认或过期确认均不授权外发。

**不发送飞书。** 本机 `hermes send --list` 若仅有飞书目标，亦不得改走飞书。

## 提交前

- 明确用户批准的日期和完整版本；多份待确认稿时先消除歧义。
- 确认本机可执行：`hermes`（通常 `/home/ticp/.local/bin/hermes`）。`hermes status` 能跑通即可；不要求 gateway / 飞书在线。
- 缺少 CLI 或命令失败时：保留已确认稿，提供可复制全文，报告失败原因，不声称已发送。

## 本机 Hermes 接口

用本地 Agent 一次对话提交日报全文（走模型侧收录/处理，不经消息平台）：

```bash
mkdir -p ~/.local/state/daily-work-log
# 先把「已确认日报全文」写入临时文件（保留中文与换行）
printf '%s\n' "$BODY" > ~/.local/state/daily-work-log/submit-body.txt

hermes chat --oneshot -Q \
  --source daily-work-log \
  --query-file ~/.local/state/daily-work-log/submit-body.txt
```

提交正文建议以固定说明开头，再接日报全文，例如：

```text
请收录以下已确认的王伟日报（日期 YYYY-MM-DD）。只需确认是否收录成功；不要改写正文。

<日报全文>
```

说明：

- `--oneshot` + `-Q`：单次问答并退出，便于脚本化。
- `--query-file`：避免 shell 转义破坏正文。
- `--source daily-work-log`：会话来源标记，便于日后过滤。
- 退出码非 0 → `failed`；超时或无明确回复 → `send_unknown`。
- 不要用 `hermes send`（那是消息平台投递；当前环境目标为飞书，本 skill 禁用）。

若后续本机提供专用收录子命令或 HTTP inbox，优先改用该接口，并更新本文件；在此之前以 `hermes chat --oneshot` 为准。

## 幂等与结果

- 状态文件：`~/.local/state/daily-work-log/YYYY-MM-DD.json`
- 记录：日期、完整稿件版本、确认时间、发送状态、Hermes 会话/回复摘要。
- 状态：`pending_confirmation`、`confirmed`、`sent`、`accepted`、`send_unknown`、`failed`。
- 当前版本已有 `sent` 或 `accepted` 时不重复发送；内容变化且已发送时，由用户决定补充或更正。
- 只有 Hermes 回复明确确认收录时报告「已收录」；否则报告「已提交本机 Hermes，收录待确认」。
