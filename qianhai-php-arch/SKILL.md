---
name: "qianhai-php-arch"
description: "PHP 双轨架构规范技能：新项目轨（Laravel 13 + Livewire 4 + PHP 8.5）与存量轨（PHP 7.4 + Laravel 8 + Livewire 2 冻结维护）共用一套分层与红线约束。用于在 PHP/Laravel 项目中生成符合规范的分层代码、审查改动是否违反红线、判定项目所属轨道、处理可选的审计留痕与国产库可移植性。当用户在 PHP/Laravel 项目里写业务代码、审查代码、询问架构规范、涉及审计留痕或达梦/金仓兼容时调用。"
---

# PHP 双轨架构规范技能

本技能把《架构规范基线》转成可执行的生成与审查动作：**先判定轨道，再按轨道产出代码，最后跑红线扫描**。

## 权威来源与降级策略

本技能**自包含**：所有条款与参考文件都在技能目录内，可整包分发 / 压缩后离线使用，不依赖外部路径。

- **内置基线快照**：`references/arch-baseline.md` —— 《PHP 架构规范基线》完整快照，条款编号（G / A / B / T）与它一一对应
- **原始维护位置**：`/Users/laizebiao/Skills/PHP架构规范基线.md`。若该文件存在且已更新，**以原始文件为准**，并提示用户快照可能过期；不可读时直接用内置快照，不阻断
- **本文件**：可独立工作的核心条款（轨判定、分层职责、两轨红线、代码骨架、自检流程）
- **内置参考**（同在 `references/`）：
  - `arch-baseline.md`：架构规范基线完整快照（权威条款）
  - `portability.md`：国产库可移植性约束与替代写法
  - `redline-scan.sh`：红线扫描脚本

**降级顺序**：原始基线（可读时）→ `references/arch-baseline.md` → 本文件内嵌条款。任何一级可用即可工作；用了降级必须在产出中说明。

## 何时触发

- 用户在 PHP / Laravel 项目中要求写业务代码、Service、Livewire 组件、迁移
- 用户要求审查 PHP 代码改动是否符合架构规范
- 用户问"这个项目该用哪套规范"、"老项目能不能用新写法"
- 用户涉及审计留痕、事务边界、国产库（达梦 / 金仓 / 崖山）兼容
- 用户明确说"使用 PHP 架构规范技能"、"按架构基线生成"

## 第 0 步：判定轨道（必须先做）

读取 `composer.json` 的 `require`，按下表判定；**判定不了就问用户，不要猜**。

| 判据 | A 轨（新项目） | B 轨（存量，冻结维护） |
|---|---|---|
| `require.php` | `^8.4` / `^8.5`（上限 8.5，不得超 Laravel 13 支持矩阵） | `^7.4` |
| `laravel/framework` | `^13.0` | `≤ 8.x` |
| `livewire/livewire` | `^4.0`（3.x 与 Laravel 13 组合不成立） | `^2.0` |
| 允许的改动 | 新特性、重构 | 只修 bug / CVE（启用审计时含审计整改） |

**B 轨硬禁令**：不得出现 PHP 8 语法——enum、readonly、构造器属性提升、`match`、nullsafe `?->`、属性 `#[...]`、命名参数、联合类型、`never` / `mixed`。产出后必须用 PHP 7.4 语法检查验证。

**A 轨必查**：若项目需兼容国产库，A 轨 PHP 版本 = min(Laravel 13 要求, 国产库驱动支持的最高版本)，且必须确认 amd64 与 arm64 都有可用驱动。

## 分层与职责

```
HTTP 请求 → Route（中间件）→ Controller / Livewire 组件 → Service → Eloquent Model → 数据库
```

| 层 | 职责 | 禁止 |
|---|---|---|
| Route | URL 映射、中间件、路由模型绑定 | 业务逻辑 |
| Controller / Livewire | 接收输入、输入格式校验、授权、调用 Service、返回响应 | 业务规则、直接写库、绕过 Service |
| Service | 业务规则、事务边界、领域异常 | 输入格式校验、留痕写入、HTTP 概念 |
| Eloquent Model | 数据访问、关联、访问器、作用域 | 业务规则、跨表事务 |

核心拆分（相对旧规范的三处修正）：

1. **输入格式校验上移到输入层**（FormRequest / Livewire `rules()`）；业务不变量留在 Service，抛领域异常。
2. **留痕下沉到模型事件 + 数据库权限收敛**，不在 Service 里手写留痕（审计为可选能力，启用时适用）。
3. **不引入 Action / Repository 层**，业务层沿用 Service，单方法只做一件事。

## 红线（违反即阻断合并）

### 两轨通用

| # | 红线 | 检查方式 |
|---|---|---|
| G1 | URL 一律烤串式（`/delete-check`），禁止驼峰 | 扫 `routes/` |
| G2 | 写操作必须包在 `DB::transaction` 中 | 评审 |
| G3 | Job / 通知 / 邮件 / 外部调用必须 `afterCommit` | grep `dispatch(` |
| G4 | 禁止 Query Builder 批量写（`DB::table()`、`Model::query()->update()`、`upsert`、`insertOrIgnore`） | grep（绕过模型事件，写入口无法收敛） |
| G5 | 禁止未参数化 `DB::raw` / 字符串拼接 SQL | grep + 人工确认绑定 |
| G6 | 禁止 `{!! !!}` 渲染用户数据 | grep |
| G7 | 禁止 `dd()` / `dump()` / `ray()` 残留 | grep |
| G8 | 禁止 `$request->all()` 直灌 `create()` / `update()` | grep |
| G9 | 授权必须在入口层显式执行，默认拒绝 | 评审 |
| G10 | 生产 `APP_DEBUG=false`；`.env` 不入库 | 部署评审 |
| G11 | 金额用 `decimal`，禁止 float / double | 迁移评审 |
| G12 | 时间统一 UTC 存储 | 迁移评审 |
| G13 | 迁移是表结构唯一事实源，禁止应用代码直接改表 | 评审 |
| G14 | `composer audit` 无高危 | CI |
| G15 | 部署脚本禁止 `migrate:fresh` / `db:wipe` | grep 部署脚本 |

### A 轨专有

| # | 红线 |
|---|---|
| A1 | 生产禁用 Tailwind Play CDN（`cdn.tailwindcss.com`） |
| A2 | Livewire 敏感 public 属性必须 `#[Locked]`；每个 action 显式授权 |
| A3 | `declare(strict_types=1)` |
| A4 | composer 约束必须为 `laravel/framework ^13.0`、`livewire/livewire ^4.0`、PHP ≤ 8.5 |
| A5 | 部署脚本禁止 `migrate:fresh` / `db:wipe` |
| A6 | 写 Laravel 13 / Livewire 4 的 API 前必须查官方文档，禁止凭模型记忆 |

### B 轨专有

| # | 红线 |
|---|---|
| B1 | 禁止 PHP 8 语法（见上文禁令） |
| B2 | 禁止引入新 composer 依赖 |
| B3 | 禁止新增特性代码，变更必须对应到 bug / CVE（启用审计时含审计整改） |
| B4 | 若启用审计，审计表权限不得放宽 |
| B5 | 提示与提交信息中必须声明目标运行时为 PHP 7.4 |

## 代码骨架

### A 轨 Service

```php
<?php

declare(strict_types=1);

namespace App\Services;

use App\Enums\OrderStatus;
use App\Exceptions\BusinessRuleException;
use App\Jobs\SendOrderPaidNotice;
use App\Models\Order;
use Illuminate\Support\Facades\DB;

final class OrderService
{
    public function pay(int $orderId, int $userId): Order
    {
        return DB::transaction(function () use ($orderId, $userId): Order {
            /** @var Order $order */
            $order = Order::query()->lockForUpdate()->findOrFail($orderId);

            if ($order->status !== OrderStatus::Pending) {
                throw BusinessRuleException::orderNotPayable($orderId);
            }

            $order->status = OrderStatus::Paid;
            $order->paid_by = $userId;
            $order->save();   // 必须走实例 save()，禁止 query()->update()

            DB::afterCommit(fn () => SendOrderPaidNotice::dispatch($order->id));

            return $order;
        });
    }
}
```

要点：事务边界在 Service；输入校验不在这里；留痕（若启用）由 Observer 承担；副作用 `afterCommit`。

### A 轨 FormRequest（输入校验 + 授权）

```php
<?php

declare(strict_types=1);

namespace App\Http\Requests;

use App\Models\Order;
use Illuminate\Foundation\Http\FormRequest;

final class StoreOrderRequest extends FormRequest
{
    public function authorize(): bool
    {
        return $this->user()?->can('create', Order::class) ?? false;
    }

    /** @return array<string, mixed> */
    public function rules(): array
    {
        return [
            'amount' => ['required', 'decimal:0,2'],
            'items'  => ['required', 'array', 'min:1'],
        ];
    }
}
```

### A 轨 Livewire 4 组件

```php
<?php

declare(strict_types=1);

namespace App\Livewire;

use App\Models\Order;
use App\Services\OrderService;
use Livewire\Attributes\Locked;
use Livewire\Attributes\Validate;
use Livewire\Component;

class OrderDetail extends Component
{
    #[Locked]
    public int $orderId;

    #[Validate('required|decimal:0,2')]
    public string $amount = '';

    public function pay(OrderService $orders): void
    {
        $this->authorize('pay', Order::findOrFail($this->orderId));
        $this->validate();

        $orders->pay($this->orderId, auth()->id());
    }

    public function render()
    {
        return view('livewire.order-detail');
    }
}
```

要点：`#[Locked]` 保护敏感属性；每个 action 开头显式授权；组件内不写业务逻辑。

### A 轨 Observer（可选：留痕 / 副作用）

```php
<?php

declare(strict_types=1);

namespace App\Observers;

use App\Models\AuditLog;
use App\Models\Order;

final class OrderObserver
{
    public function updated(Order $order): void
    {
        AuditLog::create([
            'auditable_type' => $order->getMorphClass(),
            'auditable_id'   => $order->getKey(),
            'actor_id'       => auth()->id(),
            'before'         => $order->getOriginal(),
            'after'          => $order->getChanges(),
        ]);
    }
}
```

### B 轨 Service（PHP 7.4 语法上限）

```php
<?php

namespace App\Services;

use App\Exceptions\BusinessRuleException;
use App\Models\Order;
use Illuminate\Support\Facades\DB;

class OrderService
{
    /**
     * @param int $orderId
     * @param int $userId
     * @return \App\Models\Order
     */
    public function pay($orderId, $userId)
    {
        return DB::transaction(function () use ($orderId, $userId) {
            $order = Order::where('id', $orderId)->lockForUpdate()->firstOrFail();

            if ($order->status !== Order::STATUS_PENDING) {
                throw BusinessRuleException::orderNotPayable($orderId);
            }

            $order->status = Order::STATUS_PAID;
            $order->paid_by = $userId;
            $order->save();

            return $order;
        });
    }
}
```

### B 轨 Livewire 2 组件

```php
<?php

namespace App\Http\Livewire;

use App\Models\Order;
use App\Services\OrderService;
use Livewire\Component;

class OrderDetail extends Component
{
    /** 敏感状态放 protected：不会被客户端同步 */
    protected $orderId;

    public $amount = '';

    protected $rules = [
        'amount' => 'required|numeric',
    ];

    public function mount(int $orderId)
    {
        $this->orderId = $orderId;
    }

    public function pay(OrderService $orders)
    {
        $this->authorize('pay', Order::findOrFail($this->orderId));
        $this->validate();

        $orders->pay($this->orderId, auth()->id());
    }

    public function render()
    {
        return view('livewire.order-detail');
    }
}
```

## 审计留痕实现要点（可选能力）

定位：审计是**可选能力**，非必须实施项。项目按需启用；未启用不构成违规，也不得以"合规"为由强制接入。

启用后的要求：**不可漏、不可删、可追溯**（操作者、时间、对象、变更前值、变更后值）。

- 应用层：所有写必须经由 Service 写方法（红线 G4 已封堵批量写绕过）。
- 数据库：审计表只授予应用账号 `INSERT` + `SELECT`，不授 `UPDATE` / `DELETE`；审计表与业务表分属不同 schema / 表空间；DBA 权限与应用账号分离。
- **已否决方案**：
  - 仅靠 Observer / 模型事件——`Model::query()->update()`、`DB::table()->insert()`、`upsert` 都不触发事件，会静默漏记。
  - 仅靠数据库触发器——方言差异大、国产库不可控、无法记录操作者上下文。
- 审计失败是否回滚业务必须显式决策（默认同事务回滚）；若选择不回滚，必须记录失败并告警并有补偿。

## 国产库可移植性

见 `references/portability.md`。要点：可移植性优先于版本新度；禁止 `DB::raw`、方言语法、存储过程、触发器、迁移中的 `enum()` / `unsigned` / `json` / `->after()`；数据回填走应用层 `chunk`；测试库不得只用 sqlite in-memory。

## 产出与自检流程

1. 判定轨道（`composer.json`）并告知用户判定依据
2. 按轨道产出代码，套用对应骨架
3. **运行红线扫描并给出实际输出**，不接受"已完成"式声明：
   ```bash
   bash references/redline-scan.sh a .    # A 轨
   bash references/redline-scan.sh b .    # B 轨
   ```
4. A 轨补充：`vendor/bin/pint --test`、`vendor/bin/phpstan analyse --level=8`、`vendor/bin/pest --parallel`、`composer audit`
5. B 轨补充：PHP 7.4 容器内 `php -l` 与 `phpstan --level=5`
6. 命中项逐条说明是修复还是误报；G5 / B4 类需人工确认是否已参数化

## AI 协作约束

- 引入新依赖前先查 `composer.json` 已有依赖并说明为何不够用；B 轨原则禁止引入新依赖。
- 禁止修改 `.env`、执行破坏性命令（`migrate:fresh`、`db:wipe`、`git push --force`）、连接生产库。
- 提交遵守 Conventional Commits，并说明影响范围。
- 涉及国产库时禁止凭记忆写方言 SQL，一律以 `references/portability.md` 为准。

## 设计取舍与推导

- **为什么双轨而不是一套**：PHP 7.4 装不上 Laravel 13，Laravel 9 起就要求 PHP 8.0+；一份基线无法同时服务两代运行时，强行统一会产出跑不了的代码。
- **为什么 Livewire 必须是 4.x**：v4.2.0（2026-02-27）才加入 Laravel 13 支持，3.x 与 Laravel 13 组合不成立。
- **为什么不引入 Action / Repository 层**：MVP 阶段新增分层只制造"放哪一层"的争论，且与 Laravel 生态默认词汇不一致；职责拆分靠"校验上移、留痕下沉"已足够。
- **为什么留痕不能只靠 Observer**：批量写不触发模型事件，启用审计时这是硬缺口；必须叠加数据库权限收敛。
- **为什么目录结构不逐项枚举**：逐项抄框架骨架会随框架升级漂移；改为遵循默认骨架 + 新增顶层目录走 ADR。
- **为什么 PHP 封顶 8.5**：Laravel 13 支持矩阵为 8.3–8.5，"用最新稳定版"必须让位于框架支持上限。

## 待定事项

权威基线 §12 列有 10 项待定（国产库前提确认、驱动可用性矩阵、审计失败策略、留存期限、CDN 退出条件、Livewire 迁移成本、B 轨整改范围、MariaDB 目标版本、PHP 8.6 支持情况、审计是否启用及实现形态）。产出涉及这些事项时，必须提示用户"该条为待定项"，不要擅自替用户决策。
