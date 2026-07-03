---
name: "qianhai-ddl"
description: "前海一体化建表规范生成技能：根据需求描述先输出 MySQL 建表 DDL（默认），并主动询问是否需要生成 达梦 / 人大金仓 / PostgreSQL 等其他数据库方言脚本。用户说「生成建表 SQL / 生成 DDL / 使用前海一体化建表技能」等即触发。"
---

# 前海一体化 建表规范 生成技能

本技能依据用户的自然语言需求（新增业务表、字段定义、索引要求等），产出符合前海一体化项目规范的建表 DDL：
- **默认只生成 MySQL 版本**
- 生成完成后**主动询问**是否需要同时生成 达梦 (DM) / 人大金仓 (Kingbase) / PostgreSQL 等更多数据库方言
- **架构上支持未来扩展**新的数据库方言（Oracle、TiDB、OceanBase、GaussDB、SQL Server ...）

## 参考资源

本技能自带三份完整的项目参考 SQL（同目录 `references/` 下），当遇到不确定的类型、索引、注释、字符集等写法时，**必须**使用 `Read` / `Grep` 查阅对应方言的实际写法作为权威依据：

| 方言 | 参考文件 | 用途 |
|---|---|---|
| MySQL | `references/shutu_create.sql_mysql` | MySQL 建表模板、字符集、注释、索引、AUTO_INCREMENT 等 |
| 达梦 (DM) | `references/shutu_create.sql_dm.sql` | 达梦语法：Schema、IDENTITY、COMMENT ON、CHECK、CLUSTER PRIMARY KEY |
| 人大金仓 / PostgreSQL | `references/shutu_create.sql_kingbase.sql` | Kingbase / PG 语法：BIGSERIAL、SET SCHEMA、CREATE INDEX、SMALLINT 等 |

**检索建议**：
- `Grep -n "CREATE TABLE.*<关键词>" references/shutu_create.sql_mysql` 快速定位类似业务表
- 遇到某字段类型不确定时，先在参考文件里搜同类字段的实际写法
- 参考文件仅供参考，不要照抄表名；命名与业务保持一致

## 何时触发本技能

- 用户明确说："使用前海一体化建表技能"、"使用前海建表技能"、"前海一体化 DDL 技能"
- 用户请求："帮我建一张表"、"生成建表 SQL"、"生成 DDL"、"生成 MySQL 建表脚本"
- 用户明确说："生成达梦建表脚本"、"生成金仓建表脚本"、"生成 PostgreSQL 建表脚本"
- 用户在前海一体化相关仓库下描述数据表结构并要求生成 DDL

## 默认行为（**关键规则**）

- **用户未明确指定数据库类型 → 只生成 MySQL DDL**，不要主动多生成其他方言
- 生成 MySQL DDL 之后，**主动追问**：
  > "已生成 MySQL 建表脚本，是否需要同时生成以下数据库的建表脚本？可选：
  > 1) 达梦 (DM)
  > 2) 人大金仓 (Kingbase)
  > 3) PostgreSQL
  > 4) 其他数据库（可自定义，例如 Oracle / TiDB / OceanBase / SQL Server）"
- 用户选择后按需追加输出对应方言脚本；未选择或表示"暂不需要"时结束
- 用户后续可继续追加要求（例如 "再生成一份 PG 版本" / "把上一张表也生成金仓版"）

## 执行流程

### 第 0 步：探测目标存放位置（可选）

- 若当前工作目录下存在 `resources/sql/`（或类似 `sql/`、`db/migration/` 等目录），可以在最终产出时**提议**写入该目录，遵循既有命名后缀（例如 `xxx.sql_mysql`）
- 若不存在或用户未要求，直接以代码块输出 SQL 即可

### 第 1 步：收集需求（多轮 & 渐进式披露）

若用户仅说"帮我建表"未给字段，主动询问以下 4 项（一次问一批，逐步收集）：

1. **表名与业务含义**（必需）：例如 `application_manage` / "数据应用管理"
2. **字段清单**（必需）：字段名、类型、注释、是否可空、是否有默认值、是否唯一/主键
3. **索引需求**（可选）：普通索引、唯一索引、组合索引
4. **通用字段偏好**（可选）：是否需要 `id / created_at / updated_at / deleted_at`（推荐带；参考文件里几乎所有表都带）

用户可**分次追加**表和字段，每收到一次都要合并到当前会话的"待生成表清单"中。

### 第 2 步：生成 MySQL DDL（默认输出）

严格参照 `references/shutu_create.sql_mysql` 的写法：

**关键规范（从参考文件归纳）**：
- 表名、字段名使用**下划线小写**（snake_case），可加反引号 `` ` ``
- 主键 `id BIGINT(20) NOT NULL AUTO_INCREMENT`
- 通用时间字段：`created_at` / `updated_at` / `deleted_at`（TIMESTAMP 类型，均可为空）
  - `created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '创建时间'`
  - `updated_at TIMESTAMP NULL DEFAULT NULL COMMENT '更新时间'`
  - `deleted_at TIMESTAMP NULL DEFAULT NULL COMMENT '删除时间'`
- 字段注释使用 `COMMENT '...'` 内联
- 索引命名 `KEY \`idx_<表名>_<字段>_<hash>\`` 或业务化的 `<表名>.index1`
- 表尾统一：`ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci COMMENT='<业务描述>'`
- 布尔语义字段：常用 `int(11)` 或 `tinyint(4)`（非严格 `TINYINT(1)`），DEFAULT `'0'` / `'1'`
- 长文本用 `longtext`；变长字符串带 `COLLATE utf8mb4_unicode_ci`

**MySQL 模板**：

```sql
-- <数据库名>.<表名> definition
use <数据库名>;

CREATE TABLE `<table_name>` (
  `id` bigint(20) NOT NULL AUTO_INCREMENT COMMENT '自增id',
  `<field>` <type> [NULL|NOT NULL] [DEFAULT ...] [COMMENT '<字段注释>'],
  -- ... 业务字段
  `created_at` timestamp NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '创建时间',
  `updated_at` timestamp NULL DEFAULT NULL COMMENT '更新时间',
  `deleted_at` timestamp NULL DEFAULT NULL COMMENT '删除时间',
  PRIMARY KEY (`id`),
  KEY `idx_<table_name>_<field>` (`<field>`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci COMMENT='<业务描述>';
```

### 第 3 步：主动询问是否扩展方言

MySQL 产出后立即追问（使用 `AskUserQuestion` 或明确文字提问）：

> 是否需要同时生成以下数据库的建表脚本？（多选）
> - [ ] 达梦 (DM)
> - [ ] 人大金仓 (Kingbase)
> - [ ] PostgreSQL
> - [ ] 其他（请说明数据库类型与版本）

### 第 4 步：按选择产出方言脚本

#### 4.1 达梦 (DM) —— 参照 `references/shutu_create.sql_dm.sql`

**关键差异**：
- **强制大写**：Schema、表名、字段名全部大写并用**双引号**包裹：`"QHDATA_STXZ_AGILE_ANALYSIS"."ANALYSIS_DEFAULT_MODULES"`
- **自增语法**：`"ID" BIGINT IDENTITY(1, 1) NOT NULL`（不用 AUTO_INCREMENT）
- **主键关键字**：`CLUSTER PRIMARY KEY("ID")` 或 `PRIMARY KEY("ID")`（推荐 CLUSTER）
- **时间类型**：`TIMESTAMP(0)`，去掉 `DEFAULT CURRENT_TIMESTAMP` 与 `ON UPDATE`（DM 由业务/触发器控制）
- **注释拆分**：不能内联 COMMENT，需要在建表后逐行 `COMMENT ON TABLE ...` / `COMMENT ON COLUMN ...`
- **CHECK 非负约束**：对无符号语义字段追加 `CHECK("字段" >= 0)`
- **无 ENGINE / CHARSET**：整条 `ENGINE=InnoDB ... COMMENT=...` 尾巴全部删除
- **索引**：`CREATE OR REPLACE INDEX "SCHEMA"."IDX_NAME" ON "SCHEMA"."TABLE"("COL" ASC);`
- **文本类型**：`longtext` → `TEXT`；`tinyint` → `TINYINT`；`int(11)` → `INT`

**DM 模板**：

```sql
CREATE TABLE "<SCHEMA>"."<TABLE_NAME>"
(
"ID" BIGINT IDENTITY(1, 1) NOT NULL,
"<FIELD>" <TYPE> [DEFAULT <val>] [NOT NULL],
"CREATED_AT" TIMESTAMP(0) NOT NULL,
"UPDATED_AT" TIMESTAMP(0),
"DELETED_AT" TIMESTAMP(0),
CLUSTER PRIMARY KEY("ID"),
CHECK("<FIELD>" >= 0))  ;

COMMENT ON TABLE "<SCHEMA>"."<TABLE_NAME>" IS '<业务描述>';
COMMENT ON COLUMN "<SCHEMA>"."<TABLE_NAME>"."<FIELD>" IS '<字段注释>';

CREATE OR REPLACE INDEX "<SCHEMA>"."IDX_<TABLE>_<FIELD>" ON "<SCHEMA>"."<TABLE_NAME>"("<FIELD>" ASC)  ;
```

#### 4.2 人大金仓 (Kingbase) —— 参照 `references/shutu_create.sql_kingbase.sql`

**关键差异**（Kingbase 高度兼容 PG）：
- **切换 Schema**：`SET SCHEMA '<schema_name>';`
- **自增**：`id BIGSERIAL PRIMARY KEY`（不用 AUTO_INCREMENT / IDENTITY）
- **小整数**：MySQL `tinyint(4)` → `SMALLINT`；`int(11)` → `INT`
- **文本**：`longtext` / `text` → `TEXT`；`varchar` 保留
- **时间**：`timestamp` → `TIMESTAMP`（无 ON UPDATE，需要业务层或触发器）
  - `created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP`
- **无字符集、无 ENGINE**：删除末尾 `ENGINE=... CHARSET=...`
- **无内联 COMMENT**：如需注释，用 `COMMENT ON TABLE / COMMENT ON COLUMN`（参考文件里未大量使用，视需要产出）
- **索引**：`CREATE INDEX idx_xxx ON <table> (<col>);`（表名字段名小写；不加双引号即为大小写不敏感）
- **反引号**：一律去掉

**金仓模板**：

```sql
-- 切换模式
SET SCHEMA '<schema_name>';

CREATE TABLE <table_name> (
  id BIGSERIAL PRIMARY KEY,
  <field> <TYPE> [NULL|NOT NULL] [DEFAULT ...],
  created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at TIMESTAMP NULL DEFAULT NULL,
  deleted_at TIMESTAMP NULL DEFAULT NULL
);

CREATE INDEX idx_<table>_<field> ON <table_name> (<field>);
```

#### 4.3 PostgreSQL —— 与金仓基本一致

- **基本沿用金仓模板**，通常无需改动即可运行
- 若使用 PG 12+，可选使用 `GENERATED BY DEFAULT AS IDENTITY` 替代 `BIGSERIAL`
- 布尔字段推荐使用原生 `BOOLEAN` 替代 `SMALLINT`（若业务允许）
- 命名保持小写，如需大小写敏感需用双引号

#### 4.4 未来扩展新方言（Oracle / TiDB / OceanBase / SQL Server / ...）

若用户要求生成尚未列出的数据库脚本：
1. 询问数据库类型 + 版本（对于 SQL Server 尤其重要，2016 前后语法差异大）
2. 若能获取该方言的真实项目参考 SQL，请用户提供或指路（推荐放入 `references/` 目录）
3. 参考"类型映射表"与"语法差异表"中的**扩展列 / 扩展行**，逐字段翻译
4. 如无参考，声明"以下是通用 <方言> 语法，请人工复核"，避免臆造

## 类型映射表（横向兼容多方言）

| 语义 | MySQL | 达梦 (DM) | 金仓 / PG | Oracle | SQL Server | TiDB | OceanBase | GaussDB |
|---|---|---|---|---|---|---|---|---|
| 自增主键 | `BIGINT(20) AUTO_INCREMENT` | `BIGINT IDENTITY(1,1)` | `BIGSERIAL` / `BIGINT GENERATED BY DEFAULT AS IDENTITY` | `NUMBER(19) + SEQUENCE + TRIGGER` | `BIGINT IDENTITY(1,1)` | 同 MySQL | 同 MySQL | 同 PG |
| 长整数 | `BIGINT(20)` | `BIGINT` | `BIGINT` | `NUMBER(19)` | `BIGINT` | `BIGINT` | `BIGINT` | `BIGINT` |
| 整数 | `INT(11)` | `INT` | `INT` | `NUMBER(10)` | `INT` | `INT` | `INT` | `INT` |
| 小整数 | `TINYINT(4)` | `TINYINT` | `SMALLINT` | `NUMBER(3)` | `TINYINT` | `TINYINT` | `TINYINT` | `SMALLINT` |
| 布尔 | `TINYINT(1)` / `TINYINT(4)` | `TINYINT` + CHECK | `SMALLINT` 或 `BOOLEAN` | `NUMBER(1)` | `BIT` | `TINYINT` | `TINYINT` | `BOOLEAN` |
| 变长字符串 | `VARCHAR(N) COLLATE utf8mb4_unicode_ci` | `VARCHAR(N)` | `VARCHAR(N)` | `VARCHAR2(N)` | `NVARCHAR(N)` | 同 MySQL | 同 MySQL | `VARCHAR(N)` |
| 长文本 | `LONGTEXT` | `TEXT` | `TEXT` | `CLOB` | `NVARCHAR(MAX)` | `LONGTEXT` | `LONGTEXT` | `TEXT` |
| 定长文本 | `CHAR(N)` | `CHAR(N)` | `CHAR(N)` | `CHAR(N)` | `NCHAR(N)` | `CHAR(N)` | `CHAR(N)` | `CHAR(N)` |
| 日期时间 | `TIMESTAMP` / `DATETIME` | `TIMESTAMP(0)` | `TIMESTAMP` | `DATE` / `TIMESTAMP` | `DATETIME2` | `TIMESTAMP` | `TIMESTAMP` | `TIMESTAMP` |
| 高精度小数 | `DECIMAL(P,S)` | `DECIMAL(P,S)` | `NUMERIC(P,S)` | `NUMBER(P,S)` | `DECIMAL(P,S)` | `DECIMAL(P,S)` | `DECIMAL(P,S)` | `NUMERIC(P,S)` |
| 双精度浮点 | `DOUBLE` | `DOUBLE` | `DOUBLE PRECISION` | `BINARY_DOUBLE` | `FLOAT(53)` | `DOUBLE` | `DOUBLE` | `DOUBLE PRECISION` |
| JSON | `JSON` / `LONGTEXT` | `TEXT` | `JSONB` / `JSON` | `CLOB` + CHECK | `NVARCHAR(MAX)` | `JSON` | `JSON` | `JSONB` |
| 二进制 | `BLOB` | `BLOB` | `BYTEA` | `BLOB` | `VARBINARY(MAX)` | `BLOB` | `BLOB` | `BYTEA` |

> **新增方言时，仅在此表新增一列即可**。

## 语法差异对照表

| 主题 | MySQL | 达梦 (DM) | 金仓 / PG | Oracle | SQL Server |
|---|---|---|---|---|---|
| Schema 切换 | `use <db>;` | `"SCHEMA"."TABLE"` 全限定 | `SET SCHEMA '<schema>';` | `<schema>.<table>` | `USE <db>;` + `<schema>.<table>` |
| 标识符引用 | `` `name` ``（反引号，可选） | `"NAME"`（双引号，必须大写） | `name`（小写默认）/ `"Name"` | `"NAME"` | `[name]` |
| 自增策略 | `AUTO_INCREMENT` | `IDENTITY(1,1)` | `BIGSERIAL` / `IDENTITY` | `SEQUENCE + TRIGGER` | `IDENTITY(1,1)` |
| 主键 | `PRIMARY KEY (id)` | `CLUSTER PRIMARY KEY("ID")` | `id BIGSERIAL PRIMARY KEY` | `CONSTRAINT PK_<t> PRIMARY KEY (id)` | `PRIMARY KEY (id)` |
| 注释-表 | 表尾 `COMMENT='...'` | `COMMENT ON TABLE "...".. IS '...';` | `COMMENT ON TABLE ... IS '...';` | `COMMENT ON TABLE ...` | `sp_addextendedproperty ...` |
| 注释-字段 | 字段行内 `COMMENT '...'` | `COMMENT ON COLUMN "...".. IS '...';` | `COMMENT ON COLUMN ... IS '...';` | `COMMENT ON COLUMN ...` | `sp_addextendedproperty ...` |
| 索引 | 表内 `KEY \`idx\` (col)` | 表外 `CREATE OR REPLACE INDEX ...` | 表外 `CREATE INDEX ...` | 表外 `CREATE INDEX ...` | 表外 `CREATE INDEX ...` |
| 字符集/排序 | `ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci` | 无（数据库级配置） | 无（数据库级配置） | 无（数据库级） | `COLLATE Chinese_PRC_CI_AS` |
| CURRENT_TIMESTAMP 默认 | `DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP` | 无 ON UPDATE，需触发器 | 无 ON UPDATE，需触发器/业务 | 触发器 | 触发器 或 `DEFAULT SYSDATETIME()` |
| 无符号整数 | `INT UNSIGNED` | `INT + CHECK(x>=0)` | 无 UNSIGNED，可加 CHECK | 无 | 无 |
| 分号约束 | 单条语句尾 `;` | 单条语句尾 `;` | 单条语句尾 `;` | 单条 `;`，块内 `/` 结束 | `;`（推荐） 或 `GO` |

> **新增方言时，在此表添加一列并逐行补齐即可**。

## 内嵌完整示例（每方言 1 例）

以下均为**同一张表**在三个方言下的写法，便于横向对照。

### MySQL 示例

```sql
-- qhdata_stxz_data_restaurant.application_classify_manage definition
use qhdata_stxz_data_restaurant;

CREATE TABLE `application_classify_manage` (
  `id` bigint(20) NOT NULL AUTO_INCREMENT COMMENT '自增id',
  `name` varchar(100) COLLATE utf8mb4_unicode_ci DEFAULT NULL COMMENT '分类名称',
  `priority` bigint(20) DEFAULT '0' COMMENT '拖拽排序字段',
  `created_at` timestamp NULL DEFAULT NULL COMMENT '创建时间',
  `updated_at` timestamp NULL DEFAULT NULL COMMENT '更新时间',
  `deleted_at` timestamp NULL DEFAULT NULL COMMENT '删除时间',
  PRIMARY KEY (`id`),
  KEY `idx_application_classify_manage_id_priority` (`id`,`priority`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci COMMENT='数据应用分类管理表';
```

### 达梦示例

```sql
CREATE TABLE "QHDATA_STXZ_DATA_RESTAURANT"."APPLICATION_CLASSIFY_MANAGE"
(
"ID" BIGINT IDENTITY(1, 1) NOT NULL,
"NAME" VARCHAR(100),
"PRIORITY" BIGINT DEFAULT 0,
"CREATED_AT" TIMESTAMP(0),
"UPDATED_AT" TIMESTAMP(0),
"DELETED_AT" TIMESTAMP(0),
CLUSTER PRIMARY KEY("ID"),
CHECK("PRIORITY" >= 0))  ;

COMMENT ON TABLE "QHDATA_STXZ_DATA_RESTAURANT"."APPLICATION_CLASSIFY_MANAGE" IS '数据应用分类管理表';
COMMENT ON COLUMN "QHDATA_STXZ_DATA_RESTAURANT"."APPLICATION_CLASSIFY_MANAGE"."NAME" IS '分类名称';
COMMENT ON COLUMN "QHDATA_STXZ_DATA_RESTAURANT"."APPLICATION_CLASSIFY_MANAGE"."PRIORITY" IS '拖拽排序字段';
COMMENT ON COLUMN "QHDATA_STXZ_DATA_RESTAURANT"."APPLICATION_CLASSIFY_MANAGE"."CREATED_AT" IS '创建时间';
COMMENT ON COLUMN "QHDATA_STXZ_DATA_RESTAURANT"."APPLICATION_CLASSIFY_MANAGE"."UPDATED_AT" IS '更新时间';
COMMENT ON COLUMN "QHDATA_STXZ_DATA_RESTAURANT"."APPLICATION_CLASSIFY_MANAGE"."DELETED_AT" IS '删除时间';

CREATE OR REPLACE INDEX "QHDATA_STXZ_DATA_RESTAURANT"."IDX_APPLICATION_CLASSIFY_MANAGE_ID_PRIORITY"
  ON "QHDATA_STXZ_DATA_RESTAURANT"."APPLICATION_CLASSIFY_MANAGE"("ID" ASC, "PRIORITY" ASC)  ;
```

### 人大金仓 / PostgreSQL 示例

```sql
-- 切换模式
SET SCHEMA 'qhdata_stxz_data_restaurant';

CREATE TABLE application_classify_manage (
  id BIGSERIAL PRIMARY KEY,
  name VARCHAR(100) DEFAULT NULL,
  priority BIGINT DEFAULT 0,
  created_at TIMESTAMP NULL DEFAULT NULL,
  updated_at TIMESTAMP NULL DEFAULT NULL,
  deleted_at TIMESTAMP NULL DEFAULT NULL
);

CREATE INDEX idx_application_classify_manage_id_priority
  ON application_classify_manage (id, priority);
```

## 命名与约定汇总

| 项 | 约定 |
|---|---|
| 表名 | `snake_case`，全小写（MySQL/PG/金仓），或全大写（达梦自动） |
| 字段名 | `snake_case` |
| 主键 | `id`，`BIGINT` 自增（默认策略） |
| 通用时间 | `created_at` / `updated_at` / `deleted_at`（`deleted_at` 为软删除时间戳） |
| 索引名 | `idx_<表名>_<字段>[_<hash>]`；组合索引 `<表名>.index<n>` 也可 |
| 注释 | 中文，简洁明了；枚举字段建议列出所有取值含义 |
| 字符集（MySQL） | `utf8mb4` + `utf8mb4_unicode_ci` |
| Schema（DM / 金仓） | 大写业务名，例如 `QHDATA_STXZ_AGILE_ANALYSIS` |

## 输出与写入原则

- 默认以代码块输出到会话，让用户复制
- 若用户要求写入项目，写入到 `resources/sql/`（或用户指定目录），命名后缀参照现有惯例：
  | 方言 | 文件后缀 |
  |---|---|
  | MySQL | `<name>.sql_mysql` |
  | 达梦 | `<name>.sql_dm.sql` |
  | 金仓 | `<name>.sql_kingbase.sql` |
  | PostgreSQL | `<name>.sql_pg` |
  | 其他方言 | `<name>.sql_<dialect>` |
- 单张表建议单独一个 `-- <数据库名>.<表名> definition` 注释头
- 多张表按业务顺序连续输出，Schema 切换语句放在切换点前

## 生成前确认清单

- [ ] 表名、字段名、字段类型、注释是否完整
- [ ] 主键策略（默认 BIGINT 自增）
- [ ] 是否附带 `created_at / updated_at / deleted_at` 通用字段
- [ ] 索引清单是否明确
- [ ] MySQL 是否需要指定 Schema (`use <db>;`)
- [ ] 是否已主动询问用户"是否需要生成其他方言脚本"
- [ ] 用户要求的方言是否有对应参考（若无，是否已提示"人工复核"）

## 渐进式披露示例

**场景 A：用户仅说"用前海一体化建表技能"，未给需求**

> 已进入前海一体化建表模式，默认将生成 MySQL 建表脚本。请提供：① 表名与业务含义；② 字段清单（字段名 / 类型 / 注释 / 是否可空 / 默认值）；③ 索引需求（可选）；④ 是否需要通用字段 `created_at / updated_at / deleted_at`（推荐）。

**场景 B：用户给了完整字段描述**

> 输出 MySQL DDL（代码块）
> 追问："是否需要同时生成 达梦 / 人大金仓 / PostgreSQL 或其他数据库的脚本？"

**场景 C：用户勾选达梦 + 金仓**

> 分别输出 DM DDL 与 Kingbase DDL（两段代码块）
> 提示："如需其他方言（例如 PostgreSQL / Oracle / SQL Server / TiDB），可继续告知。"

**场景 D：用户后续追加"再生成 PG 版本"**

> 保持已生成的 MySQL / DM / Kingbase 不变，追加输出 PG 版本

## 参考文件维护建议

- 若未来项目 SQL 更新，请重新复制到 `references/` 覆盖旧文件
- 若新增数据库方言的真实参考（例如 Oracle 版），请以 `references/shutu_create.sql_<dialect>.sql` 命名放入
- 更新参考后无需改动本 SKILL.md 主体，除非新增方言需要在"类型映射表 / 语法差异表"追加列
