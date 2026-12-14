# 国产库可移植性约束

适用：A 轨与 B 轨。约束来源为《架构规范基线》§1.3。

## 1. 选型原则

**可移植性优先于版本新度。** 数据库版本由国产库兼容矩阵反推，不由 MariaDB 的新度决定。

## 2. 驱动前置校验（选型前必须实测）

必须记录「PHP 版本 × CPU 架构（amd64 / arm64）× 国产库版本」的驱动可用性矩阵。

已知风险（来自本仓历史教训）：

- 达梦驱动需从官方安装包按架构提取扩展文件，不可跨架构混用。
- 崖山在部分 PHP 版本上仅 arm64 可用，amd64 因驱动不匹配不可用。
- 低版本 PHP 可能缺少对应驱动文件，不可复用相邻版本的驱动配置。

**A 轨 PHP 版本 = min(Laravel 13 要求, 国产库驱动支持的最高版本)。**

## 3. SQL 禁用清单与替代写法

| 禁用 | 原因 | 替代写法 |
|---|---|---|
| `DB::raw()` / `selectRaw()` / `whereRaw()` | 方言不兼容 | 用 Query Builder 表达式；确需原生表达式时登记白名单并逐库验证 |
| `ON DUPLICATE KEY UPDATE` | MySQL 专有 | 先查后写（`firstOrCreate` / 显式判断）+ 实例 `save()` |
| `ON CONFLICT` | PG / 金仓专有 | 同上 |
| `INSERT IGNORE` | MySQL 专有 | 先查后写 |
| JSON 函数（`JSON_EXTRACT` 等） | 各库实现差异大 | 应用层编解码，列类型用 `text` |
| 窗口函数（`ROW_NUMBER() OVER` 等） | 版本支持不一 | 应用层排序分组，或用子查询 |
| 序列 / `AUTO_INCREMENT` 语义依赖 | 各库自增策略不同 | 只依赖 Eloquent 的主键回填，不手写自增逻辑 |
| 存储过程、触发器、含业务逻辑的视图 | 方言差异大、国产库不可控、无法记录操作者 | 逻辑全部放应用层 |
| `UPDATE ... JOIN` 等数据库侧回填 | 方言不兼容 | 应用层 `chunk()` 分批处理 |
| `LIMIT` 变体（`LIMIT x, y`） | 部分库语法不同 | 用 Eloquent `paginate()` / `offset()->limit()` |

## 4. 迁移禁用清单

禁止在迁移中使用：

| 禁用 | 原因 | 替代 |
|---|---|---|
| `enum()` | 各库枚举实现差异大 | `string` + 应用层枚举校验 |
| `unsigned()` | 达梦 / 金仓无 UNSIGNED | `integer` + 应用层校验，或数据库 `CHECK` |
| `json()` / `jsonb()` | 达梦无原生 JSON | `text` + 应用层编解码 |
| `->after()` | 部分库不支持列重排 | 不依赖列顺序 |
| 数据库特有索引类型（全文、空间等） | 各库能力不一 | 先确认目标库支持，否则用应用层方案 |
| 在迁移里写死字符集 / 排序规则 | 各库由库级配置决定 | 由连接配置统一声明 |

**白名单列类型**：`bigIncrements` / `string` / `integer` / `bigInteger` / `decimal` / `boolean` / `dateTime` / `text`。

**迁移可逆性**：每个迁移必须可逆，或显式标注不可逆及原因。不可逆迁移走 expand-contract（先加后删，分两次发布），禁止单次发布内删列。

## 5. 各库关键差异速查

> 完整方言对照（类型映射表、语法差异表、大字段与主键限制）见同级技能 `qianhai-ddl` 的 `SKILL.md`，本节只列影响可移植性代码的要点。

| 主题 | MariaDB / MySQL | 达梦 (DM) | 金仓 (Kingbase) |
|---|---|---|---|
| 标识符 | 反引号，可选 | **双引号 + 必须大写** | 小写默认 |
| 自增 | `AUTO_INCREMENT` | `IDENTITY(1,1)` | `BIGSERIAL` |
| 表尾属性 | `ENGINE` / `CHARSET` / `COLLATE` | 无 | 无 |
| 字段注释 | 内联 `COMMENT` | 建表后 `COMMENT ON` | 建表后 `COMMENT ON` |
| 时间默认值 | `DEFAULT CURRENT_TIMESTAMP ON UPDATE` | 无 `ON UPDATE`，需业务层控制 | 无 `ON UPDATE` |
| 无符号 | `INT UNSIGNED` | `INT` + `CHECK(x>=0)` | 无 `UNSIGNED` |
| 大字段与主键 | `LONGTEXT` 可与主键共存，索引需前缀 | **聚集主键不能含 `TEXT/CLOB/BLOB`**（报 -3243），需显式 `NOT CLUSTER PRIMARY KEY` | `TEXT` 走 TOAST，LOB 列不能做索引 |

## 6. 测试矩阵

- CI 至少跑 MariaDB + PostgreSQL（PostgreSQL 作为金仓的协议代理）。
- 国产库因授权与容器化限制，做定期人工回归。
- **禁止用 sqlite in-memory 作为唯一测试库**：会掩盖方言差异与严格模式差异，导致"测试全绿、上线报错"。
