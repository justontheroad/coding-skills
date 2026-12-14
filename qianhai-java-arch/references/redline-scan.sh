#!/usr/bin/env bash
#
# 红线扫描脚本 —— 对应《Java 架构规范基线》§11
#
# 用法：
#   bash redline-scan.sh n .      # 新轨（JDK 17 + Spring Boot 3.2.4 + sp3-common）
#   bash redline-scan.sh o .      # 老轨（JDK 8 + Spring Boot 2.7.18 + stxz/common）
#
# 说明：
#   - 只用 POSIX ERE，不依赖 GNU grep 扩展（兼容 macOS BSD grep）
#   - 部分规则是启发式匹配，命中后需人工确认（脚本会标注"需人工确认"）
#   - 退出码：0 = 无命中；1 = 有命中；2 = 用法或路径错误

set -uo pipefail

TRACK="${1:-n}"
ROOT="${2:-.}"

case "$TRACK" in
  n | o) ;;
  *)
    echo "用法: bash redline-scan.sh [n|o] [path]" >&2
    echo "  n = 新轨（sp3）  o = 老轨（stxz / qhdata-app-platform）" >&2
    exit 2
    ;;
esac

if [ ! -d "$ROOT" ]; then
  echo "路径不存在: $ROOT" >&2
  exit 2
fi

EXCLUDES=(--exclude-dir=target --exclude-dir=.git --exclude-dir=node_modules)
JAVA_ONLY=(--include='*.java')
SRC_FILES=(--include='*.java' --include='*.xml' --include='*.yml' --include='*.yaml' --include='pom.xml' --include='*.sql' --include='Dockerfile*')

hits=0
total=0

scan() {
  local desc="$1" pat="$2" mode="${3:-src}" note="${4:-}"
  local includes=()
  if [ "$mode" = "java" ]; then
    includes=("${JAVA_ONLY[@]}")
  elif [ "$mode" = "pom" ]; then
    includes=(--include='pom.xml')
  elif [ "$mode" = "yml" ]; then
    includes=(--include='*.yml' --include='*.yaml')
  else
    includes=("${SRC_FILES[@]}")
  fi

  local out
  out=$(grep -rInE "${includes[@]}" "${EXCLUDES[@]}" -- "$pat" "$ROOT" 2>/dev/null || true)

  total=$((total + 1))
  if [ -n "$out" ]; then
    hits=$((hits + 1))
    echo ""
    echo "[命中] $desc"
    if [ -n "$note" ]; then
      echo "       说明: $note"
    fi
    echo "$out" | head -20
    local n
    n=$(echo "$out" | wc -l | tr -d ' ')
    if [ "$n" -gt 20 ]; then
      echo "       ... 共 $n 处，仅显示前 20 处"
    fi
  else
    echo "[通过] $desc"
  fi
}

echo "== 红线扫描 | 轨道: $TRACK | 路径: $ROOT =="
echo "== 轨道含义: n=新轨(sp3/JDK17/SB3)  o=老轨(stxz/JDK8/SB2.7.18) =="

# ---------- 两轨通用 ----------

scan "G2 接口路径使用驼峰（应烤串式）" \
  '@(RequestMapping|GetMapping|PostMapping|PutMapping|DeleteMapping|PatchMapping)\([[:space:]]*"[^"]*[a-z][A-Z]' java \
  "路径示例: /index-search/list，禁止 /indexSearch/list"

scan "G6 使用 MyBatis-Plus IService / AR" \
  'extends[[:space:]]+ServiceImpl<|implements[[:space:]]+IService<|extends[[:space:]]+Model<' java \
  "CRUD 暴露面过大，写入口无法收敛"

scan "G7 物理删除 SQL（应逻辑删除）" \
  'DELETE[[:space:]]+FROM|TRUNCATE[[:space:]]+TABLE' src \
  "需人工确认：迁移/归档脚本可豁免"

scan "G9 一键升级命令残留" \
  'versions:use-latest-releases|versions:use-latest-versions' src

scan "G9 通配 exclusion（Maven 不支持，写了也不生效）" \
  '<artifactId>[^<]*\*[^<]*</artifactId>' pom \
  "通配只能用于 enforcer bannedDependencies"

scan "G12 yml 中出现字面量密码（非变量引用）" \
  '(password|passwd|secret)[[:space:]]*:[[:space:]]*[^$[:space:]]' yml \
  "需人工确认：本地占位符可豁免，生产值必须运行时注入"

scan "G13 application.yml 默认 profile 为 pro" \
  'active:[[:space:]]*"?pro"?' yml \
  "本地 IDE / mvn spring-boot:run 会直连生产配置中心"

# ---------- G14 只扫 mapper XML（排除 pom / logback 等配置） ----------
total=$((total + 1))
g14_out=$(grep -rInE --include='*.xml' "${EXCLUDES[@]}" -- '\$\{' "$ROOT" 2>/dev/null \
  | grep -E '(/[Mm]appers?/|[A-Za-z0-9_]+Mapper\.xml:)' || true)
if [ -n "$g14_out" ]; then
  hits=$((hits + 1))
  echo ""
  echo "[命中] G14 mapper XML 使用 \${} 拼接"
  echo "       说明: 需人工确认：#{ } 为参数绑定，可豁免；\${} 必须白名单校验"
  echo "$g14_out" | head -20
else
  echo "[通过] G14 mapper XML 未使用 \${} 拼接"
fi

scan "G16 SQL 脚本出现 DROP / TRUNCATE" \
  'DROP[[:space:]]+TABLE|TRUNCATE[[:space:]]+TABLE' src \
  "需人工确认：初始化脚本可豁免，生产变更脚本禁止"

scan "G17 调试输出 / 堆栈直打" \
  'System\.out\.print|System\.err\.print|\.printStackTrace[[:space:]]*\(' java

scan "G20 基础镜像使用已下线的 openjdk:8-jdk-alpine" \
  'openjdk:8|openjdk:8-jdk-alpine' src \
  "改为 eclipse-temurin:8-jre / eclipse-temurin:17-jre"

scan "G23 代码内置默认密钥" \
  '(secretKey|appKey|appSecret|signatureKey)[[:space:]]*=[[:space:]]*"' java \
  "密钥缺失必须启动失败，不得降级为默认值"

# ---------- G4 事务边界（允许 application 层与 domain 的 *MainService） ----------
total=$((total + 1))
tx_out=$(grep -rInE '@(DSTransactional|Transactional)' "${JAVA_ONLY[@]}" "${EXCLUDES[@]}" -- "$ROOT" 2>/dev/null \
  | grep -v '/application/' \
  | grep -vE '/[A-Za-z0-9_]*MainService\.java:' || true)
if [ -n "$tx_out" ]; then
  hits=$((hits + 1))
  echo ""
  echo "[命中] G4 事务注解出现在非法位置"
  echo "       说明: 只允许 ApplicationService 与 domain 的 *MainService；Resource / Schedule / Repository 不得开事务"
  echo "$tx_out" | head -20
else
  echo "[通过] G4 事务注解位置合法"
fi

# ---------- G19 端口段 ----------
total=$((total + 1))
port_hits=""
while IFS= read -r line; do
  port=$(echo "$line" | sed -E 's/.*port:[[:space:]]*"?([0-9]+)"?.*/\1/')
  case "$port" in
    '' | *[!0-9]*) continue ;;
  esac
  if [ "$port" = "8089" ]; then
    continue
  fi
  if [ "$port" -lt 18000 ] || [ "$port" -gt 18130 ]; then
    port_hits="${port_hits}${line}"$'\n'
  fi
done < <(grep -rInE '^[[:space:]]*port:[[:space:]]*"?[0-9]+' \
  --include='application*.yml' --include='application*.yaml' "${EXCLUDES[@]}" -- "$ROOT" 2>/dev/null || true)

if [ -n "$port_hits" ]; then
  hits=$((hits + 1))
  echo ""
  echo "[命中] G19 端口超出规划段（老轨 18000-18130，网关 8089）"
  echo "$port_hits" | sed '/^$/d' | head -20
else
  echo "[通过] G19 端口在规划段内"
fi

# ---------- 轨道专有 ----------
if [ "$TRACK" = "n" ]; then

  scan "N2 新轨出现 javax 命名空间" \
    '^[[:space:]]*import[[:space:]]+javax\.(servlet|annotation|validation|mail|xml\.bind)' java

  scan "N3/N4 新轨引用老轨制品或老轨 BOM" \
    '(cn\.qhdata\.stxz|<artifactId>qhdata-app-platform-common-|user-center-api|qhdata-common-|qhdata-app-platform-dependencies)' pom \
    "两轨必须隔离，用 enforcer bannedDependencies 固化"

  scan "N7 新轨使用单体 jjwt（JDK17 下依赖 javax.xml.bind 会崩）" \
    '<artifactId>jjwt</artifactId>' pom \
    "改为 jjwt-api / jjwt-impl / jjwt-jackson 0.11.x 三模块"

  scan "N8 新轨 BOM 硬编码 spring-boot-starter-amqp 版本" \
    'starter\.amqp\.version' pom \
    "需人工确认：该属性若为 3.2.3 与 SB 3.2.4 不一致，应交回 BOM 管理"

  scan "N9 Mock 用户逻辑残留" \
    'UserMock|MockRemoteConfig[^/]*class' java \
    "调试网关与 Mock 实现不得进入生产镜像"

  scan "N11 网关防重放白名单包含 open-api 路径" \
    'prevent-reply-attack' yml \
    "需人工确认：whites 不得包含 /open-api/**，否则合法第三方调用会被网关自有签名方案 403"

  # N5 自动装配文件（模块级检查）
  total=$((total + 1))
  missing=""
  while IFS= read -r pom; do
    mdir=$(dirname "$pom")
    case "$mdir" in
      *-common-* | *-common)
        f="$mdir/src/main/resources/META-INF/spring/org.springframework.boot.autoconfigure.AutoConfiguration.imports"
        if [ -d "$mdir/src/main/java" ] && [ ! -f "$f" ]; then
          missing="${missing}${mdir}"$'\n'
        fi
        ;;
    esac
  done < <(find "$ROOT" -maxdepth 3 -name pom.xml 2>/dev/null)

  if [ -n "$missing" ]; then
    hits=$((hits + 1))
    echo ""
    echo "[命中] N5 公共包模块缺少 AutoConfiguration.imports"
    echo "       说明: SB3.0+ 起 spring.factories 的 EnableAutoConfiguration 失效"
    echo "$missing" | sed '/^$/d' | head -20
  else
    echo "[通过] N5 公共包模块均已提供 AutoConfiguration.imports"
  fi

  echo ""
  echo "[提示] N 轨以下红线无法可靠静态扫描，需人工评审："
  echo "       - N1 SB/SC/SCA 是否同一兼容矩阵行（跑 mvn dependency:tree 核对）"
  echo "       - N3 跨轨制品是否经传递依赖引入（跑 mvn enforcer:enforce）"
  echo "       - N6 ORM 三件套是否为 SB3 版 starter"
  echo "       - N10 开放接口是否按《开放接口功能模块技术方案》实现"
  echo "       - G1 包名格式 / G3 context-path / G5 副作用 afterCommit"
  echo "       - G21 网关是否先移除再注入身份头 / G22 身份头常量是否单一来源"
  echo "       - G24 open-api 端点是否全部显式认证"

else

  scan "O1 Spring Boot 升到 3.x" \
    '<spring-boot\.version>[[:space:]]*3\.' pom \
    "老轨封顶 2.7.18"

  scan "O3 老轨引用 sp3 制品" \
    'qhdata-app-platform-sp3-' pom \
    "两轨必须隔离"

  scan "O4 老轨 BOM 声明 spring-boot-starter-amqp 3.x（SB3 生态）" \
    'starter\.amqp\.version>[[:space:]]*3\.' pom \
    "SB 2.7.18 下不可用"

  scan "O4-使用 老轨引用 spring-boot-starter-amqp（需核对实际解析版本）" \
    '<artifactId>spring-boot-starter-amqp</artifactId>' pom \
    "需人工确认：跑 mvn dependency:tree 确认实际版本为 2.7.x"

  scan "O6 构建默认跳过测试" \
    '<skipTests>[[:space:]]*true|<skip>[[:space:]]*true' pom \
    "老轨也不得默认跳过测试"

  scan "O8 出现 var 声明（Java 10+）" \
    '^[[:space:]]*var[[:space:]]+[a-zA-Z_][a-zA-Z0-9_]*[[:space:]]*=' java

  scan "O8 出现 record 声明（Java 16+）" \
    '(^|[[:space:]])(public|private|protected|static|final)?[[:space:]]*record[[:space:]]+[A-Z]' java

  scan "O8 出现文本块 \"\"\"（Java 15+）" \
    '"""' java

  scan "O8 出现 List.of / Map.of / Set.of（Java 9+）" \
    '(List|Map|Set)\.of[[:space:]]*\(' java

  # O5 spring-boot-maven-plugin 版本
  total=$((total + 1))
  o5_out=$(grep -rInE -A 3 'spring-boot-maven-plugin' --include='pom.xml' "${EXCLUDES[@]}" -- "$ROOT" 2>/dev/null \
    | grep -E '<version>[[:space:]]*2\.6\.' || true)
  if [ -n "$o5_out" ]; then
    hits=$((hits + 1))
    echo ""
    echo "[命中] O5 spring-boot-maven-plugin 版本与 Spring Boot 不一致"
    echo "       说明: 插件版本必须与 spring-boot.version 一致"
    echo "$o5_out" | head -20
  else
    echo "[通过] O5 spring-boot-maven-plugin 版本一致"
  fi

  echo ""
  echo "[提示] O 轨以下红线无法可靠静态扫描，需人工评审："
  echo "       - O1 spring-boot.version 是否 <= 2.7.18（脚本只查 3.x）"
  echo "       - O2 标注不可升级的项目是否被动过依赖"
  echo "       - O7 覆盖 BOM 内部版本（Tomcat / Jackson / commons-lang3）是否已登记"
  echo "       - O8 联合以上规则未覆盖的 Java 9+ API（Optional.isEmpty / Stream.toList / switch 箭头）"
  echo "       - O9 jjwt 0.9.1 与 JDK 的匹配关系"
  echo "       - G1 包名 / G3 context-path / G4 事务边界 / G5 afterCommit / G18 ThreadLocal 清理"
fi

echo ""
echo "== 扫描完成：共 $total 项，命中 $hits 项 =="
if [ "$hits" -gt 0 ]; then
  echo "标记为「需人工确认」的命中项，确认无问题后可在评审记录中登记例外。"
  exit 1
fi
exit 0
