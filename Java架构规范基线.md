# Java 架构规范基线（可执行版）

- 版本：v1.0
- 生效日期：2026-12-10
- 适用范围：新建 Java 项目（新轨 / sp3）、存量 Java 8 + Spring Boot 2.7.18 项目（老轨 / stxz、qhdata-app-platform）
- 与参考文档的关系：[数图2.0后端技术选型.md](file:///Users/laizebiao/Skills/数图2.0后端技术选型.md)、[数图2.0后端技术选型与规范.md](file:///Users/laizebiao/Skills/数图2.0后端技术选型与规范.md)、[数图后端2.0代码规范.md](file:///Users/laizebiao/Skills/数图后端2.0代码规范.md) 保留为原始输入；**冲突时以本文件为准**。**DDL 相关冲突以 `qianhai-ddl` 技能为准**（见 §6.1）
- 与 [PHP架构规范基线.md](file:///Users/laizebiao/Skills/PHP架构规范基线.md) 的关系：两份基线结构对齐、条款分级一致，但技术内容互不适用

## 0. 使用方式

条款分三级：

- **【红线】** 机器可检查，违反即阻断合并
- **【约定】** 人工评审检查
- **【待定】** 尚未决策，见 §12，必须带负责人与截止日期

双轨：

- **新轨（sp3）** = 新建项目。Java 17 + Spring Boot 3.2.4 + `qhdata-app-platform-sp3-dependencies` + `qhdata-app-platform-sp3-common-*`
- **老轨（stxz / qhdata-app-platform）** = 存量项目。Java 8 + Spring Boot **2.7.18 封顶** + `stxz-dependencies` 或 `qhdata-app-platform-dependencies` + `stxz-common-*` / `qhdata-app-platform-common-*`
- 通用条款两轨都适用；轨内条款仅对本轨生效；**新轨条款不得套用到老轨**（会产出跑不起来的代码），反之亦然

前提假设（待确认，见 §12-T1）：同一套代码需在 MySQL 与至少一种国产库（达梦 / 金仓）上运行。

## 1. 技术基线

### 1.1 新轨（sp3）

| 层 | 选型 | 约束 |
|---|---|---|
| JDK | 17 | **【红线】** 不得低于 17；`maven.compiler.release` 必须为 17 |
| Spring Boot | 3.2.4 | 由 `qhdata-app-platform-sp3-dependencies` 统一声明；**【红线】** 业务模块不得写 `<version>` |
| Spring Cloud / SCA | 2023.0.1 / 2023.0.1.0 | 必须与 SB 3.2.x 取自同一兼容矩阵行（§1.3 L1）；3.2.4 的 OSS 维护期已结束，升级评估见 §12-T3 |
| Web | `spring-boot-starter-web`（内嵌 Tomcat） | 金蝶 AAMS 场景走 `aams` profile 排除 `spring-boot-starter-tomcat` |
| 校验 | `spring-boot-starter-validation`（jakarta.validation） | **【红线】** 禁止 `javax.validation` |
| ORM | `mybatis-plus-spring-boot3-starter` 3.5.17 | **【红线】** 禁止 `IService` / AR（§4.4） |
| 动态数据源 | `dynamic-datasource-spring-boot3-starter` 4.3.1 | — |
| 连接池 | `druid-spring-boot-3-starter` 1.2.24 | 不使用 HikariCP |
| 分页 | `pagehelper-spring-boot-starter` 2.1.0 + `jsqlparser` 4.9 | BOM 已排除 pagehelper 传递的 jsqlparser，使用方须显式引入 jsqlparser |
| MyBatis Spring Boot | `mybatis-spring-boot-starter` 3.0.3 | **不得用 exclusion 排除**（会导致 `MybatisAutoConfiguration` 缺失、MyBatis-Plus 自动配置链断裂），只能版本覆盖 |
| JWT | `java-jwt` 4.3.0 + `jjwt` 0.11.5（api / impl / jackson 三模块） | **【红线】** 禁用单体 `io.jsonwebtoken:jjwt` 0.9.1（依赖 `javax.xml.bind`，JDK 17 崩溃） |
| 邮件 | `jakarta.mail:jakarta.mail` 2.0.1 | 禁止 `com.sun.mail:javax.mail` |
| 对象存储 | MinIO 8.0.3 | 文件不落应用本地磁盘 |
| MQ | `spring-boot-starter-amqp` | **【红线】** 不得硬编码版本，交 BOM 管理（当前 BOM 硬编码 3.2.3，与 SB 3.2.4 不一致，见 §12-T4） |
| 序列化 | Jackson（跟随 BOM） | **【红线】** 禁止单独覆盖 `jackson-*` 版本 |
| 公共包 | `qhdata-app-platform-sp3-common-{core,domain,web,file,trace,user,security-api}` | **【红线】** 禁止依赖 `stxz-*`、`qhdata-app-platform-common-*`、`user-center-api`、`qhdata-common-*`（均为 SB2 制品） |
| 自动装配 | `META-INF/spring/org.springframework.boot.autoconfigure.AutoConfiguration.imports` | Spring Boot 3.0 起 `spring.factories` 中的 `EnableAutoConfiguration` 条目失效；可保留 `spring.factories` 双写 |
| 构建 | Maven + 私有仓库 `registry.qh-1.cn` | — |
| 部署 | Docker（`io.fabric8:docker-maven-plugin` 0.44.0） | **【红线】** 基础镜像不得用 `openjdk:8-jdk-alpine`（已下线），用 `eclipse-temurin:17-jre` |

### 1.2 老轨（stxz / qhdata-app-platform）

定位：**【约定】** 只修 bug 与安全漏洞、只做依赖对齐与合规整改；不加新特性、不引新依赖、不做结构重构。**Spring Boot 封顶 2.7.18**；明确标注"不可升级"的项目不升级任何依赖。

| 层 | 选型 | 说明 |
|---|---|---|
| JDK | 1.8 | **【红线】** 禁止 Java 9+ 语法与 API（`var`、`record`、switch 表达式、文本块、`List.of` / `Map.of`） |
| Spring Boot | 2.7.18（封顶） | 2.7.x 的 OSS 维护已结束（2.7.18 为末版），必须保留 CVE 回补流程 |
| Spring Cloud / SCA | 2021.0.5 / 2021.0.5.0 | 与 SB 2.7.18 的组合已在 stxz 验证通过 |
| 依赖管理 | `stxz-dependencies`（stxz 体系）/ `qhdata-app-platform-dependencies`（应用平台体系） | 两套并存，**不得互相 import**；`qhdata-app-platform-dependencies` 的 SB 版本从 2.6.13 升到 **2.7.18**（升级问题已在 stxz 验证解决） |
| 公共包 | `stxz-common-*`（20 模块）/ `qhdata-app-platform-common-*`（11 模块） | 老轨内部允许交叉（`stxz-common-security-api` 依赖 `qhdata-app-platform-common-core` 与 `-security-api`）；**【红线】** 禁止依赖任何 `sp3-*` |
| ORM | `mybatis-plus-boot-starter` 3.5.3.1 | — |
| 动态数据源 | 3.5.2（stxz）/ 3.6.1（qhdata） | 两套不一致，见 §12-T5 |
| 连接池 | `druid` + `druid-spring-boot-starter` 1.2.20 | HikariCP 已停用 |
| 分页 | `pagehelper-spring-boot-starter` 1.4.2（排除 jsqlparser） | — |
| JWT | `java-jwt` 4.3.0 + `jjwt` **0.9.1** | 0.9.1 依赖 `javax.xml.bind`，仅 JDK 8 可用 |
| 邮件 | `com.sun.mail:javax.mail` 1.6.2 | — |
| MQ | **无合规选型** | **【红线】** 禁止使用 BOM 中声明的 `spring-boot-starter-amqp` 3.2.3（SB3 生态，与 SB 2.7.18 不兼容）；如需 RabbitMQ 必须使用 BOM 管理的 2.7.18 版本 |
| 覆盖 BOM 的项 | Tomcat 9.0.98、commons-lang3 3.17.0、jackson-core / databind / annotations 2.13.5 | 属"覆盖 Boot BOM 内部版本"，必须登记（§1.3） |
| 定时 | Spring Task（单机） | 分布式定时任务选型未定，见 §12-T6 |
| 部署 | Docker + `docker-maven-plugin` | **【红线】** 基础镜像不得用 `openjdk:8-jdk-alpine`（已下线），用 `eclipse-temurin:8-jre` |

### 1.3 版本关联依赖验证（两轨共用，约束最强）

目标：**保证大版本一致，冲突可解释、可回滚**。

**【红线】三层验证粒度**

| 层级 | 判定 | 内容 |
|---|---|---|
| L1 阻断级 | 不一致即拒绝合并 | ① Spring Boot / Spring Cloud / Spring Cloud Alibaba 必须取自**同一兼容矩阵行**；② 同一轨内 `javax.*` 与 `jakarta.*` 不得混用；③ 同一 artifact 不得跨轨（SB2 栈不得出现 SB3 制品，反之亦然）；④ JDK 版本与 `maven.compiler.release` 一致 |
| L2 评审级 | 需评审并登记 | ① ORM 族：`mybatis-plus` ↔ `mybatis-spring-boot-starter` ↔ `pagehelper` ↔ `jsqlparser` ↔ `dynamic-datasource` ↔ `druid starter` 必须成套；② 序列化族：`jackson-*` 跟随 BOM，禁止单独覆盖；③ 驱动族：达梦 / 金仓驱动 ↔ JDK ↔ CPU 架构；④ JWT 族：`java-jwt` ↔ `jjwt`（0.9.1 仅 JDK 8，0.11.x 三模块用于 JDK 17） |
| L3 可独立 | 只需记录 | Hutool、Guava、POI、EasyExcel、MinIO、commons-io、commons-fileupload、transmittable-thread-local |

**【红线】验证手段**

- 升级前后各跑一次 `mvn dependency:tree -Dverbose > dep-<before|after>.txt` 并 diff；差异必须逐条解释（新增 / 升级 / 被排除 / 被覆盖）
- 用 `maven-enforcer-plugin` 的 `bannedDependencies` 固化两轨隔离与禁用制品清单（示例见 §8）。注意：**`bannedDependencies` 支持通配，`<exclusion>` 不支持通配**
- **业务模块 pom 不得写 `<version>`**（版本只在 dependencies 仓库声明）；确需覆盖必须登记
- **禁止** `versions:use-latest-releases`、`-U` 强制刷新等"一键升级"手段

**【红线】冲突处理顺序**

1. 优先 `<exclusions>` 排除冲突的传递依赖。**Maven `<exclusion>` 不支持通配符**，必须写全 `groupId` + `artifactId`；通配写法会被静默忽略，等于没写
2. 其次在 dependencies 仓库用 `dependencyManagement` **覆盖版本**。不得用 exclusion 排除会导致自动配置链断裂的制品（典型：`mybatis-spring-boot-starter`）
3. **禁止强制升级来"解决"冲突**——强制升级的负面影响（自动配置失效、API 不兼容、运行时 `NoClassDefFoundError`）远大于冲突本身
4. 任何覆盖必须登记：依赖名 / BOM 原版本 / 覆盖版本 / 原因 / 影响范围 / 回归结果（写入 §12 或 ADR）

**【红线】两轨隔离**

- 新轨不得依赖 `cn.qhdata.stxz:*`、`cn.qhdata:qhdata-app-platform-common-*`、`cn.qhdata.infrastructure:user-center-api`、`cn.qhdata.common:qhdata-common-*`（均为 SB2 制品）
- 老轨不得依赖 `cn.qhdata:qhdata-app-platform-sp3-*`
- 隔离用 `maven-enforcer-plugin` 的 `bannedDependencies` 强制，**不要依赖 `<exclusion>`**（通配无效，且排除会掩盖问题）
- **【约定】** sp3 公共包应使用独立 Java 包名。当前 sp2 与 sp3 公共包**共用 `cn.qhdata.appplatform.common.*` 包名**，artifactId 不同但包名相同：一旦同时进入 classpath 会产生同名类冲突，且静态扫描无法区分轨（§12-T7）

### 1.4 javax → jakarta 迁移（新轨强制）

| 类别 | 老轨（SB 2.7.18） | 新轨（SB 3.2.4） |
|---|---|---|
| Servlet | `javax.servlet.*` | `jakarta.servlet.*` |
| 注解 | `javax.annotation.*`（需 `javax.annotation:javax.annotation-api` 1.3.2） | `jakarta.annotation.*` |
| 校验 | `javax.validation.*` | `jakarta.validation.*` |
| 邮件 | `com.sun.mail:javax.mail` | `jakarta.mail:jakarta.mail` |
| JAXB | JDK 8 自带 | `jakarta.xml.bind:jakarta.xml.bind-api` |
| 事务 | `javax.transaction` | `jakarta.transaction` |

**【红线】** 新轨源码与依赖中不得出现 `javax.servlet` / `javax.annotation` / `javax.validation` / `javax.mail` / `javax.xml.bind`。
**【红线】** 新轨不得引入 SB2 制品来"借用"javax 类。`qhdata-app-platform-sp3-common-user` 已明确不引入 `user-center-api`，理由即此（SB2 制品在 SB3 下会 `NoClassDefFoundError: javax.servlet.*`）。
**【约定】** 老轨不得为"提前迁移"引入 `jakarta.*` 5.x（包名已变，会与 javax 冲突）。老栈若直接依赖 `jakarta.servlet:jakarta.servlet-api`，必须确认解析为 4.0.x（javax 包名），见 §12-T21。

### 1.5 数据库与国产库兼容（两轨共用）

**【红线】** DDL 规则以 `qianhai-ddl` 技能为准（见 §6.1），与 `数图后端2.0代码规范.md` 的冲突已完成裁决。

**【红线】SQL 可移植性，禁止：**

- 方言语法与函数：`ON DUPLICATE KEY UPDATE`、`ON CONFLICT`、`INSERT IGNORE`、MySQL 专有 JSON 函数、窗口函数、`LIMIT` 变体
- 存储过程、触发器、含业务逻辑的视图
- 依赖数据库做数据回填（`UPDATE ... JOIN`），回填走应用层分页批处理
- 使用 `char`（达梦默认右侧补空格）
- 使用关键字作字段名（如 `comment`，达梦报语法错误）
- 达梦含 `TEXT` / `CLOB` / `BLOB` 的表使用 `CLUSTER PRIMARY KEY`（报 -3243），必须显式 `NOT CLUSTER PRIMARY KEY`

**【约定】** 迁移到国产库：MySQL → 达梦用 DM 数据迁移工具并**勾选保持对象大小写**；建表语句可从 DM 管理工具反向获取核对。
**【约定】** 测试矩阵：CI 至少跑 MySQL + PostgreSQL（作为金仓的协议代理）；国产库做定期人工回归。**禁止用 H2 in-memory 作为唯一测试库**（会掩盖方言与严格模式差异）。
**【待定】** 目标 MySQL 版本与国产库版本矩阵（§12-T2）。

## 2. 分层架构

调用链（两轨共用，DDD 四层 + 调度层）：

```
HTTP 请求 → 网关（StripPrefix=2）→ Resource → ApplicationService → Domain Service（MainService）→ Repository → Mapper → 数据库
                                    ↑ 拦截器：user(order=0) → trace(order=1)
定时任务 → Schedule（与 Resource 同级）→ ApplicationService → …
```

| 层 | 职责 | 禁止 |
|---|---|---|
| Resource | REST 入口、参数接收与格式校验（`@Validated`）、调用 ApplicationService、返回统一响应 | 业务规则、直接调 Repository / Mapper、开启事务 |
| Schedule | 定时任务入口，职责同 Resource | 业务规则 |
| ApplicationService | 聚合一个或多个领域服务；**事务边界**（`@DSTransactional` / `@Transactional`）；简单判断与数据转换 | 复杂业务规则、直接写 SQL |
| Domain Service | 业务规则与不变量；核心逻辑封装在 `*MainService`，组合多个简单 Service | 构造查询条件（Wrapper 属 Repository）、HTTP 概念 |
| Repository | CRUD 与复杂查询（Wrapper 条件构造器在此层），对 Service 暴露可控方法 | 业务规则 |
| Mapper | MyBatis 接口 + XML / 注解 SQL | 业务逻辑 |
| Entity / DTO | 实体（`@Data`，表名与字段说明）；DTO 用于输入输出扩展，`query` 用于查询 | 业务规则 |

**【红线】** 事务边界只能落在 ApplicationService 或 domain 的 `*MainService`（多数据源 `@DSTransactional`，单数据源 `@Transactional`）；**禁止**在 Resource / Schedule / Repository / Mapper 开启事务。跨多个聚合的写操作放 ApplicationService，单一聚合内的写操作允许在 `*MainService` 直接声明（现状项目普遍如此，避免产生纯转发的 ApplicationService 方法）。
**【红线】** 领域层不得出现查询条件构造（`QueryWrapper` / `LambdaQueryWrapper` 属 Repository）。
**【红线】** 输入格式校验在 Resource；业务不变量在 Domain Service，抛领域异常，由 `GlobalExceptionHandler` 统一映射为响应。
**【红线】** 副作用（MQ 发送、Feign 调用、邮件、文件落地）必须在事务提交后执行（`TransactionSynchronizationManager` 的 `afterCommit`），避免事务回滚后副作用已发出。
**【约定】** 领域内 Service 稳定，直接写实现，不做接口抽象；ApplicationService 因项目差异大，**用接口定义**以便替换实现。

## 3. 目录与包名

**【红线】** 包名格式：`{固定前缀}.{仓库名称}.{模块名称}`

- 老轨公共包：`cn.qhdata.stxz.common.*`
- 应用平台公共包：`cn.qhdata.appplatform.common.*`（sp2 与 sp3 共用包名，见 §1.3 与 §12-T7）
- 老轨业务：`cn.qhdata.stxz.infrastructure`、`cn.qhdata.stxz.indexlibrary`、`cn.qhdata.stxz.agileanalysis`、`cn.qhdata.stxz.graph`、`cn.qhdata.stxz.report`
- 新轨示例：`cn.qhdata.sharescheduleflow.*`

**【约定】** 单体服务目录：

```
resource/                     REST 入口
application/                  应用服务
  └── dto/                    数据传输对象
domain/
  ├── entity/                 实体
  ├── repository/             仓库（持久层）
  ├── service/                领域服务
  └── validation/             验证器
infrastructure/
  ├── cache/ configuration/ interceptor/ manager/ security/ utility/
  └── remote/                 FeignClient，文件名以 *ServiceClient 结尾
sql/                          初始化与变更脚本
```

**【约定】** `infrastructure` 应由 common 统一封装后由项目再封装一层，避免业务代码大量直接引用 common。
**【红线】** 领域层内不得出现与分层同名的子包（实测 `share-schedule-flow` 存在 `domain/resource/service`，与 `resource` 层命名冲突，见 §12-T8）。
**【约定】** 新增顶层目录需 ADR 说明用途与边界。

## 4. 编码规范

### 4.1 命名与接口

- **【约定】** 类 PascalCase、方法 camelCase、表 / 列 / 配置 snake_case；老轨仓库名 `stxz-<功能>`，服务名与仓库名一致
- **【红线】** 接口路径格式：`/{前缀}/{服务}/{接口类型}/{资源名}/{接口名称}`；接口类型仅 `api`（后端接口）/ `service`（服务间远程调用）/ `open-api`（开放接口）；路径一律烤串式，**禁止驼峰**
  - 示例：`/stxz/index-library/api/index-search/list`
- **【红线】** 项目内不配置 `server.servlet.context-path`；网关断言 `Path=/stxz/{项目}/**` + `StripPrefix=2`
- **【约定】** REST 动作命名：列表 `GET /{资源}`（复杂查询用 POST）、详情 `GET /{资源}/{id}`、新增 `POST /{资源}/add`、修改 `POST /{资源}/update[/{id}]`、删除 `POST /{资源}/delete[/{id}]`
- **【约定】** 非文件请求一律 `Content-Type: application/json`

### 4.2 用户上下文与 trace

- **【红线】** 用户上下文存 `ThreadLocal`，**请求结束必须清理**（防污染 / 泄漏）；跨线程池必须用 `transmittable-thread-local`
- **【约定】** 用户上下文以 `UserContext` 为唯一入口；实测 `get()` 只返回 ThreadLocal 中的对象、**不做远程回源**，需要完整用户信息时由业务自行调用用户中心并自行处理缓存
- **【红线】** 拦截器顺序：user `order=0`，trace `order=1`；`FeignRequestTraceInterceptor` 与用户透传拦截器随公共包自动注入，不得重复注册
- **【约定】** 日志格式必须包含 traceId：`%d{HH:mm:ss.SSS} [%X{qhdata-trace-id}] [%thread] %-5level %logger{20} - [%method,%line] - %msg%n`
- **【红线】** 身份头必须由网关签发。**网关必须先移除全部身份头、再注入自己的值**（deny-by-default）。现状：生产网关 `gateway` 只覆盖 `user_id` / `username`（`CacheConstants`），而两轨公共包拦截器读取 `user_id` / `real_name` / `user_heads` / `department_name`（`AuthConstants`）—— 后 3 个**无注入源**，会原样透传客户端自带值。即"取不到"不是主要风险，**"取到伪造值"才是**：调用方自带 `real_name: 张三` 即可伪造显示身份
- **【红线】** 身份头清单必须集中定义一份，网关与公共包共用同一常量类。当前 `CacheConstants`（`user_id` / `username`）与 `AuthConstants`（`user_id` / `real_name` / `user_heads` / `department_name`）两套并存，`username` 是没人读的死头
- **【约定】** 身份头分级：`user_id` 必须、`username` 必须、`real_name` / `user_heads` / `department_name` 可选（仅用于展示）。可选头缺失时展示层留空即可，不触发远程回源
- **【红线】** `UserContext.getId()` 在上下文缺失时返回 `0L`，会把审计操作人 / 数据归属静默记成 0 而不报错。必须改为缺失即抛异常（或至少在取用点做非空校验）

### 4.3 统一响应与异常

- **【红线】** 对外响应统一走公共包响应体（`CommonResult` / `TableDataInfo` / 远程 `RemoteResultObject` / `RemoteResultList`），禁止自定义返回结构
- **【红线】** 异常只在边界处理（`GlobalExceptionHandler`）；禁止空 `catch` 吞异常、禁止 `printStackTrace()`
- **【约定】** 错误码分类（系统 / 业务 / 第三方 / 鉴权）与 HTTP 状态映射需补齐（§12-T9、§12-T22）

### 4.4 MyBatis-Plus 约束

- **【红线】** 禁止使用 `IService` / `ServiceImpl`（CRUD 暴露面过大）
- **【红线】** 禁止使用 AR（ActiveRecord）模式
- **【红线】** 禁止物理删除，统一逻辑删除（`deleted_at` + MyBatis-Plus 逻辑删除全局配置）
- **【约定】** `BaseRepository` 抽象类暴露常规 CRUD，减少重复代码；Repository 用 `@Named` 或 `@Component`
- **【约定】** Mapper 自定义 SQL 用注解或 `mapper.xml`；避免原始 SQL 拼接（§5）

### 4.5 老轨语言约束

- **【红线】** 老轨不得使用 Java 9+ 语法与 API（见 §1.2）
- **【约定】** AI 改老轨代码时，必须在提示与提交信息中声明目标运行时为 JDK 8 + Spring Boot 2.7.18

## 5. 安全基线

- **【红线】生产网关必须校验 token，不得信任客户端可控的身份来源。** 生产网关为 `gateway` 仓库（`cn.qhdata.infrastructure.gateway`，服务名 `qhdata-gateway`，端口 8089）：`AuthFilter`（order=-200）通过 `TokenService.getTokenDTO()` 解析 token，并用 `validUuid(random, userid)` 复核 Redis 短期 token，校验失败返回 401；白名单路径可带 token；`MockRemoteConfig` 已整体注释未启用。**该实现即基线要求**
- **【红线】开放接口（open-api）的认证与防重放必须在服务端完成，网关只做免密放行。** 权威方案见 [开放接口功能模块技术方案.md](file:///Users/laizebiao/Projects/Java/share-schedule-flow/docs/开放接口功能模块技术方案.md)：`authMode` 三选一（换取式 Token / 静态 API Key / AK/SK 签名），签名串覆盖 `method + path + 规范化 query + timestamp + nonce`，时间戳偏差 300s、Nonce TTL 600s（= 2 × skew）、`putIfAbsent` 原子写入、`appSecret` AES-GCM 存储、`apiKey` SHA-256 存储、常量时间比较。**新增开放接口一律按该文档实现，不得自创方案**
- **【红线】开放接口是"网关免密"路径，安全责任全部下沉到服务层。** 任何在 `/open-api/**` 下新增的端点都必须显式声明并执行认证，漏一个即是未授权数据泄露；管理端能力禁止出现在 `/open-api/**` 下
- **【红线】旧网关 open-api 分支（`open.api` + 查询参数 `signature`）已冻结，禁止新增接入。** 实测其签名为 `MD5("timestamp=" + timestamp + "&appKey=" + appKey)`，**无时间戳新鲜度校验（签名永不过期）**、不覆盖 path / method / 参数（一个签名对所有路径通用）、使用全局单一 `appKey`（无法按调用方吊销）、签名置于 URL 查询参数（会进访问日志与代理日志）。存量调用方随新开放接口迁移下线（§12-T23）
- **【红线】网关防重放（`SignatureVerificationFilter` + `RedisNonceHandler`）不得作为开放接口的防重放手段。** 实测生效条件为四重与：`prevent-reply-attack.enable=true`（默认 **false**）、客户端 IP 不在 `ignore.ip`、方法为 **POST**（硬编码）、路径命中 `prevent-reply-attack.whites`。且存在：签名串仅为 `HMAC(timestamp + nonce)`（不覆盖 method / path / 参数 / 请求体）；Nonce TTL = `expireTime` = 300s 而时间戳允许 **±300s（含未来 300s）**，若请求带未来时间戳，会出现最长 300s 的重放窗口；`NonceHandler.isNonceValid` 为 get→比对→store 的 check-then-act、`RedisNonceHandler.storeNonce` 恒返回 true，并发重放可同时通过；`signatureVerificationConfig.secretKey` 有源码内置默认值
- **【红线】禁止内置默认密钥。** 实测 `SignatureVerificationConfig.secretKey` 默认值为硬编码字符串，Nacos 未覆盖时即为公开已知密钥，可离线伪造签名。密钥缺失必须启动失败，不得降级
- **【红线】调试网关不得进入生产。** `stxz-gateway` 是本地调试网关：其 `AuthFilter` 从 Cookie `uid` 取值直接注入身份头，无 token 校验，`UserMock` 兜底 uid=1。约束：不得部署到生产、不得作为生产服务唯一入口、不得出现在生产部署清单；`UserMock` 类不得进入生产镜像（§12-T10）
- **【红线】生产凭据必须运行时注入，仓库内不得提交真实生产凭据。** 现状机制：老轨服务 pom 对 `**/*.yml` 开启 Maven resource filtering，`bootstrap.yml` 的 `${nacos.password}` / `${nacos.suffix}` / `${nacos.urls}` / `${nacos.namespace}` 在**构建期**由 `stxz-parent` profile 属性替换，运行时由 docker-compose 注入 `JAVA_OPTS`（含 `STXZ_JAVA_OPTS_NACOS`）与 `PROFILES` 覆盖；新轨由 Dockerfile `ENV PROFILES="dev"` + `--spring.profiles.active=$PROFILES` 覆盖。**【约定】** 构建期 filtering 会把 profile 值烧进 jar，因此 `stxz-parent` profile 内只能放非生产可用值，且部署清单必须注入覆盖；建议把 `nacos.password` 移出 Maven profile 改为纯运行时注入（§12-T11）
- **【红线】`application.yml` 默认 profile 不得为 `pro`。** 容器内由 `PROFILES` 环境变量覆盖（Dockerfile 默认 `dev`），但本地 IDE / `mvn spring-boot:run` 会走 `application.yml` 的默认值 `pro` 直连生产配置中心（`share-schedule-flow` 现状）；默认应为 `local` / `dev`
- **【红线】** 禁止未参数化的 SQL 拼接（`${}` 拼接、字符串拼接 SQL）；动态排序等必须白名单校验
- **【红线】** 上传文件必须校验类型、大小与存储路径，不落在可执行目录；文件走 MinIO
- **【红线】** 写接口必须限流（Sentinel）；登录 / 重置密码接口更严格
- **【红线】** 密钥、token、连接串不得硬编码
- **【红线】** AI 工具：禁止配置生产库 / 生产 Nacos 凭据；禁止让 AI 接触生产数据（含 PII）
- **【约定】** 依赖漏洞扫描进 CI；老轨 SB 2.7.x OSS 已 EOL，必须维护 CVE 回补清单（Tomcat、Jackson、commons-lang3、Logback、Bouncy Castle、Spring Framework 均有已知回补记录）

## 6. 数据纪律

### 6.1 DDL（以 qianhai-ddl 技能为准）

**【红线】** 建表规则：

| 项 | 规则 | 与 `数图后端2.0代码规范.md` 的冲突裁决 |
|---|---|---|
| 主键 | `id BIGINT` 自增（MySQL `bigint(20) AUTO_INCREMENT`；达梦 `BIGINT IDENTITY(1,1)`；金仓 `BIGSERIAL`） | 原文写 `unsigned int` —— **以 qianhai-ddl 为准**（unsigned 在达梦 / 金仓无对应语义） |
| 字符集 / 排序规则 | `utf8mb4` + `utf8mb4_unicode_ci` | 原文写 `utf8_unicode_ci` —— **以 qianhai-ddl 为准** |
| 通用字段 | `created_at` / `updated_at` / `deleted_at`（TIMESTAMP，可空） | 一致 |
| 命名 | 表名、字段名 snake_case；索引 `idx_<表名>_<字段>[_<hash>]` | 一致 |
| 注释 | 每表每字段必须有中文注释，含义变更时同步更新 | 一致 |
| 引擎 | InnoDB | 一致 |
| 大字段 | `LONGTEXT` / `TEXT` 仅作普通列，不做主键 / 索引（MySQL 需前缀索引；达梦禁止与聚集主键共存；金仓 LOB 不能索引） | 新增 |
| 达梦主键 | 含大字段必须 `CONSTRAINT "PK_<TABLE>" NOT CLUSTER PRIMARY KEY("ID")`；存量聚集主键表加大字段只能"新建表 → 复制 → 改名" | 新增 |

**【红线】** 避免使用 `char`（达梦右侧补空格）；避免使用关键字作字段名（如 `comment`）。
**【红线】** `sql/` 目录（初始化 / 变更脚本）是表结构唯一事实源；禁止在应用代码或运维脚本里直接改表结构；**禁止** `DROP TABLE` / `TRUNCATE` 进入生产脚本。
**【红线】** 金额用 `DECIMAL(p,s)`，禁止 `float` / `double`。
**【约定】** 减少 join（降低库压、避免分库分表时改写 SQL）；减少特殊语法；避免直接写原始 SQL。
**【约定】** 每个服务使用独立数据库（如敏捷分析 `analysis`、指标体系 `index_system`）。
**【约定】** 不可逆变更走 expand-contract（先加后删，两次发布），禁止单次发布内删列。

### 6.2 逻辑删除

**【红线】** 全局统一逻辑删除（`deleted_at`），禁止物理删除；查询走 MyBatis-Plus 逻辑删除配置，不得手写 `WHERE deleted_at IS NULL` 造成双重条件。

### 6.3 审计（**可选能力，非必须实施项**）

定位：审计是**可选能力**。项目按需启用；未启用不构成违规，也不得以"合规"为由强制接入。

**【约定】** 若启用审计，必须满足最低要求：

- 记录：操作者（userId + 名称）、时间、业务对象（**表名 + 对象主键**）、变更前值、变更后值、traceId、结果状态
- 落点：与业务写操作**同库同事务**（或明确的补偿机制），保证不漏记
- 权限：审计表只授予应用账号 `INSERT` + `SELECT`，不授 `UPDATE` / `DELETE`；审计表与业务表分属不同 schema / 表空间；DBA 权限与应用账号分离
- 范围与留存：显式决策是否覆盖读取与导出行为、留存期限与归档介质（§12-T12）

**【红线】不得把 `qhdata-log-api` 当作审计落点。** 实测结论：

- 它是 Java 8 的 Feign 契约包，只有 `addLog` / `list` 两个方法（`RemoteLogService`），无 DB / ES / MQ 实现
- 远程调用**无法参与本地事务**，业务回滚后日志已写入 → "不可漏记"不成立
- `LogBusiDTO` 无业务对象主键、无变更前后值、无 traceId；`behavior` 是自由字符串（`LogBehaviorEnum` 含 `select` / `export`）
- 无落盘保障、无防删改

定位：**只能作为操作日志（可选）**，用于行为留痕与问题排查；审计需求必须另选落点（本地表 + 同事务，或独立审计中间件）。

**【约定】** 实现形态二选一（按项目规模决策，§12-T13）：

| 形态 | 优点 | 缺点 |
|---|---|---|
| 公共包模块 | 与业务同库同事务、成本低、接入快 | 每个服务各自维护、升级需跟随公共包版本、易各写一套 |
| 独立中间件 | 统一落点与留存策略、审计权限可独立隔离、可独立扩容 | 跨进程无法与业务同事务（需补偿 / 异步最终一致）、运维成本高 |

## 7. 测试规范

新轨：

- **【红线】** ApplicationService 写方法必须有单测；每个 Resource 接口必须有集成测试（`@SpringBootTest` + MockMvc / WebTestClient）
- **【约定】** 领域服务覆盖率门槛建议 ≥ 70%
- **【红线】** 禁止 `@Disabled` / `skipTests` 残留进主干

老轨：

- **【约定】** 只补回归测试，不追覆盖率，不换测试框架
- **【红线】** 构建**不得默认跳过测试**（实测 `stxz-parent` 默认 `skipTests=true` 且 surefire `<skip>true</skip>`，见 §12-T14）

两轨共用：

- **【红线】** 测试库不得只用 H2 in-memory（见 §1.5 测试矩阵）
- **【约定】** 单元测试 JUnit 5 + Mockito；`mockito-inline` 仅老轨保留（新轨已注释）

## 8. 质量门槛

新轨 CI 必须全绿：

```
mvn -B clean verify                      # 真实执行测试
mvn -B dependency:tree -Dverbose         # 产出依赖树，供升级前后 diff
mvn -B enforcer:enforce                  # 两轨隔离 + 禁用制品 + JDK 版本
红线扫描（§11）
```

老轨 CI：`mvn -B clean verify -DskipTests=false` + `enforcer:enforce` + 依赖树 diff + 红线扫描。

**【红线】** 禁止绕过质量门槛（`-DskipTests` / `-Dmaven.test.skip` 进主干、跳过 CI、无说明的 `@SuppressWarnings`）。

**【约定】** `maven-enforcer-plugin` 最小配置（新轨示例）：

```xml
<plugin>
  <groupId>org.apache.maven.plugins</groupId>
  <artifactId>maven-enforcer-plugin</artifactId>
  <executions>
    <execution>
      <id>enforce-rail-isolation</id>
      <goals><goal>enforce</goal></goals>
      <configuration>
        <rules>
          <bannedDependencies>
            <excludes>
              <!-- 禁止 SB2 制品 -->
              <exclude>cn.qhdata.stxz:*</exclude>
              <exclude>cn.qhdata:qhdata-app-platform-common-*</exclude>
              <exclude>cn.qhdata.infrastructure:user-center-api</exclude>
              <exclude>cn.qhdata.common:qhdata-common-*</exclude>
              <!-- 禁止 JDK17 不可用制品 -->
              <exclude>io.jsonwebtoken:jjwt</exclude>
              <exclude>com.sun.mail:javax.mail</exclude>
            </excludes>
          </bannedDependencies>
          <requireJavaVersion><version>[17,)</version></requireJavaVersion>
        </rules>
      </configuration>
    </execution>
  </executions>
</plugin>
```

老轨把 `excludes` 换成 `cn.qhdata:qhdata-app-platform-sp3-*`、`org.springframework.boot:spring-boot-starter-amqp:3.2.3` 等，并把 `requireJavaVersion` 设为 `[1.8,1.9)`。

## 9. 部署

**【红线】** 基础镜像：`openjdk:8-jdk-alpine` 已下线，禁止使用；老轨用 `eclipse-temurin:8-jre`，新轨用 `eclipse-temurin:17-jre`。
**【红线】** 端口必须在规划段内。老轨规划段 18000–18130：

| 服务 | 端口 | 服务 | 端口 |
|---|---|---|---|
| index-library | 18000 | message | 18080 |
| agile-analysis | 18010 | graph | 18090 |
| dms | 18020 | text-report | 18100 |
| report-form | 18030 | permission | 18110 |
| report | 18040 | data-restaurant | 18120 |
| infrastructure | 18060 | monitor | 18130 |
| content | 18070 | gateway | 8089 |

新轨端口段待定（实测 `share-schedule-flow` 用 19220，§12-T15）。

**【红线】** 镜像 tag 用 `${project.version}`，禁止 `latest`；生产 `docker.platforms` 为 `linux/amd64,linux/arm64`。
**【约定】** 运行时注入：老轨 docker-compose 注入 `JAVA_OPTS`（含 `STXZ_JAVA_OPTS_NACOS`）与 `PROFILES`；新轨 Dockerfile 用 `ENV PROFILES` + `--spring.profiles.active=$PROFILES`。生产凭据只走注入，不进镜像与仓库。
**【约定】** 配置走 Nacos（`spring.config.import` + `spring-cloud-starter-bootstrap`），敏感项不落仓库；发布前备份 + 明确回滚步骤（含不可逆 DDL 的处理）。
**【约定】** 金蝶 AAMS 场景通过 `aams` profile 排除 `spring-boot-starter-tomcat`；profile 内**不得使用通配 exclusions**（无效，见 §1.3）。
**【约定】** 日志轮转、慢查询日志、SkyWalking 探针按环境开启。

## 10. AI 协作约定

- **【红线】** `CLAUDE.md` / `AGENTS.md` 必须指向本文件；AI 改动前先读对应章节并**先判定轨道**
- **【红线】** AI 不得凭记忆写 Spring Boot 3 / jakarta API（版本漂移是最高频错误来源）；必须查对应版本官方文档或本地依赖源码
- **【红线】** AI 不得绕过质量门槛；必须给出 `mvn verify` / `dependency:tree` 的实际输出，不接受"已完成"式声明
- **【红线】** AI 不得执行破坏性命令（批量 `versions:set`、`git push --force`、删库删表、连接生产 Nacos / 生产库）
- **【红线】** 引入新依赖前先查 dependencies 仓库已有依赖并说明为何不够用；老轨原则禁止引入新依赖
- **【约定】** AI 改老轨代码时必须声明目标运行时为 JDK 8 + Spring Boot 2.7.18，产出后用 JDK 8 编译验证
- **【约定】** AI 提交遵守 Conventional Commits，提交信息需说明影响范围与所属轨道

## 11. 红线清单（机器可检查）

### 两轨通用

| # | 红线 | 检查方式 |
|---|---|---|
| G1 | 包名格式 `{前缀}.{仓库}.{模块}` | 目录扫描 + 评审 |
| G2 | 接口路径 `/{前缀}/{服务}/{api\|service\|open-api}/{资源}/{接口名}`，烤串式禁驼峰 | 扫 `@RequestMapping` / `@GetMapping` / `@PostMapping` |
| G3 | 项目内不配 `context-path`；网关 `StripPrefix=2` | 扫 `application*.yml` 与网关路由配置 |
| G4 | 事务边界只在 ApplicationService 或 `*MainService` | 扫 `@Transactional` / `@DSTransactional` 出现位置 |
| G5 | 副作用必须在事务提交后执行 | 评审 |
| G6 | 禁止 MyBatis-Plus `IService` / AR | CI grep `extends ServiceImpl`、`extends Model<` |
| G7 | 禁止物理删除，统一逻辑删除 | CI grep `DELETE FROM`、`deleteById` / `remove(` 的使用位置 |
| G8 | 业务模块 pom 禁止写 `<version>` | CI 扫业务模块 pom |
| G9 | 禁止 `versions:use-latest-releases` / `-U` / 强制升级；禁止通配 `<exclusion>` | CI grep + 评审 |
| G10 | 覆盖 Boot BOM 内部版本必须登记 | 依赖树 diff + 评审 |
| G11 | 同轨内禁止 javax 与 jakarta 混用 | CI grep import |
| G12 | 生产凭据必须运行时注入；仓库内不得提交真实生产凭据 | CI grep 密码 / token / 连接串 + 部署清单评审 |
| G13 | `application.yml` 默认 profile 不得为 `pro`（容器内由 `PROFILES` 覆盖） | 扫 `application.yml` |
| G14 | 禁止未参数化 SQL 拼接 | CI grep mapper.xml 中的 `${}` + 评审 |
| G15 | 金额用 `DECIMAL`，禁止 float / double | DDL 评审 |
| G16 | 表结构唯一事实源是 `sql/` 脚本；生产脚本禁止 `DROP TABLE` / `TRUNCATE` | CI grep + 评审 |
| G17 | 禁止 `System.out.println` / `printStackTrace()` / 空 catch | CI grep |
| G18 | 用户上下文 `ThreadLocal` 请求结束必须清理 | 评审 |
| G19 | 端口必须在规划段内 | 扫 `application*.yml` |
| G20 | 基础镜像禁止 `openjdk:8-jdk-alpine` | CI grep Dockerfile |
| G21 | 网关必须"先移除全部身份头再注入"（未注入的身份头不得透传客户端值） | 评审网关过滤器 |
| G22 | 身份头常量必须单一来源，禁止网关与公共包各定义一套 | 评审 |
| G23 | 禁止内置默认密钥（缺失即启动失败） | CI grep `secretKey =` / `appKey =` 字面量 |
| G24 | open-api 端点必须显式执行认证；管理端能力不得出现在 `/open-api/**` | 扫 open-api 路由 + 评审 |

### 新轨专有

| # | 红线 | 检查方式 |
|---|---|---|
| N1 | JDK 17 + SB 3.2.4 + SC 2023.0.1 + SCA 2023.0.1.0 同一矩阵行 | enforcer + 依赖树 |
| N2 | 禁止 `javax.servlet` / `javax.annotation` / `javax.validation` / `javax.mail` / `javax.xml.bind` | CI grep import |
| N3 | 只用 `qhdata-app-platform-sp3-common-*`；禁止 `stxz-*`、`qhdata-app-platform-common-*`、`user-center-api`、`qhdata-common-*` | enforcer `bannedDependencies` |
| N4 | 只 import `qhdata-app-platform-sp3-dependencies` | enforcer + 评审 |
| N5 | 自动装配必须提供 `AutoConfiguration.imports` | 扫 `META-INF/spring/` |
| N6 | ORM 三件套必须是 SB3 版：MP spring-boot3-starter / dynamic-datasource spring-boot3-starter / druid-spring-boot-3-starter | 依赖树 |
| N7 | 禁用单体 `io.jsonwebtoken:jjwt`，必须用 0.11.x 三模块 | enforcer |
| N8 | 禁止硬编码 `spring-boot-starter-amqp` 版本 | CI 扫 pom |
| N9 | 调试网关与 Mock 用户逻辑不得进入生产镜像 / 生产部署清单 | CI grep `UserMock` + 部署清单评审 |
| N10 | 开放接口认证与防重放按《开放接口功能模块技术方案》实现，禁止自创方案 | 评审 |
| N11 | `/open-api/**` 不得配置进网关防重放 `whites`（会让合法第三方调用被网关自有签名方案 403） | 扫 `prevent-reply-attack` 配置 |

### 老轨专有

| # | 红线 | 检查方式 |
|---|---|---|
| O1 | Spring Boot 封顶 2.7.18，禁止升 SB3 | enforcer + 依赖树 |
| O2 | 标注"不可升级"的项目不得升级依赖 | 评审 |
| O3 | 公共包沿用 `stxz-*` / `qhdata-app-platform-common-*`；禁止 `sp3-*` | enforcer `bannedDependencies` |
| O4 | 禁止使用 `spring-boot-starter-amqp` 3.2.3（SB3 生态） | enforcer |
| O5 | `spring-boot-maven-plugin` 版本必须与 SB 一致 | CI 扫 pom |
| O6 | 构建不得默认跳过测试 | 扫 pom 的 `skipTests` / surefire `skip` |
| O7 | 覆盖 Boot BOM 内部版本（Tomcat / Jackson / commons-lang3）必须登记 | 评审 |
| O8 | 禁止 Java 9+ 语法与 API | 编译 `--release 8` + 评审 |
| O9 | `jjwt` 0.9.1 仅可用于 JDK 8，不得在 JDK 8 栈使用 0.11.x | 依赖树 |

## 12. 待定事项

| 编号 | 事项 | 影响 | 负责人 | 截止 |
|---|---|---|---|---|
| T1 | 确认"同时支持 MySQL + 国产库"前提与目标库版本 | §1.5 全部约束 | 待指定 | 待定 |
| T2 | MySQL 目标版本与达梦 / 金仓版本矩阵实测 | §1.5、驱动选型 | 待指定 | 选型前 |
| T3 | Spring Boot 3.2.4（2024-04 发布）的 OSS 维护期已结束，是否升级到当前受支持版本；升级须同步调整 SC / SCA 到同一矩阵行 | §1.1、§1.3 L1 | 待指定 | 待定 |
| T4 | `qhdata-app-platform-sp3-dependencies` 中 `spring-boot-starter-amqp` 硬编码 3.2.3（与 SB 3.2.4 不一致）是否交回 BOM | §1.1、N8 | 待指定 | 待定 |
| T5 | 老轨两套 BOM 的非 SB 版本差异（dynamic-datasource 3.5.2 vs 3.6.1、hutool 5.8.32 vs 5.8.15、commons-io 2.18.0 vs 2.5、qhdata-log-api 2.4.3.1 vs 1.0.0）是否收敛 | §1.2、依赖可重现 | 待指定 | 待定 |
| T6 | 分布式定时任务选型（Quartz / XXL-Job / Elastic-Job） | 定时能力 | 待指定 | 待定 |
| T7 | sp2 与 sp3 公共包共用 `cn.qhdata.appplatform.common.*` 包名，是否为 sp3 改独立包名 | §1.3 隔离有效性 | 待指定 | 待定 |
| T8 | `share-schedule-flow` 领域层 `domain/resource/service` 命名冲突整改 | §3 | 待指定 | 待定 |
| T9 | 错误码分类与 HTTP 状态映射 | §4.3 | 待指定 | 待定 |
| T10 | 调试网关 `stxz-gateway`（Cookie `uid` + `UserMock`）与生产网关 `gateway` 的隔离确认：部署清单、镜像仓库、文档中不得出现调试网关 | §5、N9 | 待指定 | 待定 |
| T11 | 确认仓库内 Nacos 凭据（`stxz-parent` profiles、`share-schedule-flow` 的 `application-pro.yml`）是否仍为可用生产凭据；若是则轮换，并把 `nacos.password` 移出 Maven profile 改为纯运行时注入 | §5、G12 | 待指定 | 待定 |
| T12 | 审计是否启用、覆盖范围（读 / 导出）、留存期与归档介质 | §6.3 | 待指定 | 待定 |
| T13 | 审计实现形态：公共包模块 vs 独立中间件 | §6.3 | 待指定 | 启用前 |
| T14 | 老轨默认跳过测试是否解除 | §7、O6 | 待指定 | 待定 |
| T15 | 新轨端口段（当前 19220 超出 18000–18130） | §9、G19 | 待指定 | 待定 |
| T16 | 是否新建 `qhdata-app-platform-sp2-dependencies`（sp3-common 文档建议）vs 复用 `qhdata-app-platform-dependencies`（当前决策） | §1.2 | 待指定 | 待定 |
| T17 | 事实上并存三套依赖管理（`stxz-dependencies` / `qhdata-app-platform-dependencies` / `qhdata-dependencies-parent`）是否收敛 | §1.3 | 待指定 | 待定 |
| T18 | SNAPSHOT 与 `qhdata-test-*` 分支版本进入生产的门禁 | 构建可重现 | 待指定 | 待定 |
| T19 | `stxz-common` 声明 parent `stxz-parent:3.2.0-SNAPSHOT`，而 `stxz-parent` 自身版本为 `3.2.0` | 构建可重现 | 待指定 | 待定 |
| T20 | import 作用域 BOM 上的 `<exclusions>`（Tomcat 覆盖写法）语义实测 | §1.2、O7 | 待指定 | 待定 |
| T21 | 老栈直接依赖的 `jakarta.servlet:jakarta.servlet-api` 未锁版本，须确认解析为 4.0.x（javax 包名） | §1.4 | 待指定 | 待定 |
| T22 | 统一响应体 / 错误码 / 异常分类在两轨公共包中的落地 | §4.3 | 待指定 | 待定 |
| T23 | 旧网关 open-api 分支（`open.api` + 查询参数 `signature`）的存量调用方清单与下线排期；确认 `/open-api/**` 未被配置进网关防重放 `whites`（N11） | §5、N11 | 待指定 | 待定 |
| T24 | 身份头统一：由网关补齐 `real_name` / `user_heads` / `department_name`，还是明确其"可选、缺失即留空"；并把两套常量（`CacheConstants` / `AuthConstants`）收敛为一份（§4.2、G21、G22 已定红线，此项定实现路径） | §4.2 | 待指定 | 待定 |

## 附录 A：相对参考文档的变更说明

| 参考文档原文 | 本文件处理 | 理由 |
|---|---|---|
| 依赖表：Spring Boot "3 / 实际 2.7.18 / 备注用 2.6.13 控制版本" | 拆成双轨：新轨 3.2.4，老轨封顶 2.7.18，`qhdata-app-platform-dependencies` 从 2.6.13 升到 2.7.18 | 原表三列自相矛盾，无法执行 |
| Spring Cloud 2022.0.3 / SCA 2022.0.3.0（目标列）vs 2021.0.5 / 2021.0.5.0（实际列） | 按轨取值，并强制"同一兼容矩阵行" | 跨矩阵行组合是 L1 阻断项 |
| Tomcat 9.0.98 | 保留，但登记为"覆盖 Boot BOM 内部版本"，并要求实测 exclusions 语义 | 覆盖 BOM 内部版本必须可追溯 |
| start-amqp 3.2.3 | 老轨禁用（SB3 生态），新轨要求交回 BOM | 与 SB 2.7.18 不兼容 |
| 主键 `unsigned int` | **改为 `BIGINT`** | 以 qianhai-ddl 为准；unsigned 在达梦 / 金仓无对应语义 |
| 排序规则 `utf8_unicode_ci` | **改为 `utf8mb4_unicode_ci`** | 以 qianhai-ddl 为准 |
| 选型文档并列罗列 ORM / 连接池 / RPC / 网关 / 定时 / 流程引擎 / 对象存储 | 给出唯一结论（MyBatis-Plus + Druid + OpenFeign + Spring Cloud Gateway + Spring Task + MinIO）；分布式定时与流程引擎列待定 | 并列无结论等于没有规范 |
| 鉴权设计：网关"设置用户基础信息到请求头" | 明确生产网关必须校验 token（`gateway` 仓库现状已达标），调试网关 `stxz-gateway` 不得进生产；并补"先移除再注入"与身份头清单单一来源 | 原文未区分调试与生产网关；且未注入的身份头会透传客户端值 |
| 无（新增权威来源） | 开放接口（open-api）以 [开放接口功能模块技术方案.md](file:///Users/laizebiao/Projects/Java/share-schedule-flow/docs/开放接口功能模块技术方案.md) 为唯一权威；旧网关 `open.api` 分支冻结 | 新方案在服务层完成认证与防重放，网关只做免密放行；旧方案签名无时效、不可吊销 |
| "权限接入"章节为空 | 补为待定项（§12-T22）并指向公共包权限模块 | 空标题会被解读为"无约束"，比不写更危险 |
| 留痕按合规要求 | **改为可选能力** | 最新决策：审计非必须实施项 |
| 无 | 新增"版本关联依赖验证"三层粒度与冲突处理顺序 | 要求保证大版本一致；冲突优先 exclusions，禁止强制升级 |
| 无 | 新增两轨隔离规则与 enforcer 固化 | sp2 未升级前必须版本隔离 |
| 无 | 新增 javax → jakarta 迁移矩阵 | 新轨强制，老轨禁止 |
| 无 | 新增机器可检查的红线清单 | 无法执行的规范等于没有 |
| 无 | 新增现状偏差清单（附录 B） | 规范必须落到可整改的具体位置 |
| 无 | 记录"调试网关 / 生产网关"分工与凭据运行时注入机制 | `stxz-gateway` 为本地调试网关，生产网关为 `gateway`；仓库内凭据为构建期占位值，生产由部署注入覆盖 |

## 附录 B：现状偏差清单（实测，需整改）

| # | 偏差 | 证据 | 关联条款 |
|---|---|---|---|
| B1 | `stxz-gateway` 是本地调试网关（Cookie `uid` 取身份、`UserMock` 兜底 uid=1）；生产网关为 `gateway` 仓库（`TokenService` + Redis 校验，已达标）。需确认调试网关不进生产 | [stxz-gateway AuthFilter](file:///Users/laizebiao/Projects/Java/stxz-gateway/src/main/java/cn/qhdata/stxz/stxzgateway/infrastructure/AuthFilter.java#L30-L51)、[gateway AuthFilter](file:///Users/laizebiao/Projects/Java/gateway/src/main/java/cn/qhdata/infrastructure/gateway/filter/AuthFilter.java#L99-L123) | §5、T10、N9 |
| B2 | 仓库内 Nacos 凭据为构建期占位 / 开发值，生产由 docker-compose 注入 `JAVA_OPTS`（含 `STXZ_JAVA_OPTS_NACOS`）与 `PROFILES` 覆盖；需确认仓库值不可用于生产 | [stxz-parent/pom.xml](file:///Users/laizebiao/Projects/Java/stxz-parent/pom.xml#L192-L199)、[application-pro.yml](file:///Users/laizebiao/Projects/Java/share-schedule-flow/src/main/resources/application-pro.yml#L13-L15)、[stxz docker-compose.yml](file:///Users/laizebiao/Projects/Java/qhdata-application-platform-auto-deploy/dockerfiles/microservices/stxz/docker-compose.yml#L31-L33) | §5、G12、T11 |
| B3 | `application.yml` 默认 `spring.profiles.active: pro`；容器内由 `PROFILES`（Dockerfile 默认 `dev`）覆盖，但本地 IDE / `mvn spring-boot:run` 会直连生产配置中心 | [application.yml](file:///Users/laizebiao/Projects/Java/share-schedule-flow/src/main/resources/application.yml#L10-L12)、[Dockerfile](file:///Users/laizebiao/Projects/Java/share-schedule-flow/Dockerfile#L16-L42) | §5、G13 |
| B4 | 老栈 BOM 声明 `spring-boot-starter-amqp` 3.2.3（SB3 生态） | [stxz-dependencies/pom.xml](file:///Users/laizebiao/Projects/Java/stxz-dependencies/pom.xml#L53)、[qhdata-app-platform-dependencies/pom.xml](file:///Users/laizebiao/Projects/Java/qhdata-app-platform-dependencies/pom.xml#L48) | §1.2、O4 |
| B5 | `stxz-parent` 硬编码 `spring-boot-maven-plugin` 2.6.13，与 SB 2.7.18 不一致 | [stxz-parent/pom.xml](file:///Users/laizebiao/Projects/Java/stxz-parent/pom.xml#L92-L96) | O5 |
| B6 | 老轨构建默认跳过测试 | [stxz-parent/pom.xml](file:///Users/laizebiao/Projects/Java/stxz-parent/pom.xml#L18) | §7、O6、T14 |
| B7 | aams profile 使用通配 exclusions（`qhdata-app-platform-sp2-common-*`、`spring-cloud-starter-*`），Maven 不支持通配，实际无效 | [share-schedule-flow/pom.xml](file:///Users/laizebiao/Projects/Java/share-schedule-flow/pom.xml#L299-L317) | §1.3、G9 |
| B8 | 业务模块自带 `<version>`（aams 3.2.4、lombok 1.18.30、sp3-common 1.0.0-SNAPSHOT） | [share-schedule-flow/pom.xml](file:///Users/laizebiao/Projects/Java/share-schedule-flow/pom.xml#L20-L23) | G8 |
| B9 | sp2 与 sp3 公共包共用 `cn.qhdata.appplatform.common.*` 包名 | `qhdata-app-platform-common/**`、`qhdata-app-platform-sp3-common/**` | §1.3、T7 |
| B10 | 领域层出现 `domain/resource/service` 子包，与 resource 层命名冲突 | `share-schedule-flow/.../domain/resource/service/` | §3、T8 |
| B11 | 端口 19220 超出规划段 18000–18130 | [application.yml](file:///Users/laizebiao/Projects/Java/share-schedule-flow/src/main/resources/application.yml#L2) | §9、G19、T15 |
| B12 | 依赖使用 `qhdata-test-*` 分支版本与 `-SNAPSHOT` | [stxz-dependencies/pom.xml](file:///Users/laizebiao/Projects/Java/stxz-dependencies/pom.xml#L66-L72) | T18 |
| B13 | `stxz-common` 声明 parent `3.2.0-SNAPSHOT`，`stxz-parent` 自身为 `3.2.0` | [stxz-common/pom.xml](file:///Users/laizebiao/Projects/Java/stxz-common/pom.xml#L5-L10)、[stxz-parent/pom.xml](file:///Users/laizebiao/Projects/Java/stxz-parent/pom.xml#L7) | T19 |
| B14 | 事实上并存三套依赖管理（`stxz-dependencies` / `qhdata-app-platform-dependencies` / `qhdata-dependencies-parent`） | [qhdata-log-api/pom.xml](file:///Users/laizebiao/Projects/Java/qhdata-log-api/pom.xml#L51-L61) | T17 |
| B15 | `qhdata-log-api` 版本在两套 BOM 中不一致（2.4.3.1 vs 1.0.0） | [stxz-dependencies/pom.xml](file:///Users/laizebiao/Projects/Java/stxz-dependencies/pom.xml#L69)、[qhdata-app-platform-dependencies/pom.xml](file:///Users/laizebiao/Projects/Java/qhdata-app-platform-dependencies/pom.xml#L62) | T5 |
| B16 | 老栈直接依赖未锁版本的 `jakarta.servlet:jakarta.servlet-api` | [stxz-parent/pom.xml](file:///Users/laizebiao/Projects/Java/stxz-parent/pom.xml#L47-L50) | T21 |
| B17 | `qhdata-app-platform-dependencies` 仍为 SB 2.6.13，且缺 commons-lang3 / jackson-core 的 CVE 覆盖 | [qhdata-app-platform-dependencies/pom.xml](file:///Users/laizebiao/Projects/Java/qhdata-app-platform-dependencies/pom.xml#L17) | §1.2 |
| B18 | `sp3-common` 的双版本维护文档现状描述已过期（已解除 sp2 依赖、已补齐 `AutoConfiguration.imports`） | [sb2-sb3-双版本维护方案.md](file:///Users/laizebiao/Projects/Java/qhdata-app-platform-sp3-common/docs/sb2-sb3-双版本维护方案.md) | 文档维护 |
| B19 | 新轨 `spring-boot-starter-amqp` 硬编码 3.2.3，与 SB 3.2.4 不一致 | [qhdata-app-platform-sp3-dependencies/pom.xml](file:///Users/laizebiao/Projects/Java/qhdata-app-platform-sp3-dependencies/pom.xml#L45) | N8、T4 |
| B20 | 覆盖 Boot BOM 内部版本（Tomcat 9.0.98 / Jackson 2.13.5 / commons-lang3 3.17.0）未登记 | [stxz-dependencies/pom.xml](file:///Users/laizebiao/Projects/Java/stxz-dependencies/pom.xml#L26-L28) | O7、G10 |
| B21 | 旧网关 open-api 分支签名为查询参数 `MD5(timestamp+appKey)`，无时间戳新鲜度校验（签名永不过期）、不覆盖 path/method/参数、全局单一 appKey、签名落 URL | [gateway AuthFilter](file:///Users/laizebiao/Projects/Java/gateway/src/main/java/cn/qhdata/infrastructure/gateway/filter/AuthFilter.java#L66-L76) | §5、T23 |
| B22 | 身份头命名两套：网关注入 `user_id` / `username`，公共包读 `user_id` / `real_name` / `user_heads` / `department_name`；后 3 个无注入源且会透传客户端值（可伪造显示身份） | [CacheConstants](file:///Users/laizebiao/Projects/Java/qhdata-common/qhdata-common-core/src/main/java/cn/qhdata/zhtj/common/core/constant/CacheConstants.java#L32-L37)、[stxz AuthConstants](file:///Users/laizebiao/Projects/Java/stxz-common/stxz-common-user/src/main/java/cn/qhdata/stxz/common/user/infrastructure/constants/AuthConstants.java#L7-L17)、[UserInterceptor](file:///Users/laizebiao/Projects/Java/stxz-common/stxz-common-user/src/main/java/cn/qhdata/stxz/common/user/infrastructure/components/UserInterceptor.java#L17-L27) | §4.2、G21、T24 |
| B23 | 网关防重放实际覆盖率极低：默认关闭、仅 POST、需命中 `whites`、签名串不覆盖请求要素；且 Nonce TTL(300s) = 时间戳 skew(±300s) 不成 2 倍关系，存在最长 300s 重放窗口；Nonce 写入 check-then-act 非原子；`secretKey` 有源码内置默认值 | [SignatureVerificationFilter](file:///Users/laizebiao/Projects/Java/gateway/src/main/java/cn/qhdata/infrastructure/gateway/filter/SignatureVerificationFilter.java#L75-L98)、[SignatureVerificationComponent](file:///Users/laizebiao/Projects/Java/qhdata-app-platform-common/qhdata-app-platform-common-security-api/src/main/java/cn/qhdata/appplatform/common/securityapi/components/SignatureVerificationComponent.java#L44-L48)、[SignatureVerificationConfig](file:///Users/laizebiao/Projects/Java/qhdata-app-platform-common/qhdata-app-platform-common-security-api/src/main/java/cn/qhdata/appplatform/common/securityapi/configurations/SignatureVerificationConfig.java#L22-L27)、[NonceHandler](file:///Users/laizebiao/Projects/Java/qhdata-app-platform-common/qhdata-app-platform-common-security-api/src/main/java/cn/qhdata/appplatform/common/securityapi/components/NonceHandler.java#L17-L25) | §5、G23 |
| B24 | `UserContext.getId()` 上下文缺失返回 `0L`，审计操作人 / 数据归属会静默记 0 | [UserContext](file:///Users/laizebiao/Projects/Java/qhdata-app-platform-sp3-common/qhdata-app-platform-sp3-common-user/src/main/java/cn/qhdata/appplatform/common/user/infrastructure/components/UserContext.java#L44-L47) | §4.2 |
