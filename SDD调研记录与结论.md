# SDD 调研记录与结论

- 版本：v1.0
- 日期：2026-12-14
- 目的：为"是否引入 SDD、怎么引入"提供可复核的依据，并沉淀为三个独立技能
- 范围：一篇源文章 + 六种流派的横向调研 + 一个真实场景的适配判定 + 落地设计

---

## 1. 调研起源：一篇公众号文章

**来源**：架构师之路《企业级AI编程，最常用的3类开发流程，你们公司用的是哪一种？》（2026-12-11，"60天企业级AI编程"训练营第二讲/上）

### 1.1 文章的核心主张

SDD（Spec-Driven Development，规范驱动开发）是当前企业级 AI 编程事实上的最佳实践，价值分布在三个阶段：

| 阶段 | 价值 |
|---|---|
| 事前 | 把有效的提示词沉淀成规范 |
| 事中 | 面向 Agent 的 spec 落到工程流程，变成 SRS 一类的正式产物 |
| 事后 | 每次变更都补全项目上下文 |

### 1.2 三种实践模式

文章提出企业内有三类 SDD 流程：**标准模式**（最严）、**轻量模式**（更灵活）、**前沿模式**（有点反直觉）。上篇只讲标准模式，轻量模式在下篇。

### 1.3 标准模式 = openspec + superpowers

分工：openspec 管文档与规格，superpowers 管代码质量（git worktree、TDD）。

五阶段闭环：

| 阶段 | 做什么 | 工具 |
|---|---|---|
| 探索 Explore | 需求评审、任务拆完后，用 AI 补全代码细节与影响范围，不再靠记忆 | `openspec explore` + `superpowers brainstorm` |
| 提案 Propose | 产出 proposal / spec / design / task 四个产物，再拆开发任务 | `openspec propose` + `superpowers writing-plans` |
| 应用 Apply | TDD 保证每次只动一小块，子 Agent 隔离上下文 | `openspec apply` + `TDD + Subagent` |
| 验证 Verify | 独立于测试的"任务目标核对" | `openspec verify` + 人工测试/Review |
| 归档 Archive | spec 增量迭代 + 分支合并 | `openspec archive` + `superpowers finish` |

### 1.4 从文章提炼的四条关键判断

1. **Verify 不是再跑一遍测试**。文章明确说它是"测试之外单独的验证"，目的是对抗模型幻觉与补全倾向——模型会倾向于告诉你"已完成"。
2. **产物前置，代码最后**。四个产物先落盘，代码只是最后一步产出，过程可追溯、评审有落点。
3. **上下文有复利**。Archive 把变更沉淀回项目，"使用得越久，AI 编程效果越好"。
4. **不是单向流水线**。出现新事实或某步失败可回退；且是双闭环——每个 task 一个 TDD 小闭环，全部 task 完成后再整体验证。

---

## 2. 横向调研：六种流派

只有一篇文章不足以定方案，因此横向调研了六个可对比的实现。

| 流派 | 流程 | 记忆库载体 | 独有机制 |
|---|---|---|---|
| **GitHub Spec Kit** | Constitution → Specify → Plan → Tasks → Implement（另有 clarify / analyze / checklist 可选） | `constitution.md`：不可变原则，每步都要对齐 | 每个 spec 开一个分支；每步用 checklist 当 DoD |
| **AWS Kiro** | Requirements → Design → Tasks，三份 md 逐份 review 后才写码 | `steering/`：product / structure / tech / api-standards / testing-standards / security-policies | 需求用 **EARS 语法** + GIVEN/WHEN/THEN 验收；**task 回溯需求编号**；**agent hooks** 在保存/提交时自动检查 |
| **OpenSpec + superpowers** | Explore → Propose → Apply → Verify → Archive | 主 spec + 内置技能 | **delta spec**：只写 ADDED/MODIFIED/REMOVED，archive 时合并回主 spec，变更文件夹留审计 |
| **BMAD Method** | PRD/UX/Architecture → Stories → Dev → QA，多角色 Agent | 仓库内规划产物 + repo context | **三档 flow**（Full Method / Quick Dev / BMad Loop）；每个 epic 结束复盘并回写 repo context |
| **Tessl** | spec 为源 → `tessl build` 生成代码 | **Spec Registry**（万级库文档，"agent 的 npm"） | 1:1 spec↔文件映射；用真实库文档防 API 幻觉 |
| **轻量派** | 只写一页 spec，不跑全流程 | 无 | "最小必要严谨度"：只消除歧义，不做仪式 |

---

## 3. 分层框架：SDD 不是一个东西

Thoughtworks 的 Birgitta Böckeler 实测 Kiro / Spec Kit / Tessl 后给出三层划分，这个框架是本次调研最重要的收获：

| 层级 | 含义 | 实际情况 |
|---|---|---|
| **Spec-first** | 先写 spec 再让 AI 写码，任务结束就不管 | 几乎所有工具都属于这一层 |
| **Spec-anchored** | spec 长期保留，用于该功能的后续演进 | 只有 Tessl 明确追求；Spec Kit 声称但实际是 per-change |
| **Spec-as-source** | spec 是主文件，人只改 spec（`// GENERATED FROM SPEC - DO NOT EDIT`） | 只有 Tessl 在试 |

另一个关键区分：**spec ≠ 记忆库**。

- spec 只对"新增/修改这块功能"的任务有效
- 记忆库（Kiro 叫 steering、Spec Kit 叫 constitution）对**每次会话**都有效
- 这条区分直接决定了架构基线该放在哪一层——它是 constitution，不是 spec

---

## 4. 六家共识（可直接采纳）

1. **入口必须有常驻原则层**，对每个变更都生效
2. **产物是落库的 markdown**，不是聊天记录：可追溯、可 review、可 diff
3. **任务粒度小到可独立验证**：不是"build authentication"，而是"create a user registration endpoint that validates email format"
4. **需求要可测**：EARS / GIVEN-WHEN-THEN 的价值不是格式，是逼你把"支持搜索"写成可判定的行为
5. **逐阶段人工 review**，而不是最后看 diff
6. **上下文要沉淀**：archive / retrospective 的产出回流成下一次起点

---

## 5. 分歧与取舍（本次调研的核心决策）

| 分歧 | A 派 | B 派 | 我们的取法 | 理由 |
|---|---|---|---|---|
| spec 存续期 | Spec Kit / OpenSpec：per-change，用完归档 | Tessl：per-feature 长期维护 | **取 delta** | 存量系统不能每次变更重写整份 spec，增量最现实 |
| 谁是主语 | Tessl：spec 是源，代码生成 | Spec Growth Engine：代码为主，spec 是可验证契约 | **spec-anchored，不碰 spec-as-source** | LLM 有非确定性（同一 spec 多次生成结果不同），叠加国产库方言与老栈版本锁定，风险不可控 |
| 是否所有变更走全套 | Spec Kit / Kiro：一条流程 | BMAD：三档 flow | **取分档** | 这是最该抄的一条，直接对冲"锤子砸核桃" |
| 靠什么强制 | Spec Kit：checklist 自检 | Kiro：hooks + CI | **取确定性门禁** | checklist 由 LLM 解释，没有 100% 保证 |
| 记忆库粒度 | 一份大宪法 | Kiro 六份 steering | **分文件 + 单一入口** | 按主题拆，但 SKILL.md 作为唯一入口 |

---

## 6. 批评意见与适用边界

### 6.1 实测反馈

- 用 Kiro 修一个**小 bug**，requirements 被扩写成 **4 个 user story、16 条验收标准**，其中包含"作为开发者，我希望转换函数优雅处理边界情况"这类无信息量表述——**用锤子砸核桃**
- 用 Spec Kit 做一个 3–5 点故事，产出大量 md，流程根本没走完
- 通用问题：spec 上线后失真、过度前置设计与"小步迭代"冲突、没有维护纪律的团队用了反而更慢

### 6.2 overkill 清单（多家一致）

- 一次性原型 / 演示
- 探索性开发（需求本身还不知道）
- 单文件修复 / 孤立 bug
- 一个人一次改完的任务
- 没有维护纪律的团队

### 6.3 结论

> 用能消除歧义的**最小严谨度**。SDD 适合跨会话、跨人、有合规或长期维护诉求的改动。

---

## 7. 场景验证：以"新产品立项调研"为例

用一个真实场景检验 SDD 是否满足——用户提供的《新产品立项调研方法论 Checklist》（五阶段：洞察 → 竞品 → 可行性 → 商业 → 验证 → 决策书）。

### 7.1 方向是反的

- 该 checklist 的终点是「**做什么定了没有**」
- SDD 的起点是「**做什么已经定了**」

### 7.2 逐阶段覆盖度

| 阶段 | 根本问题 | SDD 能否承载 | 原因 |
|---|---|---|---|
| 洞察 | 有人买吗 | ✗ | spec 描述系统行为，不是市场假设 |
| 竞品 | 凭什么赢 | ✗ | 功能矩阵、体验走查不是 spec |
| 可行性 | 做得出吗 | 部分 ✓ | 技术路径可落 design；资源估算不在范围 |
| 商业 | 赚得到吗 | ✗ | 财务模型不可被 TDD 验证 |
| MVP | 风险可控吗 | 部分 ✓，高危 | 探索性 + 一次性，正是 SDD 反对的场景 |
| 决策书 | Go/Pivot/No-Go | ✗ | 决策不是 spec |

**原生覆盖度约 1.5 / 6 → 结论：SDD 不能满足立项调研。**

### 7.3 但可反向借用四个机制

| 机制 | 改造点 |
|---|---|
| 假设可测化 | 把"关键结论：____"换成 PASS 判据 + FAIL 反例 |
| delta 而非重写 | 只更新受影响的假设，保留变更留痕 |
| 编号追溯 | `H ↔ E ↔ A` 双向可追溯 |
| 确定性门禁 | 每个 Go/No-Go 附证据清单与阈值 |

由此产出：**可验证版立项调研 Checklist**（17 个假设 + 证据分级 E1/E2/E3 + 状态机 + 门禁 + 决策书）。

### 7.4 分档结论

| 阶段 | 档位 |
|---|---|
| 立项调研 | L0（只用假设-证据-门禁，不接工程流程） |
| MVP | L1（一页 spec） |
| 立项后正式开发 | L2（delta spec 五件套） |
| 规模化迭代 | L2 常驻（spec-anchored） |

---

## 8. 落地设计

### 8.1 三档模型

| 档 | 触发条件 | 产物 | 篇幅上限 |
|---|---|---|---|
| L0 | 需求未定，验证"值不值得做" | 假设表 + 证据台账 + 门禁 + 决策书 | 整份模板 |
| L1 | 指标要验证，交付形态待定 | 一页 spec + ≤10 条 actions | ≈120 行 |
| L2 | 指标达标、确定演进、跨人跨会话 | proposal + delta + design + tasks + verify | 各自有上限 |
| 直接改 | 单文件修复、无接口变更 | 无 spec，只跑红线扫描 | — |

**四问定档**：①做什么是否已定？②是否要活过 3 个月？③是否有可自动化验收证据？④是否跨会话跨人？全 yes → L2；1、2 为 yes → L1；否则 L0 / 直接改。

### 8.2 编号追溯链

```
H（假设） → A（MVP 验收） → REQ（需求） → 任务 → verify 结论
                ↑                    ↓
             E（证据）           C（结论变更）
```

### 8.3 技能拆分（互相隔离）

按"使用时机"拆成三个独立技能，各自自包含、可单独压缩分发；接口用编号契约而非文件路径：

| 技能 | 职责 | 隔离边界 |
|---|---|---|
| `qianhai-discovery` | 立项调研：假设、证据、门禁、决策书 | 不写技术方案、不写代码、不做架构判断 |
| `qianhai-sdd` | 研发管理：L1 一页 spec、L2 delta spec、verify、archive | 不做市场与商业判断 |
| `qianhai-sdd-flow` | 全流程编排：定位当前位置、路由、交接契约、回退规则 | 不重复内容，只做编排；自带三份模板副本 |

隔离手段：每个技能自带所需模板副本；跨技能只传 `H/A/REQ/C` 编号与最小字段，不传文件路径。

---

## 9. 未决事项

| # | 事项 | 影响 |
|---|---|---|
| 1 | 是否引入 openspec 工具（或在基线内自建同等能力） | 影响 L2 的 delta 维护成本 |
| 2 | 轻量模式的具体形态（文章下篇未出） | 可能新增一档 L0.5 |
| 3 | 各档篇幅上限是否需要按团队规模调整 | 影响门禁松紧 |
| 4 | 团队是否接受"UNKNOWN 禁止出阶段"这类硬门禁 | 决定落地阻力 |

---

## 附：来源清单

**源文章**

- 架构师之路《企业级AI编程，最常用的3类开发流程，你们公司用的是哪一种？（第二讲/上）》 https://mp.weixin.qq.com/s/OFv5-AVltMFd6h_ixdh_9g

**流派与工具**

- Understanding Spec-Driven Development: Kiro, spec-kit, and Tessl（Böckeler，三层框架与实测批评） https://www.martinfowler.com/articles/exploring-gen-ai/sdd-3-tools.html
- Spec Kit Quickstart https://github.github.io/spec-kit/quickstart.html
- GitHub Blog：Spec-driven development with AI https://github.blog/ai-and-ml/generative-ai/spec-driven-development-with-ai-get-started-with-a-new-open-source-toolkit/
- spec-driven.md（constitution 的不可变原则） https://github.com/github/spec-kit
- Kiro Specs https://kiro.dev/docs/specs/
- Kiro Requirements-First（EARS 写法） https://kiro.dev/docs/specs/feature-specs/requirements-first/
- Kiro Steering https://kiro.dev/docs/steering/
- OpenSpec Quickstart https://openspec.dev/docs/quickstart
- OpenSpec Delta Specs 与 archive 合并规则 https://openspec.dev/docs/schemas/spec-driven
- BMAD Method https://bmadcodes.com/
- Tessl Registry https://tessl.io/blog/my-coding-agent-lied-to-me-and-i-have-the-screenshots/

**批评与边界**

- The hidden costs of spec-driven development https://hiddedesmet.com/the-hidden-costs-of-spec-driven-development
- When to Use Spec-Driven Development (and When It's Overkill) https://luismori.dev/article/when-to-use-spec-driven-development/
- Spec-Driven Development: what the hype doesn't tell you https://eventloopai.com/en/week/2026-W11/spec-driven-development-en/
- The Spec Growth Engine（代码为主、spec 为契约） https://arxiv.org/pdf/2606.27045v2
