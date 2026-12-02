---
name: ship-sync
description: >-
  同步本地改动并推送。先按类型拆分本地 commit（一类一次），再 pull（优先 rebase），然后跑双门禁（code-review 硬门禁 + neat-freak 条件硬门禁）。默认手动：确认包列出多条 commit，用户确认后再 push。参数 auto：修阻塞项后复审，修复也按类型另提交，通过后直接 push；force 放大门禁轮次。
disable-model-invocation: true
---

# Ship Sync

原名 `git-sync-push`；调用用 `/ship-sync`。

## 模式选择

在动手前判定模式与门禁轮次上限（整次调用只选一次）：

| 调用 | 模式 | `maxRounds` |
| --- | --- | --- |
| `/ship-sync`（无参） | **manual**（默认） | （无闭环） |
| `/ship-sync auto` / `/ship-sync --auto` | **auto** | **3**（默认） |
| `/ship-sync auto force` / `/ship-sync --auto --force` / `/ship-sync auto --force` | **auto** | **5** |

- **manual**：阶段 A 做到「本地已按类型 commit + 已 pull + 门禁通过 + 确认包」后停住；阶段 B 仅在用户确认后 push（若门禁后还有未提交修复，确认后再按类型 commit 并 push）。
- **auto**：门禁与修复闭环（默认最多 **3** 轮；含 `force` / `--force` 时最多 **5** 轮）；通过且无待决冲突后**直接**按类型提交修复（若有）并 push，不再等「确认」。
- **ship-sync 的 `force`**：只放大 auto 门禁轮次上限；**不等于**授权 `git push --force` / `reset --hard`。

## 硬约束

- 不改 git config；不用 `-i`；不用 `--no-verify`（除非用户明确要求）。
- 不提交疑似密钥文件（`.env`、`credentials.json` 等）；若用户点名要提交，先警告。
- **一类一次**：按 Conventional 类型拆分 commit（`feat` / `fix` / `refactor` / `docs` / `test` / `chore`）；同一类型若模块语义明显无关，可再拆成多条，但**禁止**把不同类型揉进同一 commit；**禁止**为空刷 commit。
- **先本地分 commit，再 pull，再门禁**；完整门禁必须在 pull 与冲突处理之后、push 之前。
- **manual**：用户确认前不 `push`、不 `git push --force`；最终门禁未通过则硬停。
- **auto**：允许在闭环内改代码/文档以消除阻塞；通过门禁前不 `push`；修复引入的新改动须再过门禁，并按类型另开 commit。`git push --force` / `reset --hard` 仍禁止（除非用户本轮明确要求）。
- 用户明确「忽略门禁继续」时，两种模式均可跳过未通过的门；须在摘要/确认包中标注已忽略及原因。

## 拟纳入集合（全部本地文件，非「功能范围」子集）

**定义**：动手时 `git status -u` 列出的全部 **modified / staged / deleted / untracked**（含新增目录下每一个文件），再加本流程中为修门禁而新增的合法改动。

**默认动作**：上述集合 **100% 进入**分类型 commit 计划（密钥/产物/用户点名排除除外）。  
允许按**类型**拆成多条 commit；**禁止**以「主题无关 / 另开 PR / 半成品」为由默默丢掉文件。

| 唯一可自动排除（写入「排除项」并说明） | 其余一律纳入 |
| --- | --- |
| 疑似密钥（`.env`、`credentials.json`、含明文 secret 的本地配置） | 任意 docs、设计稿、源码、测试、migration、未跟踪新文件等 |
| 明确构建/运行时产物（`dist/`、`*.map`、日志、临时目录等，且通常已被 ignore） | 用户未点名排除的一切路径 |
| 用户在本轮**已点名**排除的路径 | — |

- 用户若说「只提交 X」或「排除 Y」，才按用户指令收缩；未说则全量，仅按类型拆分。
- 每次 `git add` 前再跑 `git status -u`：计划内仍 `??` / 未暂存的路径必须补 add；漏加视为流程失败。

---

## 类型拆分规则（一类一次）

1. 看全量 diff，按**主变更意图**归类到 `feat` | `fix` | `refactor` | `docs` | `test` | `chore`（勿用 `feature`）。
2. 同一文件若混有多种意图：尽量 `git add -p` 按意图拆入不同 commit；无法安全拆分时，选**主导类型**一条提交，并在确认包/摘要注明「含次要 X 改动未拆」。
3. 模块字段用短英文（`frontend` / `backend` / `deploy` / `docs` / `repo` 等）；文案格式见文末「Commit 文案」。
4. 提交顺序建议：`chore`/`docs` 等无行为依赖者可先或后，以**可编译、可审查**为先（例如先 `fix` 再依赖它的 `feat`）。
5. 每条 commit 必须对应真实、可描述的意图；不要为凑类型数而切空提交。

---

## Manual — 阶段 A（准备，停住等确认）

按序执行；每步失败则停止并说明原因与可选回滚。

**顺序不可颠倒**：摸清现状 → 按类型本地 commit → pull → 冲突处理 → 双门禁 → 确认包。

### A1. 摸清现状（含轻量预检）

并行执行：

- `git status -u`
- `git diff` / `git diff --staged`
- `git branch -vv`
- `git log -5 --oneline`

完成标准：已知当前分支、upstream、**全部本地改动清单**、是否已有冲突/rebase 进行中。

轻量预检：

- 若已有未解决冲突 / rebase / merge 进行中：停止，先让用户处理完再调用。
- 若拟纳入集合中出现疑似密钥：停止并警告；用户明确排除后可继续。

### A2. 先按类型提交本地改动

工作区有未提交改动时：

1. 按「类型拆分规则」拟定 N 条 commit（N≥1）。
2. 逐条 `git add`（必要时 `-p`）并 `git commit`；**此时尚未 push**。
3. 工作区应干净（仅剩排除项）。

无未提交改动：跳过，并在确认包注明「无新本地 commit」。

**不要**再用 stash 保全主路径；已落成本地 commit 即保全。仅当用户明确要求 stash 流程时才降级为 stash。

完成标准：本地改动已按类型落成 commit（或确认无改动）；尚未 pull、尚未 push。

### A3. 拉取（优先 rebase）

```bash
git pull --rebase --autostash
```

若仓库/上游政策禁止 rebase，或 rebase 中出现需业务裁决的冲突，改为：

```bash
git pull --no-rebase
```

并在确认包注明实际使用的策略。

完成标准：pull/rebase 成功，或已进入可处理的冲突状态。

### A4. 合并冲突

对每个冲突文件：

| 情况 | 动作 |
|------|------|
| 语义明确（格式-only、明显一方过时、机械合并） | 直接解完并 `git add`；rebase 中继续 `git rebase --continue` |
| 业务语义不明、删改意图冲突、两端逻辑都可能对 | **不猜**；列入待确认，门禁前停止 |

完成标准：可自动项已解决；不确定项路径 + 双方差异摘要已备好。

### A5. 双门禁（pull 之后；未通过则硬停）

基线：拉取完成后的当前 HEAD。审查对象：相对上游将要 push 的全部本地提交，以及工作区未提交残留（若有）。

#### 门禁 1：code-review（始终执行，硬）

- 读取并遵循 `~/.agents/skills/code-review/SKILL.md`。
- 无独立 spec 时：Spec 轴记「无 spec」，以 Standards + 风险为主。
- 无本地可推提交且无工作区改动：记「无本地改动」，本门通过，并提示不应 push。
- **未通过（硬停）**：输出审查摘要与待改项后停止；不进确认包后的 push。
- **通过** → 进入门禁 2 判定。

#### 门禁 2：neat-freak（条件硬门禁）

读取并遵循 `~/.agents/skills/neat-freak/SKILL.md`。

**必须跑**（跑完有阻塞则本门未通过）当任一成立：

- code-review 指出 docs / `AGENTS.md` / `CLAUDE.md` / 规则与代码不一致或过期
- 拟推送提交含文档或规则，且审查认为须先对齐知识面
- 明显会话残留已构成阻塞且 neat-freak 会处理

**否则**：记「neat-freak：跳过（无触发条件）」，本门视为通过。

约束：只做授权范围内的文档/规则同步与安全小修；破坏性清场只列候选，不擅自删除。需用户拍板且仍阻塞 → 硬停。

完成标准：两门均通过（或用户明确忽略并已标注）；本地 commit 已叠加远端；尚未 push。

### A6. 生成确认包（必须输出后停住）

```markdown
## 待办 / 结果确认包

### 同步摘要
- 分支：
- 远端：
- 本地类型化 commit：已做 / 无（hashes：）
- pull：rebase 成功 / merge 成功 / 冲突中
- 旧 stash 是否仍在：是 / 否（本流程默认不用 stash）

### 门禁
- code-review：通过 / 已忽略（原因）
  - Standards / Spec / 风险 / 建议：
- neat-freak：通过 / 跳过 / 已忽略（原因）

### 已自动合并
- `path`：做了什么（一句话）

### 待你处理的冲突
- `path`：冲突要点
（若无：写「无」）

### 将推送的 commit 列表
- `hash` 类型(模块): 内容
- （若门禁后还有未提交修复）拟追加的类型化 commit 草案：…

### 排除项
- 仅密钥/产物/用户已点名（无则写「无」）

### 拟执行
- [ ] 按你的冲突决定完成合并
- [ ] （如有）按类型追加修复 commit
- [ ] `git push`

请确认：回复「确认」或逐条修正（commit 文案、排除文件、冲突决定、是否拆分）。
```

完成标准：确认包已发出，尚未 push。

## Manual — 阶段 B（确认后推送）

1. 若阶段 A 曾硬停且用户未明确忽略门禁：不得进入阶段 B。
2. 按用户意见完成剩余冲突；若用户改动了源码/文档，重跑 A5 双门禁。
3. 若有门禁修复残留：按类型拆分 commit（一类一次），再 `git status -u` 确认干净（排除项除外）。
4. `git push`（已有 upstream 直接推；无 upstream 时先说明拟用的 `-u` 目标，仅在用户同意后执行）。
5. 回报：commit hashes、push 结果、排除项、残留。

完成标准：应推提交已在远端（或已说明失败原因）。

---

## Auto 模式

触发：`/ship-sync auto`（可选 `force`）。调用即视为授权：门禁通过后直接追加必要修复 commit 并 push。

动手前定死：`maxRounds = 3`，含 `force` / `--force` 则为 `5`。

### 总流程

```text
A1 摸清现状
 → A2 按类型本地 commit
 → A3–A4 pull + 冲突
 → [轮次 1..maxRounds: 双门禁 → 修阻塞 → 工作区改动暂不提交直至通过]
 → 通过后：修复改动按类型 commit → push
```

**一轮** = 一次完整双门禁 + 对必要阻塞项的修复（含触发时的 neat-freak）+ 复审准备。  
第 `maxRounds` 轮仍未通过 → 硬停，不 push。修复产生的工作区改动在**通过前**保持未提交，通过后按类型提交（避免未过审的 fix 进历史后再强推）。

### Auto-1. 现状与本地 commit + 同步

同 A1→A2→A3→A4。不确定冲突 → 硬停。

### Auto-2. 门禁闭环

对每一轮 `round = 1..maxRounds`：

1. 执行 A5 双门禁。
2. **通过** → 进入 Auto-3。
3. **未通过** 且 `round == maxRounds` → 硬停。
4. **未通过** 且 `round < maxRounds` → 只修门禁标为阻塞且语义明确的项；不得把「缩小提交范围」当修复；不得 `--no-verify`；然后 `round += 1`。

### Auto-3. 类型化提交修复并 push

1. 若有修复残留：按类型拆分 commit（一类一次）。
2. `git status -u` 确认计划内路径已纳入。
3. `git push`（无 upstream 需 `-u` 时硬停询问；auto 不擅自设 upstream）。
4. 回报简版摘要：

```markdown
## Auto 完成摘要
- 模式：auto（force：是 / 否）
- 轮次：N / maxRounds
- 门禁：code-review 通过；neat-freak：通过 / 跳过
- 本地类型化 commits：
- 修复 commits：
- push：
- 排除项：
```

### Auto 硬停

| 条件 | 动作 |
| --- | --- |
| 预检发现未决 merge/rebase | 停止 |
| `maxRounds` 后门禁仍未通过 | 输出待改项；停止 |
| 疑似密钥无法安全排除 | 停止并警告 |
| 需用户裁决的待决仍阻塞 | 停止 |
| 不确定 merge/rebase 冲突 | 保留标记；停止 |
| 无 upstream 需 `-u` | **push 前**停止询问目标 |

---

## Commit 文案（全局默认）

格式：`类型(模块): 内容`（半角括号与冒号，冒号后一个空格）

- **类型**：`feat` | `fix` | `refactor` | `docs` | `test` | `chore`
- **模块**：短英文标识
- **内容**：单句中文，说明本次变更效果

示例：`feat(frontend): 增加任务列表筛选`

仓库 `AGENTS.md` / `CONTRIBUTING.md` 若另有强制规范，以**当前仓库**为准。

## 失败与回滚

| 场景 | 处理 |
|------|------|
| 预检发现已有冲突/rebase | 停止；不 pull、不 push |
| 类型拆分时 add -p 无法安全拆 | 主导类型单提并注明；或硬停请用户指示 |
| pull/rebase 失败（网络/权限） | 停止；本地 commit 已保留在分支上 |
| 冲突无法自动解决 | 保留标记；manual 写入确认包；auto 硬停 |
| 门禁未通过（manual） | 硬停；不 push |
| 门禁未通过（auto，未满轮次） | 修复后复审 |
| 门禁未通过（auto，满轮次） | 硬停；不 push |
| push 被拒绝 | 不 `git push --force`；说明需再 pull 或用户决策 |
| 用户放弃 | 不 push；说明本地已创建的 commit hashes，由用户决定是否 reset（不代执行破坏性 reset） |

## 禁止

- manual：无确认就 push
- auto：门禁未通过或存在待决不确定冲突时 push；超过 `maxRounds` 仍强行推
- `git push --force` / `reset --hard`（除非用户本轮明确要求；参数 `force` 不授权此类操作）
- 把不同类型改动塞进同一 commit；为空刷 commit
- 以「主题无关」为由丢弃未排除的本地文件
- 在 pull/冲突处理之前把完整门禁结论当作最终通过
- 阶段中漏 `git add` 计划内路径
- auto 内执行 neat-freak 破坏性清场（未经用户确认）
- 默改回「先 stash 再一次性大杂烩 commit」主路径（除非用户本轮点名）
