# SDD 模板副本同步清单

- 用途：三个 SDD 技能各自自带模板以保证可分发性，代价是**同一模板存在多份副本**。本文件是修订时的同步基准
- 决策：已确认「接受副本，维护同步清单」（2026-12-14）
- 适用范围：`qianhai-discovery` / `qianhai-sdd` / `qianhai-sdd-flow`

## 1. 副本矩阵

| 模板 | 原始（权威） | 技能副本 A | 技能副本 B | 份数 |
|---|---|---|---|---|
| L0 立项调研 | `新产品立项调研Checklist-可验证版.md` | `qianhai-discovery/references/L0-discovery.md` | `qianhai-sdd-flow/references/L0-discovery.md` | 3 |
| L1 MVP spec | `MVP一页spec模板.md` | `qianhai-sdd/references/L1-mvp-spec.md` | `qianhai-sdd-flow/references/L1-mvp-spec.md` | 3 |
| L2 delta spec | `L2-delta-spec模板.md` | `qianhai-sdd/references/L2-delta-spec.md` | `qianhai-sdd-flow/references/L2-delta-spec.md` | 3 |

共 9 个文件。副本相对原始多一个头部说明块（内嵌说明 + 原始维护位置），其余内容必须一致。

## 2. 修订流程

1. **先改原始文件**（三份之一），改完确认自洽
2. **同步到两个副本**：只替换正文，保留各自的头部说明块
3. **跑一致性检查**（见 §3），关键段落计数必须一致
4. **更新版本号**：副本头部与 `qianhai-sdd-flow/SKILL.md` 的来源表版本列
5. 提交信息写清"同步了哪几个副本"，便于事后审计

**【门禁】** 只改技能副本、不改原始文件，属于反向漂移——下次有人以原始为准重建技能时修订会丢失。

## 3. 一致性检查

```bash
cd /Users/laizebiao/Skills

check() {  # check <关键字> <文件...>
  local k="$1"; shift
  for f in "$@"; do printf "%-58s %s\n" "$f" "$(grep -c "$k" "$f")"; done
}

# L0：结论变更编号
check 'C-L0' 新产品立项调研Checklist-可验证版.md \
  qianhai-discovery/references/L0-discovery.md \
  qianhai-sdd-flow/references/L0-discovery.md

# L1：前置 A / 后置 A
check '前置 A' MVP一页spec模板.md \
  qianhai-sdd/references/L1-mvp-spec.md \
  qianhai-sdd-flow/references/L1-mvp-spec.md

# L2：判轨继承
check '判轨继承' L2-delta-spec模板.md \
  qianhai-sdd/references/L2-delta-spec.md \
  qianhai-sdd-flow/references/L2-delta-spec.md
```

计数不一致即说明有副本漏改。

## 4. 变更历史

| 日期 | 变更 | 影响的文件 | 同步状态 |
|---|---|---|---|
| 2026-12-14 | A 指标拆「前置 A / 后置 A」，解决"上线才能测但达标才进 L2"的循环依赖 | L1 ×3 + `qianhai-sdd/SKILL.md` + `qianhai-sdd-flow/SKILL.md` | 已同步 |
| 2026-12-14 | `C` 拆为 `C-L0` / `C-L2`，避免两阶段编号冲突 | L0 ×3 + `qianhai-sdd/SKILL.md` | 已同步 |
| 2026-12-14 | L2 design 增加「§0 判轨继承」，避免与 L1 重复判断 | L2 ×3 | 已同步 |
| 2026-12-14 | 升 L2 判据由"A-01/A-02/A-03"改为"前置 A" | L1 ×3 | 已同步 |
| 2026-12-14 | L1 增加"假设只填未验证的"语义说明 | L1 ×3 | 已同步 |

## 5. 已知遗留

| 项 | 说明 | 处理建议 |
|---|---|---|
| L0 模板的 A/B 附录 | 原始与副本均已有，无偏差 | 无 |
| `qianhai-sdd-flow/SKILL.md` 版本表 | 当前标 v1.0，但模板已按上表修订 | 下次统一升为 v1.1 |
| 其他技能（`qianhai-ph-arch` 等）的模板 | 不在本清单范围，各自维护 | 无 |
