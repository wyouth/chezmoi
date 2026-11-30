# 全局 Agent 规则

## 网络代理

默认代理：v2rayA 规则口 HTTP `127.0.0.1:7890`、SOCKS5 `127.0.0.1:7891`。Helper：`~/.config/shell/proxy.sh`。面板 `http://127.0.0.1:2017`。

外网失败（超时、连接重置、TLS 失败、区域封锁如 HTTP 451、GitHub/npm/`uv`/TypeSafe 不可达）：**主动 `proxy_on`，再重试一次**，不要先问用户；该次调用结束后 **立刻 `proxy_off`**。

```bash
. "$HOME/.config/shell/proxy.sh" && proxy_on >/dev/null
# 重跑原命令
proxy_off >/dev/null
```

工具校验失败、权限错误、真实 404/403 不要靠换代理硬扛。WebFetch/WebSearch 主进程不走 shell 代理。

## TypeSafe 门禁

动手执行任务前：加载 `typesafe-ai`，用 Jev 判断当前方案是否可执行。

调用 Jev 必须 **主动** 开代理（Agent 非交互 shell 不一定读 bashrc），用完 **立刻** `proxy_off`：

```bash
[ -f "$HOME/.config/shell/secrets.sh" ] && . "$HOME/.config/shell/secrets.sh"
. "$HOME/.config/shell/proxy.sh" && proxy_on >/dev/null
# …调用 Jev…
proxy_off >/dev/null
```

- **通过** → 再执行。
- **未通过** → 先改方案，复判通过后再动手；不得带着未通过的方案执行。
- **Jev 调用失败** → 确认已 `proxy_on` 后重试一次；仍不可用则简短说明后自行推进，不得声称已通过。无论成败，该次调用结束后都要 `proxy_off`。

## 默认路径

自动化只走**已配置的默认路径**（如当前分支 upstream / 默认 remote、仓库既定入口）；不得因失败或图方便改走备援目标。

非默认路径（其他 remote、改推目标、绕行入口等）须在本对话中先申请并获用户明确同意后再执行；未获准则硬停并说明默认路径为何不可用。

名称：`default-path`（skill / 流程中引用此名即可，不另建规则文件）。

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

<!-- CODEGRAPH_START -->
## CodeGraph

In repositories indexed by CodeGraph (a `.codegraph/` directory exists at the repo root), reach for it BEFORE grep/find or reading files when you need to understand or locate code:

- **MCP tool** (when available): `codegraph_explore` answers most code questions in one call — the relevant symbols' verbatim source plus the call paths between them, including dynamic-dispatch hops grep can't follow. Name a file or symbol in the query to read its current line-numbered source. If it's listed but deferred, load it by name via tool search.
- **Shell** (always works): `codegraph explore "<symbol names or question>"` prints the same output.

If there is no `.codegraph/` directory, skip CodeGraph entirely — indexing is the user's decision.
<!-- CODEGRAPH_END -->
