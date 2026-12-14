# 架构规范基线（可执行版）

> **本文件是技能内置快照**，随技能一起分发，可离线独立使用。
> 原始维护位置：`/Users/laizebiao/Skills/PHP架构规范基线.md`。若该原始文件存在且已更新，以原始文件为准；不可读时直接用本快照，不阻断。
> 快照内的外部链接（`架构规范基线参考.txt` 等）指向技能包外部，离线时可能不可用，属正常现象。

- 版本：v1.0
- 生效日期：2026-12-10
- 快照时间：2026-12-11
- 适用范围：新建 PHP 项目（A 轨）、存量 PHP 7.4 项目（B 轨）
- 与 `架构规范基线参考.txt` 的关系：参考文档保留为原始输入，本文件为可执行基线，冲突时以本文件为准

## 0. 使用方式

条款分三级：

- **【红线】** 机器可检查，违反即阻断合并
- **【约定】** 人工评审检查
- **【待定】** 尚未决策，见 §12，必须带负责人与截止日期

双轨：

- **A 轨** = 新项目，以最新稳定版为准
- **B 轨** = 存量 PHP 7.4 项目，冻结维护
- 通用条款两轨都适用；轨内条款仅对本轨生效；**A 轨条款不得套用到 B 轨**（会产出跑不了的代码）

前提假设（待确认，见 §12-T1）：同一套代码需同时在 MariaDB 与至少一种国产库（达梦 / 金仓 / 崖山等）上运行。

## 1. 技术基线

### 1.1 A 轨（新项目）

| 层 | 选型 | 约束 |
|---|---|---|
| PHP | 8.5（可选 8.4） | Laravel 13 支持矩阵为 **8.3–8.5**；即使 PHP 发布更新的版本，A 轨也不得超出该上限，须等 Laravel 支持 |
| 框架 | Laravel `^13.0` | 2026-03-17 发布，安全维护至 2028-03-17 |
| 前端交互 | Livewire `^4.0` | v4.2.0（2026-02-27）起才支持 Laravel 13；**禁止 3.x** |
| 模板 | Blade | — |
| 样式 | Vite + Tailwind 编译产物 | **【红线】** 生产禁用 Play CDN；MVP 例外必须登记退出条件（§12-T5） |
| 数据库 | 见 §1.3 | 可移植性优先于版本新度 |
| 测试 | Pest（钉死与 Laravel 13 兼容的稳定版）+ Livewire 测试助手 | — |
| 代码质量 | Pint（laravel preset）+ PHPStan + Larastan（均钉死版本） | PHPStan 起步 level 8 |
| AI 工具 | Claude Code + Laravel Boost | MCP 仅限开发环境 |
| 版本控制 | git + Conventional Commits + 主干保护 | 禁止直推主干 |

### 1.2 B 轨（存量 PHP 7.4，冻结维护）

定位：**【约定】** 只修 bug 与安全漏洞，不加新特性、不引新依赖、不做结构重构。

| 层 | 选型 | 说明 |
|---|---|---|
| PHP | 7.4 | 2022-11-28 已 EOL，必须保留 CVE 回补流程（§5） |
| 框架 | Laravel ≤ 8.x | Laravel 9 起要求 PHP 8.0+ |
| 前端交互 | Livewire 2.x | 无 PHP 8 属性、无 `#[Locked]` |
| 测试 | PHPUnit 9 或 Pest 1.x | Pest 2+ 要求 PHP 8.1 |
| 代码质量 | PHPStan（level 5 起）+ 容器化 Pint 或 php-cs-fixer | Pint 本体要求 PHP 8.1+，不能直接跑在 7.4 |
| AI 工具 | Claude Code，**无 Boost** | 见 §10.3 |
| 数据库 | 维持现状 | 不随 A 轨升级 |

**【红线】** B 轨禁止出现 PHP 8 语法：enum、readonly、构造器属性提升、`match`、nullsafe `?->`、属性（`#[...]`）、命名参数、联合类型、`never` / `mixed` 类型。

### 1.3 数据库与国产库兼容（两轨共用，约束最强）

选型原则：**可移植性优先于版本新度**。数据库版本由国产库兼容矩阵反推，不由 MariaDB 的新度决定。

**【红线】驱动前置校验**：选型前必须实测并记录「PHP 版本 × CPU 架构（amd64 / arm64）× 国产库版本」的驱动可用性矩阵。本仓已知风险：达梦驱动需从官方安装包按架构提取，不可跨架构混用；崖山在部分 PHP 版本上仅 arm64 可用；低版本 PHP 可能缺少对应驱动。**A 轨 PHP 版本 = min(Laravel 13 要求, 国产库驱动支持的最高版本)**。

**【红线】SQL 可移植性，禁止：**

- `DB::raw()` / `selectRaw` / 原生 SQL 拼接
- 方言语法与函数：`ON DUPLICATE KEY UPDATE`、`ON CONFLICT`、`INSERT IGNORE`、JSON 函数、窗口函数、`LIMIT` 变体、对序列 / `AUTO_INCREMENT` 语义的依赖
- 存储过程、触发器、含业务逻辑的视图
- 迁移中使用 `enum()`、`unsigned`、`json` / `jsonb`、`->after()`、数据库特有索引类型
- 依赖数据库做数据回填（`UPDATE ... JOIN` 等），回填一律走应用层 `chunk`

**【约定】** 迁移只用可移植列类型（`bigIncrements` / `string` / `integer` / `bigInteger` / `decimal` / `boolean` / `dateTime` / `text`）；字符集与排序规则由连接配置统一声明，不在迁移里写死；每个迁移必须可逆，或显式标注不可逆及原因。

**【约定】** 测试矩阵：CI 至少跑 MariaDB + PostgreSQL（作为金仓的协议代理）；国产库因授权与容器化限制做定期人工回归。**禁止用 sqlite in-memory 作为唯一测试库**（会掩盖方言与严格模式差异）。

**【待定】** A 轨 MariaDB 目标版本：候选 11.8（Debian / Ubuntu LTS 自带，维护至 2028-06）或 12.3（至 2029-06）；10.11（至 2028-02）不再作为推荐目标，10.6 已于 2026-07-06 EOL。最终取值取决于 §12-T2 的国产库矩阵结果。

## 2. 分层架构

调用链（两轨共用）：

```
HTTP 请求 → Route（中间件）→ Controller / Livewire 组件 → Service → Eloquent Model → 数据库
```

| 层 | 职责 | 禁止 |
|---|---|---|
| Route | URL 映射、中间件挂载、路由模型绑定 | 业务逻辑 |
| Controller / Livewire | 接收输入、输入格式校验、授权、调用 Service、返回响应 | 业务规则、直接写库、绕过 Service |
| Service | 业务规则、事务边界、领域异常 | 输入格式校验、留痕写入、HTTP 概念 |
| Eloquent Model | 数据访问、关联、访问器 / 转换、作用域 | 业务规则、跨表事务 |

**【红线】** 输入格式校验在输入层（Controller 用 FormRequest，Livewire 用 `rules()` 或属性式校验）；业务不变量在 Service，抛领域异常，由 `bootstrap/app.php` 的 `withExceptions` 统一映射为响应。

**【红线】** 写操作必须包在 `DB::transaction` 中；Job / 通知 / 邮件 / 外部调用必须 `afterCommit`，避免事务回滚后副作用已发出。

**【红线】** 禁止 Query Builder 批量写（`DB::table()->insert/update/delete`、`Model::query()->update/delete`、`upsert`、`insertOrIgnore`）。原因：批量写绕过模型事件与 Observer，使写入口无法统一收敛（模型事件是留痕、权限校验、缓存失效等横切能力的共同挂载点），且批量写无法逐条校验业务不变量。

**【约定】** 不引入 Action / Repository / 领域模型层。业务层沿用 Service，单个方法只做一件事。理由：MVP 阶段新增分层只会制造"这段逻辑放哪一层"的争论，且与 Laravel 生态默认词汇不一致。

**【红线】** Livewire 专项（A 轨）：敏感 public 属性加 `#[Locked]`；每个 action 开头显式授权；组件内禁止业务逻辑。

**【红线】** Livewire 专项（B 轨）：敏感状态不得放 public 属性（改用 protected / session）；每个 action 显式授权。

**【红线】** 授权必须在入口层显式执行（`Gate::authorize` / Policy），默认拒绝。`Policies/` 目录存在不等于已授权。

## 3. 目录结构

**【约定】** 遵循框架默认骨架，不逐项枚举（避免与框架升级漂移）。新增顶层目录需 ADR 说明用途与边界。

A 轨补充约定：

- `Support/` 只放框架无关的工具类；业务相关一律进 `Services/`
- `Enums/` 放状态与类型枚举
- `Observers/` 只做副作用（启用审计时含留痕），不做业务判断
- `Jobs/`、`Events/`、`Listeners/`、`Notifications/` 按框架默认
- `Policies/` 必须在入口层被调用

B 轨：不新建目录，沿用现状。

## 4. 编码规范

### 4.1 通用（两轨）

- **【约定】** 命名：类 PascalCase、方法 camelCase、表 / 列 / 配置 snake_case、路由名点分
- **【红线】** URL 一律烤串式（`/delete-check`），**禁止驼峰**（`/deleteCheck`）
- **【红线】** 禁止 `$request->all()` 直接灌入 `create()` / `update()`；必须用 `validated()` 或显式字段
- **【约定】** 状态与类型优先用枚举（A 轨）或类常量（B 轨）
- **【约定】** 不写吞异常的空 `try/catch`；异常只在边界处理

### 4.2 A 轨

- **【红线】** `declare(strict_types=1)`
- 可用：构造器属性提升、`readonly`、枚举、`match`、nullsafe

### 4.3 B 轨

- **【红线】** 见 §1.2 的 PHP 8 语法禁令
- **【约定】** AI 改 B 轨代码时，必须在提示与提交信息中声明目标运行时为 PHP 7.4

## 5. 安全基线

- **【红线】** 生产 `APP_DEBUG=false`；`.env` 不入库；密钥走环境变量或密钥管理
- **【红线】** 禁止未参数化的 `DB::raw` / 字符串拼接 SQL
- **【红线】** 禁止用 `{!! !!}` 渲染用户数据
- **【红线】** 上传文件必须校验类型、大小与存储路径，不落在可执行目录
- **【红线】** 写接口必须挂限流中间件；登录与重置密码接口需更严格限流
- **【红线】** `composer audit` 进 CI；B 轨 PHP 7.4 已 EOL，必须维护 CVE 回补流程（使用官方 php-src 对应 CVE 分支的补丁，不可跨来源混用）
- **【红线】** AI 工具：MCP / Boost 仅连接开发环境；禁止配置生产库凭据；禁止让 AI 接触生产数据（含 PII）
- **【约定】** 会话：生产 `SESSION_SECURE_COOKIE=true`、会话加密、登录后重生成 session id
- **【约定】** 安全响应头（CSP、HSTS、X-Frame-Options）由中间件统一设置

## 6. 数据纪律

### 6.1 通用

- **【红线】** `database/migrations/` 是表结构唯一事实源；禁止在应用代码或运维脚本里直接改表结构
- **【红线】** 金额用 `decimal`，禁止 float / double
- **【红线】** 时间统一以 UTC 存储，展示层转换
- **【约定】** 外键与索引策略在迁移中显式声明；软删字段统一 `deleted_at`
- **【约定】** 不可逆迁移必须走 expand-contract（先加后删，分两次发布），禁止单次发布内删列

### 6.2 留痕 / 审计（**可选能力，两轨共用**）

定位：审计是**可选能力**，非必须实施项。项目按需启用；未启用不构成违规，也不得以"合规"为由强制接入。

**【约定】** 若启用，最低要求：**不可漏、不可删、可追溯**（操作者、时间、对象、变更前值、变更后值）。是否覆盖读取与导出行为见 §12-T4。

**【约定】** 实现方式是「应用层统一写入口 + 数据库权限收敛」，不是单纯 Observer：

- 应用层：所有写必须经由 Service 的写方法（§2 已禁止批量写与绕过 Service）
- 数据库：审计表只授予应用账号 `INSERT` + `SELECT`，不授 `UPDATE` / `DELETE`；审计表与业务表分属不同 schema / 表空间；DBA 权限与应用账号分离

**【约定】** 已否决方案及理由：

- 仅靠 Observer / 模型事件：`Model::query()->update()`、`DB::table()->insert()`、`upsert` 都不触发事件，会静默漏记
- 仅靠数据库触发器：方言差异大、国产库不可控、无法记录操作者上下文

**【约定】** 审计失败是否回滚业务必须显式决策（§12-T3）。默认同事务回滚；若选择不回滚，必须记录失败并告警，且具备补偿机制。

**【约定】** 留存期限与归档介质见 §12-T4；归档后原表只读，禁止物理删除审计记录。

### 6.3 B 轨留痕整改（仅在启用审计时）

**【约定】** 冻结维护下不做框架级改造。整改范围：盘点全部写路径 → 收敛数据库账号权限 → 对存量缺口出具书面说明。不引入新的审计框架。

## 7. 测试规范

A 轨：

- **【红线】** 每个 Model 必须有 Factory
- **【红线】** Service 写方法必须有单测；每个路由必须有 feature 测试；Livewire 组件用 `Livewire::test()`
- **【约定】** Service 层覆盖率门槛建议 ≥ 80%；`pest --parallel`
- **【红线】** 禁止 `skip` / `only` 残留进主干

B 轨：

- **【约定】** 只补回归测试，不追覆盖率，不改测试框架

两轨共用：

- **【红线】** 测试库不得只用 sqlite in-memory，见 §1.3 测试矩阵

## 8. 质量门槛

A 轨 CI 必须全绿：

```
composer audit
vendor/bin/pint --test
vendor/bin/phpstan analyse --level=8
vendor/bin/pest --parallel
红线扫描（§11）
```

B 轨 CI：`composer audit` + `phpstan --level=5` + `phpunit` + 红线扫描。

**【红线】** 禁止绕过质量门槛（`--no-verify`、跳过 CI、无说明的 `@phpstan-ignore`）。

## 9. 部署

A 轨：

- **【红线】** `composer install --no-dev --optimize-autoloader`；`config` / `route` / `view` / `event` 缓存
- **【红线】** `php artisan migrate --force`；**禁止** `migrate:fresh` / `db:wipe` 上生产
- **【约定】** 队列 worker 守护 + 发布后 `queue:restart`；scheduler cron；opcache；日志轮转
- **【约定】** 发布前备份 + 明确回滚步骤（含不可逆迁移的处理）

B 轨：**【约定】** 仅允许补丁级发布，沿用现有发布流程。

## 10. AI 协作约定

### 10.1 通用（两轨）

- **【红线】** `CLAUDE.md` / `AGENTS.md` 必须指向本文件；AI 改动前先读对应章节
- **【红线】** AI 产出不得绕过质量门槛；必须给出测试与静态分析的实际运行输出，不接受"已完成"式声明
- **【红线】** 引入新依赖前先查 `composer.json` 已有依赖并说明为何不够用；B 轨原则禁止引入新依赖
- **【红线】** AI 禁止修改 `.env`、执行破坏性命令（`migrate:fresh`、`db:wipe`、`git push --force`）、连接生产库
- **【约定】** AI 提交同样遵守 Conventional Commits，提交信息需说明影响范围

### 10.2 A 轨

- **【红线】** 写 Laravel 13 / Livewire 4 的 API 前必须通过 Boost 查文档，禁止凭模型记忆（版本漂移是 AI 最高频错误来源）
- **【约定】** 涉及国产库时禁止凭记忆写方言 SQL，一律以 §1.3 可移植清单为准

### 10.3 B 轨

- **【红线】** 无 Boost，必须读本地 vendor 源码与对应版本的官方文档快照
- **【红线】** 提示与提交信息中必须声明目标运行时为 PHP 7.4；产出后必须用 PHP 7.4 语法检查（`php -l` + PHPStan）验证

## 11. 红线清单（机器可检查）

编号与技能 `qianhai-php-arch` 的 `references/redline-scan.sh` 一一对应。

### 两轨通用

| # | 红线 | 检查方式 |
|---|---|---|
| G1 | URL 一律烤串式，禁止驼峰 | 扫 `routes/` |
| G2 | 写操作必须在事务中 | PHPStan 规则 + 评审 |
| G3 | 副作用必须 afterCommit | grep `dispatch(` 是否包在 afterCommit |
| G4 | 禁止 Query Builder 批量写 | CI grep `DB::table(`、`->query()->update(`、`upsert(`（绕过模型事件，写入口无法收敛） |
| G5 | 禁止未参数化 `DB::raw` | CI grep + 人工确认绑定 |
| G6 | 禁止 `{!! !!}` 渲染用户数据 | CI grep（白名单例外需登记） |
| G7 | 禁止 `dd(` / `dump(` / `ray(` | CI grep |
| G8 | 禁止 `$request->all()` 灌入 create / update | CI grep |
| G9 | 授权必须在入口层显式执行，默认拒绝 | 评审 |
| G10 | 生产 `APP_DEBUG=false`；`.env` 不入库 | 部署评审 |
| G11 | 金额用 `decimal`，禁止 float / double | 迁移评审 |
| G12 | 时间统一 UTC 存储 | 迁移评审 |
| G13 | 迁移是表结构唯一事实源 | 评审 |
| G14 | `composer audit` 无高危 | CI |
| G15 | 部署脚本禁止 `migrate:fresh` / `db:wipe` | CI grep 部署脚本 |

### A 轨专有

| # | 红线 | 检查方式 |
|---|---|---|
| A1 | 生产禁用 Tailwind Play CDN | CI grep `cdn.tailwindcss.com` |
| A2 | Livewire 敏感属性必须 `#[Locked]`；每个 action 显式授权 | 评审 + 静态检查 |
| A3 | `declare(strict_types=1)` | 评审 |
| A4 | composer 约束必须为 `laravel/framework ^13.0`、`livewire/livewire ^4.0`、PHP ≤ 8.5 | composer 约束检查 |
| A5 | 写 Laravel 13 / Livewire 4 的 API 前必须查官方文档 | 评审 |

### B 轨专有

| # | 红线 | 检查方式 |
|---|---|---|
| B1 | 禁止 PHP 8 语法 | PHPStan + 7.4 容器内 `php -l` |
| B2 | 禁止引入新 composer 依赖 | CI diff `composer.json` |
| B3 | 禁止新增特性代码（只允许修复） | 评审：变更必须对应到 bug / CVE / 合规整改 |
| B4 | 若启用审计，审计表权限不得放宽 | 部署脚本评审 |
| B5 | 提示与提交信息中必须声明目标运行时为 PHP 7.4 | 评审 |

## 12. 待定事项

| 编号 | 事项 | 影响 | 负责人 | 截止 |
|---|---|---|---|---|
| T1 | 确认"同时支持 MariaDB + 国产库"前提，明确目标国产库清单与版本 | §1.3 全部约束 | 待指定 | 待定 |
| T2 | 国产库驱动可用性矩阵（PHP 版本 × 架构 × 库版本）实测 | 决定 A 轨 PHP 版本上限与数据库版本 | 待指定 | 选型前必须完成 |
| T3 | 审计失败是否回滚业务（仅在启用审计时） | §6.2 实现 | 待指定 | 启用审计前 |
| T4 | 留痕留存期限、归档介质、是否覆盖读 / 导出行为（仅在启用审计时） | §6.2 与存储成本 | 待指定 | 启用审计前 |
| T5 | Tailwind Play CDN 的退出条件与截止日期 | §1.1 | 待指定 | 待定 |
| T6 | Livewire 3 → 4 迁移成本与培训 | A 轨落地 | 待指定 | 待定 |
| T7 | B 轨若启用审计的整改范围与排期 | B 轨冻结边界 | 待指定 | 待定 |
| T8 | MariaDB 目标版本（依赖 T2 结果） | §1.3 | 待指定 | T2 之后 |
| T9 | PHP 8.6 是否已发布、Laravel 13 是否支持（需实测） | §1.1 PHP 上限 | 待指定 | 待定 |
| T10 | 审计是否启用、覆盖范围与实现形态（公共包模块 vs 独立中间件） | §6.2；审计为可选能力 | 待指定 | 待定 |

## 附录 A：相对参考文档的变更说明

| 参考文档原文 | 本文件处理 | 理由 |
|---|---|---|
| PHP 8.3+ | 改为 8.5（可选 8.4） | Laravel 13 支持 8.3–8.5，原文与框架不矛盾；但 8.3 活跃支持已于 2025-12-31 结束，且必须防止超出 8.5 上限 |
| Laravel 13.x | 改为 `^13.0` | 口头版本约定不可执行 |
| Livewire 3.x | **改为 `^4.0`** | v4.2.0（2026-02-27）才加入 Laravel 13 支持，3.x 与 L13 组合不成立 |
| MariaDB 10.3+ | 改为待定（候选 11.8 / 12.3），以国产库矩阵为前置 | 10.3 早已 EOL，10.6 已于 2026-07-06 EOL；国产库兼容优先于版本新度 |
| Tailwind CDN（MVP 期） | 允许但必须登记退出条件 | Play CDN 官方明确不用于生产，无退出条件等于永久 |
| Service 承载全部业务逻辑 + 验证 + 留痕 | 三项拆分：校验上移、留痕（若启用）下沉 | 校验放 Service 会导致 HTTP 与 Livewire 各写一套；留痕是横切关注点 |
| 留痕写入在 Service | 改为统一写入口 + 数据库权限收敛 | 启用审计时 Observer 与触发器方案均不达标 |
| 留痕为合规强制要求 | **改为可选能力**（§6.2 降级为【约定】） | 最新决策：审计非必须实施项；G4 红线保留，理由改为写入口收敛 |
| 目录结构逐项枚举 | 改为遵循框架默认骨架 + ADR | 逐项枚举会随框架升级漂移 |
| 8 个空标题章节 | 补全并按双轨拆分 | 空标题会被解读为"无约束"，比不写更危险 |
| 无 | 新增 B 轨（PHP 7.4 冻结维护） | 一份基线无法同时服务两代运行时 |
| 无 | 新增国产库可移植性约束 | 需兼容国产库 |
| 无 | 新增机器可检查的红线清单 | 无法执行的规范等于没有 |
