# 4周优化路线图 — Attention Forge

基于竞品分析（Peak/Elevate/Lumosity/BrainHQ）识别出的差距，按优先级分四周实施。

## Week 1 — 生存修复（3项，~4天）

### 1.1 免费关卡 5 → 15

**目标**：让用户有足够时长"上瘾"再付费

| 文件 | 操作 |
|------|------|
| `lib/models/game_mode.dart` | `freeLevelCount: 5` → `15` |

只需要改一个数字。但可以同时加一个渐进提示逻辑：
- 第 10 关后弹出"训练效果不错！试试 Pro 解锁全部 20 关"
- 第 13 关后弹出"只剩 2 关免费了"

**做法**：在 level_select_screen 的 locked 状态判断逻辑中加一次检查。

### 1.2 7 天免费试用

**目标**：行业标配，提升付费转化 50%+

#### 服务端
| 文件 | 操作 |
|------|------|
| `api/internal/handler/subscription.go` | Stripe `CheckoutSessionParams` 加 `TrialPeriodDays: stripe.Int64(7)` |
| 同上 | HandleStripeCreateCheckout 加 trial 天数 |

#### Flutter 端
| 文件 | 操作 |
|------|------|
| `lib/screens/pro_screen.dart` | 按钮文案改为"开始 7 天免费试用"，显示"7天后 ¥50/月" |
| `lib/providers/subscription_provider.dart` | 无改动（状态管理通用） |

**实现要点**：
- Stripe 的 `trial_period_days` 参数会在订阅创建时立即生效
- 试用期间用户不收费，试用结束自动转为付费订阅
- Webhook 事件流程不变

### 1.3 认知年龄

**目标**：用一个数字替代雷达图，提升分享率 10-20 倍

#### 模型计算
**算法**：5 个维度归一化（0-100）→ 取加权平均 → 映射到年龄

```
得分区间     → 认知年龄
85-100      → 18-25 岁（最优）
70-84       → 26-35 岁
50-69       → 36-50 岁
30-49       → 51-65 岁
0-29        → 66-80 岁
```

但用户实际年龄 < 认知年龄才是"问题"。所以显示逻辑：
```
如果 认知年龄 < 用户实际年龄 → "你的大脑比实际年龄年轻 X 岁！"
如果 认知年龄 > 用户实际年龄 → "你的大脑需要锻炼了"
```

**初始版本**：不要求用户输入实际年龄，直接用认知年龄映射到一个"脑力段"。

| 文件 | 操作 |
|------|------|
| `lib/services/cognitive_age.dart` | **新建** — 计算逻辑 |
| `lib/screens/home_screen.dart` | 顶部加"大脑年龄"卡片 |
| `lib/screens/profile_screen.dart` | 雷达图上加粗体年龄显示 |
| `lib/screens/result_screen.dart` | 每局结束后显示"脑力变化" |

**实现**：
```dart
int computeCognitiveAge(Map<String, int> scores) {
  final avg = scores.values.reduce((a,b) => a+b) / scores.length;
  // Map 0-100 → 80-20 age
  return (80 - (avg * 0.6)).round().clamp(20, 80);
}
```

#### 首页卡片
```
┌─────────────────────────────┐
│ 🧠 你的大脑年龄             │
│                             │
│         32                   │
│       岁                     │
│                             │
│  比上周年轻了 2 岁！        │
├─────────────────────────────┤
│ 注意力 ████████░░ 72        │
│ 记忆力 ██████░░░░ 65        │
│ 反应力 █████████░ 80        │
└─────────────────────────────┘
```

---

## Week 2 — 留存基础（3项，~5天）

### 2.1 邮箱登录

**目标**：用户换设备不丢数据，解决匿名 token 最大痛点

#### 架构
```
用户注册 → email + password
         → bcrypt hash → 存入 players 表（新增 email/password_hash 字段）
         → 返回 JWT token（替代现有随机 token）

用户登录 → email + password
         → 校验 bcrypt hash
         → 返回 JWT token

JWT 包含：player_id, email
有效期：30 天
```

#### 数据库迁移
**创建** `api/migrations/000005_auth.up.sql`：

```sql
ALTER TABLE players ADD COLUMN email TEXT UNIQUE;
ALTER TABLE players ADD COLUMN password_hash TEXT;
ALTER TABLE players ADD COLUMN display_name TEXT DEFAULT '';
-- 兼容旧匿名用户：email 可为空
```

**注意**：现有匿名用户需要兼容。匿名 token 继续可用，但当用户绑定邮箱时，将匿名 player 的记录关联到新邮箱。

#### 服务端
| 文件 | 操作 |
|------|------|
| `api/migrations/000005_auth.up.sql` | **新建** — migration |
| `api/migrations/000005_auth.down.sql` | **新建** — down |
| `api/internal/handler/auth.go` | **新建** — Register / Login / LinkEmail endpoints |
| `api/internal/db/player.go` 或 `auth.go` | **新建** — email 查询/token 签发 |
| `api/cmd/server/main.go` | 添加路由 |
| `api/go.mod` | 添加 `golang.org/x/crypto`（已有） |

#### 端点

| 端点 | 方法 | 说明 |
|------|------|------|
| `/v1/auth/register` | POST | 注册（email, password, displayName）→ JWT |
| `/v1/auth/login` | POST | 登录（email, password）→ JWT |
| `/v1/auth/link-email` | POST | 匿名用户绑定邮箱（auth required, body: email+password） |

#### Flutter 端
| 文件 | 操作 |
|------|------|
| `lib/screens/login_screen.dart` | **新建** — email + 密码输入，注册/登录切换 |
| `lib/screens/register_screen.dart` | 合并到 login_screen，用 tab 或 toggle |
| `lib/providers/auth_provider.dart` | **新建** — token 管理，JWT 持久化 |
| `lib/services/api_client.dart` | 添加 auth 方法 + 自动附加 JWT header |
| `lib/screens/settings_screen.dart` | 显示当前账号邮箱，"绑定邮箱"入口（匿名时） |
| `lib/app.dart` | 添加登录路由 |
| `lib/main.dart` | auth_provider 初始化 |

**AuthProvider** 逻辑：
```dart
class AuthState {
  final String? token;
  final String? email;
  final bool isAnonymous;
  final bool loading;
}
// token 存 Hive，启动时加载
// 每次 API 请求携带 Authorization: Bearer <token>
// 登录成功后替换设备中所有本地数据（将匿名数据 merge 到账号下）
```

**重要**：需要 merge 匿名玩家的本地数据到登录后的账号。做法：
1. 匿名时所有数据存 Hive + 通过 anonymous token 提交到服务器
2. 登录后，服务器端将匿名 player 的 scores/records 转移到登录后的 player_id
3. 本地 Hive 数据直接可用（因为 player_id 变了，所以需要重建 provider 状态）

简化方案：首次登录时，先拉取服务器数据，合并到本地，清除本地旧数据。

### 2.2 游戏变体（+5 → +14 种模式）

**目标**：从 5 种 → 达到约 19 种变体

#### 架构设计

不添加新的 `GameMode` 枚举值（会破坏所有 switch 语句）。改为在 `BaseGame` 中增加 `variant` 参数：

```dart
// 在 game_mode.dart 中
enum GameMode { quickTap, colorClash, dualNBack, visualSearch, focusTrack }

class GameVariant {
  final String id;           // 'standard', 'doubleTap', 'timeAttack'
  final String displayName;  // '标准模式', '双击模式', '限时模式'
  final String description;
  final IconData icon;
  final int unlockLevel;     // 解锁等级
}
```

BaseGame 增加：
```dart
abstract class BaseGame {
  GameMode mode;
  GameVariant variant;          // 新增
  int level;
  ...
}
```

已有 4 个具体游戏类的构造函数加上 `variant` 参数。

**变体设计**：

| 基础游戏 | 变体 | 机制变化 | 实现复杂度 |
|---------|------|---------|-----------|
| Quick Tap | 双击 (doubleTap) | 目标出现后必须点 2 次才算正确 | 简单 |
| Quick Tap | 限时 (timeAttack) | 30 秒内尽可能多点击，无等级概念 | 简单 |
| Quick Tap | 颜色条件 (colorCondition) | 只点击特定颜色的目标 | 简单 |
| Color Clash | 反向 (reverse) | 文字颜色匹配时点"不匹配"，反之亦然 | 简单（换判断条件） |
| Color Clash | 干扰 (noise) | 背景有闪烁的干扰文字 | 中等 |
| Dual N-Back | 视觉-only (visualOnly) | 只有位置匹配，无声音 | 简单（关一个 channel） |
| Dual N-Back | 听觉-only (audioOnly) | 只有声音匹配，无位置 | 简单（关一个 channel） |
| Visual Search | 限时找 (timedFind) | 45 秒内尽可能多找到 | 简单 |
| Visual Search | 记忆找 (memoryFind) | 目标先隐藏，凭记忆找 | 中等 |
| Focus Track | 双目标 (dualTarget) | 同时追踪两个点 | 中等 |
| Focus Track | 干扰 (noiseTrack) | 多个干扰点移动 | 中等 |
| **新增独立** | 数字 Stroop | 数字"3"显示为 1 个"3"——数数量而不是读数字 | 中等 |
| **新增独立** | 模式记忆 (patternMemory) | 3×3 网格闪烁序列，复述 | 中等 |
| **新增独立** | Simon Says | 4 色按钮按序列点亮，复述 | 中等 |

**三个全新小游戏**：

| 文件 | 操作 |
|------|------|
| `lib/game/number_stroop/*.dart` | **新建** |
| `lib/game/pattern_memory/*.dart` | **新建** |
| `lib/game/simon_says/*.dart` | **新建** |

每个新游戏结构：
```
lib/game/number_stroop/
├── number_stroop_game.dart    — BaseGame 实现
├── number_stroop_renderer.dart — Canvas 渲染
└── number_stroop_config.dart   — 关卡配置
```

**Game Mode 注册**：在 game_mode.dart 的 `allModes` 列表中添加变体条目。

**等级选择页改动**：支持变体选择（tab 切换变体）。

| 文件 | 操作 |
|------|------|
| `lib/models/game_mode.dart` | 添加 `GameVariant` 类 + 变体列表 |
| `lib/game/base_game.dart` | 构造函数加 `variant` 参数 |
| `lib/game/quick_tap/quick_tap_game.dart` | 支持 variant 参数 |
| `lib/game/color_clash/color_clash_game.dart` | 支持 variant 参数 |
| `lib/game/dual_nback/dual_nback_game.dart` | 支持 variant 参数 |
| `lib/game/visual_search/visual_search_game.dart` | 支持 variant 参数 |
| `lib/game/focus_track/focus_track_game.dart` | 支持 variant 参数 |
| `lib/game/number_stroop/` | **新建目录+文件** |
| `lib/game/pattern_memory/` | **新建目录+文件** |
| `lib/game/simon_says/` | **新建目录+文件** |
| `lib/game/game_shell.dart` | 根据 mode+variant 分发 |
| `lib/screens/level_select_screen.dart` | 加 variant tab |

### 2.3 成就系统 v1

**目标**：20 个成就提供长期驱动力

#### 数据模型

```dart
class Achievement {
  final String id;
  final String title;
  final String description;
  final IconData icon;
  final AchievementCriteria criteria;
  bool isUnlocked;
  DateTime? unlockedAt;
}

class AchievementCriteria {
  final AchievementType type;
  final int threshold;
  final String? gameMode;  // optional: specific game
}

enum AchievementType {
  totalGames,         // 总游戏次数
  totalScore,         // 总累计分数
  levelComplete,      // 通过特定等级
  streak,             // 连续登录
  accuracy,           // 单局准确率
  combo,              // 最大连击
  modeMaster,         // 某模式通关
  dailyChallenge,     // 每日挑战完成数
}
```

#### 20 个成就清单

| # | ID | 名称 | 条件 |
|---|----|------|------|
| 1 | first_game | 第一步 | 完成第一局游戏 |
| 2 | ten_games | 入门训练 | 完成 10 局游戏 |
| 3 | hundred_games | 铁杆玩家 | 完成 100 局游戏 |
| 4 | first_star | 初露锋芒 | 首次获得 3 星 |
| 5 | all_stars | 完美主义 | 在任一模式下获得全部 3 星 |
| 6 | level_5 | 小有成就 | 任一模式达到第 5 关 |
| 7 | level_10 | 中级训练 | 任一模式达到第 10 关 |
| 8 | level_20 | 大师境界 | 任一模式达到第 20 关 |
| 9 | streak_3 | 坚持三天 | 连续登录 3 天 |
| 10 | streak_7 | 一周达人 | 连续登录 7 天 |
| 11 | streak_30 | 月度之星 | 连续登录 30 天 |
| 12 | accuracy_100 | 完美一击 | 单局 100% 准确率 |
| 13 | combo_10 | 连击大师 | 单局 10 连击 |
| 14 | combo_30 | 风驰电掣 | 单局 30 连击 |
| 15 | quick_tap_master | 快手达人 | Quick Tap 通关全部 20 关 |
| 16 | color_clash_master | 冷静达人 | Color Clash 通关全部 20 关 |
| 17 | daily_5 | 每日挑战者 | 完成 5 次每日挑战 |
| 18 | daily_30 | 每日冠军 | 完成 30 次每日挑战 |
| 19 | tournament_top10 | 锦标赛选手 | 锦标赛进入前 10 名 |
| 20 | all_modes | 全能大脑 | 5 种模式全部通关 20 关 |

#### 实现

| 文件 | 操作 |
|------|------|
| `lib/models/achievement.dart` | **新建** — 数据模型 |
| `lib/providers/achievement_provider.dart` | **新建** — 状态管理 + 条件检查 |
| `lib/screens/achievement_screen.dart` | **新建** — 成就展示页面 |
| `lib/screens/result_screen.dart` | 游戏结束后调用 `checkAndUnlock()` |
| `lib/screens/home_screen.dart` | 添加成就入口，显示未读成就提示 |
| `lib/screens/profile_screen.dart` | 显示成就徽章 |
| `lib/app.dart` | 添加成就路由 |

**成就检查时机**：每次 `result_screen` 构建时（`recordResult` 之后），调用 `achievementProvider.notifier.checkAndUnlock(result)`。

---

## Week 3 — 变现优化（3项，~3天）

### 3.1 科学信任页面

**目标**：建立"有效"的信任 → 提升付费转化

#### 页面内容

```
┌────────────────────────────────┐
│ 📚 科学研究支持               │
│                                │
│ 专注锻造的训练基于认知科学的   │
│ 经典实验范式。每一项游戏都有   │
│ 科学依据。                     │
│                                │
│ ┌──────────────────────────┐  │
│ │  注意力 — Posner 空间   │  │
│ │  线索化范式              │  │
│ │  Posner, 1980            │  │
│ └──────────────────────────┘  │
│ ┌──────────────────────────┐  │
│ │  记忆力 — Dual N-Back   │  │
│ │  Jaeggi et al., 2008    │  │
│ └──────────────────────────┘  │
│ ┌──────────────────────────┐  │
│ │  抑制力 — Stroop 效应   │  │
│ │  Stroop, 1935            │  │
│ └──────────────────────────┘  │
│ ┌──────────────────────────┐  │
│ │  反应力 — 选择反应时    │  │
│ │  Hick, 1952              │  │
│ └──────────────────────────┘  │
│ ┌──────────────────────────┐  │
│ │  专注力 — 持续注意力    │  │
│ │  Sarter et al., 2001    │  │
│ └──────────────────────────┘  │
│                                │
│ 定期训练可以显著改善认知功能。 │
│ (Ball et al., 2002)           │
│                                │
│ 建议每天训练 10-15 分钟。     │
│适应性和多样性是效果的关键。   │
└────────────────────────────────┘
```

| 文件 | 操作 |
|------|------|
| `lib/screens/science_screen.dart` | **新建** — 静态页面 |
| `lib/screens/settings_screen.dart` | 添加"科学研究"入口 |
| `lib/screens/home_screen.dart` | 底部加一个"科学依据"小标签 |
| `lib/screens/pro_screen.dart` | 底部引用一句科学支撑 |

### 3.2 订阅定价 A/B Test

**目标**：找到最优定价点

#### 实现

不在代码层面做复杂 A/B 框架。简单做法：

```dart
// lib/services/pricing_config.dart
class PricingConfig {
  // 两个定价组，使用 Hive 存储用户分到哪组
  static const _prices = [50, 70]; // ¥50/月 vs ¥70/月
  static const _usdPrices = [7.99, 9.99];
  
  static int getMonthlyPrice() {
    final group = _getUserGroup();
    return _prices[group];
  }
  
  static int _getUserGroup() {
    // 基于 user_id hash 的简单分桶
    // 50% 用户看到 ¥50，50% 看到 ¥70
    final userId = ...;
    return userId.hashCode.isEven ? 0 : 1;
  }
}
```

| 文件 | 操作 |
|------|------|
| `lib/services/pricing_config.dart` | **新建** — 定价配置 + 分桶 |
| `lib/screens/pro_screen.dart` | 使用 PricingConfig 显示价格 |

将来通过服务器端控制：当有更多用户时，在 server 加 `/v1/pricing` 端点返回价格。

### 3.3 推送通知

**目标**：D7 留存 +5-10%

| 文件 | 操作 |
|------|------|
| `pubspec.yaml` | 添加 `flutter_local_notifications` |
| `lib/services/notification_service.dart` | **新建** — 本地通知调度 |
| `lib/main.dart` | 初始化通知 |
| `lib/screens/settings_screen.dart` | 通知开关 |

**通知类型**：

| 时机 | 内容 | 策略 |
|------|------|------|
| 每日上午 9:00 | "该训练了！今天你错过了 1 次训练" | 每天一次 |
| 连续 2 天未登录 | "你的大脑在等待！恢复连续登录奖励" | 第 2 天下午 |
| 新成就解锁 | "🎉 你获得了 [成就名称]！" | 成就达成时立即 |

---

## Week 4 — 打磨（3项，~4天）

### 4.1 自适应难度

**目标**：每个用户自动处于"心流区域"（难度正好）

#### 算法

```
每局结束后:
  分数 > 80% × 当前级别满分 → 建议升 1 级
  分数 < 30% × 当前级别满分 → 建议降 1 级
  30%-80% 之间 → 保持当前级别
  
  如果连续 3 局在同一级都 > 80% → 强制升 1 级
  如果连续 3 局在同一级都 < 30% → 强制降 1 级
```

#### 存储

```dart
// 在 PlayerProgress 中
class AdaptiveLevel {
  int recommendedLevel;      // 建议等级
  int consecutiveHigh;       // 连续高分次数
  int consecutiveLow;        // 连续低分次数
}
```

| 文件 | 操作 |
|------|------|
| `lib/models/player_progress.dart` | 添加 `adaptiveLevels` map |
| `lib/providers/progress_provider.dart` | 添加 `updateAdaptiveLevel` 方法 |
| `lib/screens/level_select_screen.dart` | 默认选中推荐等级，用徽标标注 |
| `lib/screens/home_screen.dart` | 快速开始的游戏使用推荐等级 |
| `lib/screens/result_screen.dart` | 结束后更新推荐等级 |

### 4.2 弱网队列

**目标**：网络不稳定时不丢失数据

#### 架构

```
每次 API 请求 → 检查网络状态
  有网 → 正常发送
  无网 → 加入队列 (Hive 持久化)
        → 监听网络恢复
        → 队列 FIFO 重放
```

| 文件 | 操作 |
|------|------|
| `lib/services/offline_queue.dart` | **新建** — 请求队列 + 重试 |
| `lib/services/api_client.dart` | 每个方法增加 queue fallback |
| `lib/providers/connectivity_provider.dart` | **新建** — 网络状态 |

**队列条目格式**：
```dart
class QueuedRequest {
  final String method;         // 'get', 'post'
  final String path;
  final Map<String, dynamic>? body;
  final DateTime queuedAt;
  int retryCount;
}
```

### 4.3 UI 动效增强

**目标**：从"能用"到"精良"

| 文件 | 操作 | 说明 |
|------|------|------|
| `lib/widgets/achievement_animation.dart` | **新建** | 成就解锁动画（Lottie 或 Canvas） |
| `lib/screens/home_screen.dart` | 微调 | 卡片入场动画（stagger） |
| `lib/screens/level_select_screen.dart` | 微调 | 关卡按钮的悬停/缩放效果 |
| `lib/screens/result_screen.dart` | 微调 | 分数滚动动画 |
| `lib/widgets/star_rating.dart` | 微调 | 星星弹出动画 |
| `lib/screens/training_screen.dart` | 微调 | 卡片入场动画 |
| `pubspec.yaml` | 可选 | 添加 `lottie` 依赖 |

**动效策略**：不追求交互动效（成本高），重点放在"结果反馈"和"里程碑"的动画上。

---

## 文件变更总览

### Week 1
| 文件 | 操作 |
|------|------|
| `lib/models/game_mode.dart` | 修改 `freeLevelCount` 5→15 |
| `lib/screens/home_screen.dart` | 加认知年龄卡片 |
| `lib/screens/profile_screen.dart` | 加认知年龄显示 |
| `lib/screens/result_screen.dart` | 关机后认知年龄变化 |
| `lib/services/cognitive_age.dart` | **新建** |
| `lib/screens/pro_screen.dart` | 加 7 天试用文案 |
| `api/internal/handler/subscription.go` | Stripe trial 参数 |

### Week 2
| 文件 | 操作 |
|------|------|
| `api/migrations/000005_auth.up.sql` | **新建** |
| `api/internal/handler/auth.go` | **新建** |
| `api/internal/db/auth.go` | **新建** |
| `api/cmd/server/main.go` | 添加路由 |
| `lib/screens/login_screen.dart` | **新建** |
| `lib/providers/auth_provider.dart` | **新建** |
| `lib/services/api_client.dart` | 加 auth 方法 |
| `lib/models/game_mode.dart` | 加 GameVariant |
| `lib/game/base_game.dart` | 加 variant 参数 |
| `lib/game/quick_tap/quick_tap_game.dart` | variant 支持 |
| `lib/game/color_clash/color_clash_game.dart` | variant 支持 |
| `lib/game/dual_nback/dual_nback_game.dart` | variant 支持 |
| `lib/game/visual_search/visual_search_game.dart` | variant 支持 |
| `lib/game/focus_track/focus_track_game.dart` | variant 支持 |
| `lib/game/number_stroop/` | **新建** |
| `lib/game/pattern_memory/` | **新建** |
| `lib/game/simon_says/` | **新建** |
| `lib/game/game_shell.dart` | 分发 + variant |
| `lib/screens/level_select_screen.dart` | variant tab |
| `lib/models/achievement.dart` | **新建** |
| `lib/providers/achievement_provider.dart` | **新建** |
| `lib/screens/achievement_screen.dart` | **新建** |
| `lib/screens/result_screen.dart` | 成就检查 |

### Week 3
| 文件 | 操作 |
|------|------|
| `lib/screens/science_screen.dart` | **新建** |
| `lib/screens/settings_screen.dart` | 科学研究入口 |
| `lib/services/pricing_config.dart` | **新建** |
| `lib/screens/pro_screen.dart` | 价格动态 |
| `lib/services/notification_service.dart` | **新建** |
| `pubspec.yaml` | 添加依赖 |

### Week 4
| 文件 | 操作 |
|------|------|
| `lib/models/player_progress.dart` | 加 adaptiveLevels |
| `lib/providers/progress_provider.dart` | 自适应逻辑 |
| `lib/screens/level_select_screen.dart` | 推荐等级 |
| `lib/services/offline_queue.dart` | **新建** |
| `lib/providers/connectivity_provider.dart` | **新建** |
| `lib/services/api_client.dart` | queue fallback |
| `lib/widgets/achievement_animation.dart` | **新建** |
| `lib/screens/home_screen.dart` | 入场动画 |
| `lib/screens/result_screen.dart` | 分数动画 |
| `lib/widgets/star_rating.dart` | 星星动画 |
| `pubspec.yaml` | lottie |

---

## 验证标准

每项实施后验证：
- `flutter analyze --no-fatal-infos --no-fatal-warnings` = 0 errors
- `go build ./cmd/server/` = 0 errors
- 手动验证 UI 功能正常

---

## 实施顺序建议

从 Week 1 开始，按周推进。每周结束前确保所有事项完成并通过验证。
