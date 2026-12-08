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

## 大字段与主键/索引的方言限制（生成前必读）

> 大字段指 `TEXT`、`CLOB`、`BLOB`、`LONGTEXT`、`JSON` 等可能按大对象/行外存储的类型。
> **统一原则：主键使用短整型 `id`；不要把大字段放进主键或普通索引；含大字段的表必须先确认方言限制。**

### 方言对照

| 方言 | 含主键的表能否加大字段 | 大字段能否做主键/索引 | 关键限制 | 推荐做法 |
|---|---|---|---|---|
| MySQL / InnoDB | 可以 | 不能直接索引，需前缀 | 索引前缀 DYNAMIC/COMPRESSED 最大 3072 字节，COMPACT/REDUNDANT 最大 767 字节；LONGTEXT/BLOB 单列 <4GB，含大字段总行 <4GB | `id BIGINT` 主键；大字段作普通列；需要索引时加前缀长度 |
| 达梦 DM | **聚集主键不行；非聚集主键可以** | 不行（聚集索引不支持大字段） | 聚集主键 + 大字段报 `-3243`；`PK_WITH_CLUSTER` 可能让普通 `PRIMARY KEY` 自动变聚集；已有聚集主键不能删除，报 `-3210` | 含大字段的表显式使用 `CONSTRAINT PK_... NOT CLUSTER PRIMARY KEY("ID")`；存量聚集主键表只能重建 |
| 人大金仓 / PG | 可以 | LOB 列不能做主键/索引（金仓 MySQL 兼容模式）；原生 `TEXT` 可索引但不宜 | `TEXT/CLOB` 通过 TOAST 行外存储，堆表主键是独立唯一索引；大文本索引受 btree 键长限制 | `id BIGINT` 主键；大字段作普通列；避免对大文本建索引 |

### 达梦（DM）聚集主键规则（重点）

1. **聚集主键与大字段互斥**：`CLUSTER PRIMARY KEY` 表不能包含 `TEXT/CLOB/BLOB`，新增时报 `-3243: 表[...]中不能同时包含聚集 KEY 和大字段`；`TEXT` 也属于大字段，不要以为换成 `TEXT` 就能绕过。大字段通常也不能作为普通索引列，需要检索时应拆出独立的短编码/名称列。
   非聚集主键表按 ROWID 组织，主键查询走二级唯一索引；含大字段时优先保证可维护性，接受这一性能差异。
2. **普通 `PRIMARY KEY` 不代表非聚集**：达梦参数 `PK_WITH_CLUSTER` 控制缺省主键是否自动成为聚集主键（官方 FAQ 指出默认可能为 1，务必以实例为准）。建表前查询：
   ```sql
   SELECT * FROM V$DM_INI WHERE PARA_NAME = 'PK_WITH_CLUSTER';
   ```
   含大字段的表不要依赖该参数，直接显式写：
   ```sql
   CONSTRAINT "PK_<TABLE>" NOT CLUSTER PRIMARY KEY("ID")
   ```
3. **已有聚集主键不能直接改**：`DROP CLUSTER PRIMARY KEY` 语法不被所有版本支持；`DROP PRIMARY KEY` 会报 `-3210: 试图删除聚集主键`；聚集主键列也不能 `MODIFY/DROP`。
4. **存量聚集主键表新增大字段只能重建表**：按“新建普通主键表 → 复制数据 → 改表名”迁移；不要只输出 `ALTER TABLE ... ADD COLUMN TEXT`，否则执行必然失败。
5. **可选绕行方案**：达梦官方 FAQ 提到可先在另一列建聚集索引替代原聚集主键，再删除该聚集索引，使原主键转为非聚集，然后加大字段；该方案依赖版本与索引状态，必须实测后再用于生产。
6. **小文本替代**：如果只是短 JSON、短配置，可用 `VARCHAR(2000/4000/8000)` 避免重建；仍受页大小、行长度和字符集影响，不能长期承载大快照。

**达梦聚集主键表迁移模板**：

```sql
-- 1) 新建普通主键表（不要写 CLUSTER，也不要写 CLUSTERBTR）
CREATE TABLE "<SCHEMA>"."<TABLE>_V13" (
  "ID" BIGINT IDENTITY(1, 1) NOT NULL,
  -- ... 原字段 + 新大字段 TEXT
  "DATA_JSON" TEXT,
  CONSTRAINT "PK_<TABLE>_V13" NOT CLUSTER PRIMARY KEY("ID")
) STORAGE(ON "<TABLESPACE>");

-- 2) 复制数据（保留原 ID；不支持 IDENTITY_INSERT 时去掉 ID 列，确认无外部引用）
SET IDENTITY_INSERT "<SCHEMA>"."<TABLE>_V13" ON;
INSERT INTO "<SCHEMA>"."<TABLE>_V13" ("ID", <原字段...>)
SELECT "ID", <原字段...> FROM "<SCHEMA>"."<TABLE>";
SET IDENTITY_INSERT "<SCHEMA>"."<TABLE>_V13" OFF;

-- 3) 旧表改名备份，新表改名为正式表
ALTER TABLE "<SCHEMA>"."<TABLE>" RENAME TO "<TABLE>_BAK";
ALTER TABLE "<SCHEMA>"."<TABLE>_V13" RENAME TO "<TABLE>";

-- 4) 重建索引（临时加 _V13 后缀避免与备份表索引重名）、补注释
-- 5) 校验行数与业务功能后，再 DROP 备份表
```

- 复制必须使用**显式列清单**，不要 `INSERT INTO ... SELECT *`；源表新增字段时同步补充。
- 迁移前备份数据库；迁移后核对行数、ID、索引、注释与业务功能。

### MySQL / 人大金仓 / PostgreSQL 规则

- **MySQL InnoDB**：主键即聚集索引，但 `TEXT/BLOB/LONGTEXT` 允许与主键共存，值存储在溢出页，**不需要修改主键**；`ALTER TABLE ... ADD LONGTEXT` 可直接执行。对大字段建索引必须指定前缀，且不要把大字段设为主键。
- **人大金仓 / PostgreSQL**：堆表，主键是独立的唯一 B-tree 索引；`TEXT/CLOB` 与主键共存无冲突，大值由 TOAST 行外存储，`ALTER TABLE ... ADD TEXT` 可直接执行。金仓 MySQL 兼容模式下 `TEXT` 可能映射为 NCLOB/LOB，LOB 列本身不能做主键或索引列；独立 `id` 主键不受影响。原生 `TEXT` 虽可索引，但大文本应避免建索引。
- 金仓开发规范参考：OLTP 表必须有主键或唯一约束；单表列数建议不超过 80；外键列必须建索引。

**调研来源**：

- 达梦错误码 FAQ（-3243 与 `PK_WITH_CLUSTER`）：https://eco.dameng.com/document/dm/zh-cn/faq/faq-errorcode
- 达梦 SQL 语法 FAQ（聚集索引转非聚集的绕行方案、`NOT CLUSTER PRIMARY KEY`）：https://eco.dameng.com/document/dm/zh-cn/faq/faq-sql-gramm.html
- 达梦管理表（聚集主键/聚集索引定义）：https://eco.dameng.com/document/dm/zh-cn/pm/management-table
- 达梦聚集主键与大字段案例：https://www.modb.pro/db/34699 、https://www.modb.pro/db/34709
- MySQL InnoDB Limits：https://dev.mysql.com/doc/refman/8.0/en/innodb-limits.html
- MySQL Externally Stored Fields in InnoDB：https://dev.mysql.com/blog-archive/externally-stored-fields-in-innodb/
- MySQL Column Indexes（TEXT/BLOB 前缀索引）：https://dev.mysql.com/doc/refman/8.4/en/column-indexes.html
- 金仓数据库限制（TOAST/堆页）：https://help.kingbase.com.cn/v8/admin/reference/ref-database-parameter/appendixes/database_limits.html
- 金仓 TextField/LOB 限制：https://help.kingbase.com.cn/v9.3.11/PDF/KingbaseES%E5%AE%A2%E6%88%B7%E7%AB%AF%E7%BC%96%E7%A8%8B%E5%BC%80%E5%8F%91%E6%A1%86%E6%9E%B6-Django.pdf
- 金仓数据库开发规范：https://help.kingbase.com.cn/v9.3.11/development/application-develop-guide/development_specifications.html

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
- **主键关键字**：
  - 无大字段：可使用 `CLUSTER PRIMARY KEY("ID")`；
  - **含 `TEXT/CLOB/BLOB` 等大字段：必须显式使用 `CONSTRAINT "PK_<TABLE>" NOT CLUSTER PRIMARY KEY("ID")`，禁止 `CLUSTER PRIMARY KEY`，也不要依赖普通 `PRIMARY KEY` 的默认行为（受 `PK_WITH_CLUSTER` 影响）**；
  - 存量聚集主键表要加大字段时，不能直接 `ALTER TABLE ... ADD COLUMN TEXT`，必须输出“新建普通主键表 → 复制 → 改名”的重建迁移脚本，详见前文“大字段与主键/索引的方言限制”。
- **时间类型**：`TIMESTAMP(0)`，去掉 `DEFAULT CURRENT_TIMESTAMP` 与 `ON UPDATE`（DM 由业务/触发器控制）
- **注释拆分**：不能内联 COMMENT，需要在建表后逐行 `COMMENT ON TABLE ...` / `COMMENT ON COLUMN ...`
- **CHECK 非负约束**：对无符号语义字段追加 `CHECK("字段" >= 0)`
- **无 ENGINE / CHARSET**：整条 `ENGINE=InnoDB ... COMMENT=...` 尾巴全部删除
- **索引**：`CREATE OR REPLACE INDEX "SCHEMA"."IDX_NAME" ON "SCHEMA"."TABLE"("COL" ASC);`
- **文本类型**：`longtext` → `TEXT`；`tinyint` → `TINYINT`；`int(11)` → `INT`。注意：达梦 `TEXT` 属于大字段，不能与聚集主键共存

**DM 模板**：

```sql
CREATE TABLE "<SCHEMA>"."<TABLE_NAME>"
(
"ID" BIGINT IDENTITY(1, 1) NOT NULL,
"<FIELD>" <TYPE> [DEFAULT <val>] [NOT NULL],
"CREATED_AT" TIMESTAMP(0) NOT NULL,
"UPDATED_AT" TIMESTAMP(0),
"DELETED_AT" TIMESTAMP(0),
-- 无大字段：CLUSTER PRIMARY KEY("ID")
-- 含大字段：CONSTRAINT "PK_<TABLE_NAME>" NOT CLUSTER PRIMARY KEY("ID")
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

> **大字段提示**：达梦 `TEXT/CLOB/BLOB` 属于大字段，不能与聚集主键共存；MySQL `LONGTEXT/BLOB` 可与非大字段主键共存但索引需前缀；金仓/PG `TEXT` 通过 TOAST 存储，避免对大文本建索引。详见前文“大字段与主键/索引的方言限制”。

## 语法差异对照表

| 主题 | MySQL | 达梦 (DM) | 金仓 / PG | Oracle | SQL Server |
|---|---|---|---|---|---|
| Schema 切换 | `use <db>;` | `"SCHEMA"."TABLE"` 全限定 | `SET SCHEMA '<schema>';` | `<schema>.<table>` | `USE <db>;` + `<schema>.<table>` |
| 标识符引用 | `` `name` ``（反引号，可选） | `"NAME"`（双引号，必须大写） | `name`（小写默认）/ `"Name"` | `"NAME"` | `[name]` |
| 自增策略 | `AUTO_INCREMENT` | `IDENTITY(1,1)` | `BIGSERIAL` / `IDENTITY` | `SEQUENCE + TRIGGER` | `IDENTITY(1,1)` |
| 主键 | `PRIMARY KEY (id)` | `CLUSTER PRIMARY KEY("ID")`；含大字段用 `NOT CLUSTER PRIMARY KEY("ID")` | `id BIGSERIAL PRIMARY KEY` | `CONSTRAINT PK_<t> PRIMARY KEY (id)` | `PRIMARY KEY (id)` |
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
- [ ] 是否包含 `TEXT/CLOB/BLOB/LONGTEXT/JSON` 等大字段
- [ ] 达梦含大字段时，主键是否显式使用 `NOT CLUSTER PRIMARY KEY`（或确认 `PK_WITH_CLUSTER=0`）
- [ ] 达梦存量聚集主键表需要大字段时，是否输出“新建表 → 复制 → 改名”的重建迁移脚本
- [ ] MySQL / 金仓的大字段是否仅作为普通列，索引是否避免或使用前缀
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
