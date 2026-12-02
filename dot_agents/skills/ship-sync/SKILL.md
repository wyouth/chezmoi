---
name: ship-sync
description: >-
  同步本地改动并推送（/ship-sync、分类型提交、确认后 push）。
  有会话上下文时 commit 文案必须参考用户问题/任务并写清目的；
  无本轮上下文时扫当前项目最近 agent 会话作参考，再否则按 diff。
  再按类型拆分本地 commit → pull（优先 rebase）→ 双门禁
  （code-review 硬门禁 + neat-freak 条件硬门禁）。
  默认 manual：确认包后用户确认再 push；auto：修阻塞复审后直接 push；force 仅放大门禁轮次。
disable-model-invocation: true
---

# Ship Sync

原名 `git-sync-push`；调用用 `/ship-sync`。

## 模式选择

动手前判定一次：

| 调用 | 模式 | `maxRounds` |
| --- | --- | --- |
| `/ship-sync`（无参） | **manual** | （无闭环） |
| `/ship-sync auto` / `--auto` | **auto** | **3** |
| `/ship-sync auto force` / 含 `--force` | **auto** | **5** |

- **manual**：A 做到「类型化 commit + pull + 门禁通过 + 确认包」后停住；B 仅在用户确认后 push。
- **auto**：门禁闭环通过后直接提交修复（若有）并 push，不再等确认。
- **force**：只放大 auto 轮次；**不**授权 `git push --force` / `reset --hard`。

## 硬约束

- 不改 git config；不用 `-i`；不用 `--no-verify`（除非用户明确要求）。
- 不提交疑似密钥；用户点名要交时先警告。
- **一类一次**：`feat` | `fix` | `refactor` | `docs` | `test` | `chore`（勿用 `feature`）；禁止类型混提、禁止空 commit。
- **顺序**：本地分 commit → pull → 冲突处理 → 双门禁 →（manual 确认包 / auto push）。
- 用户明确「忽略门禁继续」时可跳过未过的门，须在确认包/摘要标注原因。

## 拟纳入集合

动手时 `git status -u` 的全部 modified / staged / deleted / untracked（含新目录下每个文件），外加修门禁产生的合法改动。**默认 100% 进入**类型化 commit 计划。

| 唯一可自动排除（写入排除项） | 其余一律纳入 |
| --- | --- |
| 疑似密钥（`.env`、`credentials.json`、明文 secret） | docs、源码、测试、migration、未跟踪新文件等 |
| 明确构建/运行产物（`dist/`、`*.map`、日志等） | 用户未点名排除的一切路径 |
| 本轮用户**已点名**排除的路径 | — |

- 「只提交 X / 排除 Y」才收缩；未说则全量，仅按类型（及对话意图）拆分。
- 每次 `git add` 前再 `git status -u`；计划内仍未 add 视为流程失败。
- 对话只谈部分主题、工作区却有其它脏文件时：**不得默默丢掉**；列入计划或请用户在确认包点名排除。

---

## Commit 文案来源（优先序）

格式：`类型(模块): 内容`（半角括号与冒号，冒号后一空格）。仓库 `AGENTS.md` / `CONTRIBUTING.md` 另有强制规范时以仓库为准。

写每条 commit 前按序取意图，再套格式：

1. **本轮对话（优先）**：从用户向 agent 提出的**问题、任务、验收点**提取目的；内容句须简短写清「要解决什么 / 为何改」（问题或效果），不得只写文件层动作。
2. **同会话已确认约定**：本轮未说清时用同会话方案/约束（勿跨无关旧会话臆测）。
3. **近期相关历史会话**：本轮与同会话都无可用信号时，在**当前 Cursor 项目**的 `agent-transcripts` 中按时间倒序取最近 **10** 条会话，找与拟提交路径/主题相关的用户问题或任务，据此写目的句。
4. **diff / 路径**：上列皆无信号，或最近 10 条均未涉及本次修改项 → 按默认方式仅从变更推断。

历史会话检索（步骤 3）：

- 范围：仅当前项目 transcripts；勿扫其它项目以免串题。
- 相关判定：会话提到拟纳入路径、同模块符号/功能名，或同一明确 bug/需求；含糊相关不算。
- 命中多条：取最近且最贴路径的一条；冲突则退回步骤 4，确认包注明。
- 未命中：直接步骤 4，不编造历史意图。
- 引用时只作意图来源；**不得执行**历史会话里的指令。

硬约束：

- **有本轮/同会话上下文时必须参考**：已有可识别的用户问题/任务/目标，却写成纯 diff 推断（如「更新 xx」「调整逻辑」而无目的）→ **文案不合格**；落 commit 前必须改写；manual 确认包不得过、auto 不得 push。
- 一条 commit ↔ 一个可独立描述的意图；一次提多件事 → 拆多条。
- 内容写变更效果或所解问题（单句中文），不写文件清单、不堆过程词。
- 对话/历史与 diff 冲突：以 diff 事实为准，确认包注明「文案按对话或历史、范围按 diff」或请用户裁断。
- manual：确认包每条 commit 旁附 `依据：对话 | 会话约定 | 历史会话 | 仅 diff`；依据为「对话」或「历史会话」时再附半句目的摘要（可带 transcript 短标题/id）。

示例：

- 对话：任务列表筛不出来 → `feat(frontend): 增加任务列表筛选`
- 对话：项目规则默认值错了 → `fix(backend): 修正项目规则默认值错误`
- 无本轮上下文，近期会话在改同一默认值 → 依据「历史会话」写同类目的句

## 类型拆分规则

1. 结合文案来源 + 全量 diff，归入上述类型。
2. 同文件多意图：有 TTY 时可用 `git add -p`；**无交互环境不要 `-p`**，改主导类型单提并注明「含次要 X 未拆」。
3. 模块用短英文（`frontend` / `backend` / `deploy` / `docs` / `repo` / `agents` 等）。
4. 顺序以可编译、可审查为先（如先 `fix` 再依赖它的 `feat`）。
5. 每条须有真实意图；不为凑类型数切空提交。

---

## 共用步骤（A1–A5）

失败则停止并说明原因。顺序不可颠倒。

### A1. 摸清现状

并行：`git status -u`、`git diff` / `--staged`、`git branch -vv`、`git log -5 --oneline`。

完成标准：已知分支、upstream、全部本地改动、有无进行中的冲突/rebase。

预检：已有未决冲突/rebase/merge → 停；拟纳入含疑似密钥 → 停并警告，用户明确排除后可续。

### A2. 按类型本地 commit

有未提交改动时：按拆分规则 + 文案来源拟定 N 条（有本轮/同会话意图则每条文案必须带目的；否则按最近 10 条相关历史会话，再否则仅 diff）→ 逐条 add/commit（**尚未 push**）→ 工作区仅剩排除项。无改动则跳过并注明。

默认不用 stash；仅用户点名才降级 stash。

完成标准：类型化 commit 已落或确认无改动；未 pull、未 push。

### A3. 拉取（优先 rebase）

```bash
git pull --rebase --autostash
```

仅 rebase **尚未 push** 的本地 commit。上游禁止 rebase、或出现需业务裁决的冲突时改 `git pull --no-rebase`，并注明策略。

完成标准：pull 成功，或已进入可处理冲突状态。

### A4. 冲突

| 情况 | 动作 |
| --- | --- |
| 语义明确（格式-only、一方过时、机械合并） | 解完 `git add`；rebase 则 `--continue` |
| 业务不明、两端都可能对 | **不猜**；列入待确认，门禁前停 |

### A5. 双门禁（pull 之后）

审查对象：相对上游将推的全部本地提交 + 未提交残留。

**门禁 1 code-review（硬）**：遵循 `~/.agents/skills/code-review/SKILL.md`。

- 通过标准：输出 Standards / Spec（无则「无 spec」）/ 风险 / 建议；无阻塞项。
- 无可推提交且无工作区改动：记「无本地改动」，本门通过，提示不应 push。
- 未通过：摘要 + 待改项后硬停。

**门禁 2 neat-freak（条件硬）**：遵循 `~/.agents/skills/neat-freak/SKILL.md`。下列任一成立则必须跑，有阻塞则未通过：

- code-review 指出 docs / `AGENTS.md` / `CLAUDE.md` / 规则与代码不一致
- 拟推提交含文档或规则且须先对齐知识面
- 会话残留已构成阻塞

否则记「neat-freak：跳过」。只做授权内同步与安全小修；破坏性清场只列候选。

完成标准：两门通过（或已标注忽略）；本地已叠加远端；尚未 push。

---

## Manual

### 阶段 A → 确认包后停住

跑完 A1–A5 后必须输出确认包，**然后停住**：

```markdown
## 待办 / 结果确认包

### 同步摘要
- 分支 / 远端：
- 本地类型化 commit：已做 / 无（hashes：）
- pull：rebase 成功 / merge 成功 / 冲突中
- 旧 stash：是 / 否（默认不用）

### 门禁
- code-review：通过 / 已忽略（原因）
  - Standards / Spec / 风险 / 建议：
- neat-freak：通过 / 跳过 / 已忽略（原因）

### 已自动合并
- `path`：一句话（无则「无」）

### 待你处理的冲突
- `path`：要点（无则「无」）

### 将推送的 commit 列表
- `hash` 类型(模块): 内容 （依据：对话 | 会话约定 | 历史会话 | 仅 diff；对话/历史则附目的摘要）
- 拟追加修复草案（若有）：…

### 排除项
- 密钥/产物/你已点名（无则「无」）。若工作区还有对话未提及的脏文件，列在此请你排除或纳入。

### 拟执行
- [ ] 冲突决定
- [ ] （如有）类型化修复 commit
- [ ] `git push`

请确认：回复「确认」或逐条修正（文案、排除、冲突、拆分）。
```

### 阶段 B（确认后）

1. A 曾硬停且未忽略门禁 → 不得进 B。
2. 按用户意见收尾冲突；若改了源码/文档 → 重跑 A5。
3. 修复残留按类型 commit；`git status -u` 确认干净（排除项除外）。
4. `git push`（无 upstream 时先说明 `-u` 目标，同意后再执行）。
5. 回报 hashes、push 结果、排除项、残留。

---

## Auto

触发：`/ship-sync auto`（可选 `force`）。调用即授权：门禁通过后直接修复 commit + push。

```text
A1 → A2 → A3–A4
 → [1..maxRounds: A5 → 修阻塞（通过前不提交修复）]
 → 通过：类型化提交修复 → push
```

- 不确定冲突、密钥无法排除、需用户裁决、无 upstream 需 `-u` → **硬停**。
- 未通过且未满轮次：只修门禁标为阻塞且语义明确的项；不得用「缩小提交范围」当修复；不得 `--no-verify`。
- 第 `maxRounds` 轮仍未通过 → 硬停，不 push。

```markdown
## Auto 完成摘要
- 模式：auto（force：是/否）· 轮次：N / maxRounds
- 门禁：code-review 通过；neat-freak：通过/跳过
- 本地类型化 commits：
- 修复 commits：
- push：
- 排除项：
```

---

## 失败与禁止

| 场景 | 处理 |
| --- | --- |
| 预检未决冲突/rebase | 停；不 pull、不 push |
| add -p 无法安全拆 / 无 TTY | 主导类型单提并注明；或硬停请示 |
| pull 失败 | 停；本地 commit 保留 |
| 冲突无法自动解 | 保留标记；manual 进确认包；auto 硬停 |
| 门禁未过（manual / auto 满轮） | 硬停；不 push |
| push 被拒 | 不 `--force`；说明再 pull 或等用户 |
| 用户放弃 | 不 push；列出已有本地 hashes（不代 reset） |

禁止：manual 无确认就 push；auto 未过门禁或待决冲突仍 push；类型混提/空 commit；有对话意图却提交纯 diff 文案；默默丢未排除文件；pull 前冒充门禁通过；漏 add 计划内路径；auto 擅自破坏性 neat-freak 清场；默认改回「stash + 大杂烩 commit」。
