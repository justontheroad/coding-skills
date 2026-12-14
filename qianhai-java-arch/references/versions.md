# 版本矩阵与依赖治理

配合 `../SKILL.md` 与 `arch-baseline.md` §1 使用。本文件自包含，不依赖技能目录外的文件。

## 1. 两轨版本矩阵

### 新轨（sp3）

| 组件 | 版本 | 备注 |
|---|---|---|
| JDK | 17 | `maven.compiler.release=17` |
| Spring Boot | 3.2.4 | 已过 OSS 维护期，升级见基线 T3 |
| Spring Cloud | 2023.0.1 | 必须与 SB 3.2.x 同行 |
| Spring Cloud Alibaba | 2023.0.1.0 | 同上 |
| mybatis-plus-spring-boot3-starter | 3.5.17 | 与 `mybatis-spring-boot-starter` 3.0.3 配套 |
| mybatis-spring-boot-starter | 3.0.3 | **只能版本覆盖，不能 exclusion** |
| dynamic-datasource-spring-boot3-starter | 4.3.1 | — |
| druid-spring-boot-3-starter | 1.2.24 | — |
| pagehelper-spring-boot-starter | 2.1.0 | BOM 已排除其传递的 jsqlparser，使用方需显式引入 |
| jsqlparser | 4.9 | 与 pagehelper 2.1.0 配套 |
| java-jwt | 4.3.0 | — |
| jjwt-api / impl / jackson | 0.11.5 | 三模块；单体 `jjwt` 0.9.1 在 JDK 17 崩 |
| jakarta.mail | 2.0.1 | 禁止 `com.sun.mail:javax.mail` |
| jakarta.validation-api | 3.0.2 | — |
| EasyExcel | 3.3.4 | — |
| POI | 4.1.2 | — |
| Hutool | 5.8.32 | CVE 修复版本，勿降 |
| MinIO | 8.0.3 | — |
| commons-io | 2.18.0 | — |
| transmittable-thread-local | 2.14.5 | — |

### 老轨（stxz / qhdata-app-platform）

| 组件 | stxz | qhdata-app-platform | 备注 |
|---|---|---|---|
| JDK | 1.8 | 1.8 | 禁 Java 9+ 语法 |
| Spring Boot | 2.7.18 | 2.6.13 → **2.7.18** | 封顶 2.7.18；后者升级已在 stxz 验证 |
| Spring Cloud | 2021.0.5 | 2021.0.5 | — |
| Spring Cloud Alibaba | 2021.0.5.0 | 2021.0.5.0 | — |
| mybatis-plus-boot-starter | 3.5.3.1 | 3.5.3.1 | — |
| dynamic-datasource-spring-boot-starter | 3.5.2 | 3.6.1 | 两套不一致（基线 T5） |
| druid / druid-spring-boot-starter | 1.2.20 | 1.2.20 | HikariCP 已停用 |
| pagehelper-spring-boot-starter | 1.4.2 | 1.4.2 | 均排除 jsqlparser |
| jjwt | 0.9.1 | 0.9.1 | 依赖 `javax.xml.bind`，仅 JDK 8 可用 |
| java-jwt | 4.3.0 | 4.3.0 | — |
| javax.mail | 1.6.2 | 1.6.2 | — |
| Hutool | 5.8.32 | 5.8.15 | 两套不一致 |
| commons-io | 2.18.0 | 2.5 | 两套不一致 |
| Tomcat（覆盖 BOM） | 9.0.98 | 9.0.98 | 覆盖项需登记 |
| commons-lang3（覆盖 BOM） | 3.17.0 | 未覆盖 | 后者缺 CVE 覆盖 |
| jackson-core / databind / annotations（覆盖 BOM） | 2.13.5 | 未覆盖 | 同上 |
| spring-boot-starter-amqp | 声明 3.2.3 | 声明 3.2.3 | **SB3 生态，老轨禁用**（O4） |

## 2. 兼容矩阵行对照

三件套必须同行，跨行组合是 L1 阻断项：

| SB | Spring Cloud | Spring Cloud Alibaba | 适用轨道 |
|---|---|---|---|
| 2.7.x | 2021.0.x | 2021.0.5.0 | 老轨 |
| 3.2.x | 2023.0.x | 2023.0.1.0 | 新轨 |

判定方法：先看 `spring-boot.version`，再核对 SC / SCA 是否落在同行的可用版本；三者中任何一个单独升级都必须在同一行内找对应版本。

## 3. 依赖树 diff 流程

升级前后各执行一次，差异必须逐条解释：

```bash
# 升级前
mvn -B dependency:tree -Dverbose -DoutputFile=dep-before.txt
# 升级后
mvn -B dependency:tree -Dverbose -DoutputFile=dep-after.txt
# 对比
diff dep-before.txt dep-after.txt
```

每条差异归类为四类之一，并记录处置：

| 差异类型 | 处置 |
|---|---|
| 新增传递依赖 | 确认是否引入 javax/jakarta 混用、是否跨轨制品 |
| 版本被抬高 | 确认来源（哪个 dependencyManagement 覆盖），是否已登记 |
| 版本被降低 | 通常是 exclusions 生效，确认是否连带丢掉了自动配置 |
| 被排除 | 确认是否属于"必须靠覆盖不能靠排除"的制品（如 `mybatis-spring-boot-starter`） |

多模块项目加 `-pl <module> -am` 缩小范围。

## 4. enforcer 固化

### 新轨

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
              <exclude>cn.qhdata.stxz:*</exclude>
              <exclude>cn.qhdata:qhdata-app-platform-common-*</exclude>
              <exclude>cn.qhdata.infrastructure:user-center-api</exclude>
              <exclude>cn.qhdata.common:qhdata-common-*</exclude>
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

### 老轨

`excludes` 换成：

```xml
<exclude>cn.qhdata:qhdata-app-platform-sp3-*</exclude>
<exclude>org.springframework.boot:spring-boot-starter-amqp:3.2.3</exclude>
```

`requireJavaVersion` 设为 `[1.8,1.9)`。

**注意**：`bannedDependencies` 支持通配（`*`），`<exclusion>` **不支持**。隔离必须用 enforcer，不要用 exclusion。

## 5. 常见冲突与标准处置

| 现象 | 根因 | 处置 |
|---|---|---|
| `NoClassDefFoundError: javax/servlet/...` | SB3 栈里混入 SB2 制品（如 `user-center-api`） | 移除该制品，改用 SB3 版客户端；不得靠加 javax 依赖"补类" |
| `MybatisAutoConfiguration` 缺失、MP 自动配置链断 | 用 exclusion 排掉了 `mybatis-spring-boot-starter` | 改为 `dependencyManagement` 版本覆盖（覆盖到 3.0.3） |
| `NoSuchMethodError` 在 Jackson 上 | 单独覆盖了 `jackson-*` 某个子模块 | 交回 BOM，整族一起动 |
| pagehelper 运行时报 jsqlparser 缺类 | BOM 排除了 pagehelper 传递的 jsqlparser | 使用方显式引入 `jsqlparser`（新轨 4.9） |
| JDK 17 下 jjwt 崩 | 用单体 `jjwt:0.9.1`（依赖 `javax.xml.bind`） | 换 0.11.x 三模块（api / impl / jackson） |
| 两轨同时进 classpath 类冲突 | sp2 与 sp3 公共包共用 `cn.qhdata.appplatform.common.*` 包名 | 隔离依赖 + 基线 T7 决定是否给 sp3 独立包名 |
| 排除没生效 | `<exclusion>` 里写了通配 | 写全 `groupId` + `artifactId` |

## 6. 覆盖登记模板

任何覆盖 Boot BOM 内部版本的改动，在 MR 描述中登记：

```
依赖：org.apache.tomcat.embed:tomcat-embed-core
BOM 原版本：9.0.83（SB 2.7.18 管理）
覆盖版本：9.0.98
原因：CVE-2025-xxxxx
影响范围：仅 web 容器，无 API 变化
回归：mvn verify 通过；启动冒烟通过；接口回归 N 条
```

## 7. 升级检查清单

- [ ] 三件套同一矩阵行（L1）
- [ ] 无 javax / jakarta 混用（L1）
- [ ] 无跨轨制品（L1）
- [ ] `maven.compiler.release` 与 JDK 一致（L1）
- [ ] ORM 族成套（L2）
- [ ] Jackson 族未单独覆盖（L2）
- [ ] 驱动 ↔ JDK ↔ 架构匹配（L2）
- [ ] JWT 族与 JDK 匹配（L2）
- [ ] 依赖树 diff 已逐条解释
- [ ] 覆盖项已登记
- [ ] `mvn enforcer:enforce` 通过
- [ ] 启动冒烟 + 关键接口回归
