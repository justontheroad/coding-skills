# 开放接口功能模块技术方案

> **本文件是技能内置快照**，随技能一起分发，可离线独立使用。
> 原始维护位置：`share-schedule-flow/docs/开放接口功能模块技术方案.md`（版本 v1.0，2026-11-16）。若原始文件存在且更新，以原始文件为准。
> 本文件是 open-api 认证、防重放、数据模型与接口契约的**唯一权威**，`arch-baseline.md` 与 `SKILL.md` 的 open-api 条款均以它为准。

> 版本：v1.0  
> 日期：2026-11-16  
> 读者：前端研发、后端研发、联调对接方  
> 范围：开放接口功能的业务能力、认证方案、数据模型、接口契约、前端对接流程与后端实现参考。

---

## 1. 文档说明

### 1.1 目的

本文档用于指导“开放接口”功能的落地与前端对接，解决以下问题：

1. 将系统管辖的数据源（当前版本通过 Nacos `share-schedule-flow.datasource-with-map` 配置的数据源）中的数据安全对外开放。
2. 通过配置化的方式定义“对外数据供给能力”：选择数据源、表、暴露字段、查询条件、返回行数上限等。
3. 明确对外认证方式：支持 `appId + appSecret` 换取短期 Token、静态 API Key、AK/SK 签名三种模式。
4. 明确管理端与开放端的接口契约、字段规范、错误码与联调方式。
5. 明确数据查询的安全约束：项目内不允许直接拼接 SQL，统一使用参数化 SQL 安全执行层。

### 1.2 与“外部接口模块”的区别

| 模块 | 调用方向 | 用途 |
|---|---|---|
| 外部接口模块（external-interface） | 本系统 → 外部系统 | 本系统调用第三方接口，获取数据或触发业务 |
| 开放接口模块（open-api） | 外部系统 → 本系统 | 将本系统管辖的数据以配置化方式提供给第三方 |

两者都采用 DDD 分层、`CommonResult` 返回结构、`@EnablePaging` 分页与 `@DSTransactional` 事务编排，但开放接口额外需要：对外认证、有效期、启停、调用记录、数据源字段白名单与 SQL 安全执行。

### 1.3 术语

| 术语 | 说明 |
|---|---|
| 开放接口 | 一条对外提供数据访问能力的配置，包含数据源、表、字段、查询参数、认证方式、有效期等 |
| 接口名称（name） | 系统随机生成的 URL 路径标识，如 `oa_7k2m9x4p`，不可修改 |
| 显示名称（displayName） | 面向用户展示的名称，可修改 |
| appId | 应用 ID，公开标识，用于定位接口凭证 |
| appSecret | 应用密钥，用于换取 Token 或计算请求签名，明文仅创建/重置时返回一次 |
| apiKey | 静态访问密钥，用于静态 API Key 模式，明文仅创建/重置时返回一次 |
| accessToken | 通过 appId + appSecret 换取的短期访问令牌 |
| field | 对外字段名，驼峰格式，如 `createTime` |
| column | 数据库实际字段名，下划线格式，如 `create_time` |
| param | 对外查询参数名，驼峰格式，如 `createTimeStart` |

---

## 2. 功能概述

### 2.1 业务目标

将系统管辖的数据源中的数据，以“配置化、可管控、可审计”的方式提供给外部系统访问：

- 数据源范围受 Nacos 白名单约束；
- 对外只暴露明确配置的表与字段；
- 支持按字段配置查询条件；
- 支持接口有效期、启停、调用记录；
- 支持多种认证方式，兼顾便捷性与安全性；
- 所有查询参数化执行，禁止直接拼接 SQL。

### 2.2 能力清单

| 能力 | 说明 |
|---|---|
| 配置管理 | 新增、修改、删除、列表、详情 |
| 数据供给配置 | 数据源、模式、表、暴露字段、查询参数、单次最大行数 |
| 认证方式 | 换取式 Token、静态 API Key、AK/SK 签名 |
| 有效期 | 支持开始时间、结束时间，空表示不限制 |
| 启停 | 启用/停用，实时生效 |
| 调用记录 | 记录调用方、参数、状态、耗时、返回行数 |
| 预览 | 管理端按配置预览数据，最多 20 行 |
| 凭证重置 | 重置 appSecret 或 apiKey，旧 Token 立即失效 |
| 字段驼峰化 | 对外字段与参数统一驼峰，数据库字段保持下划线 |
| 安全查询 | JSqlParser 对象模型构建参数化 SQL，`SqlExecutor` 统一执行 |

### 2.3 统一路径前缀

| 类型 | 网关访问前缀 | 是否免登录 | 用途 |
|---|---|---|---|
| 管理端 | `/qhdata/share-schedule-flow/api/open-apis` | 否，必须登录 | 前端管理开放接口配置 |
| 开放端 | `/qhdata/share-schedule-flow/open-api` | 是，网关配置免密 | 第三方系统换取 Token、查询数据 |

> 所有对外地址均需带项目前缀 `/qhdata/share-schedule-flow`；后端控制器路由为去掉该前缀后的 `/api/open-apis`、`/open-api`。
> 完整地址协议按部署环境选择 `https://<网关域名>` 或 `http://<网关域名>`。

---

## 3. 认证方案调研与选型

### 3.1 主流方案对比

| 方案 | 便捷性 | 安全性 | 客户端实现成本 | 典型平台 | 说明 |
|---|---|---|---|---|---|
| appId + appSecret 换取短期 Token | 中 | 高 | 中 | 微信、钉钉、OAuth2 client_credentials | 业务请求只带 Token，appSecret 不传输；Token 短期有效、可吊销 |
| 静态 API Key | 高 | 中 | 低 | Stripe、OpenAI | 长期凭证，接入最简单；泄露后需手动重置 |
| AK/SK 请求签名（HMAC） | 中低 | 高 | 高 | 阿里云 API 网关、AWS SigV4、华为云 AK/SK | secret 不传输，防篡改、防重放；每次请求需计算签名 |
| mTLS 双向证书 | 低 | 最高 | 高 | 银行、政务专网 | 证书签发/轮换成本高，不适合轻量对接 |
| Basic Auth | 高 | 低 | 低 | 传统系统 | 每次请求传输账号密码，仅适合内网 + HTTPS |

### 3.2 选型结论

**三种模式都支持，由接口级 `authMode` 配置决定，默认使用换取式短期 Token。**

| authMode | 模式 | 请求凭证 | 适用场景 |
|---|---|---|---|
| 1 | 换取式短期 Token | `Authorization: Bearer <accessToken>` | 默认推荐，第三方系统对接 |
| 2 | 静态 API Key | `X-API-Key: <apiKey>` 或 `Authorization: Bearer <apiKey>` | 内网可信对接、快速联调 |
| 3 | AK/SK 请求签名 | `X-App-Id` + `X-Timestamp` + `X-Nonce` + `X-Signature` | 安全要求高的专网/金融类对接 |

选择理由：

1. **换取式 Token 是主流**：微信、钉钉等开放平台均采用 `appId/appSecret → accessToken`，对接方只需实现“换 Token + 缓存 Token”。
2. **静态 API Key 保留便捷性**：适合内网、临时联调或对接方无签名能力时使用；通过接口有效期、启停、凭证重置降低风险。
3. **AK/SK 签名满足高安全场景**：appSecret 不随请求传输，签名覆盖请求方法、路径、参数、时间戳与随机数，可防篡改与重放。
4. **统一项目前缀**：三种模式的入口都在 `/qhdata/share-schedule-flow/open-api/` 下，网关配置简单，避免遗漏免密路径。

### 3.3 安全边界

- 生产环境必须使用 HTTPS；静态 API Key 与 Token 均不得在 HTTP 下传输。
- 静态 API Key 是长期凭证，建议同时设置较短的接口有效期，并定期重置。
- Token 默认有效期 7200 秒，对接方应在过期前刷新。
- appSecret、apiKey、accessToken 不得写入日志、不得出现在 URL 查询参数中。
- 多实例部署必须使用 Redis 缓存 Token 与 Nonce，否则各实例状态不一致。

---

## 4. 总体设计

### 4.1 架构位置

```text
外部系统
   │
   │ HTTPS
   ▼
API 网关（/qhdata/share-schedule-flow/open-api/** 免密）
   │
   ▼
开放接口模块
   ├── OpenApiResource（/qhdata/share-schedule-flow/open-api/auth/token、/qhdata/share-schedule-flow/open-api/data/{name}）
   ├── OpenApiAuthService（三种认证模式）
   ├── OpenApiDataService（配置解析、查询编排）
   ├── OpenApiSelectSqlBuilder（JSqlParser 构建参数化 SELECT）
   ├── SqlExecutor / SqlSafetyValidator（SQL 安全校验与执行）
   └── OpenApiCallLogService（调用记录）
   │
   ▼
DynamicRoutingDataSource（Nacos 白名单数据源）
   │
   ▼
MySQL / StarRocks / 达梦 / Kingbase / PostgreSQL
```

### 4.2 分层设计

沿用项目现有 DDD 分层：

| 层 | 职责 | 主要类 |
|---|---|---|
| resource | HTTP 入口、参数接收、状态码控制 | `OpenApiConfigResource`、`OpenApiResource` |
| application | 管理端用例编排、事务 | `IOpenApiApplicationService`、`OpenApiApplicationServiceImpl` |
| domain | 配置校验、凭证、认证、查询、调用记录 | `OpenApiConfigService`、`OpenApiAuthService`、`OpenApiDataService`、`OpenApiCallLogService` |
| infrastructure | SQL 执行、缓存、配置、工具 | `SqlExecutor`、`SqlSafetyValidator`、`OpenApiTokenCache`、`OpenApiProperties` |

### 4.3 数据供给模型

```text
数据源（Nacos 白名单）
  └── 模式（达梦/金仓/PG 使用，MySQL 为空）
       └── 表
            ├── 暴露字段（field / column / type）
            ├── 查询参数（param / column / operator / required）
            ├── 单次最大行数（resultLimit）
            └── 分页（pageNum / pageSize）
```

对外接口示例：

```http
GET /qhdata/share-schedule-flow/open-api/data/oa_7k2m9x4p?orderNo=SO202611160001&createTimeStart=2026-01-01%2000:00:00&pageNum=1&pageSize=100
Authorization: Bearer <accessToken>
```

### 4.4 字段命名规范

1. 数据库表字段使用下划线命名，如 `create_time`。
2. 对外字段名统一转驼峰，如 `createTime`。
3. 对外查询参数名使用驼峰，如 `createTimeStart`。
4. 配置中同时保存 `field`（驼峰）与 `column`（下划线）：
   - `columns_config`：`[{"field":"createTime","column":"create_time","type":"DATETIME"}]`
   - `query_params_config`：`[{"param":"createTimeStart","column":"create_time","operator":"ge","required":false}]`
5. 执行查询时以 `column` 为准；返回 JSON 时以 `field` 为 key。

### 4.5 请求处理流程

#### 4.5.1 换取 Token

```text
POST /qhdata/share-schedule-flow/open-api/auth/token
  → 根据 appId 查询开放接口
  → 校验接口存在、启用、在有效期内
  → 解密 appSecret 并常量时间比较
  → 生成不透明 Token，写入缓存（TTL）
  → 返回 accessToken / expiresIn
```

#### 4.5.2 数据查询

```text
GET /qhdata/share-schedule-flow/open-api/data/{name}
  → 根据 name 查询开放接口
  → 校验接口存在
  → 按 authMode 校验 Token / API Key / 签名
  → 校验启用状态、有效期
  → 解析分页参数与业务查询参数
  → 按配置字段映射到实际 column
  → 构建 ParameterizedSql（JSqlParser）
  → SqlSafetyValidator 校验单条 SELECT
  → SqlExecutor 执行
  → 结果按 field 驼峰返回
  → 写入调用记录
```

---

## 5. 数据模型

### 5.1 表清单

| 表 | 说明 |
|---|---|
| `open_api_config` | 开放接口配置（含凭证、数据供给配置、有效期、启停） |
| `open_api_call_log` | 开放接口调用记录 |

### 5.2 `open_api_config` DDL（MySQL 8）

建表脚本文件：[open_api_建表脚本-1116-v1.sql](sql/open_api_建表脚本-1116-v1.sql)，同时已合并到以下初始化脚本：

- MySQL：[share-schdule-flow-init.sql](sql/share-schdule-flow-init.sql)
- 达梦：[share-schdule-flow-init.sql_dm.sql](sql/share-schdule-flow-init.sql_dm.sql)
- 人大金仓：[share-schdule-flow-init.sql_kingbase.sql](sql/share-schdule-flow-init.sql_kingbase.sql)

```sql
CREATE TABLE `open_api_config`
(
    `id`                   bigint(20) NOT NULL AUTO_INCREMENT COMMENT '开放接口ID',
    `name`                 varchar(64) COLLATE utf8mb4_unicode_ci  NOT NULL COMMENT '接口名称（随机生成，URL路径标识）',
    `display_name`         varchar(100) COLLATE utf8mb4_unicode_ci NOT NULL COMMENT '显示名称',
    `description`          varchar(500) COLLATE utf8mb4_unicode_ci          DEFAULT NULL COMMENT '描述',
    `auth_mode`            tinyint(4) NOT NULL DEFAULT '1' COMMENT '认证方式 1：换取式Token 2：静态API Key 3：AK/SK签名',
    `app_id`               varchar(64) COLLATE utf8mb4_unicode_ci  NOT NULL COMMENT '应用ID（随机生成）',
    `app_secret`           varchar(255) COLLATE utf8mb4_unicode_ci NOT NULL COMMENT '应用密钥（AES-GCM密文）',
    `api_key_hash`         varchar(128) COLLATE utf8mb4_unicode_ci NOT NULL COMMENT '静态API Key的SHA-256摘要',
    `credential_version`   int(11) NOT NULL DEFAULT '1' COMMENT '凭证版本（重置凭证/切换认证模式时递增）',
    `data_source_name`     varchar(100) COLLATE utf8mb4_unicode_ci NOT NULL COMMENT '数据源名称（dynamic-datasource注册名）',
    `schema_name`          varchar(100) COLLATE utf8mb4_unicode_ci          DEFAULT NULL COMMENT '模式名（达梦/金仓/PG使用，MySQL为空）',
    `table_name`           varchar(100) COLLATE utf8mb4_unicode_ci NOT NULL COMMENT '数据表名',
    `columns_config`       text COLLATE utf8mb4_unicode_ci COMMENT '字段配置JSON：[{"field":"createTime","column":"create_time","type":"DATETIME"}]',
    `query_params_config`  text COLLATE utf8mb4_unicode_ci COMMENT '查询参数配置JSON：[{"param":"createTimeStart","column":"create_time","operator":"ge","required":false}]',
    `result_limit`         int(11) NOT NULL DEFAULT '1000' COMMENT '单次最大返回行数',
    `status`               tinyint(4) NOT NULL DEFAULT '1' COMMENT '启停状态 1：启用 0：停用',
    `valid_start_time`     datetime DEFAULT NULL COMMENT '有效期开始时间（空表示不限制）',
    `valid_end_time`       datetime DEFAULT NULL COMMENT '有效期结束时间（空表示不限制）',
    `last_call_time`       datetime DEFAULT NULL COMMENT '最近调用时间',
    `remark`               varchar(500) COLLATE utf8mb4_unicode_ci          DEFAULT NULL COMMENT '备注',
    `user_id`              bigint(20) DEFAULT NULL COMMENT '创建者用户ID',
    `created_at`           timestamp NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
    `updated_at`           timestamp NULL DEFAULT NULL COMMENT '更新时间',
    `deleted_at`           timestamp NULL DEFAULT NULL COMMENT '删除时间',
    PRIMARY KEY (`id`),
    UNIQUE KEY `uk_open_api_config_name` (`name`,`deleted_at`),
    UNIQUE KEY `uk_open_api_config_app_id` (`app_id`,`deleted_at`),
    KEY                    `idx_open_api_config_status` (`status`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci COMMENT='开放接口配置';
```

### 5.3 `open_api_call_log` DDL（MySQL 8）

```sql
CREATE TABLE `open_api_call_log`
(
    `id`             bigint(20) NOT NULL AUTO_INCREMENT COMMENT '记录ID',
    `api_id`         bigint(20) NOT NULL COMMENT '开放接口ID',
    `api_name`       varchar(64) COLLATE utf8mb4_unicode_ci  NOT NULL COMMENT '接口名称（快照）',
    `display_name`   varchar(100) COLLATE utf8mb4_unicode_ci          DEFAULT NULL COMMENT '显示名称（快照）',
    `app_id`         varchar(64) COLLATE utf8mb4_unicode_ci           DEFAULT NULL COMMENT '应用ID',
    `auth_mode`      tinyint(4) DEFAULT NULL COMMENT '认证方式 1：换取式Token 2：静态API Key 3：AK/SK签名',
    `client_ip`      varchar(64) COLLATE utf8mb4_unicode_ci           DEFAULT NULL COMMENT '调用方IP',
    `request_method` varchar(10) COLLATE utf8mb4_unicode_ci           DEFAULT NULL COMMENT '请求方式',
    `request_uri`    varchar(500) COLLATE utf8mb4_unicode_ci          DEFAULT NULL COMMENT '请求地址',
    `query_params`   text COLLATE utf8mb4_unicode_ci COMMENT '请求参数JSON（截断，不记录密钥）',
    `http_status`    int(11) DEFAULT NULL COMMENT 'HTTP状态码',
    `success`        tinyint(4) NOT NULL DEFAULT '0' COMMENT '是否成功 1：是 0：否',
    `error_message`  varchar(500) COLLATE utf8mb4_unicode_ci          DEFAULT NULL COMMENT '错误信息',
    `duration_ms`    bigint(20) DEFAULT NULL COMMENT '耗时（毫秒）',
    `result_rows`    int(11) DEFAULT NULL COMMENT '返回行数',
    `created_at`     timestamp NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '调用时间',
    PRIMARY KEY (`id`),
    KEY              `idx_open_api_call_log_api_time` (`api_id`,`created_at`),
    KEY              `idx_open_api_call_log_created_at` (`created_at`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci COMMENT='开放接口调用记录';
```

### 5.4 字段说明

#### 5.4.1 `open_api_config`

| 字段 | 类型 | 必填 | 说明 |
|---|---|---|---|
| id | bigint | 是 | 主键 |
| name | varchar(64) | 是 | 系统随机生成，格式 `oa_` + 12 位小写字母/数字；URL 标识，不可修改 |
| display_name | varchar(100) | 是 | 显示名称，可修改 |
| description | varchar(500) | 否 | 描述 |
| auth_mode | tinyint | 是 | 1=换取式Token；2=静态API Key；3=AK/SK签名 |
| app_id | varchar(64) | 是 | 系统随机生成，格式 `ak_` + 24 位十六进制 |
| app_secret | varchar(255) | 是 | AES-GCM 密文存储；明文仅创建/重置时返回一次 |
| api_key_hash | varchar(128) | 是 | 静态 API Key 的 SHA-256 摘要；明文仅创建/重置时返回一次 |
| credential_version | int | 是 | 重置凭证或切换认证模式时 +1；Token 缓存携带该版本，版本不一致即失效 |
| data_source_name | varchar(100) | 是 | Nacos `datasource-with-map` 中的 key |
| schema_name | varchar(100) | 否 | 模式名；MySQL/StarRocks 为空 |
| table_name | varchar(100) | 是 | 数据表名 |
| columns_config | text | 否 | 字段配置 JSON；为空表示全部字段 |
| query_params_config | text | 否 | 查询参数配置 JSON；为空表示不支持过滤 |
| result_limit | int | 是 | 单次最大返回行数，默认 1000，范围 1-10000 |
| status | tinyint | 是 | 1=启用；0=停用 |
| valid_start_time | datetime | 否 | 有效期开始；空表示立即生效 |
| valid_end_time | datetime | 否 | 有效期结束；空表示长期有效 |
| last_call_time | datetime | 否 | 最近一次成功/失败调用时间 |
| remark | varchar(500) | 否 | 备注 |
| user_id | bigint | 否 | 创建者用户 ID |
| created_at / updated_at / deleted_at | timestamp | - | 审计字段，`deleted_at` 为软删除 |

#### 5.4.2 `open_api_call_log`

| 字段 | 类型 | 说明 |
|---|---|---|
| id | bigint | 主键 |
| api_id | bigint | 开放接口 ID |
| api_name | varchar(64) | 接口名称快照 |
| display_name | varchar(100) | 显示名称快照 |
| app_id | varchar(64) | 调用方应用 ID |
| auth_mode | tinyint | 认证方式 |
| client_ip | varchar(64) | 调用方 IP，优先取 `X-Forwarded-For` 第一个值 |
| request_method | varchar(10) | 请求方法 |
| request_uri | varchar(500) | 请求路径 |
| query_params | text | 请求参数 JSON，截断 2000 字符，不含密钥 |
| http_status | int | HTTP 状态码 |
| success | tinyint | 1=成功；0=失败 |
| error_message | varchar(500) | 错误信息 |
| duration_ms | bigint | 耗时（毫秒） |
| result_rows | int | 返回行数 |
| created_at | timestamp | 调用时间 |

### 5.5 枚举定义

#### 5.5.1 认证方式 `authMode`

| 值 | 枚举 | 说明 |
|---|---|---|
| 1 | `TOKEN` | 换取式短期 Token |
| 2 | `API_KEY` | 静态 API Key |
| 3 | `SIGNATURE` | AK/SK 请求签名 |

#### 5.5.2 启停状态 `status`

| 值 | 说明 |
|---|---|
| 0 | 停用 |
| 1 | 启用 |

#### 5.5.3 查询操作符 `operator`

| 值 | SQL 语义 | JSqlParser 表达式 | 说明 |
|---|---|---|---|
| `eq` | `=` | `EqualsTo` | 等于 |
| `ne` | `<>` | `NotEqualsTo` | 不等于 |
| `gt` | `>` | `GreaterThan` | 大于 |
| `ge` | `>=` | `GreaterThanEquals` | 大于等于 |
| `lt` | `<` | `MinorThan` | 小于 |
| `le` | `<=` | `MinorThanEquals` | 小于等于 |
| `like` | `LIKE` | `LikeExpression` | 模糊匹配，自动包裹 `%value%` |

#### 5.5.4 凭证类型 `credentialType`

| 值 | 说明 |
|---|---|
| `SECRET` | 重置 appSecret |
| `API_KEY` | 重置 apiKey |

---

## 6. 管理端接口契约

### 6.1 通用约定

- 基础路径：`/api/open-apis`（后端路由；网关访问需加项目前缀 `/qhdata/share-schedule-flow`）
- 所有管理端接口必须登录；写操作使用 `@SecurelyAttachUserInfo` 获取用户信息。
- 返回结构：`CommonResult`

```json
{
  "code": 0,
  "message": "成功",
  "data": {}
}
```

- 分页参数：`pageNum`（默认 1）、`pageSize`（默认 10）。
- 分页返回：`{ "total": 0, "rows": [] }`。
- 时间格式：`yyyy-MM-dd HH:mm:ss`。
- 字段命名：统一 camelCase。
- 文件下载类接口（导出接口文档）直接返回 Markdown 文件流，不使用 `CommonResult` 包装。

### 6.2 表字段接口

前端在选择“数据源 → 表”后调用该接口获取字段列表。该接口返回驼峰 `field` 与下划线 `column`，前端只需使用 `field` 配置字段与参数，后端负责映射到 `column`。

```http
GET /api/open-apis/table-fields?dataSourceName=master&schemaName=&tableName=t_order
```

| 参数 | 必填 | 说明 |
|---|---|---|
| dataSourceName | 是 | 数据源名称（Nacos 白名单 key） |
| schemaName | 否 | 模式名；MySQL 为空 |
| tableName | 是 | 表名 |

响应：

```json
{
  "code": 0,
  "message": "成功",
  "data": [
    {
      "field": "id",
      "column": "id",
      "type": "BIGINT",
      "comment": "主键"
    },
    {
      "field": "orderNo",
      "column": "order_no",
      "type": "VARCHAR",
      "comment": "订单号"
    },
    {
      "field": "createTime",
      "column": "create_time",
      "type": "DATETIME",
      "comment": "创建时间"
    }
  ]
}
```

说明：

- `field`：对外字段名（驼峰），前端展示、字段多选、查询参数选择均使用该值。
- `column`：数据库实际字段名（下划线），前端无需提交，后端保存时自动映射。
- `type`：字段类型，用于前端展示和后端参数类型转换。
- `comment`：字段注释。
- 原 `/api/share-data-resources/table-fields` 返回下划线字段，开放接口配置页不使用该接口。

### 6.3 预设请求参数

前端在配置业务查询参数时调用该接口，获取开放接口内置的分页参数及其默认值与取值范围，用于表单提示与校验。

```http
GET /api/open-apis/preset-params
```

无请求参数。

响应：

```json
{
  "code": 0,
  "message": "成功",
  "data": [
    {
      "param": "pageNum",
      "type": "integer",
      "required": false,
      "defaultValue": 1,
      "minValue": 1,
      "maxValue": null,
      "description": "页码，从 1 开始；pageNum、pageSize 均不传时不分页"
    },
    {
      "param": "pageSize",
      "type": "integer",
      "required": false,
      "defaultValue": 100,
      "minValue": 1,
      "maxValue": 10000,
      "description": "每页行数，默认 100，最大 10000；均不传时最多返回 10000 行"
    }
  ]
}
```

说明：

- 预设参数由配置项 `share-schedule-flow.open-api` 的 `defaultPageSize`、`maxPageSize`、`maxQueryRows` 生成，调整配置后前端无需改动。
- `pageNum`、`pageSize` 可以作为业务查询参数配置；一旦配置，运行时按业务参数处理，不再参与分页。
- 该接口只返回参数元数据，不返回接口列表或业务字段。

### 6.4 新增开放接口

```http
POST /api/open-apis/add
Content-Type: application/json
```

请求体：

```json
{
  "displayName": "订单数据查询接口",
  "description": "对外提供订单表只读查询",
  "authMode": 1,
  "dataSourceName": "master",
  "schemaName": null,
  "tableName": "t_order",
  "columns": [
    { "field": "id" },
    { "field": "orderNo" },
    { "field": "status" },
    { "field": "createTime" }
  ],
  "queryParams": [
    {
      "param": "orderNo",
      "field": "orderNo",
      "operator": "eq",
      "required": false
    },
    {
      "param": "createTimeStart",
      "field": "createTime",
      "operator": "ge",
      "required": false
    }
  ],
  "resultLimit": 1000,
  "validStartTime": "2026-11-01 00:00:00",
  "validEndTime": "2027-11-01 00:00:00",
  "remark": ""
}
```

字段说明：

| 字段 | 必填 | 说明 |
|---|---|---|
| displayName | 是 | 显示名称，1-100 字符 |
| description | 否 | 描述，最长 500 字符 |
| authMode | 是 | 1=Token；2=API Key；3=签名 |
| dataSourceName | 是 | 数据源名称 |
| schemaName | 否 | 模式名；MySQL 为空 |
| tableName | 是 | 表名 |
| columns | 否 | 暴露字段数组；新增时为空/不传表示全部字段，修改时为空/不传表示清空 |
| columns[].field | 是 | 驼峰字段名，必须来自 `table-fields` 返回值 |
| queryParams | 否 | 查询参数数组；为空/不传表示不支持过滤 |
| queryParams[].param | 是 | 对外参数名（驼峰），不可重复 |
| queryParams[].field | 是 | 对应字段的驼峰名，必须属于该表 |
| queryParams[].operator | 是 | `eq/ne/gt/ge/lt/le/like` |
| queryParams[].required | 否 | 是否必填，默认 `false` |
| resultLimit | 否 | 单次最大返回行数，默认 1000，范围 1-10000 |
| validStartTime | 否 | 有效期开始，空表示立即生效 |
| validEndTime | 否 | 有效期结束，空表示长期有效 |
| remark | 否 | 备注 |

响应：

```json
{
  "code": 0,
  "message": "成功",
  "data": {
    "id": 1001,
    "name": "oa_7k2m9x4p",
    "displayName": "订单数据查询接口",
    "authMode": 1,
    "authModeText": "换取式Token",
    "appId": "ak_9f2c7a1b4d6e8f0a2c4e6b8d",
    "appSecret": "as_4f9c2a7e1b6d8f0a3c5e7b9d1f2a4c6e8b0d2f4a6c8e",
    "apiKey": "sk_8a1b3c5d7e9f0a2b4c6d8e0f1a3b5c7d9e0f2a4b6c8d",
    "tokenPath": "/qhdata/share-schedule-flow/open-api/auth/token",
    "dataPath": "/qhdata/share-schedule-flow/open-api/data/oa_7k2m9x4p"
  }
}
```

> 重要：`appSecret` 与 `apiKey` 明文仅在创建成功时返回一次，关闭弹窗后无法再次查看，丢失只能重置。

### 6.5 修改开放接口

```http
POST /api/open-apis/update
Content-Type: application/json
```

请求体在新增请求体基础上增加 `id`：

```json
{
  "id": 1001,
  "displayName": "订单数据查询接口（新）",
  "description": "对外提供订单表只读查询",
  "authMode": 1,
  "dataSourceName": "master",
  "schemaName": null,
  "tableName": "t_order",
  "columns": [
    { "field": "id" },
    { "field": "orderNo" },
    { "field": "status" },
    { "field": "createTime" }
  ],
  "queryParams": [
    {
      "param": "orderNo",
      "field": "orderNo",
      "operator": "eq",
      "required": false
    }
  ],
  "resultLimit": 1000,
  "validStartTime": "2026-11-01 00:00:00",
  "validEndTime": "2027-11-01 00:00:00",
  "remark": ""
}
```

规则：

- `id`、`name`、`appId`、`appSecret`、`apiKey` 不可通过修改接口变更。
- `authMode` 变更时后端会递增 `credentialVersion`，旧 Token 立即失效。
- `columns`、`validStartTime`、`validEndTime` 支持清空：传空数组、空字符串或 `null` 均会保存为空。
- 字段/查询参数变更会影响已对接的调用方，前端应二次确认。

响应：

```json
{
  "code": 0,
  "message": "成功",
  "data": true
}
```

### 6.6 分页列表

```http
GET /api/open-apis/list?displayName=订单&name=oa_&status=1&authMode=1&pageNum=1&pageSize=10
```

| 参数 | 必填 | 说明 |
|---|---|---|
| displayName | 否 | 显示名称，模糊匹配 |
| name | 否 | 接口名称，模糊匹配 |
| status | 否 | 0/1 |
| authMode | 否 | 1/2/3 |
| pageNum | 否 | 默认 1 |
| pageSize | 否 | 默认 10 |

响应：

```json
{
  "code": 0,
  "message": "成功",
  "data": {
    "total": 25,
    "rows": [
      {
        "id": 1001,
        "name": "oa_7k2m9x4p",
        "displayName": "订单数据查询接口",
        "description": "对外提供订单表只读查询",
        "authMode": 1,
        "authModeText": "换取式Token",
        "appId": "ak_9f2c7a1b4d6e8f0a2c4e6b8d",
        "apiKeyMasked": "sk_****6c8d",
        "dataSourceName": "master",
        "schemaName": null,
        "tableName": "t_order",
        "fieldCount": 4,
        "paramCount": 2,
        "resultLimit": 1000,
        "status": 1,
        "statusText": "启用",
        "validStartTime": "2026-11-01 00:00:00",
        "validEndTime": "2027-11-01 00:00:00",
        "validityText": "2026-11-01 00:00:00 ~ 2027-11-01 00:00:00",
        "expired": false,
        "notStarted": false,
        "lastCallTime": "2026-11-16 10:20:30",
        "tokenPath": "/qhdata/share-schedule-flow/open-api/auth/token",
        "dataPath": "/qhdata/share-schedule-flow/open-api/data/oa_7k2m9x4p",
        "createdAt": "2026-11-16 09:00:00"
      }
    ]
  }
}
```

说明：

- 列表不返回 `appSecret`，`apiKey` 只返回掩码。
- `expired=true` 表示已过有效期；`notStarted=true` 表示未到开始时间。
- `validityText` 为空表示不限制有效期。

### 6.7 详情

```http
GET /api/open-apis/detail?id=1001
```

响应：

```json
{
  "code": 0,
  "message": "成功",
  "data": {
    "id": 1001,
    "name": "oa_7k2m9x4p",
    "displayName": "订单数据查询接口",
    "description": "对外提供订单表只读查询",
    "authMode": 1,
    "authModeText": "换取式Token",
    "appId": "ak_9f2c7a1b4d6e8f0a2c4e6b8d",
    "apiKeyMasked": "sk_****6c8d",
    "credentialVersion": 1,
    "dataSourceName": "master",
    "schemaName": null,
    "tableName": "t_order",
    "columns": [
      { "field": "id", "column": "id", "type": "BIGINT" },
      { "field": "orderNo", "column": "order_no", "type": "VARCHAR" },
      { "field": "status", "column": "status", "type": "VARCHAR" },
      { "field": "createTime", "column": "create_time", "type": "DATETIME" }
    ],
    "queryParams": [
      { "param": "orderNo", "field": "orderNo", "column": "order_no", "operator": "eq", "required": false },
      { "param": "createTimeStart", "field": "createTime", "column": "create_time", "operator": "ge", "required": false }
    ],
    "resultLimit": 1000,
    "status": 1,
    "statusText": "启用",
    "validStartTime": "2026-11-01 00:00:00",
    "validEndTime": "2027-11-01 00:00:00",
    "remark": "",
    "lastCallTime": "2026-11-16 10:20:30",
    "createdAt": "2026-11-16 09:00:00",
    "updatedAt": "2026-11-16 09:30:00"
  }
}
```

> 详情只返回 `apiKeyMasked`，不返回 `appSecret` 与 `apiKey` 明文。

### 6.8 启停切换

```http
POST /api/open-apis/toggle-status?id=1001
```

响应：

```json
{
  "code": 0,
  "message": "成功",
  "data": true
}
```

规则：

- 启用 → 停用，或停用 → 启用。
- 停用后，已签发的 Token 不会被删除，但数据请求会被拒绝（403）。
- 启停实时生效，无需重启。

### 6.9 删除

```http
POST /api/open-apis/delete?id=1001
```

响应：

```json
{
  "code": 0,
  "message": "成功",
  "data": true
}
```

规则：

- 软删除，调用记录保留。
- 删除后接口立即不可访问，Token 失效。

### 6.10 重置凭证

```http
POST /api/open-apis/reset-credential
Content-Type: application/json
```

请求体：

```json
{
  "id": 1001,
  "type": "SECRET"
}
```

| 字段 | 必填 | 说明 |
|---|---|---|
| id | 是 | 开放接口 ID |
| type | 是 | `SECRET` 或 `API_KEY` |

响应（重置 appSecret）：

```json
{
  "code": 0,
  "message": "成功",
  "data": {
    "id": 1001,
    "type": "SECRET",
    "appId": "ak_9f2c7a1b4d6e8f0a2c4e6b8d",
    "appSecret": "as_7d1e3f5a9b0c2d4e6f8a1b3c5d7e9f0a2b4c6d8e",
    "apiKey": null,
    "credentialVersion": 2
  }
}
```

响应（重置 apiKey）：

```json
{
  "code": 0,
  "message": "成功",
  "data": {
    "id": 1001,
    "type": "API_KEY",
    "appId": "ak_9f2c7a1b4d6e8f0a2c4e6b8d",
    "appSecret": null,
    "apiKey": "sk_1a3b5c7d9e0f2a4b6c8d0e2f4a6b8c0d2e4f6a8b",
    "credentialVersion": 3
  }
}
```

规则：

- 重置后 `credentialVersion + 1`，所有旧 Token 立即失效。
- 新凭证明文仅本次响应返回一次。
- 前端应提示：“重置后原凭证立即失效，请通知对接方更新”。

### 6.11 预览数据

用于管理端在保存配置后验证查询效果，最多返回 20 行。

```http
POST /api/open-apis/preview
Content-Type: application/json
```

请求体：

```json
{
  "id": 1001,
  "pageNum": 1,
  "pageSize": 10,
  "params": {
    "orderNo": "SO202611160001",
    "createTimeStart": "2026-01-01 00:00:00"
  }
}
```

| 字段 | 必填 | 说明 |
|---|---|---|
| id | 是 | 开放接口 ID |
| pageNum | 否 | 默认 1 |
| pageSize | 否 | 默认 10，最大 20 |
| params | 否 | 业务查询参数，key 为配置的 `param` |

响应：

```json
{
  "code": 0,
  "message": "成功",
  "data": {
    "pageNum": 1,
    "pageSize": 10,
    "hasNext": false,
    "rows": [
      {
        "id": 1,
        "orderNo": "SO202611160001",
        "status": "PAID",
        "createTime": "2026-01-01 08:00:00"
      }
    ]
  }
}
```

规则：

- 预览不校验接口启停与有效期，便于配置阶段测试。
- 预览仍校验数据源、表、字段配置是否有效。
- 预览不写入调用记录。

### 6.12 调用记录

```http
GET /api/open-apis/call-records?apiId=1001&success=1&startTime=2026-11-01 00:00:00&endTime=2026-11-30 23:59:59&pageNum=1&pageSize=10
```

| 参数 | 必填 | 说明 |
|---|---|---|
| apiId | 否 | 开放接口 ID |
| success | 否 | 1=成功；0=失败 |
| startTime | 否 | 调用时间开始 |
| endTime | 否 | 调用时间结束 |
| pageNum | 否 | 默认 1 |
| pageSize | 否 | 默认 10 |

响应：

```json
{
  "code": 0,
  "message": "成功",
  "data": {
    "total": 1234,
    "rows": [
      {
        "id": 90001,
        "apiId": 1001,
        "apiName": "oa_7k2m9x4p",
        "displayName": "订单数据查询接口",
        "appId": "ak_9f2c7a1b4d6e8f0a2c4e6b8d",
        "authMode": 1,
        "authModeText": "换取式Token",
        "clientIp": "10.1.2.3",
        "requestMethod": "GET",
        "requestUri": "/open-api/data/oa_7k2m9x4p",
        "queryParams": "{\"orderNo\":\"SO202611160001\"}",
        "httpStatus": 200,
        "success": 1,
        "errorMessage": null,
        "durationMs": 35,
        "resultRows": 1,
        "createdAt": "2026-11-16 10:20:30"
      }
    ]
  }
}
```

### 6.13 导出接口文档

根据接口配置生成 Markdown 格式的接口文档并下载。后端按认证方式自动选择模板，文档包含接口基本信息、认证说明、请求参数、响应字段与示例、错误码；文档内不包含 `appId`、`appSecret`、`API Key`、`Access Token` 等凭证信息，统一使用占位符表示。

```http
GET /api/open-apis/export-doc?id=1001
```

| 参数 | 必填 | 说明 |
|---|---|---|
| id | 是 | 开放接口 ID |

响应：

| 项目 | 内容 |
|---|---|
| Content-Type | `text/markdown;charset=UTF-8` |
| Content-Disposition | `attachment; filename="订单数据查询接口-接口文档.md"` |
| 响应体 | Markdown 文件内容 |

模板与认证方式对应关系：

| 认证方式 | 模板文件 | 说明 |
|---|---|---|
| 换取式Token（1） | `templates/open-api/open-api-doc-token.md` | 包含获取 Token 与 Bearer 调用示例 |
| 静态API Key（2） | `templates/open-api/open-api-doc-api-key.md` | 包含 `X-API-Key` 与 Bearer 两种携带方式 |
| AK/SK签名（3） | `templates/open-api/open-api-doc-signature.md` | 包含请求头、待签名字符串规则与 Java 签名示例 |

规则：

- 模板中的接口名称、路径、数据源、有效期、单次最大返回行数、业务参数、响应字段、响应示例、错误码等由后端替换。
- 响应字段说明优先取数据表字段注释；元数据读取失败时不影响导出，仅缺失字段说明。
- 导出前会对 `appId`、`appSecret`、`apiKeyHash` 做兜底脱敏，确保文档中不出现真实凭证。
- 导出操作要求登录，不写入开放接口调用记录。
- 模板文件位于 `src/main/resources/templates/open-api/`，修改模板后无需调整代码。

### 6.14 管理端错误码

| code | HTTP 状态（管理端仍返回 200） | 说明 |
|---|---|---|
| 0 | 200 | 成功 |
| 400 | 200 | 参数错误/校验失败 |
| 401 | 200 | 未登录 |
| 403 | 200 | 无权限 |
| 404 | 200 | 数据不存在 |
| 409 | 200 | 名称/appId 冲突（随机生成，极少出现） |
| 500 | 200 | 系统错误 |

---

## 7. 开放端接口契约

### 7.1 通用约定

- 基础路径：`/qhdata/share-schedule-flow/open-api`
- 免登录，网关配置 `/qhdata/share-schedule-flow/open-api/**` 免密。
- 生产环境必须 HTTPS，测试环境可使用 HTTP；文档完整地址同时列出两种协议。
- 时间格式：`yyyy-MM-dd HH:mm:ss`。
- 返回 JSON key 为驼峰 `field`。
- HTTP 状态码与响应体 `code` 保持一致。

### 7.2 换取访问 Token（authMode=1）

```http
POST /qhdata/share-schedule-flow/open-api/auth/token
Content-Type: application/json

{
  "appId": "ak_9f2c7a1b4d6e8f0a2c4e6b8d",
  "appSecret": "as_4f9c2a7e1b6d8f0a3c5e7b9d1f2a4c6e8b0d2f4a6c8e"
}
```

成功响应：

```json
{
  "code": 0,
  "message": "成功",
  "data": {
    "accessToken": "oat_5f8c2a9e1b7d4f0a3c6e8b2d5f9a1c4e7b0d3f6a",
    "tokenType": "Bearer",
    "expiresIn": 7200
  }
}
```

失败响应（凭证错误）：

```json
{
  "code": 401,
  "message": "应用凭证无效",
  "data": null
}
```

规则：

- 仅 `authMode=1` 的接口支持。
- 接口不存在返回 404；接口停用/不在有效期返回 403。
- 为避免枚举，appId 不存在与 appSecret 错误统一返回“应用凭证无效”。
- Token 为不透明随机串，服务端缓存，默认 7200 秒。
- 重置凭证或切换认证模式后，旧 Token 立即失效。

### 7.3 数据查询（Token 模式）

```http
GET /qhdata/share-schedule-flow/open-api/data/oa_7k2m9x4p?orderNo=SO202611160001&pageNum=1&pageSize=100
Host: api.example.com
Authorization: Bearer oat_5f8c2a9e1b7d4f0a3c6e8b2d5f9a1c4e7b0d3f6a
```

### 7.4 数据查询（API Key 模式）

```http
GET /qhdata/share-schedule-flow/open-api/data/oa_7k2m9x4p?orderNo=SO202611160001&pageNum=1&pageSize=100
Host: api.example.com
X-API-Key: sk_8a1b3c5d7e9f0a2b4c6d8e0f1a3b5c7d9e0f2a4b6c8d
```

也支持：

```http
Authorization: Bearer sk_8a1b3c5d7e9f0a2b4c6d8e0f1a3b5c7d9e0f2a4b6c8d
```

### 7.5 数据查询（AK/SK 签名模式）

#### 7.5.1 请求头

| Header | 必填 | 说明 |
|---|---|---|
| X-App-Id | 是 | 开放接口的 appId |
| X-Timestamp | 是 | 当前 Unix 时间戳（秒） |
| X-Nonce | 是 | 随机串，8-64 位，10 分钟内不可重复 |
| X-Signature | 是 | Base64(HMAC-SHA256(appSecret, 待签名字符串)) |

示例：

```http
GET /qhdata/share-schedule-flow/open-api/data/oa_7k2m9x4p?orderNo=SO202611160001&pageNum=1&pageSize=100
Host: api.example.com
X-App-Id: ak_9f2c7a1b4d6e8f0a2c4e6b8d
X-Timestamp: 1763270400
X-Nonce: 8f3c1d2e9a7b4c6d
X-Signature: q3f8s2Xk9c1b7d4a0e6f2a8c5b9d3e7f1a4c6b8d2e0f5a9c7b3d1e8f4a6c2b9d=
```

#### 7.5.2 待签名字符串

按以下顺序用换行符 `\n` 拼接：

```text
{HTTP Method}
{请求路径}
{规范化查询串}
{timestamp}
{nonce}
```

示例：

```text
GET
/qhdata/share-schedule-flow/open-api/data/oa_7k2m9x4p
orderNo=SO202611160001&pageNum=1&pageSize=100
1763270400
8f3c1d2e9a7b4c6d
```

规则：

1. `HTTP Method` 大写，如 `GET`。
2. `请求路径` 只包含 path，不包含协议、域名、query；文档示例按网关访问路径带项目前缀，例如 `/qhdata/share-schedule-flow/open-api/data/oa_7k2m9x4p`。
   - 若网关转发时剥离项目前缀，签名使用的 path 必须以后端实际接收的路径为准（如 `/open-api/data/oa_7k2m9x4p`），否则签名校验失败。
3. `规范化查询串`：
   - 取 URL 中所有查询参数（不含 Header）；
   - 过滤空值参数；
   - 按参数名 ASCII 升序排序；
   - 对参数名和参数值分别做 RFC3986 百分号编码；
   - 用 `key=value` 形式、以 `&` 连接。
4. `timestamp` 为 `X-Timestamp` 的值，单位秒。
5. `nonce` 为 `X-Nonce` 的值。

#### 7.5.3 签名计算

Java 示例：

```java
import javax.crypto.Mac;
import javax.crypto.spec.SecretKeySpec;
import java.nio.charset.StandardCharsets;
import java.util.Base64;

public class OpenApiSigner {
    public static String sign(String method,
                              String path,
                              String canonicalQuery,
                              long timestamp,
                              String nonce,
                              String appSecret) throws Exception {
        String canonical = method + "\n"
                + path + "\n"
                + canonicalQuery + "\n"
                + timestamp + "\n"
                + nonce;
        Mac mac = Mac.getInstance("HmacSHA256");
        mac.init(new SecretKeySpec(appSecret.getBytes(StandardCharsets.UTF_8), "HmacSHA256"));
        byte[] digest = mac.doFinal(canonical.getBytes(StandardCharsets.UTF_8));
        return Base64.getEncoder().encodeToString(digest);
    }
}
```

Python 示例：

```python
import base64
import hashlib
import hmac

def sign(method, path, canonical_query, timestamp, nonce, app_secret):
    canonical = "\n".join([
        method,
        path,
        canonical_query,
        str(timestamp),
        nonce,
    ])
    digest = hmac.new(
        app_secret.encode("utf-8"),
        canonical.encode("utf-8"),
        hashlib.sha256,
    ).digest()
    return base64.b64encode(digest).decode("utf-8")
```

#### 7.5.4 服务端校验

1. `X-App-Id` 必须与接口 appId 一致。
2. `X-Timestamp` 与服务器时间偏差不超过 300 秒。
3. `X-Nonce` 在 600 秒内不可重复（Redis/缓存原子写入）。
4. 服务端用保存的 appSecret 重新计算签名，常量时间比较。
5. 任一校验失败返回 401。

### 7.6 数据响应结构

成功：

```json
{
  "code": 0,
  "message": "成功",
  "data": {
    "pageNum": 1,
    "pageSize": 100,
    "hasNext": true,
    "rows": [
      {
        "id": 1,
        "orderNo": "SO202611160001",
        "status": "PAID",
        "createTime": "2026-01-01 08:00:00"
      }
    ]
  }
}
```

字段说明：

| 字段 | 说明 |
|---|---|
| pageNum | 当前页码（不分页时为 1） |
| pageSize | 返回行数上限（分页时为每页行数） |
| hasNext | 是否还有下一页 |
| rows | 数据行数组，key 为驼峰 `field` |
| rows[].createTime | 日期时间格式 `yyyy-MM-dd HH:mm:ss` |
| rows[].amount | 数值类型返回 JSON number |
| rows[].fileContent | 二进制字段返回 Base64 字符串（建议配置时排除大字段） |

### 7.7 开放端错误码

| code | HTTP 状态 | 说明 | 典型场景 |
|---|---|---|---|
| 0 | 200 | 成功 | - |
| 400 | 400 | 请求格式错误 | JSON 解析失败 |
| 401 | 401 | 认证失败 | Token 无效/过期、API Key 错误、签名错误、时间戳过期、Nonce 重复 |
| 403 | 403 | 访问被拒绝 | 接口停用、不在有效期 |
| 404 | 404 | 接口不存在 | name 不存在或已删除 |
| 422 | 422 | 参数错误 | 必填参数缺失、参数类型错误、分页超限 |
| 500 | 500 | 系统错误 | 数据源不可用、查询失败 |

错误响应示例：

```json
{
  "code": 401,
  "message": "认证失败：Token 无效或已过期",
  "data": null
}
```

```json
{
  "code": 403,
  "message": "接口已停用",
  "data": null
}
```

```json
{
  "code": 422,
  "message": "参数[createTimeStart]格式不正确",
  "data": null
}
```

### 7.8 联调示例

#### 7.8.1 换取 Token

```bash
curl -X POST 'https://api.example.com/qhdata/share-schedule-flow/open-api/auth/token' \
  -H 'Content-Type: application/json' \
  -d '{
    "appId": "ak_9f2c7a1b4d6e8f0a2c4e6b8d",
    "appSecret": "as_4f9c2a7e1b6d8f0a3c5e7b9d1f2a4c6e8b0d2f4a6c8e"
  }'
```

#### 7.8.2 Token 模式查询数据

```bash
curl 'https://api.example.com/qhdata/share-schedule-flow/open-api/data/oa_7k2m9x4p?orderNo=SO202611160001&pageNum=1&pageSize=100' \
  -H 'Authorization: Bearer oat_5f8c2a9e1b7d4f0a3c6e8b2d5f9a1c4e7b0d3f6a'
```

#### 7.8.3 API Key 模式查询数据

```bash
curl 'https://api.example.com/qhdata/share-schedule-flow/open-api/data/oa_7k2m9x4p?orderNo=SO202611160001' \
  -H 'X-API-Key: sk_8a1b3c5d7e9f0a2b4c6d8e0f1a3b5c7d9e0f2a4b6c8d'
```

#### 7.8.4 签名模式查询数据

```bash
TS=$(date +%s)
NONCE=$(openssl rand -hex 8)
CANONICAL="GET
/qhdata/share-schedule-flow/open-api/data/oa_7k2m9x4p
orderNo=SO202611160001&pageNum=1&pageSize=100
${TS}
${NONCE}"
SIGNATURE=$(printf '%s' "$CANONICAL" | openssl dgst -sha256 -hmac 'as_4f9c2a7e1b6d8f0a3c5e7b9d1f2a4c6e8b0d2f4a6c8e' -binary | openssl base64)

curl "https://api.example.com/qhdata/share-schedule-flow/open-api/data/oa_7k2m9x4p?orderNo=SO202611160001&pageNum=1&pageSize=100" \
  -H "X-App-Id: ak_9f2c7a1b4d6e8f0a2c4e6b8d" \
  -H "X-Timestamp: ${TS}" \
  -H "X-Nonce: ${NONCE}" \
  -H "X-Signature: ${SIGNATURE}"
```

#### 7.8.5 对接方 Token 缓存建议

- 缓存 `accessToken` 与 `expiresAt = 当前时间 + expiresIn`。
- 在到期前 5 分钟刷新，避免临界过期。
- 收到 401 时清空缓存并重新换取一次 Token，仍失败则停止重试并告警。
- 不要每次请求都换取 Token，避免产生不必要的认证开销。

---

## 8. 数据查询与安全

### 8.1 是否需要动态查数

需要。开放接口不能只支持“整表返回”，必须支持按配置字段过滤：

- 前端配置查询参数：参数名（驼峰）、对应字段（驼峰）、操作符、是否必填。
- 调用方按配置传值，例如 `?orderNo=SO...&createTimeStart=2026-01-01 00:00:00`。
- 后端只接受配置过的参数名，未配置的参数忽略，必填参数缺失返回 422。

### 8.2 项目现状与约束

当前项目：

- `infrastructure/components` 目录为空；
- 只有 `SqlSecurityUtil` 用于 SQL 节点的注入检测；
- 没有通用的 `SqlExecutor`、`ParameterizedSql`、JSqlParser 查询构建器；
- SQL 节点通过 `PreparedStatement` 执行，但开放接口需要更强的“禁止拼接 SQL + 单条 SELECT 校验”能力。

因此，本方案参考 GDP 项目 `gdp-accounting` 的 SQL 安全组件，新增本项目自己的 SQL 安全执行层。

参考文件：

- `gdp-accounting/src/main/java/cn/qhdata/gdpaccounting/infrastructure/components/SqlExecutor.java`
- `gdp-accounting/src/main/java/cn/qhdata/gdpaccounting/infrastructure/components/SqlSafetyValidator.java`
- `gdp-accounting/src/main/java/cn/qhdata/gdpaccounting/infrastructure/components/ParameterizedSql.java`
- `gdp-accounting/src/main/java/cn/qhdata/gdpaccounting/infrastructure/query/SelectSqlBuilder.java`
- `gdp-accounting/src/main/java/cn/qhdata/gdpaccounting/infrastructure/query/FilterConditionSqlBuilder.java`
- `gdp-accounting/src/main/java/cn/qhdata/gdpaccounting/domain/datasource/enums/DialectTypeMapping.java`

### 8.3 SQL 安全执行层

建议新增以下组件（包：`infrastructure/components`）：

| 组件 | 职责 |
|---|---|
| `SqlKind` | SQL 类型枚举：SELECT/INSERT/UPDATE/DELETE/CREATE_TABLE/TRUNCATE/DROP_TABLE/COMMENT |
| `ParameterizedSql` | 值对象：`sql` + `parameters`，所有业务值以 `?` 占位 |
| `SqlSafetyValidator` | JSqlParser 解析 + 单条语句校验 + 语句类型白名单 + 表名标识符安全校验 |
| `SqlExecutor` | 统一执行入口：先校验，再通过 `JdbcTemplate` 参数化执行 |
| `JdbcTemplateFactory` | 从已有 `DataSource` 创建 `JdbcTemplate`，不新建连接池 |
| `OpenApiSelectSqlBuilder` | 用 JSqlParser 对象模型构建开放接口 SELECT，禁止字符串拼接 |

#### 8.3.1 `SqlSafetyValidator` 校验规则

1. 使用 `CCJSqlParserUtil.parseStatements(sql)` 解析，必须成功。
2. 必须恰好一条语句，多语句直接拒绝。
3. 语句类型必须与声明的 `SqlKind` 一致；开放接口只允许 `SELECT`。
4. 通过 `TablesNamesFinder` 提取表名，逐个校验：
   - 去掉标识符引号；
   - 支持 `schema.table`：按 `.` 拆分后逐段校验；
   - 每段必须匹配 `^[A-Za-z_][A-Za-z0-9_]*$`。
5. 校验失败抛出异常，不执行任何 SQL。

> 适配点：GDP 的 `stripQuotes` 只处理单段标识符；本项目需要支持 `schema.table`，必须按 `.` 拆分逐段校验。

#### 8.3.2 `SqlExecutor` 执行规则

```java
public <T> List<T> query(JdbcTemplate jdbcTemplate,
                         ParameterizedSql parameterizedSql,
                         RowMapper<T> rowMapper) {
    validator.validate(parameterizedSql.getSql(), SqlKind.SELECT);
    jdbcTemplate.setQueryTimeout(queryTimeoutSeconds);
    return jdbcTemplate.query(parameterizedSql.getSql(),
            rowMapper,
            parameterizedSql.getParameters().toArray());
}
```

- 执行前必须经过 `SqlSafetyValidator`。
- 日志只记录 SQL 类型、参数个数、耗时，不记录参数值。
- 查询异常向上抛出，由开放接口层转换为通用错误，不暴露 SQL。

### 8.4 查询构建（禁止直接拼接 SQL）

使用 JSqlParser 对象模型构建，不拼接 SQL 字符串：

```text
PlainSelect
  ├── SelectItem[]（Column：实际 column）
  ├── FromItem（Table：schema + table，按方言引用）
  ├── WhereClause（AndExpression 组合条件）
  └── Limit（Offset + RowCount，安全整数）
```

#### 8.4.1 SELECT 字段

- 使用配置中保存的实际 `column`（下划线）构建 `Column`。
- 不把请求参数名、用户输入拼进 SELECT。
- 结果集按列顺序映射到配置的 `field`（驼峰）作为 JSON key，避免依赖数据库驱动对别名大小写的处理。

#### 8.4.2 FROM 表

- 表名来自数据库元数据解析结果。
- 按方言引用：
  - MySQL / StarRocks：反引号 `` `table` ``
  - 达梦 / Kingbase / PostgreSQL：双引号 `"table"`
- 模式名与表名分别设置到 JSqlParser `Table`，不要拼成一个带点的字符串。
- 引号字符在标识符内部需要转义（成对引号）。

#### 8.4.3 WHERE 条件

按配置的查询参数构建 JSqlParser 表达式，再用 `AndExpression` 组合：

| operator | JSqlParser 表达式 |
|---|---|
| eq | `EqualsTo` |
| ne | `NotEqualsTo` |
| gt | `GreaterThan` |
| ge | `GreaterThanEquals` |
| lt | `MinorThan` |
| le | `MinorThanEquals` |
| like | `LikeExpression` |

- 左值：配置中保存的实际 `column`。
- 右值：`JdbcParameter`，参数值按顺序放入 `ParameterizedSql.parameters`。
- `like`：参数值为 `%value%`。
- 不使用请求中的参数名作为列名。

#### 8.4.4 分页

- 使用 JSqlParser `Limit` + `Offset`。
- 值为校验后的安全整数（`LongValue`），不拼接用户原始字符串。
- `pageNum`、`pageSize` 均为可选：两者都不传时不分页，只追加 `LIMIT max-query-rows`（默认 10000）。
- 传入任一分页参数时：`pageNum` 默认 1；`pageSize` 默认 100。
- 实际 `pageSize = min(请求 pageSize, resultLimit, 全局 max-page-size)`，`max-page-size` 默认 10000。
- 不分页时实际返回行数 = `min(max-query-rows, resultLimit)`，同样多取 1 行判断是否被截断。
- `offset = (pageNum - 1) * pageSize`，不得超过 `max-offset`。
- 查询时多取 1 行判断 `hasNext`，不执行 count 查询。

#### 8.4.5 生成示例

配置：

```json
{
  "columns": [
    { "field": "id", "column": "id", "type": "BIGINT" },
    { "field": "orderNo", "column": "order_no", "type": "VARCHAR" },
    { "field": "status", "column": "status", "type": "VARCHAR" },
    { "field": "createTime", "column": "create_time", "type": "DATETIME" }
  ],
  "queryParams": [
    { "param": "orderNo", "column": "order_no", "operator": "eq", "required": false },
    { "param": "createTimeStart", "column": "create_time", "operator": "ge", "required": false }
  ]
}
```

请求：

```http
GET /qhdata/share-schedule-flow/open-api/data/oa_7k2m9x4p?orderNo=SO202611160001&createTimeStart=2026-01-01%2000:00:00&pageNum=1&pageSize=100
```

生成的参数化 SQL（PostgreSQL/达梦/Kingbase 示例）：

```sql
SELECT "id", "order_no", "status", "create_time"
FROM "t_order"
WHERE "order_no" = ? AND "create_time" >= ?
LIMIT 101 OFFSET 0
```

参数列表：

```text
["SO202611160001", 2026-01-01 00:00:00]
```

返回：

```json
{
  "code": 0,
  "message": "成功",
  "data": {
    "pageNum": 1,
    "pageSize": 100,
    "hasNext": false,
    "rows": [
      {
        "id": 1,
        "orderNo": "SO202611160001",
        "status": "PAID",
        "createTime": "2026-01-01 08:00:00"
      }
    ]
  }
}
```

### 8.5 字段驼峰映射

#### 8.5.1 元数据解析

保存配置时：

1. 调用 `DataScopeService.getTableFields(dataSourceName, schemaName, tableName)` 获取实际字段。
2. 对每个字段生成 `field = underlineToCamel(column)`。
3. 构建映射：
   - `field → column`
   - `camelToUnderline(field) → column`（兜底）
   - `column → field`
4. 前端传入驼峰 `field` 时：
   - 先按 `field` 精确匹配；
   - 再按 `camelToUnderline(field)` 匹配实际 `column`；
   - 仍匹配不到则保存失败。
5. 同一接口内 `field` 不允许重复；冲突时直接报错。

#### 8.5.2 转换规则

| 数据库字段 | 对外字段 |
|---|---|
| `id` | `id` |
| `order_no` | `orderNo` |
| `create_time` | `createTime` |
| `user_id` | `userId` |
| `amount` | `amount` |

说明：

- 只做标准下划线 ↔ 驼峰转换，不改变大小写语义。
- 如果数据库字段本身是驼峰，`field` 与其保持一致。
- 以元数据解析结果为准，前端不要自行转换。

### 8.6 参数类型转换

按配置字段的 `type` 转换：

| 类型关键字 | Java 类型 | 说明 |
|---|---|---|
| int / integer / bigint / smallint / tinyint / decimal / numeric / number / float / double / real | `BigDecimal` | 数值比较 |
| date | `java.sql.Date` | 支持 `yyyy-MM-dd` |
| datetime / timestamp | `java.sql.Timestamp` | 支持 `yyyy-MM-dd HH:mm:ss`、`yyyy-MM-dd'T'HH:mm:ss` |
| time | `java.sql.Time` | 支持 `HH:mm:ss` |
| bool / boolean | `Boolean` | `true` / `false` |
| 其他 | `String` | 字符串比较 |

- `like` 始终按字符串处理。
- 转换失败返回 422，并提示具体参数名。
- 参数值只作为 `PreparedStatement` 参数绑定，不进入 SQL 文本。

### 8.7 安全防护清单

| 风险 | 防护 |
|---|---|
| SQL 注入 | 禁止拼接 SQL；JSqlParser 对象模型 + `ParameterizedSql`；值全部参数化 |
| 非法 SQL | `SqlSafetyValidator` 校验单条 SELECT；拒绝多语句与 DML/DDL |
| 非法表/字段 | 数据源白名单 + 元数据解析 + 标识符安全模式校验 |
| 越权访问数据源 | 只能访问 `datasource-with-map` 中配置的数据源 |
| 数据量过大 | `resultLimit` + 全局 `max-page-size` + `max-query-rows` + `max-offset` |
| 慢查询 | `query-timeout-seconds` 默认 30 秒；只读连接 |
| 密钥泄露 | appSecret 加密存储；apiKey 哈希存储；明文仅返回一次 |
| 日志泄露 | 不记录 Token、API Key、签名、appSecret；参数值日志脱敏 |
| 重放攻击 | 签名模式校验时间戳 + Nonce 缓存 |
| 暴力破解 | 建议网关或后续版本增加限流；当前版本记录失败调用 |
| 传输安全 | 生产强制 HTTPS |

### 8.8 明确不支持的能力

以下能力不在当前版本范围，作为后续扩展点：

- 自定义 SQL 模板；
- 多表 JOIN；
- 聚合、分组、排序；
- 写操作（INSERT/UPDATE/DELETE）；
- 字段脱敏规则；
- IP 白名单；
- 调用频率限制；
- 调用统计报表。

---

## 9. 调用记录

### 9.1 记录范围

记录每次 `/qhdata/share-schedule-flow/open-api/data/{name}` 调用：

- 成功调用；
- 认证失败（能定位到接口时）；
- 参数错误；
- 查询失败。

Token 换取请求不写入调用记录；认证失败会在应用日志中记录。

### 9.2 记录内容

| 内容 | 说明 |
|---|---|
| 接口 | `api_id`、`api_name`、`display_name` 快照 |
| 调用方 | `app_id`、`client_ip` |
| 认证 | `auth_mode` |
| 请求 | `request_method`、`request_uri`、`query_params`（截断 2000 字符） |
| 结果 | `http_status`、`success`、`error_message`、`result_rows` |
| 性能 | `duration_ms` |
| 时间 | `created_at` |

### 9.3 脱敏要求

- 不记录 `Authorization`、`X-API-Key`、`X-Signature`、`appSecret`、`accessToken`。
- `query_params` 只记录业务查询参数，不记录 Header。
- 错误信息不包含 SQL、表结构、堆栈。
- 记录写入失败不影响接口响应，只记录应用日志。

### 9.4 查询方式

管理端通过 `GET /api/open-apis/call-records` 查询，支持：

- 按接口 ID；
- 按成功/失败；
- 按时间范围；
- 分页。

---

## 10. 有效期、启停与凭证管理

### 10.1 有效期

- `valid_start_time` 为空：立即生效。
- `valid_end_time` 为空：长期有效。
- 两者都存在时要求 `valid_start_time < valid_end_time`。
- Token 换取与数据请求都校验有效期：
  - 未到开始时间：403；
  - 已过结束时间：403。
- 前端列表使用 `expired`、`notStarted`、`validityText` 展示状态。

### 10.2 启停

- `status=1` 启用，`status=0` 停用。
- 每次数据请求实时校验，停用立即生效。
- 已签发的 Token 不会被删除，但会被拒绝。
- 前端操作后应刷新列表。

### 10.3 凭证重置

| 操作 | 影响 |
|---|---|
| 重置 appSecret | `credentialVersion + 1`，旧 Token 全部失效；签名模式需使用新 secret |
| 重置 apiKey | `apiKeyHash` 更新，旧 API Key 立即失效 |
| 切换 authMode | `credentialVersion + 1`，旧 Token 失效；新模式下按新凭证校验 |

- 新凭证明文仅返回一次。
- 前端必须在弹窗中提示用户复制保存。
- 重置前建议二次确认。

---

## 11. 前端对接指南

### 11.1 页面结构

#### 11.1.1 列表页

- 筛选条件：
  - 显示名称（模糊）
  - 接口名称（模糊）
  - 状态（启用/停用）
  - 认证方式（Token/API Key/签名）
- 表格列建议：
  - 显示名称
  - 接口名称
  - 认证方式
  - 数据源 / 表
  - 状态
  - 有效期
  - 最近调用时间
  - 操作
- 操作：
  - 启用/停用
  - 编辑
  - 预览
  - 导出文档
  - 重置凭证
  - 调用记录
  - 删除

#### 11.1.2 新增/编辑抽屉

分区：

1. 基本信息：显示名称、描述、认证方式。
2. 数据供给：数据源、模式、表、字段、查询参数、单次最大行数。
3. 有效期：开始时间、结束时间。
4. 备注。

#### 11.1.3 创建成功弹窗

展示：

- 接口名称（`name`）
- appId
- appSecret
- apiKey
- Token 接口路径、数据接口路径

提供复制按钮，并提示：

> 密钥仅展示一次，关闭后无法再次查看；丢失请重置凭证。重置后旧凭证立即失效。

### 11.2 数据源 / 表 / 字段联动

1. 调用 `GET /api/share-data-resources/data-scope-tree` 获取数据源→表树。
2. 选择表后，调用 `GET /api/open-apis/table-fields`：

```http
GET /api/open-apis/table-fields?dataSourceName=master&schemaName=&tableName=t_order
```

3. 使用返回的 `field` 渲染：
   - 字段多选；
   - 查询参数“对应字段”下拉。
4. `schemaName` 从表节点获取；MySQL 为空。
5. 切换数据源/表时，清空已选字段与查询参数，避免脏数据。

### 11.3 字段配置交互

- 字段多选：
  - 使用 `field`（驼峰）；
  - 为空表示全部字段；
  - 不支持自定义别名。
- 查询参数表格列：
  - 参数名（输入，默认与字段 `field` 相同，可修改）；
  - 对应字段（下拉，来自 `table-fields` 的 `field`）；
  - 操作符（下拉：eq/ne/gt/ge/lt/le/like）；
  - 是否必填（开关）。
- 分页参数提示：`pageNum`、`pageSize` 的默认值与上限通过 `GET /api/open-apis/preset-params` 获取，用于表单提示与校验；两者均不传时接口不分页。
- 参数名校验：
  - 不可重复；
  - 建议只使用字母、数字、下划线，且以字母开头；`pageNum`、`pageSize` 允许使用，配置后按业务参数处理。
- 同一接口内 `field` 不可重复；字段多选与查询参数选择都应以 `field` 作为唯一标识。
- 提交时只传 `field`，后端负责映射到实际 `column`。
- 接口返回的数据行 key 为驼峰 `field`，与前端配置一致。

### 11.4 表单校验

| 字段 | 规则 |
|---|---|
| displayName | 必填，1-100 字符 |
| description | 最长 500 字符 |
| authMode | 必填，1/2/3 |
| dataSourceName | 必填 |
| tableName | 必填 |
| columns | 可空；新增时为空表示全部字段，修改时为空表示清空；选择时必须是 `table-fields` 返回的 `field` |
| queryParams[].param | 必填，唯一；允许 `pageNum/pageSize` |
| queryParams[].field | 必填，必须属于当前表 |
| queryParams[].operator | 必填，枚举值 |
| resultLimit | 1-10000 |
| validStartTime / validEndTime | 结束必须晚于开始；可为空 |

### 11.5 密钥展示与安全

- 列表/详情永远不返回 appSecret / apiKey 明文。
- 创建/重置后只弹一次，关闭后不可再查看。
- 提供复制按钮，并提示用户妥善保存。
- 前端不得将密钥写入 localStorage、URL、日志或埋点。
- 建议在页面上提供“重置凭证”入口，并做二次确认。

### 11.6 认证模式切换提示

- 切换认证模式后，旧 Token 失效，需要通知对接方重新获取凭证。
- 静态 API Key 模式建议同时设置较短的有效期。
- 签名模式对对接方实现要求较高，切换前应与对接方确认。

### 11.7 错误码与前端提示

管理端常见错误：

| 场景 | 提示 |
|---|---|
| 数据源不存在 | 数据源不可用，请检查 Nacos 配置 |
| 表/字段不存在 | 表或字段已变更，请重新选择 |
| field 重复 | 字段名重复，请检查配置 |
| 参数名重复 | 查询参数名不可重复 |
| 有效期清空 | 修改时传空字符串或 `null` 均可清空 |
| 有效期错误 | 结束时间必须晚于开始时间 |
| 接口不存在 | 接口不存在或已删除 |

开放端错误码见第 7.7 节。

### 11.8 联调建议

1. 先新增接口，保存 appId/appSecret/apiKey。
2. 在“预览”中验证字段与查询条件。
3. 使用 Token 模式换取 Token，并调用数据接口。
4. 切换 API Key 模式，验证 `X-API-Key`。
5. 切换签名模式，使用第 7.8.4 节的脚本验证签名。
6. 停用接口，确认返回 403。
7. 重置凭证，确认旧 Token/旧 Key 失效。
8. 查看调用记录，确认参数、状态、耗时正确。

---

## 12. 后端实现参考

> 本节为研发落地建议，本次交付不修改业务代码。

### 12.1 包结构

```text
domain/openapi/
  entity/
    OpenApiConfig.java
    OpenApiCallLog.java
  enums/
    OpenApiStatusEnum.java
    OpenApiAuthModeEnum.java
    OpenApiFilterOperatorEnum.java
    OpenApiCredentialTypeEnum.java
  dto/
    OpenApiConfigEditDTO.java
    OpenApiConfigQuery.java
    OpenApiConfigVO.java
    OpenApiCredentialVO.java
    OpenApiTokenRequest.java
    OpenApiTokenVO.java
    OpenApiDataResult.java
    OpenApiCallLogQuery.java
    OpenApiCallLogVO.java
    OpenApiTableFieldVO.java
  mapper/
    OpenApiConfigMapper.java
    OpenApiCallLogMapper.java
  repository/
    OpenApiConfigRepository.java
    OpenApiCallLogRepository.java
  service/
    OpenApiConfigService.java
    OpenApiTableMetadataService.java
    OpenApiAuthService.java
    OpenApiDataService.java
    OpenApiCallLogService.java
  exception/
    OpenApiException.java

infrastructure/
  cache/
    OpenApiTokenCache.java
  components/
    SqlKind.java
    ParameterizedSql.java
    SqlSafetyValidator.java
    SqlExecutor.java
    JdbcTemplateFactory.java
  query/
    OpenApiSelectSqlBuilder.java
  configurations/
    OpenApiProperties.java
    OpenApiConfiguration.java
  utils/
    OpenApiCredentialUtil.java
    OpenApiNameUtil.java

application/service/
  IOpenApiApplicationService.java
  impl/OpenApiApplicationServiceImpl.java

resource/
  OpenApiConfigResource.java
  OpenApiResource.java
```

### 12.2 关键类职责

| 类 | 职责 |
|---|---|
| `OpenApiConfigService` | 配置 CRUD、随机名称/凭证生成、字段解析、有效期校验 |
| `OpenApiTableMetadataService` | 复用 `DataScopeService.getTableFields`，返回驼峰字段与类型 |
| `OpenApiAuthService` | Token 签发/校验、API Key 校验、签名校验、启停/有效期校验 |
| `OpenApiDataService` | 参数解析、字段映射、查询构建、结果映射、调用记录 |
| `OpenApiCallLogService` | 调用记录写入与查询 |
| `OpenApiTokenCache` | Token 缓存、Nonce 防重放缓存 |
| `SqlExecutor` | SQL 校验 + `JdbcTemplate` 参数化执行 |
| `SqlSafetyValidator` | 单条 SELECT、标识符安全校验 |
| `OpenApiSelectSqlBuilder` | JSqlParser 对象模型构建 SELECT/WHERE/LIMIT |
| `OpenApiCredentialUtil` | 随机串、SHA-256、HMAC-SHA256、常量时间比较 |
| `OpenApiNameUtil` | `underlineToCamel` / `camelToUnderline` |

### 12.3 关键实现说明

#### 12.3.1 实体

- `OpenApiConfig` 继承 `DataEntity`，复用 `id/created_at/updated_at/deleted_at` 与 `@TableLogic`。
- `OpenApiCallLog` 继承 `BaseEntity`，单独声明 `createdAt` 并使用 `@TableField(fill = FieldFill.INSERT)` 自动填充。
- `columns_config`、`query_params_config` 以 JSON 文本存储，DTO/VO 使用结构化数组，服务层用 Jackson 序列化/反序列化。

#### 12.3.2 凭证生成

| 凭证 | 生成规则 | 存储 |
|---|---|---|
| name | `oa_` + 12 位小写字母/数字，`SecureRandom` | 明文 |
| appId | `ak_` + 24 位十六进制 | 明文 |
| appSecret | `as_` + 32 字节随机数的 Base64URL（无填充） | AES-GCM 密文 |
| apiKey | `sk_` + 32 字节随机数的 Base64URL（无填充） | SHA-256 摘要 |

- 生成后检查数据库唯一性，冲突则重试，最多 5 次。
- appSecret 需要支持 HMAC 计算，因此必须可逆解密，使用 `AesCryptoUtil`。
- apiKey 只用于静态比较，使用 SHA-256 摘要即可。
- 明文只在创建/重置响应中返回一次。

#### 12.3.3 Token

- 不透明随机 Token：32 字节随机数 Base64URL。
- 缓存 key：`open-api:token:{sha256(token)}`。
- 缓存 value：`{apiId, appId, credentialVersion, expireAt}`。
- TTL：`share-schedule-flow.open-api.token-ttl-seconds`，默认 7200 秒。
- 校验时同时检查：
  - 缓存存在；
  - `apiId` 匹配；
  - `credentialVersion` 与配置一致；
  - 配置存在、启用、在有效期内。
- 多实例必须使用 Redis。

#### 12.3.4 签名

- 从 `X-App-Id` 定位接口，校验 appId 一致。
- 时间戳偏差 `sign-clock-skew-seconds`，默认 300 秒。
- Nonce 缓存 key：`open-api:nonce:{appId}:{nonce}`，TTL `nonce-cache-ttl-seconds`，默认 600 秒。
- `CacheProvider` 需增加 `putIfAbsent`，保证 Nonce 原子写入；Memory/Redis 两个实现同步补充。
- 使用 `MessageDigest.isEqual` 做常量时间比较。

#### 12.3.5 SQL 构建

- `OpenApiDataService` 不直接拼接 SQL。
- 调用 `OpenApiSelectSqlBuilder` 生成 `ParameterizedSql`。
- `OpenApiSelectSqlBuilder` 使用 JSqlParser：
  - `PlainSelect` + `SelectItem`；
  - `Table` 设置 schema/name；
  - `AndExpression` 组合条件；
  - `JdbcParameter` 作为值；
  - `Limit` + `Offset` 使用安全整数。
- 交给 `SqlExecutor.query`，内部先 `SqlSafetyValidator.validate(sql, SqlKind.SELECT)`。
- `JdbcTemplateFactory` 从 `DynamicRoutingDataSource.getDataSources().get(dataSourceName)` 获取 `DataSource`，`new JdbcTemplate(dataSource)`，不新建连接池。
- 查询超时通过 `JdbcTemplate.setQueryTimeout` 设置。

#### 12.3.6 结果映射

- 使用 `JdbcTemplate.query(sql, params, rowMapper)`，在 `RowMapper` 中按列顺序读取。
- 按配置的 `columns` 顺序：
  - `rs.getObject(i + 1)`；
  - key = `field`；
  - 值转换：
    - `Timestamp` → `yyyy-MM-dd HH:mm:ss`
    - `Date` → `yyyy-MM-dd`
    - `Time` → `HH:mm:ss`
    - `byte[]` → Base64
    - `Clob` → String
    - `BigDecimal` → 原样
- 不依赖数据库别名大小写。
- 多取 1 行判断 `hasNext`，返回前丢弃多余行。

#### 12.3.7 调用记录

- 在 `OpenApiDataService` 的 `finally` 中记录。
- 记录写入使用独立 repository 调用，不参与业务事务。
- 记录失败只写应用日志，不影响响应。
- `query_params` 使用 Jackson 序列化，截断 2000 字符。
- 不记录 Header 与凭证。

#### 12.3.8 开放端状态码

- `OpenApiResource` 返回 `ResponseEntity<CommonResult<?>>`。
- 认证失败返回 401；停用/过期返回 403；不存在返回 404；参数错误返回 422；查询失败返回 500。
- 避免全局异常处理器把所有异常统一转换为 HTTP 200。
- 非预期异常在 Controller 捕获并返回 500 通用错误，同时记录服务端日志。

### 12.4 缓存与并发

| 场景 | 实现 |
|---|---|
| Token 缓存 | `CacheProvider` + TTL；Redis 多实例共享 |
| Nonce 防重放 | `CacheProvider.putIfAbsent` + TTL |
| 配置读取 | 每次请求查库；后续可加本地缓存 |
| 凭证重置 | `credentialVersion + 1`，无需遍历删除 Token |
| 启停/有效期 | 每次请求实时查配置，立即生效 |

### 12.5 事务

- 管理端新增/修改/删除/重置凭证使用 `@DSTransactional`。
- 调用记录独立写入，不加入业务事务。
- 预览不写调用记录。

---

## 13. 部署与配置

### 13.1 Nacos 配置

```yaml
share-schedule-flow:
  open-api:
    token-ttl-seconds: 7200          # Token 有效期（秒）
    sign-clock-skew-seconds: 300     # 签名时间戳允许偏差（秒）
    nonce-cache-ttl-seconds: 600     # Nonce 防重放缓存时间（秒）
    default-page-size: 100           # 默认每页行数
    max-page-size: 10000             # 全局最大每页行数
    max-query-rows: 10000            # 不分页查询的最大返回行数
    max-offset: 100000               # 最大分页偏移
    query-timeout-seconds: 30        # 查询超时（秒）
```

### 13.2 网关配置

- 免密路径：`/qhdata/share-schedule-flow/open-api/**`
- 管理端路径：`/qhdata/share-schedule-flow/api/open-apis/**`，保持登录鉴权
- 建议网关增加：
  - HTTPS 强制跳转；
  - 请求体大小限制；
  - 基础限流（后续版本）；
  - 访问日志（不记录 Authorization）。

示例（以实际网关为准）：

```yaml
routes:
  - id: open-api
    uri: lb://share-schedule-flow
    predicates:
      - Path=/qhdata/share-schedule-flow/open-api/**
    filters:
      - StripPrefix=0
```

> 注意：文档中的路径为网关访问路径，带项目前缀 `/qhdata/share-schedule-flow`；如果网关转发时剥离该前缀，签名模式下的“请求路径”必须改为后端实际收到的路径（如 `/open-api/...`）。

### 13.3 多实例与缓存

- 单实例：Memory 缓存可用。
- 多实例：必须使用 Redis，保证 Token 与 Nonce 共享。
- 建议配置：

```yaml
spring:
  cache:
    type: redis
```

### 13.4 数据库脚本

- 本文档提供 MySQL 8 DDL。
- 达梦/Kingbase 需按项目规范转换：
  - `bigint(20)` → `bigint`
  - `tinyint(4)` → `tinyint` / `smallint`
  - `datetime` → `timestamp` / `datetime`
  - `AUTO_INCREMENT` → 序列/自增列
  - 索引/唯一键语法按方言调整
- 上线前需在目标数据库执行并验证。

---

## 14. 测试与验收

### 14.1 单元测试建议

| 测试类 | 覆盖点 |
|---|---|
| `OpenApiNameUtilTest` | `create_time → createTime`、`user_id → userId`、`id → id`、异常输入 |
| `OpenApiSelectSqlBuilderTest` | 字段选择、schema/表引用、各操作符、AND 组合、分页、MySQL/PG 方言 |
| `SqlSafetyValidatorTest` | 单条 SELECT 通过；多语句、UPDATE/DELETE、非法表名拒绝 |
| `OpenApiAuthServiceTest` | Token 签发/校验、API Key、签名、时间戳偏差、Nonce 重放、停用/过期 |
| `OpenApiDataServiceTest` | 参数必填、类型转换、分页上限、hasNext、驼峰结果映射 |
| `OpenApiConfigServiceTest` | field→column 映射、重复 field 拒绝、随机名称、凭证重置版本 |
| `OpenApiCallLogServiceTest` | 成功/失败记录、参数截断、查询过滤 |

### 14.2 联调验收用例

| 用例 | 预期 |
|---|---|
| 新增接口并保存凭证 | 返回 appId/appSecret/apiKey，列表不显示明文 |
| Token 换取成功 | 返回 accessToken/expiresIn |
| Token 模式查询 | 返回 200，rows key 为驼峰 |
| API Key 模式查询 | 返回 200 |
| 签名模式查询 | 返回 200 |
| 签名时间戳过期 | 401 |
| Nonce 重复 | 401 |
| 停用接口后查询 | 403 |
| 有效期外查询 | 403 |
| 必填参数缺失 | 422 |
| pageSize 超过上限 | 按上限截断，不报错 |
| 未配置参数 | 忽略 |
| 重置 appSecret 后旧 Token | 401 |
| 重置 apiKey 后旧 Key | 401 |
| 调用记录 | 能看到成功/失败、耗时、行数、IP |
| 数据源不在白名单 | 保存失败 |
| 表/字段不存在 | 保存失败 |
| SQL 注入参数值 | 按普通字符串查询，不产生注入 |

### 14.3 安全检查

- 确认所有开放端接口都在 `/qhdata/share-schedule-flow/open-api/**` 下，网关免密范围准确。
- 确认管理端接口未暴露到 `/qhdata/share-schedule-flow/open-api/**`。
- 确认日志中无 appSecret、apiKey、accessToken、签名。
- 确认 `SqlSafetyValidator` 对所有查询生效。
- 确认数据源白名单在保存与运行两个阶段都校验。
- 确认 HTTPS 已启用。
- 确认 Redis 已配置（多实例）。

---

## 15. 附录

### 15.1 接口清单速查

| 类型 | 方法 | 路径 | 说明 |
|---|---|---|---|
| 管理 | POST | `/api/open-apis/add` | 新增 |
| 管理 | POST | `/api/open-apis/update` | 修改 |
| 管理 | POST | `/api/open-apis/toggle-status` | 启停 |
| 管理 | POST | `/api/open-apis/delete` | 删除 |
| 管理 | GET | `/api/open-apis/list` | 列表 |
| 管理 | GET | `/api/open-apis/detail` | 详情 |
| 管理 | POST | `/api/open-apis/reset-credential` | 重置凭证 |
| 管理 | POST | `/api/open-apis/preview` | 预览 |
| 管理 | GET | `/api/open-apis/call-records` | 调用记录 |
| 管理 | GET | `/api/open-apis/table-fields` | 表字段（驼峰） |
| 管理 | GET | `/api/open-apis/preset-params` | 预设请求参数（分页） |
| 开放 | POST | `/qhdata/share-schedule-flow/open-api/auth/token` | 换取 Token |
| 开放 | GET | `/qhdata/share-schedule-flow/open-api/data/{name}` | 查询数据 |

> 管理端表格中为后端路由；网关实际访问地址需加项目前缀 `/qhdata/share-schedule-flow`，例如 `/qhdata/share-schedule-flow/api/open-apis/list`。

### 15.2 关键字段速查

| 字段 | 说明 |
|---|---|
| `name` | 随机接口名，URL 路径 |
| `displayName` | 显示名称 |
| `authMode` | 1=Token；2=API Key；3=签名 |
| `appId` | 应用 ID |
| `appSecret` | 应用密钥（仅创建/重置返回） |
| `apiKey` | 静态 Key（仅创建/重置返回） |
| `credentialVersion` | 凭证版本，重置/切换模式递增 |
| `dataSourceName` | 数据源 |
| `schemaName` | 模式名 |
| `tableName` | 表名 |
| `columns[].field` | 对外驼峰字段 |
| `columns[].column` | 数据库下划线字段 |
| `queryParams[].param` | 对外参数名（驼峰） |
| `queryParams[].field` | 对应字段（驼峰） |
| `queryParams[].operator` | eq/ne/gt/ge/lt/le/like |
| `resultLimit` | 单次最大行数 |
| `status` | 0=停用；1=启用 |
| `validStartTime` | 有效期开始 |
| `validEndTime` | 有效期结束 |

### 15.3 错误码速查

| code | 说明 |
|---|---|
| 0 | 成功 |
| 400 | 请求格式错误 |
| 401 | 认证失败 |
| 403 | 接口停用/不在有效期 |
| 404 | 接口不存在 |
| 409 | 名称/appId 冲突 |
| 422 | 参数错误/分页超限 |
| 500 | 系统错误/查询失败 |

### 15.4 变更记录

| 版本 | 日期 | 说明 |
|---|---|---|
| v1.0 | 2026-11-16 | 初版：功能设计、三种认证、数据模型、接口契约、前端对接、SQL 安全执行 |
