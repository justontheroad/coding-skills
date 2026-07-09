---
name: "qianhai-crud"
description: "根据用户提供的数据库表结构（单表或多表）生成符合前海一体化项目（stxz-infrastructure 等）分层规范的 CRUD 代码，自动识别多表关联字段并生成关联查询。当用户请求生成 CRUD、增删改查代码、使用前海/前海一体化技能生成代码时调用。"
---

# 前海一体化 CRUD 生成技能

本技能用于依据用户输入的一张或多张数据表，生成符合前海一体化项目分层规范（参考 `stxz-infrastructure-content` 等仓库）的 CRUD 代码。

**目录与包名策略**：本文档中的目录层级与包名仅作参考，实际生成时**优先以当前项目的目录结构与包名为准**；当用户主动指定包名/目录时，以用户提供的为准。

## 参考资源（references/）

本技能自带一份精选的真实 Java 代码作为**参考语料**，位于同目录 `references/` 下。遇到注解组合、MainService 组合、Wrapper 复杂条件、分页 / 树形返回、跨模块通用范式等场景，**优先使用 `Read` / `Grep` 检索这里的真实代码**作为权威范式；再结合本项目实际包名与命名进行改造。

```
references/
├── content/                                             # stxz-infrastructure-content · collection 领域（覆盖度最完整）
│   ├── entity/
│   │   ├── CollectionLabel.java                         # 标签实体（含 @Length / @NotBlank / @TableName）
│   │   └── CollectionLabelRelation.java                 # 中间表实体（多对多）
│   ├── mapper/
│   │   └── CollectionLabelMapper.java                   # 极简 Mapper 范式
│   ├── repository/
│   │   ├── CollectionLabelRepository.java               # LambdaQueryWrapper 典型用法
│   │   └── CollectionLabelRelationRepository.java       # 中间表关联查询范式
│   ├── service/
│   │   ├── CollectionLabelService.java                  # 单表 Service
│   │   └── CollectionMainService.java                   # 组合多个 Service + @DSTransactional 事务边界
│   ├── dto/
│   │   ├── CollectionLabelQuery.java                    # Query 实现 IUser 上下文
│   │   └── CollectionEditDTO.java                       # 编辑 DTO 继承实体
│   ├── application/
│   │   ├── ICollectionAndContentApplicationService.java # 应用服务接口
│   │   └── CollectionAndContentApplicationServiceImpl.java # 实现：@Primary + @DSTransactional + 水平越权
│   └── resource/
│       └── CollectionsResource.java                     # 完整注解组合：@BusinessLog / @CheckHorizontal / @SecurelyAttachUserInfo / @ApiMonitor / TableDataInfo / Tree
└── message/
    └── MessageResource.java                             # stxz-infrastructure-message · 跨模块通用性验证样例
```

### 检索建议（Grep 快速定位真实范式）

| 需求 | 建议命令 |
|---|---|
| 注解组合模板（BusinessLog + CheckHorizontal + SecurelyAttachUserInfo） | `Grep -n "@BusinessLog" references/**/resource/*.java` |
| 水平越权用法 | `Grep -n "@CheckHorizontal" references/**/*.java -A 5` |
| 组合服务 MainService 范式 | `Grep -rn "MainService" references/**/service/` |
| LambdaQueryWrapper 条件构造 | `Grep -n "LambdaQueryWrapper" references/**/repository/*.java` |
| 分页返回 TableDataInfo | `Grep -n "TableDataInfo" references/**/*.java` |
| 树形返回 Tree<Long> | `Grep -n "Tree<Long>" references/**/*.java` |
| 事务注解 | `Grep -n "@DSTransactional" references/**/*.java` |

### 参考语料使用规则（重要）

1. **参考仅示例，包名/领域命名以当前项目为准**：`references/` 里的 `cn.qhdata.stxz.infrastructure.content.xxx` 是示例包名，**不要**直接照抄；生成时必须先执行"第 0 步：探测项目上下文"再确定包名
2. **注解与结构可复用**：注解组合、Wrapper 写法、MainService 组合套路属于团队规范，可高频复用
3. **业务命名不要照抄**：`CollectionLabel`、`FolderOfCollectionDTO` 等是特定业务名，需要按新表业务重命名
4. **references/ 可缺失，能力不阻断**：即使 references/ 目录被删除，仍可仅凭本 SKILL.md 中的内嵌骨架产出代码（降级）
5. **跨模块通用性**：`references/message/MessageResource.java` 用作跨模块（content ↔ message）通用性验证，说明相同注解与分层套路适用于不同业务模块

## 何时触发本技能

以下任一场景都应主动使用本技能：

- 用户明确请求："使用前海 CRUD 技能生成代码"、"使用前海一体化 CRUD 技能生成代码"、"使用前海技能生成代码"、"使用前海一体化技能生成代码"
- 用户请求："根据表结构生成 CRUD"、"生成增删改查代码"、"帮我写 entity / repository / service / resource"等
- 用户提供了 DDL、表字段列表或截图等表结构信息，要求生成后端代码
- 用户输入多张表并要求关联查询代码
- 用户在前海一体化相关仓库（例如 `stxz-infrastructure-*`）下要求生成数据访问相关代码

## 执行流程

### 第 0 步：探测项目上下文（自动执行）

技能启动后，先扫描当前工作目录，收集以下信息以确定真实的包名与目录：

1. 使用 `Glob` / `LS` 定位 `src/main/java` 下的现有包结构
2. 读取 `pom.xml` 或 `build.gradle` 的 `groupId` / `artifactId`，参考 `application/`、`domain/`、`resource/` 已有的子包
3. 依据实际存在的包路径推断"基础包名"（例如 `cn.qhdata.xxx.yyy` 或用户自定义），后续所有类的 `package` 声明必须与真实目录一致
4. 若探测不到明确结构，进入第 1 步询问用户

**规则**：
- 目录层级（`application/service`、`domain/<package>/entity` 等）可以复用本模板作为参考
- **包名不能硬编码为 `cn.qhdata.stxz.infrastructure.<module>.xxx`**，必须依据项目实测
- 用户主动指定的包名 / 目录 > 项目现有包名 > 本模板默认示例

### 第 1 步：收集表结构（支持多轮 & 渐进式披露）

技能触发后，如果用户尚未提供表结构：

1. **主动提醒并询问**：使用 `AskUserQuestion` 或直接询问："请提供数据表的 DDL 或字段清单（字段名 / 类型 / 注释 / 主键 / 是否可空），可以一次提供多张，也可以在后续对话中继续追加。"
2. **持续追加**：允许用户在多轮对话中不断补充表结构；每次收到新表都要：
   - 追加到当前会话的"表清单"中
   - 与已收到的表进行关联字段识别（见第 2 步）
   - 生成或更新相应的代码
3. **确认时机**：只有在用户表示"以上是全部表 / 开始生成"或表结构齐全时才批量产出；此前每次仅做增量确认与提示
4. **仍需询问的关键信息**（分批渐进式询问，不要一次全问）：
   - 表 DDL 或字段清单（必需，允许分次追加）
   - 目标模块 / 领域包名（如果无法从项目探测得出）
   - 是否需要用户上下文（`userId` 注入 / 水平越权校验）
   - 是否需要分页 / 树形返回等特殊结构

### 第 2 步：识别关联字段（多表场景）

当用户输入多张表时，按以下规则甄别关联字段：

1. **主键-外键匹配**：`A表.id` 与 `B表.a_id`（例：`user.id` ↔ `user_info.user_id`）
2. **前缀 / 命名匹配**：`infrastructure_collection_label_relation.collection_id` ↔ `infrastructure_collection.id`；`infrastructure_collection_label_relation.label_id` ↔ `infrastructure_collection_label.id`
3. **多对多中间表**：识别以 `_relation`、`_rel`、`_ref`、`_mapping` 结尾的表为中间表，并根据两侧字段生成双向查询
4. **弱关联提示**：命名不完全对齐时（例如 `create_by` 对应 `user.id`），列出候选并请用户确认，不要臆断

生成的关联查询代码放在关联主表的 `Repository` 或 `MainService`（组合服务）中，避免在多个 Repository 里重复关联逻辑。

### 第 3 步：生成分层代码

严格遵循以下分层规范。**CRUD 不涉及 infrastructure / schedule 层**。

#### 目录结构（仅作参考，最终以项目实际结构为准）

```
<项目基础目录>/src/main/java/<项目基础包路径>/
├── application/
│   ├── service/                       # 应用服务接口 IXxxApplicationService
│   └── service/impl/                  # 应用服务实现 XxxApplicationServiceImpl
├── domain/<package>/
│   ├── entity/                        # 实体
│   ├── dto/                           # DTO、Query
│   ├── mapper/                        # Mapper 接口
│   ├── repository/                    # Repository（继承 BaseRepository）
│   └── service/                       # 领域服务 XxxService / XxxMainService
└── resource/                          # RESTful 接口 XxxResource
```

**注意**：`<项目基础包路径>` 不是固定的 `cn.qhdata.stxz.infrastructure.<module>`，需要根据当前项目的真实包名替换。

#### 命名规范

| 层 | 命名 | 后缀 | 注解 |
|---|---|---|---|
| 实体 | `<Xxx>` | 无 | `@Data @EqualsAndHashCode(callSuper=true) @TableName` |
| Mapper | `<Xxx>Mapper` | `Mapper` | 继承 `CommonMapper<Xxx>` |
| Repository | `<Xxx>Repository` | `Repository` | `@Repository`，继承 `BaseRepository<Xxx, XxxMapper>` |
| Service | `<Xxx>Service` | `Service` | `@Service @AllArgsConstructor` |
| MainService（跨领域组合） | `<Xxx>MainService` | `MainService` | `@Service @AllArgsConstructor` |
| Application 接口 | `I<Xxx>ApplicationService` | `ApplicationService` | 无 |
| Application 实现 | `<Xxx>ApplicationServiceImpl` | `ApplicationServiceImpl` | `@Service @Primary @AllArgsConstructor @Slf4j` |
| Resource | `<Xxx>Resource` | `Resource` | `@RestController @RequestMapping @AllArgsConstructor`，继承 `WebBaseResource` |
| DTO | `<Xxx>DTO / <Xxx>EditDTO / <Xxx>Query` | `DTO / Query` | 视情况继承实体 |

## 代码模板

以下模板中所有占位符含义：
- `<base.package>`：项目实际的基础包路径（不要固定为 `cn.qhdata.stxz.infrastructure.<module>`）
- `<Xxx>`：实体名（大驼峰）
- `<xxx>`：小驼峰
- `<table_name>`：表名
- `<package>`：领域包名（例如 `collection`、`push`）

### 1) Entity 模板

```java
package <base.package>.domain.<package>.entity;

import cn.qhdata.stxz.common.domain.base.DataEntity;
import com.baomidou.mybatisplus.annotation.TableName;
import lombok.Data;
import lombok.EqualsAndHashCode;

/**
 * <中文注释：表业务含义>
 */
@EqualsAndHashCode(callSuper = true)
@Data
@TableName(value = "<table_name>")
public class <Xxx> extends DataEntity {
    /**
     * <字段注释>
     */
    private <Type> <fieldName>;
    // ... 根据表结构逐字段生成，忽略 DataEntity 已包含的 id/createBy/createTime/updateBy/updateTime/deleted 等基础字段
}
```

- 字段类型映射：`bigint` → `Long`；`int / tinyint` → `Integer`；`varchar / text` → `String`；`datetime / timestamp` → `LocalDateTime`；`decimal` → `BigDecimal`；`bit(1) / tinyint(1)` → `Boolean`
- 有非空约束的字段加 `@NotBlank / @NotNull`；有长度约束的字符串字段加 `@Length`
- 表名保持下划线，Java 字段名转小驼峰

### 2) Mapper 模板

```java
package <base.package>.domain.<package>.mapper;

import cn.qhdata.stxz.common.domain.base.CommonMapper;
import <base.package>.domain.<package>.entity.<Xxx>;

public interface <Xxx>Mapper extends CommonMapper<<Xxx>> {
}
```

### 3) Repository 模板

```java
package <base.package>.domain.<package>.repository;

import cn.hutool.core.collection.CollUtil;
import cn.qhdata.stxz.common.domain.base.BaseRepository;
import <base.package>.domain.<package>.entity.<Xxx>;
import <base.package>.domain.<package>.mapper.<Xxx>Mapper;
import com.baomidou.mybatisplus.core.conditions.query.LambdaQueryWrapper;
import org.springframework.stereotype.Repository;

import java.util.List;

/**
 * <Xxx> 持久层
 */
@Repository
public class <Xxx>Repository extends BaseRepository<<Xxx>, <Xxx>Mapper> {

    public List<<Xxx>> selectListByIds(List<Long> ids) {
        if (CollUtil.isEmpty(ids)) {
            return java.util.Collections.emptyList();
        }
        return mapper.selectBatchIds(ids);
    }

    // 根据字段生成常用查询方法，Wrapper 使用 queryWrapper()
}
```

多表关联查询：
- 简单外键查询：在主表 Repository 中先查外键值列表，再调用副表 Repository
- 复杂关联：在 Mapper 中编写 `@Select` 或 XML SQL，返回 DTO
- 中间表：在中间表 Repository 提供 `selectXxxIdsByYyyId` 方法，由 MainService 组合

### 4) Service 模板

```java
package <base.package>.domain.<package>.service;

import <base.package>.domain.<package>.entity.<Xxx>;
import <base.package>.domain.<package>.repository.<Xxx>Repository;
import lombok.AllArgsConstructor;
import org.springframework.stereotype.Service;

import java.util.List;

/**
 * <Xxx> 服务
 */
@AllArgsConstructor
@Service
public class <Xxx>Service {

    private <Xxx>Repository <xxx>Repository;

    public <Xxx> getById(Long id) {
        return <xxx>Repository.selectById(id);
    }

    public List<<Xxx>> listByIds(List<Long> ids) {
        return <xxx>Repository.selectListByIds(ids);
    }

    public Long save(<Xxx> entity) {
        if (<xxx>Repository.insert(entity) > 0) {
            return entity.getId();
        }
        return 0L;
    }

    public Integer update(<Xxx> entity) {
        return <xxx>Repository.updateById(entity);
    }

    public Integer remove(Long id) {
        return <xxx>Repository.deleteById(id);
    }
}
```

多表：新增 `<Xxx>MainService` 组合多个 `Service`，处理跨表逻辑与关联查询组装。

### 5) DTO / Query 模板

```java
// 编辑 DTO：继承实体
package <base.package>.domain.<package>.dto;

import <base.package>.domain.<package>.entity.<Xxx>;
import lombok.Data;
import lombok.EqualsAndHashCode;

@EqualsAndHashCode(callSuper = true)
@Data
public class <Xxx>EditDTO extends <Xxx> {
}
```

```java
// 查询 Query：涉及用户信息时实现 IUser / IUserInfo
package <base.package>.domain.<package>.dto;

import lombok.Data;

@Data
public class <Xxx>Query {
    private Long id;
    private List<Long> ids;
    // 根据业务查询条件按需扩展
    // 若需 userId 上下文，implements IUser 或 IUserInfo，Resource 上加 @SecurelyAttachUserInfo
}
```

### 6) Application 层模板

```java
// 接口
package <base.package>.application.service;

import <base.package>.domain.<package>.dto.*;
import <base.package>.domain.<package>.entity.<Xxx>;

import java.util.List;

public interface I<Xxx>ApplicationService {

    Long add(<Xxx>EditDTO dto);

    Integer update(<Xxx>EditDTO dto);

    Integer delete(Long id);

    <Xxx> getById(Long id);

    List<<Xxx>> list(<Xxx>Query query);
}
```

```java
// 实现
package <base.package>.application.service.impl;

import <base.package>.application.service.I<Xxx>ApplicationService;
import <base.package>.domain.<package>.dto.*;
import <base.package>.domain.<package>.entity.<Xxx>;
import <base.package>.domain.<package>.service.<Xxx>Service;
import com.baomidou.dynamic.datasource.annotation.DSTransactional;
import lombok.AllArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.springframework.context.annotation.Primary;
import org.springframework.stereotype.Service;

import java.util.List;

@AllArgsConstructor
@Slf4j
@Primary
@Service
public class <Xxx>ApplicationServiceImpl implements I<Xxx>ApplicationService {

    private <Xxx>Service <xxx>Service;

    @DSTransactional
    @Override
    public Long add(<Xxx>EditDTO dto) {
        return <xxx>Service.save(dto);
    }

    @DSTransactional
    @Override
    public Integer update(<Xxx>EditDTO dto) {
        return <xxx>Service.update(dto);
    }

    @DSTransactional
    @Override
    public Integer delete(Long id) {
        return <xxx>Service.remove(id);
    }

    @Override
    public <Xxx> getById(Long id) {
        return <xxx>Service.getById(id);
    }

    @Override
    public List<<Xxx>> list(<Xxx>Query query) {
        return <xxx>Service.listByIds(query.getIds());
    }
}
```

### 7) Resource 模板

```java
package <base.package>.resource;

import cn.qhdata.stxz.common.api.CommonResult;
import cn.qhdata.stxz.common.web.resource.WebBaseResource;
import <base.package>.application.service.I<Xxx>ApplicationService;
import <base.package>.domain.<package>.dto.*;
import <base.package>.domain.<package>.entity.<Xxx>;
// BusinessLog / CheckHorizontal / MonitorException / SecurelyAttachUserInfo 相关 import 按需引入
import lombok.AllArgsConstructor;
import org.springframework.validation.annotation.Validated;
import org.springframework.web.bind.annotation.*;

import java.util.List;

@AllArgsConstructor
@RestController
@RequestMapping("/api/<xxxs>")
public class <Xxx>Resource extends WebBaseResource {

    private final I<Xxx>ApplicationService <xxx>ApplicationService;

    @BusinessLog(
            module = ModulesEnum.OTHER,
            method = RequestMethod.POST,
            behavior = "add",
            parser = LogParserEnum.TEMPLATE,
            inParameterType = LogParameterTypeEnum.COMPLEX,
            template = "添加<Xxx>，用户：%userRealName%。",
            interfaceMethod = "/api/<xxxs>/add",
            inFieldNames = {"userRealName"},
            inParameterName = "dto"
    )
    @CheckHorizontal(
            idSource = @IdSource(idField = "dto.id"),
            entityClass = <Xxx>.class,
            byEntityUserId = true,
            checkService = I<Xxx>ApplicationService.class
    )
    @SecurelyAttachUserInfo
    @MonitorException
    @PostMapping("/add")
    public CommonResult<Long> add(@Validated @RequestBody <Xxx>EditDTO dto) {
        return success(<xxx>ApplicationService.add(dto));
    }

    @BusinessLog(module = ModulesEnum.OTHER, method = RequestMethod.POST, behavior = "update",
            parser = LogParserEnum.TEMPLATE, inParameterType = LogParameterTypeEnum.COMPLEX,
            template = "修改<Xxx>，id：%id%。",
            interfaceMethod = "/api/<xxxs>/update", inFieldNames = {"id"}, inParameterName = "dto")
    @CheckHorizontal(idSource = @IdSource(idField = "dto.id"), entityClass = <Xxx>.class,
            byEntityUserId = true, checkService = I<Xxx>ApplicationService.class)
    @SecurelyAttachUserInfo
    @MonitorException
    @PostMapping("/update")
    public CommonResult<Integer> update(@Validated @RequestBody <Xxx>EditDTO dto) {
        return success(<xxx>ApplicationService.update(dto));
    }

    @BusinessLog(module = ModulesEnum.OTHER, method = RequestMethod.POST, behavior = "delete",
            parser = LogParserEnum.TEMPLATE, inParameterType = LogParameterTypeEnum.COMPLEX,
            template = "删除<Xxx>，id：%id%。",
            interfaceMethod = "/api/<xxxs>/delete", inFieldNames = {"id"}, inParameterName = "id")
    @CheckHorizontal(idSource = @IdSource(idField = "id"), entityClass = <Xxx>.class,
            byEntityUserId = true, checkService = I<Xxx>ApplicationService.class)
    @SecurelyAttachUserInfo
    @MonitorException
    @PostMapping("/delete")
    public CommonResult<Integer> delete(@RequestParam("id") Long id) {
        return success(<xxx>ApplicationService.delete(id));
    }

    @CheckHorizontal(idSource = @IdSource(idField = "id"), entityClass = <Xxx>.class,
            byEntityUserId = true, checkService = I<Xxx>ApplicationService.class)
    @SecurelyAttachUserInfo
    @MonitorException
    @GetMapping("/get")
    public CommonResult<<Xxx>> get(@RequestParam("id") Long id) {
        return success(<xxx>ApplicationService.getById(id));
    }

    @SecurelyAttachUserInfo
    @MonitorException
    @GetMapping("/list")
    public CommonResult<List<<Xxx>>> list(<Xxx>Query query) {
        return success(<xxx>ApplicationService.list(query));
    }
}
```

Resource 注解使用要求：
- **增/删/改**：必须加 `@BusinessLog`、`@MonitorException`、`@CheckHorizontal`
- **查询**：加 `@CheckHorizontal`、`@MonitorException`
- **涉及用户上下文**：`Query / DTO` 实现 `IUser` 或 `IUserInfo`，Resource 方法加 `@SecurelyAttachUserInfo` 自动注入 `userId`
- **高频接口**：可加 `@ApiMonitor` 配置阈值

## 多表关联输出示例

假设输入 `infrastructure_collection`、`infrastructure_collection_label`、`infrastructure_collection_label_relation` 三张表：

1. 生成三份 entity/mapper/repository/service
2. 关联字段识别：
   - `infrastructure_collection_label_relation.collection_id` → `infrastructure_collection.id`
   - `infrastructure_collection_label_relation.label_id` → `infrastructure_collection_label.id`
3. 生成 `CollectionMainService`：
   - `getLabelsByCollectionId(Long collectionId)`：查中间表得 labelId 列表 → 查标签表
   - `getCollectionIdsByLabelId(Long labelId)`：反向
4. Application 层暴露组合方法，Resource 层提供 `/get-with-labels`、`/list-by-label` 类接口

## 生成前确认清单

在正式产出代码前请再次确认：

- [ ] **项目基础包名与目录**已通过探测或用户输入确认，未硬编码为 `cn.qhdata.stxz.infrastructure.<module>`
- [ ] 表名、字段名、字段类型、注释是否完整（若用户还在追加表，可先提示"当前已收到 N 张表，是否继续追加？"）
- [ ] 目标领域包名（例如 `collection`、`push`）
- [ ] 是否需要用户上下文（`userId` 注入 / 水平越权校验）
- [ ] 多表：关联字段是否已确认；哪些查询需要组合
- [ ] 是否需要分页（`TableDataInfo`）、树形（`Tree<Long>`）等特殊返回
- [ ] 命名冲突（同模块内已存在同名类需重命名或合并）

## 渐进式披露对话示例

**场景 A：用户只说"使用前海一体化 CRUD 技能生成代码"，未提供表结构**

> 已进入前海一体化 CRUD 生成模式。请提供数据表的 DDL 或字段清单（包含字段名、类型、注释、主键、是否可空）。
> 你可以：① 一次性提供多张表；② 先提供一张，后续继续追加；③ 顺便说明目标包名、领域名或特殊要求（例如需要用户上下文、分页、树形）。

**场景 B：用户先提供了 1 张表**

> 已记录 `xxx` 表结构。是否还有需要一起生成的关联表？若需要，直接把 DDL 贴进来；若已齐全，请回复"开始生成"。

**场景 C：用户在生成后追加新表**

> 检测到新增表 `yyy`，将追加生成对应 CRUD，并识别与已有表的关联字段。如需重新组织 MainService，请告知。

## 产出与写入原则

- 优先使用 `Write` / `SearchReplace` 直接写入到项目**实测**的 `src/main/java/<base/package/path>/...` 对应目录
- 每个类一个文件，`package` 声明与目录严格一致
- 不要臆造 `import`；无法确认的类先输出限定名或注释 `// TODO: 确认引入路径`
- 生成完毕后简要列出：
  - 新增文件清单（完整路径）
  - 关联关系图（多表场景）
  - 后续需要人工补充的部分（例如复杂 SQL、分页参数、业务规则）

## 编译验证注意事项

生成代码后若需执行 `mvn` 编译验证，**必须传入 `-P local` profile 参数**，确保编译依赖版本与本地版本一致，避免因默认 profile 拉取远端/其它环境依赖而导致编译版本与本地实际版本不一致：

```bash
mvn compile -P local
```

- **原因**：前海一体化项目通过 Maven profile 区分不同环境的依赖与配置；不指定 profile 时可能激活默认/远端 profile，导致编译产物依赖版本与本地实际版本产生偏差
- **统一命令**：验证生成的代码时，统一使用 `mvn compile -P local`（或 `mvn clean install -P local`）进行编译
- **排查顺序**：若编译失败，优先排查是否漏传 `-P local`，再排查代码本身的依赖与语法问题
