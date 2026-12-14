#!/usr/bin/env bash
#
# 红线扫描脚本 —— 对应《架构规范基线》§11
#
# 用法：
#   bash redline-scan.sh a .      # A 轨（新项目：Laravel 13 + Livewire 4 + PHP 8.5）
#   bash redline-scan.sh b .      # B 轨（存量：PHP 7.4 + Laravel 8 + Livewire 2）
#
# 说明：
#   - 只用 POSIX ERE，不依赖 GNU grep 扩展（兼容 macOS BSD grep）
#   - 部分规则是启发式匹配，命中后需人工确认（脚本会标注"需人工确认"）
#   - 退出码：0 = 无命中；1 = 有命中；2 = 用法或路径错误

set -uo pipefail

TRACK="${1:-a}"
ROOT="${2:-.}"

case "$TRACK" in
  a | b) ;;
  *)
    echo "用法: bash redline-scan.sh [a|b] [path]" >&2
    exit 2
    ;;
esac

if [ ! -d "$ROOT" ]; then
  echo "路径不存在: $ROOT" >&2
  exit 2
fi

EXCLUDES=(--exclude-dir=vendor --exclude-dir=node_modules --exclude-dir=storage --exclude-dir=.git)
PHP_ONLY=(--include='*.php')
ALL_FILES=(--include='*.php' --include='*.html' --include='*.sh' --include='*.yml' --include='*.yaml')

hits=0
total=0

scan() {
  local desc="$1" pat="$2" mode="$3" note="${4:-}"
  local includes=()
  if [ "$mode" = "php" ]; then
    includes=("${PHP_ONLY[@]}")
  else
    includes=("${ALL_FILES[@]}")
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

# ---------- 两轨通用 ----------
scan "G7 残留调试输出 dd()/dump()/ray()" \
  '(dd|dump|ray)[[:space:]]*\(' php

scan "G5 原生 SQL 表达式" \
  'DB::raw[[:space:]]*\(|selectRaw[[:space:]]*\(|whereRaw[[:space:]]*\(|orderByRaw[[:space:]]*\(|havingRaw[[:space:]]*\(' php \
  "需人工确认：是否已使用参数绑定"

scan "G6 Blade 未转义输出 {!! !!}" \
  '\{!!' php

scan "G8 \$request->all() 直灌" \
  'request\(\)->all[[:space:]]*\(|\$request->all[[:space:]]*\(' php

scan "G4 Query Builder 批量写（绕过模型事件）" \
  'DB::table[[:space:]]*\(|->query\(\)->(update|delete|insert)[[:space:]]*\(|->upsert[[:space:]]*\(|insertOrIgnore[[:space:]]*\(' php \
  "批量写不触发模型事件，写入口无法统一收敛（启用审计时会静默漏记）"

scan "G4-待确认 update()/delete() 调用" \
  '->(update|delete)[[:space:]]*\(' php \
  "需人工确认：实例调用（\$model->update()）允许，查询构造器批量写禁止"

scan "G15 破坏性命令 migrate:fresh / db:wipe" \
  'migrate:fresh|db:wipe' all

scan "G10 APP_DEBUG=true" \
  'APP_DEBUG[[:space:]]*=[[:space:]]*true' all \
  "需人工确认：仅允许出现在本地环境文件"

if [ -d "$ROOT/routes" ]; then
  total=$((total + 1))
  route_out=$(grep -rInE "Route::[a-z]+[[:space:]]*\([[:space:]]*['\"][^'\"]*[a-z][A-Z]" "$ROOT/routes" 2>/dev/null || true)
  if [ -n "$route_out" ]; then
    hits=$((hits + 1))
    echo ""
    echo "[命中] G1 路由 URL 使用驼峰命名"
    echo "       说明: URL 一律烤串式，例如 /delete-check"
    echo "$route_out" | head -20
  else
    echo "[通过] G1 路由 URL 使用烤串式命名"
  fi
fi

# ---------- 轨道专有 ----------
if [ "$TRACK" = "b" ]; then
  scan "B1 出现 enum 声明" \
    '^[[:space:]]*enum[[:space:]]+[A-Z]' php

  scan "B1 出现 PHP 8 属性 #[...]" \
    '^[[:space:]]*#\[' php

  scan "B1 出现 nullsafe 运算符 ?->" \
    '\?->' php

  scan "B1 出现 match 表达式" \
    '(^|[^[:alnum:]_])match[[:space:]]*\(' php

  scan "B1 出现 readonly" \
    '(^|[[:space:]])readonly[[:space:]]' php

  scan "B1 出现 never / mixed 类型" \
    ':[[:space:]]*(never|mixed)([^[:alnum:]_]|$)' php

  scan "B1 出现构造器属性提升（单行）" \
    'function[[:space:]]+__construct[[:space:]]*\([^)]*(public|private|protected)[[:space:]]' php

  scan "B1 疑似联合类型" \
    ':[[:space:]]*[A-Za-z_\\]+[|][A-Za-z_\\]+' php \
    "需人工确认：PHP 7.4 不支持联合类型"
else
  scan "A1 生产使用 Tailwind Play CDN" \
    'cdn\.tailwindcss\.com' all

  echo ""
  echo "[提示] A 轨以下红线无法可靠静态扫描，需人工评审："
  echo "       - A2 Livewire 敏感 public 属性是否加 #[Locked]"
  echo "       - A2 每个 Livewire action 是否显式授权"
  echo "       - A3 源文件是否声明 declare(strict_types=1)"
  echo "       - A5 写 Laravel 13 / Livewire 4 API 前是否查过官方文档"
  echo "       - G2 写操作是否包在 DB::transaction 中"
  echo "       - G3 副作用是否使用 afterCommit"
  echo "       - A4 composer 约束是否为 laravel/framework ^13.0 / livewire/livewire ^4.0 / PHP <= 8.5"
fi

echo ""
echo "== 扫描完成：共 $total 项，命中 $hits 项 =="
if [ "$hits" -gt 0 ]; then
  echo "标记为「需人工确认」的命中项，确认无问题后可在评审记录中登记例外。"
  exit 1
fi
exit 0
