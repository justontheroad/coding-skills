---
name: "qianhai-java-arch"
description: "Java 双轨架构规范技能：新项目轨（JDK 17 + Spring Boot 3.2.4 + sp3-common）与存量轨（JDK 8 + Spring Boot 2.7.18 + stxz/common 公共包）共用一套分层、事务、依赖治理与红线约束。用于在 Java/Spring Cloud 项目中生成符合规范的分层代码、审查改动是否违反红线、判定项目所属轨道与依赖体系、处理版本关联依赖冲突（exclusions / 覆盖 / 禁止强制升级）与国产库可移植性。当用户在前海/数图 Java 项目里写 Controller、ApplicationService、MainService、Repository、Entity、pom 依赖，或询问架构规范、升级版本、排查依赖冲突、涉及达梦/金仓兼容时调用。"
---

# Java 双轨架构规范技能

把《Java 架构规范基线》转成可执行的生成与审查动作：**先判定轨道与依赖体系，再按轨产出代码，最后跑红线扫描**。

## 权威来源与降级策略

本技能**自包含**：所有条款与参考文件都在技能目录内，可整包分发 / 压缩后离线使用，不依赖外部路径。

- **内置基线快照**：`references/arch-baseline.md` —— 《Java 架构规范基线》完整快照，条款编号（G / N / O / T）与它一一对应
- **原始维护位置**：`/Users/laizebiao/Skills/Java架构规范基线.md`。若该文件存在且已更新，**以原始文件为准**，并提示用户快照可能过期；不可读时直接用内置快照，不阻断
- **本文件**：可独立工作的核心条款（轨判定、分层职责、红线、代码骨架、自检流程）
- **内置参考**（同在 `references/`）：

| 文件 | 用途 |
|---|---|
| `arch-baseline.md` | 架构规范基线完整快照（权威条款） |
| `versions.md` | 版本矩阵、依赖树 diff 流程、enforcer 固化、冲突处理顺序 |
| `openapi-spec.md` | 开放接口（open-api）认证 / 防重放 / 数据模型 / 接口契约，**唯一权威** |
| `ddl.md` | 建表规则摘要（主键、字符集、达梦/金仓专项、评审清单） |
| `redline-scan.sh` | 红线扫描脚本（`n` 新轨 / `o` 老轨） |

**降级顺序**：原始基线（可读时）→ `references/arch-baseline.md` → 本文件内嵌条款。任何一级可用即可工作；用了降级必须在产出中说明。

## 何时触发

- 在 Java / Spring Cloud 项目中要求写 Resource、ApplicationService、MainService、Repository、Entity、Mapper、pom
- 要求审查 Java 代码改动是否符合架构规范
- 涉及依赖升级、版本冲突、`exclusions`、BOM 覆盖、两轨隔离
- 涉及达梦 / 金仓兼容、逻辑删除、事务边界、用户上下文、open-api
- 用户说"使用 Java 架构规范技能"、"按架构基线生成"

## 第 0 步：判定轨道与依赖体系（必须先做）

读 `pom.xml` 的 `properties` 与 `dependencyManagement`，按下表判定；**判定不了就问用户，不要猜**。

| 判据 | 新轨（sp3） | 老轨（stxz / qhdata-app-platform） |
|---|---|---|
| `java.version` / `maven.compiler.release` | `17` | `1.8` / `8` |
| `spring-boot.version` | `3.2.4` | `2.7.18`（封顶） |
| 版本依赖 artifact | `qhdata-app-platform-sp3-dependencies` | `stxz-dependencies` 或 `qhdata-app-platform-dependencies` |
| 公共包 artifact | `qhdata-app-platform-sp3-common-*` | `stxz-common-*` / `qhdata-app-platform-common-*` |
| 命名空间 | `jakarta.*` | `javax.*` |
| ORM starter | `mybatis-plus-spring-boot3-starter` | `mybatis-plus-boot-starter` |
| 允许的改动 | 新特性、重构 | 只修 bug / CVE / 依赖对齐 / 合规整改 |

**两轨隔离（硬）**

- 新轨禁止依赖 `cn.qhdata.stxz:*`、`cn.qhdata:qhdata-app-platform-common-*`、`cn.qhdata.infrastructure:user-center-api`、`cn.qhdata.common:qhdata-common-*`（均为 SB2 制品）
- 老轨禁止依赖 `cn.qhdata:qhdata-app-platform-sp3-*`
- 隔离用 `maven-enforcer-plugin` 的 `bannedDependencies`（支持通配）固化；**不要用 `<exclusion>`**，它不支持通配、会被静默忽略

**老轨语言禁令**：不得使用 Java 9+ 语法与 API —— `var`、`record`、switch 表达式/箭头、文本块 `"""`、`List.of` / `Map.of`、`Optional.isEmpty`、`Stream.toList`。产出后必须用 JDK 8 编译验证。

## 版本关联依赖验证

三层粒度，缺一层就会出现"能编译、跑挂"的版本冲突：

| 层级 | 判定 | 内容 |
|---|---|---|
| **L1 阻断** | 不一致即拒绝合并 | ① Spring Boot / Spring Cloud / Spring Cloud Alibaba 必须取自同一兼容矩阵行；② 同轨内 `javax` 与 `jakarta` 不得混用；③ 不得跨轨引用制品；④ JDK 与 `maven.compiler.release` 一致 |
| **L2 评审** | 需评审并登记 | ① ORM 族：`mybatis-plus` ↔ `mybatis-spring-boot-starter` ↔ `pagehelper` ↔ `jsqlparser` ↔ `dynamic-datasource` ↔ `druid starter` 成套；② 序列化族：`jackson-*` 跟随 BOM，禁止单独覆盖；③ 驱动族：达梦/金仓驱动 ↔ JDK ↔ 架构；④ JWT 族：`jjwt` 0.9.1 仅 JDK 8，0.11.x 三模块用于 JDK 17 |
| **L3 可独立** | 只需记录 | Hutool、Guava、POI、EasyExcel、MinIO、commons-io、commons-fileupload、transmittable-thread-local |

**冲突处理顺序（不可颠倒）**

1. 优先 `<exclusions>` 排除冲突的传递依赖。**必须写全 `groupId` + `artifactId`**，通配写法无效
2. 其次在 dependencies 仓库用 `dependencyManagement` **覆盖版本**。禁止用 exclusion 排除会导致自动配置链断裂的制品（典型：`mybatis-spring-boot-starter`，排除后会丢 `MybatisAutoConfiguration`）
3. **禁止强制升级来"解决"冲突** —— 自动配置失效、API 不兼容、`NoClassDefFoundError` 的代价远大于冲突本身
4. 任何覆盖必须登记：依赖名 / BOM 原版本 / 覆盖版本 / 原因 / 影响范围 / 回归结果

**禁止手段**：`versions:use-latest-releases`、`-U` 强制刷新、业务模块 pom 写 `<version>`（版本只在 dependencies 仓库声明）。

详见 `references/versions.md`。

## 分层与职责

```
HTTP → 网关（StripPrefix=2）→ Resource → ApplicationService → Domain Service（*MainService）→ Repository → Mapper → DB
                                ↑ 拦截器：user(order=0) → trace(order=1)
定时任务 → Schedule（与 Resource 同级）→ ApplicationService → …
```

| 层 | 职责 | 禁止 |
|---|---|---|
| Resource | REST 入口、参数接收与格式校验（`@Validated`）、调用 ApplicationService、返回统一响应 | 业务规则、直接调 Repository / Mapper、开事务 |
| Schedule | 定时任务入口，职责同 Resource | 业务规则 |
| ApplicationService | 聚合领域服务；**事务边界之一**（`@DSTransactional` / `@Transactional`）；简单判断与数据转换 | 复杂业务规则、直接写 SQL |
| Domain Service | 业务规则与不变量；核心逻辑封装在 `*MainService`，组合多个简单 Service；聚合根写操作的**事务边界之二** | 构造查询条件（Wrapper 属 Repository）、HTTP 概念 |
| Repository | CRUD 与复杂查询（Wrapper 在此层），对 Service 暴露可控方法 | 业务规则 |
| Mapper | MyBatis 接口 + XML / 注解 SQL | 业务逻辑 |
| Entity / DTO | 实体（`@Data` + 表名字段说明）；DTO 用于输入输出扩展，`query` 用于查询 | 业务规则 |

核心约束：

1. **事务边界只能在 ApplicationService 或 domain 的 `*MainService`**（多数据源 `@DSTransactional`，单数据源 `@Transactional`）；**禁止**在 Resource / Schedule / Repository / Mapper 开事务
2. **输入格式校验在 Resource；业务不变量在 Domain Service**，抛领域异常，由 `GlobalExceptionHandler` 统一映射
3. **副作用必须在事务提交后执行**（MQ、Feign、邮件、文件落地），用 `TransactionSynchronizationManager` 的 `afterCommit`
4. **领域内 Service 稳定，直接写实现**；ApplicationService 因项目差异大，**用接口定义**以便替换实现

## 包名、路径与命名

- **包名**：`{固定前缀}.{仓库名称}.{模块名称}`
  - 老轨公共包 `cn.qhdata.stxz.common.*`；应用平台公共包 `cn.qhdata.appplatform.common.*`（sp2 与 sp3 **共用包名**，同时进 classpath 会类冲突）
  - 老轨业务 `cn.qhdata.stxz.{infrastructure|indexlibrary|agileanalysis|graph|report}`
  - 新轨示例 `cn.qhdata.sharescheduleflow.*`
- **接口路径**：`/{前缀}/{服务}/{接口类型}/{资源名}/{接口名称}`，接口类型仅 `api` / `service` / `open-api`；一律烤串式，禁止驼峰
  - 例：`/stxz/index-library/api/index-search/list`
- **不配** `server.servlet.context-path`；网关 `Path=/stxz/{项目}/**` + `StripPrefix=2`
- **REST 动作**：列表 `GET /{资源}`（复杂查询用 POST）、详情 `GET /{资源}/{id}`、新增 `POST /{资源}/add`、修改 `POST /{资源}/update[/{id}]`、删除 `POST /{资源}/delete[/{id}]`
- **目录**：`resource/`、`application/`(+`dto/`)、`domain/`(`entity|repository|service|validation`)、`infrastructure/`(`cache|configuration|interceptor|manager|security|utility|remote`)、`sql/`；领域层内不得出现与分层同名的子包（如 `domain/resource`）

## 红线（违反即阻断合并）

编号与权威基线 §11 一致，与 `references/redline-scan.sh` 一一对应。

### 两轨通用

| # | 红线 | 检查方式 |
|---|---|---|
| G1 | 包名格式 `{前缀}.{仓库}.{模块}` | 目录扫描 + 评审 |
| G2 | 接口路径格式合规、烤串式禁驼峰 | 扫 `@*Mapping` |
| G3 | 项目内不配 `context-path`；网关 `StripPrefix=2` | 扫 `application*.yml` |
| G4 | 事务边界只在 ApplicationService 或 `*MainService` | 扫 `@Transactional` / `@DSTransactional` 位置 |
| G5 | 副作用必须在事务提交后执行 | 评审 |
| G6 | 禁止 MyBatis-Plus `IService` / AR | grep `extends ServiceImpl`、`extends Model<` |
| G7 | 禁止物理删除，统一逻辑删除 | grep `DELETE FROM`、`remove(` |
| G8 | 业务模块 pom 禁止写 `<version>` | 扫业务模块 pom |
| G9 | 禁止一键升级 / 强制升级；禁止通配 `<exclusion>` | grep + 评审 |
| G10 | 覆盖 Boot BOM 内部版本必须登记 | 依赖树 diff + 评审 |
| G11 | 同轨内禁止 javax 与 jakarta 混用 | grep import |
| G12 | 生产凭据必须运行时注入；仓库不得提交真实生产凭据 | grep 密码 / token / 连接串 |
| G13 | `application.yml` 默认 profile 不得为 `pro` | 扫 `application.yml` |
| G14 | 禁止未参数化 SQL 拼接 | grep mapper xml 的 `${}` + 评审 |
| G15 | 金额用 `DECIMAL`，禁止 float / double | DDL 评审 |
| G16 | 表结构唯一事实源是 `sql/`；生产脚本禁止 `DROP TABLE` / `TRUNCATE` | grep + 评审 |
| G17 | 禁止 `System.out` / `printStackTrace()` / 空 catch | grep |
| G18 | 用户上下文 `ThreadLocal` 请求结束必须清理 | 评审 |
| G19 | 端口必须在规划段内（老轨 18000–18130，网关 8089） | 扫 `application*.yml` |
| G20 | 基础镜像禁止 `openjdk:8-jdk-alpine` | grep Dockerfile |
| G21 | 网关必须"先移除全部身份头再注入"（未注入的头不得透传客户端值） | 评审网关过滤器 |
| G22 | 身份头常量必须单一来源 | 评审 |
| G23 | 禁止内置默认密钥（缺失即启动失败） | grep `secretKey =` / `appKey =` 字面量 |
| G24 | open-api 端点必须显式认证；管理端能力不得出现在 `/open-api/**` | 扫路由 + 评审 |

### 新轨专有

| # | 红线 |
|---|---|
| N1 | JDK 17 + SB 3.2.4 + SC 2023.0.1 + SCA 2023.0.1.0 同一矩阵行 |
| N2 | 禁止 `javax.servlet` / `javax.annotation` / `javax.validation` / `javax.mail` / `javax.xml.bind` |
| N3 | 只用 `qhdata-app-platform-sp3-common-*`；禁止 stxz / qhdata-app-platform-common / user-center-api / qhdata-common |
| N4 | 只 import `qhdata-app-platform-sp3-dependencies` |
| N5 | 自动装配必须提供 `AutoConfiguration.imports` |
| N6 | ORM 三件套必须是 SB3 版（MP spring-boot3-starter / dynamic-datasource spring-boot3-starter / druid-spring-boot-3-starter） |
| N7 | 禁用单体 `io.jsonwebtoken:jjwt`，必须用 0.11.x 三模块 |
| N8 | 禁止硬编码 `spring-boot-starter-amqp` 版本 |
| N9 | 调试网关与 Mock 用户逻辑不得进入生产镜像 / 部署清单 |
| N10 | 开放接口认证与防重放按 `references/openapi-spec.md` 实现，禁止自创方案 |
| N11 | `/open-api/**` 不得进入网关防重放 `whites` |

### 老轨专有

| # | 红线 |
|---|---|
| O1 | Spring Boot 封顶 2.7.18，禁止升 SB3 |
| O2 | 标注"不可升级"的项目不得升级依赖 |
| O3 | 公共包沿用 stxz / qhdata-app-platform-common；禁止 sp3 |
| O4 | 禁止使用 `spring-boot-starter-amqp` 3.2.3（SB3 生态） |
| O5 | `spring-boot-maven-plugin` 版本必须与 SB 一致 |
| O6 | 构建不得默认跳过测试 |
| O7 | 覆盖 Boot BOM 内部版本（Tomcat / Jackson / commons-lang3）必须登记 |
| O8 | 禁止 Java 9+ 语法与 API |
| O9 | `jjwt` 0.9.1 仅可用于 JDK 8，JDK 8 栈不得用 0.11.x |

## 代码骨架

### Resource（入口 + 校验 + 统一响应）

```java
@RestController
@RequestMapping("/stxz/index-library/api/index-search")
@Validated
public class IndexSearchResource {

    private final IIndexSearchApplicationService indexSearchApplicationService;

    public IndexSearchResource(IIndexSearchApplicationService indexSearchApplicationService) {
        this.indexSearchApplicationService = indexSearchApplicationService;
    }

    @SecurelyAttachUserInfo
    @EnablePaging
    @GetMapping("/list")
    public CommonResult<TableDataInfo> list(@Validated IndexSearchQuery query) {
        return CommonResult.success(indexSearchApplicationService.list(query));
    }
}
```

要点：不写业务规则、不碰 Repository、不开事务；`@Validated` 做格式校验；统一响应体。

### ApplicationService（事务边界）

```java
@Service
public class IndexSearchApplicationServiceImpl implements IIndexSearchApplicationService {

    private final IndexSearchMainService indexSearchMainService;

    public IndexSearchApplicationServiceImpl(IndexSearchMainService indexSearchMainService) {
        this.indexSearchMainService = indexSearchMainService;
    }

    @Override
    @DSTransactional
    public Long create(IndexCreateDTO dto) {
        Long id = indexSearchMainService.create(dto);
        // 副作用必须在提交后
        TransactionSynchronizationManager.registerSynchronization(new TransactionSynchronization() {
            @Override
            public void afterCommit() {
                indexSearchMainService.publishCreated(id);
            }
        });
        return id;
    }
}
```

要点：多数据源用 `@DSTransactional`，单数据源用 `@Transactional`；只做编排与简单转换，不写复杂规则。跨多个领域聚合的写操作放在 ApplicationService，单一聚合内的写操作允许在 `*MainService` 直接用 `@DSTransactional`（现状项目普遍如此）。

### MainService（业务规则）

```java
@Service
public class IndexSearchMainService {

    private final IndexRepository indexRepository;

    public IndexSearchMainService(IndexRepository indexRepository) {
        this.indexRepository = indexRepository;
    }

    public Long create(IndexCreateDTO dto) {
        if (indexRepository.existsByName(dto.getName())) {
            throw new BusinessException("指标名称已存在");
        }
        IndexEntity entity = IndexEntity.from(dto);
        indexRepository.save(entity);
        return entity.getId();
    }
}
```

要点：业务不变量在这里；**不构造查询条件**（Wrapper 属 Repository）；不引入 HTTP 概念。

### Repository（查询条件在此层）

```java
@Repository
public class IndexRepository extends BaseRepository<IndexMapper, IndexEntity> {

    public boolean existsByName(String name) {
        LambdaQueryWrapper<IndexEntity> wrapper = Wrappers.lambdaQuery(IndexEntity.class)
                .eq(IndexEntity::getName, name);
        return getBaseMapper().selectCount(wrapper) > 0;
    }
}
```

要点：`BaseRepository` 暴露常规 CRUD；禁止 `IService` / AR；禁止物理删除（`deleted_at` + 逻辑删除全局配置）。

### Entity

```java
@Data
@TableName("index_info")
public class IndexEntity extends DataEntity {

    /** 指标名称 */
    @TableField("name")
    private String name;

    /** 金额，禁止 float / double */
    @TableField("amount")
    private BigDecimal amount;
}
```

要点：继承 `DataEntity` 复用 `id` / `created_at` / `updated_at` / `deleted_at` 与 `@TableLogic`；金额用 `BigDecimal`。

### 统一响应

```java
return CommonResult.success(data);          // 单对象
return CommonResult.success(tableDataInfo); // 分页
```

**禁止**自定义返回结构；异常只在 `GlobalExceptionHandler` 处理，禁止空 `catch`。

### 用户上下文与身份头

```java
Long userId = UserContext.requireId();                    // 必须存在，缺失抛异常
Long maybeId = UserContext.getIdOrNull();                 // 显式允许为空
String realName = UserContext.get().getUserRealName();    // 可选展示字段，可能为空
```

约束：

- `user_id` / `username` 为**必须**头，由网关签发；`real_name` / `user_heads` / `department_name` 为**可选**展示头
- 网关必须"先移除全部身份头再注入"，未注入的头必须置空，不得透传客户端值
- 上下文缺失时不得静默当作 0（审计操作人会记成 0）
- 跨线程池用 `transmittable-thread-local`；请求结束必须 `remove()`

### 定时任务

```java
@Component
public class IndexSyncSchedule {

    private final IIndexSyncApplicationService indexSyncApplicationService;

    public IndexSyncSchedule(IIndexSyncApplicationService indexSyncApplicationService) {
        this.indexSyncApplicationService = indexSyncApplicationService;
    }

    @Scheduled(cron = "${schedule.index-sync.cron}")
    public void sync() {
        indexSyncApplicationService.syncAll();
    }
}
```

要点：Schedule 与 Resource 同级，只做入口；cron 走配置，不硬编码；定时任务无用户上下文，需显式使用"系统操作人"。

### 开放接口（open-api，仅新轨）

认证与防重放**全部在服务端**，网关只做免密放行。完整方案见 `references/openapi-spec.md`，要点：

- 签名串必须覆盖 `method + path + 规范化 query + timestamp + nonce`
- 时间戳偏差 `skew`，Nonce TTL 必须 **≥ 2 × skew**（如 300 / 600）
- Nonce 用 `putIfAbsent` **原子**写入
- `appSecret` AES-GCM 存储、`apiKey` SHA-256 存储、常量时间比较
- 失败返回 401；停用 / 过期 403；不存在 404；参数错误 422

任何新增 open-api 端点漏掉认证即为未授权数据泄露。

## 审计（可选能力）

审计是**可选能力，非必须实施项**；未启用不构成违规。

- 不得把 `qhdata-log-api` 当审计落点：它只有 `addLog` / `list` 两个 Feign 方法，远程调用无法参与本地事务，`LogBusiDTO` 无业务对象主键、无前后值、无 traceId
- 若启用，最低要求：操作者（userId + 名称）、时间、业务对象（表名 + 主键）、变更前后值、traceId、结果状态；与业务写**同库同事务**；审计表只授 `INSERT` + `SELECT`
- 实现形态二选一：公共包模块（同库同事务、成本低）/ 独立中间件（统一落点、跨进程需补偿）

## 数据纪律

- **DDL 以 `references/ddl.md` 为准**（完整方言模板与参考 SQL 见 `qianhai-ddl` 技能）：主键 `BIGINT`、字符集 `utf8mb4` + `utf8mb4_unicode_ci`、通用字段 `created_at` / `updated_at` / `deleted_at`、索引 `idx_<表名>_<字段>`
- 与 `数图后端2.0代码规范.md` 的冲突已裁决：原文的 `unsigned int` 主键、`utf8_unicode_ci` 排序规则**不采用**
- 禁止：`char`（达梦右侧补空格）、关键字作字段名（如 `comment`）、达梦含大字段表用 `CLUSTER PRIMARY KEY`
- 金额 `DECIMAL`；减少 join；每个服务独立库；不可逆变更走 expand-contract
- 禁止用 H2 in-memory 作为唯一测试库

## 产出与自检流程

1. 判定轨道与依赖体系（`pom.xml`），告知用户判定依据
2. 按轨产出代码，套用对应骨架；老轨额外声明"目标 JDK 8 + SB 2.7.18"
3. **运行红线扫描并给出实际输出**，不接受"已完成"式声明：
   ```bash
   bash references/redline-scan.sh n .   # 新轨
   bash references/redline-scan.sh o .   # 老轨
   ```
4. 依赖相关改动必须附 `mvn dependency:tree` 升级前后 diff 与逐条解释
5. 编译与测试验证：
   ```bash
   mvn -B clean verify                      # 新轨
   mvn -B clean verify -DskipTests=false    # 老轨（禁止默认跳过测试）
   mvn -B enforcer:enforce                  # 两轨隔离 + 禁用制品
   ```
6. 命中项逐条说明是修复还是误报；标"需人工确认"的必须给结论

## AI 协作约束

- 不得凭记忆写 Spring Boot 3 / jakarta API，必须查对应版本文档或本地依赖源码
- 不得绕过质量门槛；必须给出 `mvn verify` / `dependency:tree` 实际输出
- 不得执行破坏性命令（批量 `versions:set`、`git push --force`、删库删表、连生产 Nacos / 生产库）
- 引入新依赖前先查 dependencies 仓库已有依赖并说明为何不够用；老轨原则禁止引入新依赖
- 改老轨代码必须声明目标运行时 JDK 8 + SB 2.7.18，产出后用 JDK 8 编译验证
- 提交遵守 Conventional Commits，说明影响范围与所属轨道

## 设计取舍与推导

- **为什么双轨而不是一套**：老轨 JDK 8 + SB 2.7.18 与 SB3 的 `jakarta` 命名空间不兼容，一份基线无法同时服务两代运行时；强行统一会产出跑不了的代码
- **为什么 SB 封顶 2.7.18**：2.7.18 是 2.7.x 末版，且老轨 SB/SC/SCA 组合已实测验证通过；再往上就是 SB3
- **为什么冲突优先 exclusions 而不是强制升级**：强制升级会让自动配置链断裂、API 不兼容，且问题延后到运行期才暴露
- **为什么禁止 `<exclusion>` 通配**：Maven 不支持 artifactId 通配，写了也不报错、只是静默失效，会给人"已经隔离了"的错觉
- **为什么事务边界允许落在 `*MainService`**：单一聚合内的写操作在 MainService 内闭环更自然，强行上提到 ApplicationService 会产生大量纯转发方法；现状项目（如 `share-schedule-flow`）也是这么做的。边界依然明确：Resource / Schedule / Repository 一律不得开事务
- **为什么禁止 IService / AR**：CRUD 暴露面过大，任何层都能直接写库，写入口无法收敛
- **为什么 DDL 规则内嵌一份 `ddl.md`**：`unsigned int` 在达梦 / 金仓无对应语义、`utf8_unicode_ci` 与现行初始化脚本不一致，这两条冲突必须能离线判定；完整方言模板仍以 `qianhai-ddl` 技能为准

## 待定事项

权威基线 §12 列有 24 项待定（国产库矩阵、SB 3.2.4 是否升级、amqp 版本归属、两套 BOM 差异收敛、sp2/sp3 包名冲突、错误码映射、身份头统一路径、审计是否启用、端口段等）。产出涉及这些事项时，必须提示"该条为待定项"，不要替用户决策。

优先级最高的三项：

1. **T10** 调试网关 `stxz-gateway` 与生产网关 `gateway` 的隔离确认
2. **T11** 仓库内 Nacos 凭据是否仍可用（若是则必须轮换）
3. **T3** SB 3.2.4 已过 OSS 维护期，是否升级到受支持版本
