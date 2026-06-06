# 新手引导 + 订阅 Pro — 实施方案

## 概述

上线前实施两项高 ROI 功能：

| # | 功能 | 目标 | 工作量 |
|---|------|------|--------|
| 1 | **新手引导** (Tutorial) | D1 留存 +8-12% | ~半天 |
| 2 | **订阅 Pro** ($7.99/月) | ARPU ×2-3 | ~2 天 |

总估算：**2.5 天**

---

## 1. 新手引导 (Tutorial)

### 设计

- 独立全屏页面，首次启动展示
- 4-5 张可滑动页面，每页说明一个核心概念
- 底部：跳过按钮 + 分页点 + 下一页/开始按钮
- 读完后 `hasSeenTutorial = true`，不再自动弹出
- 设置页可重新进入

### 文件

| 文件 | 操作 | 说明 |
|------|------|------|
| `lib/screens/tutorial_screen.dart` | **新建** | 4 页引导内容 |
| `lib/core/storage_service.dart` | **修改** | 添加 `hasSeenTutorial` 存取方法 |
| `lib/app.dart` | **修改** | 启动时检查 tutorial 状态，未看则重定向 |

### 引导内容（4 页）

| 页码 | 标题 | 内容 |
|------|------|------|
| 1 | 🧠 欢迎来到专注锻造 | 认知训练 vs 普通游戏的不同，5 分钟每天 |
| 2 | 🎮 选择你的训练 | 5 种认知游戏对应 5 种脑力维度 |
| 3 | 📊 追踪你的进步 | 雷达图 + 每周趋势，看到自己的成长 |
| 4 | 🏆 保持动力 | 每日挑战 + 每周锦标赛 + AI 训练计划 |

### 实现要点

- `StorageService` 用已有 `_settingsBox` 存 `bool hasSeenTutorial`
- `app.dart` 入口判断：`hasSeenTutorial ? const HomeScreen() : const TutorialScreen()`
- 在 `SettingsScreen` 添加"重看教程"按钮

---

## 2. 订阅 Pro ($7.99/月)

### 架构

```
Web 用户 ──→ Stripe Checkout ──→ Stripe ──→ Webhook ──→ Go Server ──→ PostgreSQL
Mobile 用户 ──→ App Store/Google Play ──→ 收据 ──→ Go Server 验证 ──→ PostgreSQL
                           │
                    Flutter SubscriptionProvider
                           │
                    ┌──────┴──────┐
                    │  UI Gates    │
          锦标赛额外次数  挑战额外次数  AI周计划
```

### 数据库

**迁移** `api/migrations/000004_subscriptions.up.sql`:

```sql
CREATE TABLE subscriptions (
    id                        UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    player_id                 UUID NOT NULL REFERENCES players(id),
    provider                  TEXT NOT NULL,                    -- 'stripe', 'apple', 'google'
    provider_subscription_id  TEXT UNIQUE NOT NULL,             -- Stripe sub id / Apple original_transaction_id
    status                    TEXT NOT NULL DEFAULT 'active',   -- active, past_due, canceled, expired, trialing
    current_period_start      TIMESTAMPTZ NOT NULL,
    current_period_end        TIMESTAMPTZ NOT NULL,
    canceled_at               TIMESTAMPTZ,
    created_at                TIMESTAMPTZ DEFAULT NOW(),
    updated_at                TIMESTAMPTZ DEFAULT NOW()
);
CREATE INDEX idx_sub_player ON subscriptions(player_id);
CREATE INDEX idx_sub_provider ON subscriptions(provider, provider_subscription_id);
-- stripe_checkout_sessions 表：用于将 stripe session_id 关联到 player
CREATE TABLE stripe_checkout_sessions (
    id              UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    player_id       UUID NOT NULL REFERENCES players(id),
    session_id      TEXT UNIQUE NOT NULL,
    mode            TEXT NOT NULL DEFAULT 'subscription',
    status          TEXT NOT NULL DEFAULT 'pending',
    created_at      TIMESTAMPTZ DEFAULT NOW()
);
CREATE INDEX idx_stripe_sessions_player ON stripe_checkout_sessions(player_id);
```

**Down**: `DROP TABLE IF EXISTS stripe_checkout_sessions, subscriptions;`

### 服务端

| 文件 | 操作 | 说明 |
|------|------|------|
| `api/internal/db/subscription.go` | **新建** | CRUD: upsert sub, get active by player, get by provider id |
| `api/internal/handler/subscription.go` | **新建** | 3 handlers |
| `api/cmd/server/main.go` | **修改** | 添加路由 + Stripe secret |

#### 查询 (`db/subscription.go`)

```go
type Subscription struct {
    ID                   string
    PlayerID             string
    Provider             string
    ProviderSubscriptionID string
    Status               string
    CurrentPeriodStart   time.Time
    CurrentPeriodEnd     time.Time
    CanceledAt           *time.Time
    CreatedAt            time.Time
}

// GetActiveSubscription(ctx, playerID) — 返回当前有效的 subscription（status=active, period_end > now）
// UpsertSubscription(ctx, sub) — INSERT ON CONFLICT provider_subscription_id DO UPDATE
// GetCheckoutSessionByID(ctx, sessionID) — 查询 stripe session
// CreateCheckoutSession(ctx, playerID, sessionID) — 记录 stripe session
// UpdateCheckoutSessionStatus(ctx, sessionID, status) — 更新 session 状态
```

#### Handler (`handler/subscription.go`)

| 端点 | 说明 |
|------|------|
| `GET /v1/subscriptions/status` | 返回 `{ isPro: bool, expiry: string \| null }` |
| `POST /v1/subscriptions/stripe/create-checkout` | 创建 Stripe Checkout Session，返回 URL |
| `POST /v1/subscriptions/stripe/webhook` | 处理 Stripe 事件（checkout.session.completed, invoice.paid, customer.subscription.deleted） |
| `POST /v1/subscriptions/verify-receipt` | 验证 Apple/Google 收据（stub） |

#### 路由

```go
// In auth-required group:
r.Get("/subscriptions/status", h.HandleSubscriptionStatus)
r.Post("/subscriptions/stripe/create-checkout", h.HandleStripeCreateCheckout)

// No auth (Stripe webhook):
r.Post("/subscriptions/stripe/webhook", h.HandleStripeWebhook)

// Auth-required for mobile receipt verification:
r.Post("/subscriptions/verify-receipt", h.HandleVerifyReceipt)
```

#### Stripe 集成

需要添加 `stripe` Go package 到 `go.mod`：
- `github.com/stripe/stripe-go/v79`

**创建 Checkout Session**:
```go
params := &stripe.CheckoutSessionParams{
    Mode: stripe.String(string(stripe.CheckoutSessionModeSubscription)),
    LineItems: []*stripe.CheckoutSessionLineItemParams{{
        Price: stripe.String("price_xxxxx"), // $7.99/月 Stripe Price ID
        Quantity: stripe.Int64(1),
    }},
    SuccessURL: stripe.String("https://attentionforge.com/pro?success=true"),
    CancelURL:  stripe.String("https://attentionforge.com/pro?canceled=true"),
    ClientReferenceID: stripe.String(playerID), // 关联用户
}
```

**Webhook** 事件处理:
- `checkout.session.completed` → 创建/激活 subscription
- `invoice.paid` → 更新 period_end
- `customer.subscription.deleted` / `customer.subscription.updated` (canceled) → 标记取消

#### 环境变量

```
STRIPE_SECRET_KEY=sk_live_xxx
STRIPE_WEBHOOK_SECRET=whsec_xxx
STRIPE_PRICE_ID=price_xxx
```

### Flutter 端

| 文件 | 操作 | 说明 |
|------|------|------|
| `lib/providers/subscription_provider.dart` | **新建** | 订阅状态管理 + 查询服务器 |
| `lib/screens/pro_screen.dart` | **新建** | Pro 订阅页面（展示权益 + 付费按钮） |
| `lib/services/api_client.dart` | **修改** | 添加订阅相关 API 方法 |
| `lib/app.dart` | **修改** | 添加 pro screen 路由 |
| `lib/widgets/pro_gate.dart` | **新建** | 通用 Pro 锁定遮罩组件 |

#### SubscriptionProvider

```dart
class SubscriptionState {
  final bool isPro;
  final DateTime? expiry;
  final bool loading;
  final String? error;
}

class SubscriptionNotifier extends Notifier<SubscriptionState> {
  @override
  SubscriptionState build() {
    _checkStatus();
    return SubscriptionState(loading: true);
  }

  Future<void> _checkStatus() async { ... }
  Future<String?> createStripeCheckout() async { ... } // 返回 URL
  Future<void> verifyReceipt(String receipt) async { ... } // 移动端
  Future<void> refresh() async { ... }
}
```

#### ProGate Widget

```dart
class ProGate extends StatelessWidget {
  final Widget child;       // 被锁定的内容
  final String feature;     // 功能名称，如"锦标赛额外次数"
  final bool invert;        // true = 仅 Pro 显示

  // 非 Pro → 显示锁定遮罩 + "升级 Pro" 按钮
  // Pro → 显示 child
}
```

#### API Client 方法

```dart
Future<Map<String, dynamic>> getSubscriptionStatus()
Future<Map<String, dynamic>> createStripeCheckout()
Future<Map<String, dynamic>> verifyReceipt({required String receipt, required String provider})
```

#### Pro 权益 & 门控点

| 功能 | 免费 | Pro ($7.99/月) |
|------|------|----------------|
| 锦标赛每日次数 | 3 次 | 无限 |
| 好友挑战每日发起 | 3 次 | 无限 |
| AI 训练计划 | 仅今日推荐 | 完整 5 天计划 |
| 能力趋势图 | 最近 4 周 | 全部历史 |
| 去广告 | ❌ | ✅ |
| Pro 徽章 | ❌ | ✅ |

#### Pro Screen (`lib/screens/pro_screen.dart`)

- 顶部：大标题 + 价格
- 权益列表（图标 + 文本）
- "开始免费试用" 按钮（7 天试用）
- "立即订阅" 按钮（$7.99/月）
- 底部小字：自动续费说明

---

## 实施顺序

```
Day 1:
  ├── Tutorial Screen (1-2h)
  ├── StorageService tutorial flag
  ├── tutorial route in app.dart
  └── Settings "重看教程" button

Day 2-3:
  ├── 数据库迁移 000004_subscriptions
  ├── db/subscription.go 查询
  ├── handler/subscription.go endpoints
  ├── main.go 路由 + env
  ├── api_client.dart 方法
  ├── subscription_provider.dart
  ├── pro_gate.dart widget
  ├── pro_screen.dart
  └── 所有门控点接入
```

---

## 验证标准

1. `flutter analyze --no-fatal-infos --no-fatal-warnings` = 0 errors
2. `go build ./cmd/server/` = 0 errors
3. 首次打开 app 显示 tutorial，跳过后再开直接进首页
4. 设置页可重新看教程
5. 非 Pro 用户锦标赛/挑战显示锁标志
6. 非 Pro 用户训练计划仅显示今日推荐
7. Pro 用户所有功能解锁
