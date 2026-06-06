# Feature 6/7/8: 每周锦标赛 + 好友挑战 + AI 训练计划

## 总体策略

| 功能 | 依赖服务器 | 复杂度 | 变现关联 |
|------|-----------|--------|---------|
| 6. 每周锦标赛 | ✅ 需新 API + DB 表 | 中 | 每日免费 3 次 → 激励视频 |
| 7. 好友挑战 | ✅ 需新 API + DB 表 | 中 | 每日免费 3 次 → 激励视频 |
| 8. AI 训练计划 | 纯客户端 | 低 | 增强留存，间接变现 |

**本地优先原则**（与 leaderboard/daily 一致）：
- 有服务器 → 使用远程数据
- 无服务器 → 本地 mock/缓存回退，不崩溃

---

## 6. 每周锦标赛 (Weekly Tournament)

### 数据库变更 (Go Server)

**新文件**: `api/migrations/000002_tournament.up.sql`

```sql
CREATE TABLE IF NOT EXISTS weekly_tournaments (
    id          BIGSERIAL PRIMARY KEY,
    week_start  DATE NOT NULL,
    week_end    DATE NOT NULL,
    theme_mode  TEXT,                      -- 可选: 指定模式, NULL=综合
    status      TEXT DEFAULT 'active',     -- active / ended
    created_at  TIMESTAMPTZ DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS tournament_entries (
    id              BIGSERIAL PRIMARY KEY,
    tournament_id   BIGINT REFERENCES weekly_tournaments(id),
    player_id       UUID REFERENCES players(id),
    score           INT NOT NULL,
    accuracy        REAL,
    stars           INT,
    entries_today   INT DEFAULT 1,          -- 当日提交次数（用于限制）
    last_entry_date DATE DEFAULT CURRENT_DATE,
    created_at      TIMESTAMPTZ DEFAULT NOW(),
    UNIQUE(tournament_id, player_id)
);

CREATE INDEX idx_tournament_entries_score ON tournament_entries(tournament_id, score DESC);
```

### API 新端点 (Go Server)

| Method | Path | Auth | 说明 |
|--------|------|------|------|
| GET | `/v1/tournament/current` | Optional | 当前周锦标赛信息 + 我的排名 |
| POST | `/v1/tournament/submit` | Required | 提交本周最佳成绩 |
| GET | `/v1/tournament/leaderboard` | Optional | 当前周排行榜（分页） |
| GET | `/v1/tournament/history` | Optional | 历史周赛结果 |

### Flutter 端

**新文件清单**:

| 文件 | 类型 | 说明 |
|------|------|------|
| `lib/models/tournament.dart` | Model | Tournament, TournamentEntry |
| `lib/providers/tournament_provider.dart` | Provider | 状态管理 + API 同步 |
| `lib/widgets/tournament_card.dart` | Widget | 首页锦标赛入口卡片 |
| `lib/screens/tournament_screen.dart` | Screen | 锦标赛排行榜详情页 |

**数据流**:
1. `TournamentProvider.build()` → Hive cache → 异步 fetch remote
2. API 失败时使用本地缓存
3. `submitScore()` → 游戏结束后自动尝试提交
4. UI 通过 `ref.watch(tournamentProvider)` 响应

**变现策略**:
- 每日免费 3 次提交机会
- 超出后需看激励视频 或 订阅 Premium
- 在 `submitScore()` 中检查 `entriesToday`

---

## 7. 好友挑战 (Friend Challenge)

### 数据库变更 (Go Server)

**新文件**: `api/migrations/000003_challenge.up.sql`

```sql
CREATE TABLE IF NOT EXISTS challenges (
    id              UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    challenger_id   UUID REFERENCES players(id),
    challengee_id   UUID,                         -- NULL = 未领取
    mode            TEXT NOT NULL,
    level           INT NOT NULL,
    challenger_score INT NOT NULL,
    challenger_stars INT DEFAULT 0,
    challengee_score  INT,                        -- NULL = 未完成
    challengee_stars  INT,
    status          TEXT DEFAULT 'pending',       -- pending / completed / expired
    code            TEXT UNIQUE NOT NULL,          -- 分享码: CHL-XXXXXX
    created_at      TIMESTAMPTZ DEFAULT NOW(),
    expires_at      TIMESTAMPTZ DEFAULT NOW() + INTERVAL '24 hours'
);

CREATE INDEX idx_challenges_code ON challenges(code);
```

### API 新端点

| Method | Path | Auth | 说明 |
|--------|------|------|------|
| POST | `/v1/challenges/create` | Required | 创建挑战，返回分享码 |
| GET | `/v1/challenges/{code}` | Required | 通过分享码获取挑战详情 |
| POST | `/v1/challenges/{code}/accept` | Required | 接受挑战并提交成绩 |
| GET | `/v1/challenges/my` | Required | 我的挑战列表（发起 + 收到的） |

### Flutter 端

**新文件清单**:

| 文件 | 类型 | 说明 |
|------|------|------|
| `lib/models/challenge.dart` | Model | Challenge |
| `lib/providers/challenge_provider.dart` | Provider | 状态管理 + share sheet |
| `lib/widgets/challenge_card.dart` | Widget | 首页挑战入口卡片 |
| `lib/screens/challenge_screen.dart` | Screen | 挑战列表页 |
| `lib/screens/challenge_detail_screen.dart` | Screen | 挑战详情/成绩页 |

**需要新依赖**: `share_plus` (系统分享面板)

**流程**:
1. 用户完成一局 → 结果页 "发起挑战" 按钮
2. 后端创建挑战记录 → 返回分享码
3. Flutter 调用系统分享面板发送链接/码
4. 好友输入分享码 或 点击链接
5. 好友玩同一关卡 → 提交成绩
6. 发起人收到通知 → 查看对比

**变现策略**:
- 每天免费 3 次发起
- 超出后看激励视频

---

## 8. AI 训练计划 (AI Training Plan)

纯客户端，不需要服务器。

### 实现思路

不依赖真实 AI API，使用**规则引擎**（基于 Cognitive Profile）：
1. 找到最弱的维度（分数最低）
2. 推荐最能提升该维度的游戏模式
3. 每天生成一个 "今日推荐" 和 "本周训练计划"

### Flutter 端

**新文件清单**:

| 文件 | 类型 | 说明 |
|------|------|------|
| `lib/services/training_planner.dart` | Service | 推荐算法 |
| `lib/widgets/training_recommendation.dart` | Widget | 首页推荐卡片 |
| `lib/screens/training_screen.dart` | Screen | 详细训练计划页 |

**算法逻辑** (`training_planner.dart`):

```
1. 从 CognitiveProfile 获取 5 维分数
2. 找到最低维度
3. 查找 DimensionWeights 中该维度权重最高的 game mode
4. 推荐该模式下用户尚未 3 星的关卡
5. 如果所有维度 > 70，推荐综合训练（轮转）
6. 返回推荐列表（带关卡号）
```

**首页展示**:
- 在 StreakCard 下方 / DailyCard 下方
- 小卡片："今日推荐：极速反应 Lv.5" + 一键跳转

**变现策略**:
- Premium 用户可见"本周训练计划"（完整 5 天）
- 免费用户仅见当日推荐

---

## 实现顺序

```
Phase 6a: 每周锦标赛（Go Server + DB）
  1. 建 tournmanent 表 migration
  2. 添加 Go handler + queries
  3. 注册路由

Phase 6b: 每周锦标赛（Flutter）
  4. Tournament model + provider
  5. TournamentCard + 首页入口
  6. TournamentScreen（排行榜页）
  7. 游戏结束后自动提交

Phase 7a: 好友挑战（Go Server + DB）
  8. 建 challenges 表 migration
  9. 添加 Go handler + queries
  10. 注册路由
  11. 添加 share_plus 依赖

Phase 7b: 好友挑战（Flutter）
  12. Challenge model + provider
  13. 结果页 "发起挑战" 按钮
  14. 挑战列表页
  15. 挑战详情页

Phase 8: AI 训练计划
  16. TrainingPlanner 算法
  17. TrainingRecommendation widget
  18. 首页入口 + TrainingScreen
```

---

## 各文件清单（创建 + 修改）

### 新创建文件

```
Go Server:
  api/migrations/000002_tournament.up.sql
  api/migrations/000002_tournament.down.sql
  api/migrations/000003_challenge.up.sql
  api/migrations/000003_challenge.down.sql
  api/internal/handler/tournament.go
  api/internal/handler/challenge.go
  api/internal/db/tournament.go
  api/internal/db/challenge.go

Flutter:
  lib/models/tournament.dart
  lib/models/challenge.dart
  lib/providers/tournament_provider.dart
  lib/providers/challenge_provider.dart
  lib/widgets/tournament_card.dart
  lib/widgets/challenge_card.dart
  lib/widgets/training_recommendation.dart
  lib/screens/tournament_screen.dart
  lib/screens/challenge_screen.dart
  lib/screens/challenge_detail_screen.dart
  lib/screens/training_screen.dart
  lib/services/training_planner.dart
```

### 需修改文件

```
Go Server:
  api/cmd/server/main.go              (注册新路由)
  api/internal/handler/handler.go      (导入 + NewHandler 添加字段)

Flutter:
  pubspec.yaml                          (添加 share_plus)
  lib/services/api_client.dart          (添加新 API 方法)
  lib/screens/home_screen.dart          (添加锦标赛 / 训练推荐卡片)
  lib/screens/result_screen.dart        (添加 "发起挑战" 按钮)
  lib/app.dart                          (添加新路由)
```

---

## 运行验证

```bash
# Server
go run ./api/cmd/server/main.go

# Migration
migrate -path api/migrations -database "$DATABASE_URL" up

# Flutter
flutter analyze --no-fatal-infos --no-fatal-warnings
flutter build apk --debug
flutter test
```
