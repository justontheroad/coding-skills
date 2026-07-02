# 前海一体化 CURD skill 方案

> 记录 `qianhai-crud` 技能从初版到引入混合方案（借鉴 `qianhai-ddl` 的"内嵌骨架 + `references/` 外挂真实语料"结构）的完整推导过程。
>
> 关联产物：
> - 技能主文档：`/Users/laizebiao/Skills/qianhai-crud/SKILL.md`
> - 真实参考语料：`/Users/laizebiao/Skills/qianhai-crud/references/`（精选 13 个 Java 文件，跨模块）
> - 姐妹方案：`/Users/laizebiao/Skills/前海一体化 DDL skill 方案.md`

---

## 一、原始需求（多轮汇总）

用户在多轮对话中给出的关键要求：

1. 参考 `stxz-infrastructure-content` 项目的代码规范，生成 CRUD 代码
2. 提示用户输入表结构（支持单表与多表）；多表时甄别关联字段并生成关联查询
3. **包名不能硬编码**，以当前项目为准；用户主动指定的包名/目录优先
4. 触发词覆盖："使用前海 / 前海一体化 CRUD 技能生成代码"、"使用前海 / 前海一体化技能生成代码"
5. 未提供表结构时，在多轮对话 / 渐进式披露过程中提醒用户提供，允许持续追加表
6. skill 与参考文件的承载方式：**借鉴 `qianhai-ddl` 的混合方案**，在 `skill/references/` 补充更多真实实例代码；对可行性进行分析后选择方案 A（立即落地）
7. 保留一份 `stxz-infrastructure-message` 的样例文件以体现**跨模块通用性**

---

## 二、演进历程（重点里程碑）

| 版本 | 变化 | 关键决策 |
|---|---|---|
| v1 · 初版 | 内嵌 7 层模板（Entity/Mapper/Repository/Service/DTO+Query/Application/Resource） | 直接把 `stxz-infrastructure-content` 里现成范式内嵌为 SKILL 骨架 |
| v2 · 包名解耦 | 引入 `<base.package>` 占位符 + 第 0 步"探测项目上下文" | 破除硬编码，支持任意仓库使用 |
| v3 · 触发词扩充 | 增加 "使用前海一体化技能"、"使用前海 CRUD 技能" 等自然表达 | 覆盖真实说话方式 |
| v4 · 多轮 & 渐进式披露 | 增加"表清单持续追加"策略与三段对话示例 | 用户可以分次给表；每次都并入清单并识别关联 |
| v5 · 参考语料方案（本轮） | 借鉴 DDL 混合方案，新建 `references/` 目录并加"参考资源"章节 | 让模型在遇到复杂注解 / MainService / 分页 / 树形等场景时能检索真实代码 |

---

## 三、混合方案可行性分析（决策记录）

### 3.1 决策依据

DDL 场景已验证"**内嵌骨架 + 外挂参考**"模式：

- 骨架承担高频规范（覆盖 80% 场景）
- references 承担全量语料 & 边缘写法（覆盖复杂/新颖场景）
- 新方言 / 新场景扩展只需追加参考文件与映射列

CRUD 场景同样存在：

- 高频常规 CRUD（骨架够用）
- 复杂注解组合 / MainService / 分页 / 树形 / 跨模块通用性（内嵌样例难穷举）

**结论**：结构可直接借鉴，收益在中偏高档。

### 3.2 三种落地强度

| 强度 | 文件量 | 覆盖度 | 上下文成本 | 维护成本 | 推荐度 |
|---|---|---|---|---|---|
| 极简（3 文件） | ~20 KB | ⭐⭐⭐ | 极低 | 低 | ⭐⭐⭐ |
| **轻量（8~13 文件）** | ~100 KB | ⭐⭐⭐⭐ | 低 | 中 | ⭐⭐⭐⭐⭐（采纳） |
| 中等（20~30 文件） | ~300 KB | ⭐⭐⭐⭐⭐ | 中 | 中偏高 | ⭐⭐⭐ |
| 全量（整模块） | >1 MB | ⭐⭐⭐⭐⭐ | 高 | 高 | ⭐ |

### 3.3 风险与缓解

| 风险 | 缓解措施 |
|---|---|
| 模型被参考中的具体包名误导 | 参考资源章节明确"参考仅示例，包名以当前项目为准"；保留 v2 的"第 0 步：探测项目上下文" |
| 参考语料老化 | 加维护条目：季度性更新；关键规范变更时同步覆盖 |
| 语料膨胀 | 明确"轻量 8~13 文件"上限 |
| 敏感信息 | 只选相对公共的领域（collection / message）；不放业务敏感字段 |
| 参考文件缺失导致失效 | 明确降级策略：references/ 缺失时仍可仅凭内嵌骨架产出 |

---

## 四、精选清单（本次实际落地的 13 个文件）

### 4.1 `stxz-infrastructure-content · collection` 领域（12 个文件，覆盖完整分层）

```
references/content/
├── entity/
│   ├── CollectionLabel.java                      # 简单实体：@Length / @NotBlank / @TableName
│   └── CollectionLabelRelation.java              # 中间表实体：多对多关联
├── mapper/
│   └── CollectionLabelMapper.java                # 极简 Mapper 范式
├── repository/
│   ├── CollectionLabelRepository.java            # LambdaQueryWrapper 典型条件构造
│   └── CollectionLabelRelationRepository.java    # 中间表查询范式
├── service/
│   ├── CollectionLabelService.java               # 单表 Service
│   └── CollectionMainService.java                # 组合多个 Service + @DSTransactional
├── dto/
│   ├── CollectionLabelQuery.java                 # Query（结合 IUser 上下文的写法）
│   └── CollectionEditDTO.java                    # 编辑 DTO 继承实体
├── application/
│   ├── ICollectionAndContentApplicationService.java   # 应用服务接口（丰富方法示例）
│   └── CollectionAndContentApplicationServiceImpl.java # 实现：@Primary + @DSTransactional + ICheckHorizontalByEntityUserId
└── resource/
    └── CollectionsResource.java                  # 完整注解组合：@BusinessLog / @CheckHorizontal / @IdSource / @SecurelyAttachUserInfo / @ApiMonitor / @MonitorException / TableDataInfo / Tree
```

### 4.2 `stxz-infrastructure-message` 领域（1 个文件，跨模块通用性）

```
references/message/
└── MessageResource.java                          # 另一模块的 Resource 范式，验证注解与分层套路的跨模块通用性
```

**选择理由**：
- MessageResource 与 CollectionsResource 分属不同模块（message vs content），但注解组合、CommonResult 返回、`@SecurelyAttachUserInfo` 用户上下文注入、`TableDataInfo` 分页等**基础套路一致**
- 用一份跨模块的 Resource 参考，向模型示范"技能规范并非绑定某个模块"

### 4.3 语料量控制

- 合计：**13 个 .java 文件 · ~100 KB**
- 与 DDL skill 的 references（3 个 .sql · ~490 KB）体量相当或更小
- 保持"轻量混合"上限内

---

## 五、SKILL.md 结构增改（本轮变更）

在 SKILL.md 现有基础上新增/加强的章节：

### 5.1 新增：参考资源章节

- 位于"目录与包名策略"之后、"何时触发"之前
- 内容：
  1. 参考语料目录树 + 每个文件的用途说明
  2. **Grep 检索建议表**（7 条典型场景 → 建议命令）
  3. **参考语料使用规则**（5 条硬性约束）

### 5.2 5 条硬性使用规则（关键设计）

1. 参考仅示例，包名/领域命名以当前项目为准（不要照抄 `cn.qhdata.stxz.infrastructure.content.xxx`）
2. 注解与结构可复用（团队规范）
3. 业务命名不要照抄（`CollectionLabel` / `FolderOfCollectionDTO` 是特定业务，需重命名）
4. references/ 可缺失，能力不阻断（保持单文件降级）
5. 跨模块通用性由 `message/MessageResource.java` 佐证

### 5.3 检索建议表（快速上手 7 条）

| 需求 | 建议命令 |
|---|---|
| 注解组合模板 | `Grep -n "@BusinessLog" references/**/resource/*.java` |
| 水平越权用法 | `Grep -n "@CheckHorizontal" references/**/*.java -A 5` |
| 组合服务 MainService 范式 | `Grep -rn "MainService" references/**/service/` |
| LambdaQueryWrapper 条件构造 | `Grep -n "LambdaQueryWrapper" references/**/repository/*.java` |
| 分页 TableDataInfo | `Grep -n "TableDataInfo" references/**/*.java` |
| 树形返回 Tree<Long> | `Grep -n "Tree<Long>" references/**/*.java` |
| 事务注解 | `Grep -n "@DSTransactional" references/**/*.java` |

---

## 六、与 `qianhai-ddl` 的对称性

| 维度 | qianhai-ddl | qianhai-crud（本轮改造后） |
|---|---|---|
| SKILL.md | ✅（355 行） | ✅（541 行） |
| references/ 目录 | ✅（3 份 SQL） | ✅（13 份 Java，跨模块） |
| 骨架内嵌 | ✅（每方言模板） | ✅（7 层类模板 + 变量占位符） |
| 参考资源章节 | ✅ | ✅（本轮新增） |
| Grep 检索指引 | ✅ | ✅（7 条命令） |
| 变量化 / 项目适配 | 方言、Schema | 包名、领域名（v2 已建立） |
| 单文件降级 | ✅ | ✅（references 可缺失） |
| 未来扩展位 | 类型映射表列扩展 | references/ 追加新领域 / 新场景（导出、批量、异步…） |
| 触发时按需读文件 | Read/Grep references/*.sql | Read/Grep references/**/*.java |

---

## 七、落地步骤（本次实际执行）

1. ✅ Search 定位 `stxz-infrastructure-content · collection` 与 `stxz-infrastructure-message` 里的典型 CRUD 文件
2. ✅ 在 `/Users/laizebiao/Skills/qianhai-crud/references/` 建立子目录结构
3. ✅ 通过 shell `cat > 目标` 复制 13 个 Java 文件（合计 ~100 KB）
4. ✅ 在工作目录副本上通过 `SearchReplace` 增补"参考资源"章节
5. ✅ 通过 `cat > 目标` 同步 SKILL.md 到 `/Users/laizebiao/Skills/qianhai-crud/SKILL.md`（541 行 / 23 KB）
6. ✅ 写本方案文档 `前海一体化 CURD skill 方案.md` 并同步到 `/Users/laizebiao/Skills/`

---

## 八、验证方式（后续验证清单）

1. 说 "使用前海一体化 CRUD 技能，生成 xxx 表" → 应先探测项目包名并询问字段
2. 让模型生成带 `@BusinessLog + @CheckHorizontal + @SecurelyAttachUserInfo` 的 Resource → 应能主动 Grep `references/content/resource/CollectionsResource.java` 参考真实注解参数
3. 让模型生成中间表 + MainService → 应主动 Grep `references/content/service/CollectionMainService.java`、`references/content/repository/CollectionLabelRelationRepository.java`
4. 在 `stxz-infrastructure-message` 类似模块使用 → 参考 `references/message/MessageResource.java` 保持一致风格
5. 删除 references/ 目录再触发 → 应仍能凭内嵌骨架产出（降级验证）

---

## 九、可扩展路径（未来）

| 未来场景 | 只需改动 |
|---|---|
| 新增典型场景参考（导出 / 批量 / 异步 / 流式） | `references/` 追加对应 .java 文件 + 加 1 条 Grep 命令 |
| 新增业务模块（例如 permission） | `references/permission/` 追加代表性文件，SKILL.md 目录树补一行 |
| 命名 / 注解规范升级 | 覆盖 references 文件；SKILL.md 主体基本不动 |
| 参考语料脱敏 | 单独维护脱敏版参考文件，命名保持一致即可 |

---

## 十、结论

- **可行性：高**。CRUD 场景与 DDL 场景在"需要真实语料托底"这一动机上一致
- **落地强度：轻量（13 文件 / ~100 KB）**，收益 / 成本比最优
- **改动最小**：SKILL.md 只新增"参考资源"章节；原有触发条件、包名自适应、多轮追加等能力保持不变
- **跨模块通用性**：通过 `stxz-infrastructure-message` 样例文件明确"技能规范不绑定单一业务模块"
- **单文件降级**：references/ 缺失仍可运行，保持 skill 的可移植性
