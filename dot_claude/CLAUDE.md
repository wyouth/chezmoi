# 全局规则

## 代理设置

默认代理地址：本机 v2rayA 规则口 `http://127.0.0.1:7890`（HTTP/HTTPS），SOCKS5 `socks5://127.0.0.1:7891`。面板 `http://127.0.0.1:2017`。

### WSL / bash / zsh

交互式 shell 已加载 `~/.config/shell/proxy.sh`：

```bash
proxy_on              # 设置 http/https + socks5 环境变量
proxy_on 7890         # 改端口
proxy_on 127.0.0.1:7890
proxy_off
proxy_status
```

`proxy_on` 只影响**当前 shell 进程**及其子进程。

### Agent：外网失败 → 主动 `proxy_on`，用完 `proxy_off`

访问外网（GitHub、npm、`uv sync`、TypeSafe API 等）失败时（超时、连接重置、TLS 失败、区域封锁如 HTTP 451）：**不要先问用户**，在同一 shell 里 **主动** 开代理后重试**一次**，该次调用结束后 **立刻 `proxy_off`**：

```bash
. "$HOME/.config/shell/proxy.sh" && proxy_on >/dev/null
# 然后重跑原命令
proxy_off >/dev/null
```

单条命令也可临时带环境变量（无需事后 `proxy_off`）：

```bash
http_proxy=http://127.0.0.1:7890 https_proxy=http://127.0.0.1:7890 ALL_PROXY=socks5://127.0.0.1:7891 <原命令>
```

### TypeSafe / Jev

调用 Jev 前 **主动** `proxy_on`，用完 **立刻** `proxy_off`（与 `~/.codex/AGENTS.md` TypeSafe 门禁一致）：

```bash
[ -f "$HOME/.config/shell/secrets.sh" ] && . "$HOME/.config/shell/secrets.sh"
. "$HOME/.config/shell/proxy.sh" && proxy_on >/dev/null
# …调用 Jev…
proxy_off >/dev/null
```

### 不要指望 shell 代理覆盖的场景

- Claude Code / Cursor 的 WebFetch、WebSearch：请求由主进程发出，不经过你的 shell，`proxy_on` 无效。
- PowerShell 的 `proxy_on`（若在 Windows profile 里）：只改 PowerShell 进程环境，与 WSL bash 无关。

### 什么时候**不要**重试

如果报错来自工具层而非网络（例如 WebFetch 的 `unable to verify domain`、权限类报错、404/403），换代理、重试都没有意义：

- 如实告诉用户失败原因，不要反复重试；
- **不要绕**：不要为了拿到内容改用别的方式绕过工具自身的校验限制。

## 默认路径（default-path）

自动化只走已配置的默认路径（如当前分支 upstream / 默认 remote）；不得因失败改走备援。非默认路径须本对话申请并获明确同意；未获准则硬停。详见 `~/.codex/AGENTS.md` 同名节。

## Git 提交信息

全局默认格式（半角括号与冒号，冒号后一个空格）：`类型(模块): 内容`

- **类型**：`feat` | `fix` | `refactor` | `docs` | `test` | `chore`（勿用 `feature`）
- **模块**：短英文标识（如 `frontend`、`backend`、`deploy`、`infra`、`docs`、`repo`）
- **内容**：单句中文；示例：`feat(frontend): 增加任务列表筛选`

仓库若另有强制规范则以仓库为准；否则一律用本格式（含 `/ship-sync`）。

## 命令行说明完整性

向用户给出 shell / CLI 命令时（含可复制代码块），不得只丢命令本身。同一条回复里必须带齐：

1. **使用规则**：在哪执行（机器/用户/目录）、前台还是后台（关 SSH 是否停）、前置条件、不要做什么。
2. **结果怎么查看**：状态/日志命令，并写明成功长什么样、失败常见信号。

Agent 自己代跑时，仍应用一两句说明用户若手动重跑该怎么确认结果。

## UI 设计

**让 UI 自己说话**：用布局、控件状态（禁用、占位、高亮）、标签和即时反馈表达含义，不靠帮助图标、悬浮说明或补充文案解释界面；只有交互无法表达时才用最短的文字补充信息。

<!-- CODEGRAPH_START -->
## CodeGraph

In repositories indexed by CodeGraph (a `.codegraph/` directory exists at the repo root), reach for it BEFORE grep/find or reading files when you need to understand or locate code:

- **MCP tool** (when available): `codegraph_explore` answers most code questions in one call — the relevant symbols' verbatim source plus the call paths between them, including dynamic-dispatch hops grep can't follow. Name a file or symbol in the query to read its current line-numbered source. If it's listed but deferred, load it by name via tool search.
- **Shell** (always works): `codegraph explore "<symbol names or question>"` prints the same output.

If there is no `.codegraph/` directory, skip CodeGraph entirely — indexing is the user's decision.
<!-- CODEGRAPH_END -->
