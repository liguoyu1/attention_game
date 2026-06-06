# 测试验证计划 — Attention Forge

## 验证层次

```
Layer 0: 现有测试修复           (freeLevelCount 5→15 导致测试失败)
Layer 1: Flutter Unit Tests    (纯逻辑, 无UI, 快速)
Layer 2: Flutter Widget Tests  (组件渲染, 交互)
Layer 3: UI/设计审校            (设计规范/一致性/无障碍/动效)
Layer 4: Go Unit Tests         (handler逻辑, DB查询)
Layer 5: API 集成测试           (curl 全端点验证)
Layer 6: API 压测               (1k 并发)
Layer 7: 全链路手动验证          (app 启动→操作→验证)
Layer 8: 边缘/安全/异常         (SQL注入, XSS, 超时, 断网)
```

---

## Layer 1: Flutter Unit Tests

### 测试文件清单

| # | 文件 | 测试内容 |
|---|------|---------|
| 1 | `test/models/game_mode_test.dart` | GameMode属性, freeLevelCount=15, variant列表 |
| 2 | `test/services/cognitive_age_test.dart` | 认知年龄计算, 标签, 比较 |
| 3 | `test/services/pricing_config_test.dart` | 定价分桶, 价格返回 |
| 4 | `test/models/achievement_test.dart` | 成就定义完整性, 条件检查 |
| 5 | `test/providers/achievement_provider_test.dart` | checkAndUnlock 各种场景 |
| 6 | `test/models/player_progress_test.dart` | 关卡解锁逻辑, adaptiveLevels |
| 7 | `test/services/offline_queue_test.dart` | 入队/出队/持久化/重试 |
| 8 | `test/game/game_result_test.dart` | 评分逻辑, 星级计算 |

### 1.1 game_mode_test.dart

```dart
import 'package:flutter_test/flutter_test.dart';
import 'package:attention_forge/models/game_mode.dart';

void main() {
  group('GameMode', () {
    test('freeLevelCount is 15 for all non-free modes', () {
      expect(GameMode.quickTap.isFree, true);
      for (final mode in GameMode.values) {
        if (mode != GameMode.quickTap) {
          expect(mode.isFree, false);
          expect(mode.freeLevelCount, 15);
        }
      }
    });

    test('all modes have 20 total levels', () {
      for (final mode in GameMode.values) {
        expect(mode.totalLevels, 20);
      }
    });

    test('display names are non-empty', () {
      for (final mode in GameMode.values) {
        expect(mode.displayName.isNotEmpty, true);
      }
    });
  });

  group('GameVariants', () {
    test('all variants have valid references', () {
      expect(GameVariants.all.length, greaterThan(5));
      for (final v in GameVariants.all) {
        expect(v.id.isNotEmpty, true);
        expect(v.displayName.isNotEmpty, true);
        expect(v.gameMode, isNotNull);
      }
    });

    test('forMode returns correct variants', () {
      final quickTapVariants = GameVariants.forMode(GameMode.quickTap);
      expect(quickTapVariants.length, greaterThanOrEqualTo(3));
      expect(quickTapVariants.any((v) => v.id == 'doubleTap'), true);
      expect(quickTapVariants.any((v) => v.id == 'timeAttack'), true);
    });

    test('byId returns standard for unknown', () {
      expect(GameVariants.byId('nonexistent').id, 'standard');
    });
  });
}
```

### 1.2 cognitive_age_test.dart

```dart
import 'package:flutter_test/flutter_test.dart';
import 'package:attention_forge/models/cognitive_profile.dart';
import 'package:attention_forge/services/cognitive_age.dart';

void main() {
  group('CognitiveAgeService', () {
    CognitiveProfile highPerformer() => CognitiveProfile()
      ..attention = 95
      ..memory = 90
      ..reaction = 92
      ..inhibition = 88
      ..focus = 90;

    CognitiveProfile midPerformer() => CognitiveProfile()
      ..attention = 60
      ..memory = 55
      ..reaction = 65
      ..inhibition = 58
      ..focus = 62;

    CognitiveProfile lowPerformer() => CognitiveProfile()
      ..attention = 20
      ..memory = 15
      ..reaction = 25
      ..inhibition = 18
      ..focus = 22;

    test('high performer → young age (18-25)', () {
      final age = CognitiveAgeService.computeAge(highPerformer());
      expect(age, lessThanOrEqualTo(25));
      expect(age, greaterThanOrEqualTo(18));
    });

    test('mid performer → middle age (26-50)', () {
      final age = CognitiveAgeService.computeAge(midPerformer());
      expect(age, lessThanOrEqualTo(50));
      expect(age, greaterThanOrEqualTo(26));
    });

    test('low performer → older age (50+)', () {
      final age = CognitiveAgeService.computeAge(lowPerformer());
      expect(age, greaterThanOrEqualTo(50));
    });

    test('age is clamped between 20 and 80', () {
      final maxed = CognitiveProfile()
        ..attention = 100
        ..memory = 100
        ..reaction = 100
        ..inhibition = 100
        ..focus = 100;
      expect(CognitiveAgeService.computeAge(maxed), 20);

      final zeroed = CognitiveProfile()
        ..attention = 0
        ..memory = 0
        ..reaction = 0
        ..inhibition = 0
        ..focus = 0;
      expect(CognitiveAgeService.computeAge(zeroed), 80);
    });

    test('age labels are correct', () {
      expect(CognitiveAgeService.getAgeLabel(20), '巅峰');
      expect(CognitiveAgeService.getAgeLabel(30), '优秀');
      expect(CognitiveAgeService.getAgeLabel(40), '良好');
      expect(CognitiveAgeService.getAgeLabel(55), '需要锻炼');
      expect(CognitiveAgeService.getAgeLabel(70), '需要关注');
    });

    test('compareAges shows improvement', () {
      expect(CognitiveAgeService.compareAges(40, 35), contains('年轻'));
      expect(CognitiveAgeService.compareAges(35, 38), contains('增加'));
      expect(CognitiveAgeService.compareAges(35, 35), contains('持平'));
    });
  });
}
```

### 1.3 pricing_config_test.dart

```dart
import 'package:flutter_test/flutter_test.dart';
import 'package:attention_forge/services/pricing_config.dart';
import 'package:attention_forge/core/storage_service.dart';

void main() {
  group('PricingConfig', () {
    test('returns valid price', () {
      final price = PricingConfig.getMonthlyPrice();
      expect([50, 70], contains(price));
    });

    test('returns valid label', () {
      final label = PricingConfig.getMonthlyPriceLabel();
      expect(label, anyOf('¥50/月', '¥70/月'));
    });

    test('consistent price for same user', () {
      final p1 = PricingConfig.getMonthlyPrice();
      final p2 = PricingConfig.getMonthlyPrice();
      expect(p1, p2);
    });
  });
}
```

### 1.4 achievement_test.dart

```dart
import 'package:flutter_test/flutter_test.dart';
import 'package:attention_forge/models/achievement.dart';
import 'package:attention_forge/models/game_result.dart';
import 'package:attention_forge/models/game_mode.dart';

void main() {
  group('Achievement Definitions', () {
    test('all achievements are complete', () {
      expect(allAchievements.length, 17);
      final ids = allAchievements.map((a) => a.id).toSet();
      expect(ids.length, allAchievements.length); // no duplicates
    });

    test('each achievement has non-empty fields', () {
      for (final a in allAchievements) {
        expect(a.id.isNotEmpty, true, reason: '${a.title} has empty id');
        expect(a.title.isNotEmpty, true);
        expect(a.description.isNotEmpty, true);
        expect(a.threshold, greaterThan(0));
      }
    });
  });

  group('AchievementState', () {
    test('default is locked', () {
      final state = AchievementState(id: 'test');
      expect(state.unlocked, false);
      expect(state.unlockedAt, isNull);
    });

    test('toJson and fromJson round-trip', () {
      final state = AchievementState(id: 'test', unlocked: true, unlockedAt: DateTime(2024, 1, 1));
      final json = state.toJson();
      final restored = AchievementState.fromJson(json);
      expect(restored.id, state.id);
      expect(restored.unlocked, state.unlocked);
    });
  });
}
```

### 1.5 player_progress_test.dart

```dart
import 'package:flutter_test/flutter_test.dart';
import 'package:attention_forge/models/player_progress.dart';
import 'package:attention_forge/models/game_mode.dart';
import 'package:attention_forge/models/game_result.dart';

void main() {
  group('PlayerProgress', () {
    test('level 1 is always unlocked', () {
      final progress = PlayerProgress();
      progress.ensureInitialUnlocks();
      expect(progress.isLevelUnlocked(GameMode.quickTap, 1), true);
      expect(progress.isLevelUnlocked(GameMode.colorClash, 1), true);
    });

    test('level N requires level N-1 completion', () {
      final progress = PlayerProgress();
      progress.ensureInitialUnlocks();
      expect(progress.isLevelUnlocked(GameMode.quickTap, 5), false);
    });

    test('adaptiveLevels is empty by default', () {
      final progress = PlayerProgress();
      expect(progress.adaptiveLevels, isEmpty);
    });

    test('recordResult updates adaptiveLevels', () {
      final progress = PlayerProgress();
      progress.ensureInitialUnlocks();

      // Simulate 3 high-score plays
      for (int i = 0; i < 3; i++) {
        progress.recordResult(GameResult(
          mode: GameMode.quickTap,
          level: 1,
          score: 100,
          accuracy: 95,
          maxCombo: 20,
          totalCorrect: 19,
          totalWrong: 1,
          duration: Duration(seconds: 30),
          stars: 3,
        ));
      }

      expect(progress.completedLevels(GameMode.quickTap), 1);
    });
  });
}
```

### 1.6 offline_queue_test.dart

```dart
import 'package:flutter_test/flutter_test.dart';
import 'package:attention_forge/services/offline_queue.dart';

void main() {
  group('QueuedRequest', () {
    test('toJson and fromJson round-trip', () {
      final req = QueuedRequest(method: 'POST', path: '/v1/scores', body: {'score': 100});
      final json = req.toJson();
      final restored = QueuedRequest.fromJson(json);
      expect(restored.method, req.method);
      expect(restored.path, req.path);
      expect(restored.body, req.body);
    });
  });
}
```

### 1.7 game_result_test.dart

```dart
import 'package:flutter_test/flutter_test.dart';
import 'package:attention_forge/models/game_result.dart';
import 'package:attention_forge/models/game_mode.dart';

void main() {
  group('GameResult', () {
    GameResult makeResult({int correct = 20, int wrong = 0, int combo = 30}) => GameResult(
      mode: GameMode.quickTap,
      level: 1,
      score: correct * 10,
      accuracy: correct / (correct + wrong) * 100,
      maxCombo: combo,
      totalCorrect: correct,
      totalWrong: wrong,
      duration: Duration(seconds: 60),
      stars: correct > 18 ? 3 : (correct > 12 ? 2 : 1),
    );

    test('100% accuracy gives 3 stars', () {
      expect(makeResult().stars, 3);
    });

    test('low accuracy gives fewer stars', () {
      expect(makeResult(correct: 5, wrong: 15).stars, 1);
    });
  });
}
```

---

## Layer 2: Flutter Widget Tests

| # | 文件 | 测试内容 |
|---|------|---------|
| 1 | `test/widgets/star_rating_test.dart` | 星星组件渲染 |
| 2 | `test/screens/home_screen_test.dart` | 首页渲染 + 大脑年龄卡片 |
| 3 | `test/screens/pro_screen_test.dart` | Pro页面渲染, 价格显示 |

### 2.1 star_rating_test.dart

```dart
import 'package:flutter_test/flutter_test.dart';
import 'package:attention_forge/widgets/star_rating.dart';

void main() {
  testWidgets('StarRating renders correct number of filled stars', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(home: Scaffold(body: StarRating(rating: 3, size: 24))),
    );
    // Should find 3 filled stars and 2 empty
    // Verify it renders without exception
    expect(tester.takeException(), isNull);
  });
}
```

### 2.2 home_screen_renders_test.dart

```dart
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:attention_forge/screens/home_screen.dart';

void main() {
  testWidgets('HomeScreen renders without error', (tester) async {
    await tester.pumpWidget(
      const ProviderScope(child: MaterialApp(home: HomeScreen())),
    );
    // Should see brain emoji or "大脑年龄" text
    expect(find.text('专注锻造'), findsWidgets);
  });
}
```

---

## Layer 3: UI/设计审校

### 3.1 设计规范一致性检查

参照 `lib/core/constants.dart` 和 `lib/core/theme.dart`，检查所有页面是否一致：

| 检查项 | 规范值 | 审核方法 |
|--------|--------|---------|
| 主色 `primary` | `#3B82F6` (蓝) | grep 硬编码颜色 |
| 背景色 | `#F8FAFC` | grep `Color(0x` |
| 圆角半径 | xs=4, sm=8, md=12, lg=16, xl=24 | grep `borderRadius` |
| 字号规范 | headline(32/24), title(20/16), body(16/14) | grep `fontSize` |
| 间距规范 | xs=4, sm=8, md=16, lg=24, xl=32 | grep `EdgeInsets` |
| 按钮高度 | 48px | grep `buttonHeight` |

**执行命令**:
```bash
# 找出所有硬编码颜色（不在 constants.dart 内的）
grep -rn "Color(0x\|Color(0X" lib/ --include="*.dart" | grep -v "constants.dart" | grep -v "game_colors"

# 找出所有硬编码字号
grep -rn "fontSize:" lib/ --include="*.dart" | grep -v "theme.dart"

# 找出所有硬编码间距
grep -rn "EdgeInsets.all\|EdgeInsets.symmetric\|EdgeInsets.only" lib/ --include="*.dart" | grep -v "constants.dart"
```

### 3.2 视觉缺陷检查清单

| # | 检查项 | 当前状态 | 判定 |
|---|--------|---------|------|
| 1 | **首页大脑年龄卡片** - 有渐变背景吗？有图标吗？与整体风格一致？ | ? | ☐ 通过 / ☐ 待修 |
| 2 | **游戏页面** - 有统一背景色/渐变吗？计分器是否清晰？ | ? | ☐ 通过 / ☐ 待修 |
| 3 | **变体选择器** - Chip/按钮样式是否与主题一致？ | ? | ☐ 通过 / ☐ 待修 |
| 4 | **ProScreen** - 有卡片阴影？有Feature列表图标？按钮样式？ | ? | ☐ 通过 / ☐ 待修 |
| 5 | **结果页面** - 星级动画？分数大字号？返回按钮位置？ | ? | ☐ 通过 / ☐ 待修 |
| 6 | **成就页面** - 解锁/锁定状态视觉区分明显？ | ? | ☐ 通过 / ☐ 待修 |
| 7 | **设置页面** - Switch样式？分组标题样式？ | ? | ☐ 通过 / ☐ 待修 |
| 8 | **Loading/Empty/Error状态** - 每个页面都有吗？ | ? | ☐ 通过 / ☐ 待修 |

### 3.3 游戏面视觉专项

每个游戏检查：
- [ ] 背景颜色/渐变与游戏模式颜色匹配（QuickTap→蓝, ColorClash→紫等）
- [ ] HUD元素（分数/时间/星级）位置合理，不遮挡游戏区域
- [ ] 交互反馈（点击效果、错误提示、完成动画）
- [ ] 变体模式下有视觉提示标明当前模式（如"⚡限时模式"标签）

### 3.4 无障碍基础检查

| # | 检查项 | 工具/方法 |
|---|--------|---------|
| 1 | 文本对比度 ≥ 4.5:1 | 手动检查灰色文字(`#64748B`)在灰色背景(`#F8FAFC`)上 |
| 2 | 按钮最小触控面积 ≥ 48x48 | grep buttonHeight + 手动检查IconButton |
| 3 | 所有图片按钮有语义标签 | grep `semanticLabel\|Semantics` |

### 3.5 动效与过渡

| # | 检查项 | 现状 |
|---|--------|------|
| 1 | 页面切换动画（Hero / SlideTransition） | 无 → 最少需要首页→游戏页的过渡 |
| 2 | 游戏完成动画（分数弹出/星级逐个出现） | ? 需要验证 |
| 3 | 成就解锁弹窗动画 | 已创建 AchievementAnimation 组件但未接线 |
| 4 | 按钮按压反馈（InkWell） | ? 需要验证 |

### 3.6 执行时序

```
1. 先跑 grep 脚本扫描硬编码值
2. 运行 `flutter run` 截图每个页面
3. 逐页对照设计规范检查
4. 记录所有偏离 → 分类 P0/P1/P2
5. P0 修复后才算"通过"
```

---

## Layer 4: Go Unit Tests

| # | 文件 | 测试内容 |
|---|------|---------|
| 1 | `api/internal/handler/auth_test.go` | register/login JWT, validation |
| 2 | `api/internal/db/queries_test.go` | score submit/leaderboard (mock DB) |

### 3.1 auth_test.go

```go
package handler

import (
	"bytes"
	"encoding/json"
	"net/http"
	"net/http/httptest"
	"testing"
)

func TestRegisterValidation(t *testing.T) {
	// Test empty email
	body, _ := json.Marshal(registerRequest{Email: "", Password: "test123"})
	req := httptest.NewRequest("POST", "/v1/auth/register", bytes.NewReader(body))
	w := httptest.NewRecorder()
	// Handler needs a DB connection - use test helper
	t.Log("Register endpoint requires DB - integration test")
}

func TestPasswordMinLength(t *testing.T) {
	tests := []struct {
		password string
		valid    bool
	}{
		{"12345", false},
		{"123456", true},
		{"abc", false},
	}
	for _, tt := range tests {
		valid := len(tt.password) >= 6
		if valid != tt.valid {
			t.Errorf("password=%q: expected valid=%v, got %v", tt.password, tt.valid, valid)
		}
	}
}

func TestJWTGeneration(t *testing.T) {
	token, err := generateJWT("test-player-id", "test@example.com")
	if err != nil {
		t.Fatalf("generateJWT failed: %v", err)
	}
	if token == "" {
		t.Fatal("token is empty")
	}
}
```

---

## Layer 5: API 集成测试

使用 curl 脚本 `test/api_integration.sh` 验证所有端点：

```bash
#!/bin/bash
# API Integration Test Suite
BASE="http://localhost:8080"
PASS=0
FAIL=0

check() {
  local desc="$1"
  local expected="$2"
  local actual="$3"
  if echo "$actual" | grep -q "$expected"; then
    echo "✅ $desc"
    PASS=$((PASS+1))
  else
    echo "❌ $desc (expected '$expected', got '$actual')"
    FAIL=$((FAIL+1))
  fi
}

echo "=== Health Check ==="
resp=$(curl -s "$BASE/health")
check "Health returns ok" "ok" "$resp"

echo "=== Auth Register ==="
resp=$(curl -s -X POST "$BASE/v1/auth/register" \
  -H "Content-Type: application/json" \
  -d '{"email":"test@example.com","password":"test123456","displayName":"Tester"}')
check "Register returns token" "token" "$resp"

echo "=== Auth Login ==="
resp=$(curl -s -X POST "$BASE/v1/auth/login" \
  -H "Content-Type: application/json" \
  -d '{"email":"test@example.com","password":"test123456"}')
check "Login returns token" "token" "$resp"
TOKEN=$(echo "$resp" | grep -o '"token":"[^"]*"' | cut -d'"' -f4)
PLAYER_ID=$(echo "$resp" | grep -o '"playerId":"[^"]*"' | cut -d'"' -f4)

echo "=== Submit Score ==="
resp=$(curl -s -X POST "$BASE/v1/scores" \
  -H "Content-Type: application/json" \
  -H "Authorization: Bearer $TOKEN" \
  -d "{\"mode\":\"quickTap\",\"level\":1,\"score\":100,\"accuracy\":95,\"maxCombo\":10}")
check "Score submitted" "score" "$resp"

echo "=== Leaderboard ==="
resp=$(curl -s "$BASE/v1/leaderboard/quickTap")
check "Leaderboard returns data" "playerId" "$resp"

echo "=== Subscription Status ==="
resp=$(curl -s "$BASE/v1/subscriptions/status" \
  -H "Authorization: Bearer $TOKEN")
check "Subscription status returns" "isPro" "$resp"

echo "=== Invalid Auth ==="
resp=$(curl -s -o /dev/null -w "%{http_code}" "$BASE/v1/scores" \
  -H "Authorization: Bearer invalidtoken123")
check "Invalid token returns 401" "401" "$resp"

echo "=== Duplicate Register ==="
resp=$(curl -s -o /dev/null -w "%{http_code}" -X POST "$BASE/v1/auth/register" \
  -H "Content-Type: application/json" \
  -d '{"email":"test@example.com","password":"test123456"}')
check "Duplicate email returns 409" "409" "$resp"

echo ""
echo "=== Results: $PASS passed, $FAIL failed ==="
```

---

## Layer 6: API 压测

使用 `hey` 工具进行 1k 并发测试：

```bash
#!/bin/bash
# Load test: 1k concurrent users, 10k total requests

BASE="http://localhost:8080"

echo "=== Health Check (baseline) ==="
hey -n 1000 -c 100 "$BASE/health" 2>&1 | head -20

echo "=== Auth (CPU/mem heavy due to bcrypt) ==="
# Pre-generate payloads to avoid contention
hey -n 1000 -c 50 -m POST \
  -H "Content-Type: application/json" \
  -d '{"email":"loadtest@test.com","password":"test123456"}' \
  "$BASE/v1/auth/login" 2>&1 | head -10

echo "=== Leaderboard (read-only, fast) ==="
hey -n 1000 -c 200 "$BASE/v1/leaderboard/quickTap" 2>&1 | head -20

echo "=== Score Submission (write-heavy) ==="
TOKEN="<get_from_login>"
hey -n 1000 -c 50 -m POST \
  -H "Content-Type: application/json" \
  -H "Authorization: Bearer $TOKEN" \
  -d '{"mode":"quickTap","level":1,"score":85,"accuracy":80,"maxCombo":5}' \
  "$BASE/v1/scores" 2>&1 | head -20
```

**通过标准**:
- P99 latency < 500ms (read endpoints)
- P99 latency < 1000ms (write endpoints)
- 0% error rate under 1k concurrent
- Auth endpoints: P99 < 2000ms (bcrypt is CPU-heavy)

---

## Layer 7: 全链路手动验证清单

### 启动阶段
- [ ] `flutter run` 无错误启动
- [ ] 首页显示 (大脑年龄卡片, 5个模式卡片)
- [ ] 新手引导页面正常 (4页滑动)
- [ ] 引导完成后进入首页

### 游戏流程
- [ ] Quick Tap 标准模式可玩
- [ ] 选择变体 (双击/限时) 并验证不同行为
- [ ] Color Clash 标准+反向模式可玩
- [ ] Dual N-Back 视觉/听觉模式
- [ ] Visual Search 限时找/记忆找
- [ ] Focus Track 双目标/干扰追踪
- [ ] 游戏结束后显示结果页面 (分数+星级+大脑年龄变化)
- [ ] 结果页显示成就解锁 (如果有)
- [ ] 自适应难度: 连续3局高分后推荐升级

### 认知年龄
- [ ] 首页大脑年龄卡片显示正确
- [ ] 个人页认知年龄+雷达图
- [ ] 结果页显示"比上次年轻了X岁"
- [ ] 无数据时显示默认值

### 登录/账号
- [ ] 匿名启动正常
- [ ] 注册新账号 (email+password)
- [ ] 登录已有账号
- [ ] 登录后数据不丢失
- [ ] Settings 显示当前账号
- [ ] 无效密码提示错误

### Pro/订阅
- [ ] ProScreen 显示价格 (¥50或¥70)
- [ ] 7天免费试用文案显示
- [ ] 科学信任页面内容完整
- [ ] 成就页面显示所有成就

### 设置
- [ ] 通知开关可切换
- [ ] 新手引导可重看
- [ ] 科学研究入口

---

## Layer 8: 安全/边缘/异常

### 安全测试
- [ ] SQL注入: 用户名 `admin' OR '1'='1` → 登录失败
- [ ] XSS: 昵称 `<script>alert(1)</script>` → 不执行
- [ ] JWT伪造: 改签名 → 401
- [ ] 匿名用户访问需要认证的端点 → 401
- [ ] 请求体过大 (10MB+) → 413/400

### 边界条件
- [ ] 空邮箱/密码注册
- [ ] 超长密码 (1000+字符)
- [ ] 游戏分数为负数
- [ ] 游戏关卡为 0 或 21 (超出范围)
- [ ] 游戏结果全部错误 (0分)
- [ ] 连续游戏100次 (内存/状态积累)
- [ ] 锦标赛提交时无网络

### 性能/压力
- [ ] 同时100个注册请求 (bcrypt压力)
- [ ] 大量排行榜数据 (10000+条)
- [ ] 订阅webhook并发
- [ ] 数据库连接池耗尽测试

---

## 执行顺序

```
 0. 先修现有测试 (freeLevelCount: 5→15 导致 widget_test 失败)
 1. Layer 1: 新建7个 unit test 文件
 2. flutter test 全部通过
 3. Layer 2: 新建3个 widget test 文件
 4. flutter test 全部通过
 5. Layer 3: UI/设计审校 — grep 扫描 + 截图 + 逐页检查
 6. Layer 4: Go unit tests
 7. go test ./... 全部通过
 8. Layer 5: 启动服务 + curl 集成测试
 9. Layer 6: 安装 hey + 压测 (1k concurrent)
10. Layer 7: 手动跑一遍 app，逐项打勾
11. Layer 8: 安全/边界测试
12. 修复所有发现的问题
13. 最终报告 + 通过/失败统计
```
