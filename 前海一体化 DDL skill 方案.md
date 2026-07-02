# 前海一体化 DDL skill 方案

> 记录 `qianhai-ddl` 技能从需求到落地的完整推导过程。
> 关联产物：
> - 技能主文档：`/Users/laizebiao/Skills/qianhai-ddl/SKILL.md`
> - 参考资源：`/Users/laizebiao/Skills/qianhai-ddl/references/`（三份完整 SQL）

---

## 一、原始需求

来自用户的分次输入：

1. 参考 `/Users/laizebiao/Projects/Java/qhdata-application-platform-auto-deploy/resources/sql/shutu_create.sql_mysql`
2. 根据用户需求描述输出 MySQL 表结构
3. 根据 MySQL 版表结构生成达梦、人大金仓/PG 表结构；参考同目录下 `shutu_create.sql_dm.sql`、`shutu_create.sql_kingbase.sql_kingbase_bak`
4. 该技能还需要考虑未来接入更多数据库类型的准备，以覆盖更多使用场景
5. 用户未提出具体要求，默认生成 MySQL 数据结构
6. 可以提醒用户是否要生成更多数据库类型（达梦、人大金仓、PostgreSQL 等）
7. 关于参考文件的两种承载方式选择：
   - 方案 A：参考 SQL 与 SKILL 同目录，供模型按需读取
   - 方案 B：从参考 SQL 中提取关键实例内嵌进 SKILL.md

---

## 二、需求解读与目标定义

| 维度 | 目标 |
|---|---|
| 核心能力 | 依据自然语言需求，产出符合前海一体化项目规范的建表 DDL |
| 默认输出 | MySQL DDL（用户未明确指定数据库时） |
| 扩展输出 | 主动询问后按需生成 达梦 / 人大金仓 / PostgreSQL；预留 Oracle / TiDB / OceanBase / SQL Server / GaussDB 等 |
| 触发方式 | "使用前海一体化建表技能"、"生成建表 SQL"、"生成 DDL"、"生成达梦/金仓/PG 建表脚本" 等 |
| 可扩展性 | 新增方言时，尽量只改类型映射表 + 语法差异表 + 补一份参考 SQL，避免大改主体 |
| 存放位置 | `/Users/laizebiao/Skills/qianhai-ddl/`（沿用统一 skill 存放约定） |

---

## 三、参考语料评估

技能触发前先对三份参考 SQL 做体量与形态调研，用以决定"是否内嵌 / 如何检索"：

| 文件 | 大小 | 行数 | 主要特征 |
|---|---:|---:|---|
| `shutu_create.sql_mysql` | 170 KB | 2974 | 标准 MySQL 5.7 风格，`utf8mb4_unicode_ci`、`AUTO_INCREMENT`、`ENGINE=InnoDB`、`ON UPDATE CURRENT_TIMESTAMP` |
| `shutu_create.sql_dm.sql` | 233 KB | 4168 | 达梦标识符全大写双引号、`IDENTITY(1,1)`、`CLUSTER PRIMARY KEY`、`COMMENT ON`、`CHECK` |
| `shutu_create.sql_kingbase.sql_kingbase_bak` | 85 KB | 2529 | Kingbase 高度兼容 PG，`BIGSERIAL`、`SMALLINT`、`SET SCHEMA`、`CREATE INDEX` |
| **合计** | **~490 KB** | **~9671** | 单次全量塞入上下文不可行；需按需检索或精选内嵌 |

**结论**：
- 语料量级远超上下文承载能力，纯"方案 B（全部内嵌）"不可行
- 但少量精选片段可以内嵌，作为骨架托底
- 完整语料需外挂 + 检索式读取

---

## 四、承载方式的可行性分析（决策记录）

### 方案 A：外挂参考文件

| 维度 | 评估 |
|---|---|
| 准确性 | ⭐⭐⭐⭐⭐ 与项目现状同源 |
| 覆盖广度 | ⭐⭐⭐⭐⭐ 完整语料 |
| 上下文成本 | ⚠️ 触发时按需读取；总量可控 |
| 维护成本 | ⭐⭐⭐⭐⭐ 替换文件即可 |
| 可扩展性 | ⭐⭐⭐⭐⭐ 新方言追加新参考文件即可 |
| 可移植性 | ⚠️ 需连同 references/ 目录一起分发 |
| 单文件降级 | ❌ 不支持（若参考丢失技能失效） |

### 方案 B：精选实例内嵌

| 维度 | 评估 |
|---|---|
| 准确性 | ⭐⭐⭐⭐ 依赖精选质量 |
| 覆盖广度 | ⭐⭐⭐ 只覆盖高频场景 |
| 上下文成本 | ⭐⭐⭐⭐⭐ 常驻，无需读文件 |
| 维护成本 | ⚠️ 项目 SQL 更新后需手动同步 |
| 可扩展性 | ⚠️ 每加一种方言需手工添加样例 |
| 可移植性 | ⭐⭐⭐⭐⭐ 单文件即可分发 |
| 单文件降级 | ✅ 天然单文件 |

### 方案 C（推荐并采用）：混合方案

**"内嵌骨架 + 外挂全量参考"**

- SKILL.md 内嵌：
  - 命名 / 通用字段 / 索引 / 注释 规范
  - 每方言 1 张典型表的横向对照示例
  - 类型映射表（预留未来方言扩展列）
  - 语法差异表（预留未来方言扩展列）
  - 使用指引："遇到不确定的字段类型或语法，Read/Grep references/ 下对应方言文件"
- 外挂全量参考在 `references/`

**评估**：

| 维度 | 结果 |
|---|---|
| 准确性 | 高（骨架 + 全量托底） |
| 上下文成本 | 常驻部分 ~20 KB；不确定时才 Read/Grep 外挂文件 |
| 维护成本 | 低（骨架稳定；参考文件覆盖即可） |
| 可扩展性 | 强（映射表加列 + references 加文件） |
| 可移植性 | 中（需带 references/） |
| 单文件降级 | ✅ 若 references/ 缺失，仍可按骨架产出 |

最终采用方案 C。

---

## 五、技能架构设计

```
/Users/laizebiao/Skills/qianhai-ddl/
├── SKILL.md                                 # 主文档（内嵌骨架 + 检索指引）
└── references/                              # 全量参考语料（外挂）
    ├── shutu_create.sql_mysql
    ├── shutu_create.sql_dm.sql
    └── shutu_create.sql_kingbase.sql        # 已去掉 _kingbase_bak 后缀
```

### SKILL.md 分块结构

| 分块 | 作用 |
|---|---|
| frontmatter | `name`、`description`（含触发关键词） |
| 参考资源 | 表格化列出三份参考 SQL 的用途 + Grep 检索建议 |
| 触发条件 | 明示触发关键词与场景 |
| 默认行为 | **只生成 MySQL** + **主动追问扩展方言** |
| 执行流程 | 探测目录 → 收集需求（多轮）→ 生成 MySQL → 追问方言 → 按需扩展 |
| MySQL 规范 & 模板 | 命名、通用字段、索引、字符集 |
| DM 规范 & 模板 | 标识符大写、IDENTITY、CLUSTER PRIMARY KEY、COMMENT ON、CHECK |
| 金仓/PG 规范 & 模板 | SET SCHEMA、BIGSERIAL、SMALLINT、CREATE INDEX |
| 未来扩展新方言指引 | 询问版本 → 让用户补参考 → 依据映射表翻译 → 声明"人工复核" |
| 类型映射表 | 预留 Oracle / SQL Server / TiDB / OceanBase / GaussDB 列 |
| 语法差异表 | 同上预留 |
| 完整示例 | 同一张表在三方言下的横向对照 |
| 输出与写入原则 | 命名后缀统一 `<name>.sql_<dialect>` |
| 生成前确认清单 | 表 / 字段 / 主键 / 索引 / 追问方言 |
| 渐进式披露示例 | 4 个对话场景（未给需求 / 完整字段 / 勾选多方言 / 后续追加） |
| 参考文件维护建议 | 覆盖更新 / 新增方言参考的做法 |

---

## 六、方言语法关键差异归纳（推导依据）

从三份参考 SQL 提炼出以下差异，用来构成 SKILL.md 的"语法差异表"与各方言模板：

### 6.1 MySQL（基准）
- 反引号包裹标识符（可选）；小写
- `id BIGINT(20) NOT NULL AUTO_INCREMENT`
- 时间：`TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP`
- 索引：`KEY \`idx_...\` (col)` 表内
- 注释：字段行尾 `COMMENT '...'`；表尾 `COMMENT='...'`
- 字符集：`ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci`

### 6.2 达梦 DM
- Schema.表 全大写双引号：`"SCHEMA"."TABLE"`
- `IDENTITY(1,1)` 取代 `AUTO_INCREMENT`
- `CLUSTER PRIMARY KEY("ID")` 或普通 `PRIMARY KEY`
- 时间：`TIMESTAMP(0)`；无 `ON UPDATE`
- 注释：**分离**为 `COMMENT ON TABLE`、`COMMENT ON COLUMN`
- 索引：**表外** `CREATE OR REPLACE INDEX ... ON ... ("COL" ASC);`
- 无符号语义：追加 `CHECK("COL" >= 0)`
- 去掉 `ENGINE / CHARSET`

### 6.3 人大金仓 Kingbase / PostgreSQL
- `SET SCHEMA '<schema>';` 切换 Schema
- `id BIGSERIAL PRIMARY KEY` 取代 `AUTO_INCREMENT`
- 小整数 `TINYINT` → `SMALLINT`
- 时间：`TIMESTAMP`；无 `ON UPDATE`（需触发器或应用层）
- 长文本 `LONGTEXT` → `TEXT`
- 索引：**表外** `CREATE INDEX ... ON ... (col);`
- 去掉反引号、`ENGINE / CHARSET`

---

## 七、默认行为与扩展方言的交互设计

1. **默认路径**：仅输出 MySQL DDL，不做额外方言
2. **主动追问**：MySQL 产出后立即提问"是否需要 达梦 / 金仓 / PostgreSQL / 其他"，可用 `AskUserQuestion` 或明确文字
3. **按需追加**：用户勾选后，逐方言输出；未选择时以 MySQL 结束
4. **持续扩展**：用户后续可继续说"再加一份 PG 版本"，追加输出即可
5. **新方言处理**：无参考语料时，声明"以下是通用 <方言> 语法，请人工复核"，避免臆造

---

## 八、可扩展性策略（面向未来）

| 未来场景 | 只需改动 |
|---|---|
| 新增数据库方言（如 Oracle） | ① `references/` 追加 `shutu_create.sql_oracle.sql`；② 类型映射表加一列；③ 语法差异表加一列 |
| 参考语料更新 | 直接覆盖 `references/` 下对应文件；SKILL.md 不动 |
| 命名规范调整 | 只需改 SKILL.md 中"命名与约定汇总"分块 |
| 通用字段策略变化 | 只需改各方言模板中"通用时间"段 |
| 新增文件后缀约定 | 只需改"输出与写入原则"表格 |

---

## 九、验证方式（后续验证清单）

1. 输入"使用前海一体化建表技能，帮我建一张 xxx 表"→ 应先询问字段
2. 提供字段后 → 应只输出 MySQL DDL 并追问其他方言
3. 勾选 达梦 + 金仓 → 应分别输出两段代码
4. 追加"再生成 PG 版本"→ 应追加 PG 输出
5. 提出 Oracle 需求 → 应询问版本并提示提供参考或人工复核

---

## 十、结论

- 采用方案 C（混合方案）落地了 `qianhai-ddl` 技能
- 默认 MySQL、主动追问扩展方言，符合用户表达的"轻打扰、可扩展"预期
- 类型映射表 / 语法差异表 / 参考目录三处均预留未来方言扩展位
- 主 SKILL.md 支持在 references/ 缺失时降级到"内嵌骨架"独立运行
