# 专注锻造 · 扩展计划

## 目标
从 2 个模式扩展到 5 个模式 + 留存基础设施，提升 D7/D30 留存和变现能力。

---

## Phase 1 — 新增 3 个游戏模式

### 1️⃣ Dual N-Back（双背向测试）

**科学依据**：工作记忆训练的黄金标准，被广泛认为是提升流体智力最有效的方法之一。

**玩法**：
- 3×3 网格中一个方块依次高亮，同时播放一个字母
- 玩家判断"当前位置是否和 N 步前的位置相同" + "当前字母是否和 N 步前的字母相同"
- 按下"位置匹配"或"字母匹配"按钮
- 20 级：N=1→2→3，网格 3×3→4×4，间隔时间缩短

**难度参数（20 级）**：
| 参数 | L1-5 | L6-10 | L11-15 | L16-20 |
|------|------|-------|--------|--------|
| N-back | 1 | 1→2 | 2 | 2→3 |
| Grid | 3×3 | 3×3 | 3×3 | 4×4 |
| Trials | 20 | 25 | 30 | 35 |
| Display ms | 2000 | 1800 | 1500 | 1200 |
| ISI ms | 2500 | 2200 | 2000 | 1800 |

**文件**：`game/dual_n_back/` + `core/constants.dart`（DualNBackConfig）

---

### 2️⃣ Visual Search（视觉寻踪）

**科学依据**：视觉注意力的经典范式——在一组干扰项中找到目标。

**玩法**：
- 屏幕上显示 N×N 网格的形状/符号
- 其中一个与其它不同（颜色/形状/旋转角度差异）
- 点击那个不同的目标
- 差异越来越小，网格越来越大，时间越来越短

**难度参数（20 级）**：
| 参数 | L1-5 | L6-10 | L11-15 | L16-20 |
|------|------|-------|--------|--------|
| Grid | 3×3 | 4×4 | 5×5 | 6×6 |
| Diff type | color | shape | rotation | combo |
| Diff amount | 100% | 60% | 30% | 15% |
| Time limit | 10s | 8s | 6s | 4s |
| Trials | 10 | 12 | 15 | 18 |

**文件**：`game/visual_search/` + `core/constants.dart`（VisualSearchConfig）

---

### 3️⃣ Focus Track（专注追踪）

**科学依据**：持续注意力测试（Continuous Performance Test, CPT）——临床上用于 ADHD 诊断的金标准范式。

**玩法**：
- 屏幕中央一个圆形光点缓慢脉动
- 光点偶尔发生微小变化（变暗/变亮/色温偏移/微微抖动）
- 玩家在检测到变化时点击屏幕
- 不要被分心（部分 level 有干扰提示）
- 20 级：变化更微弱，间隔更长易分心，加入干扰

**难度参数（20 级）**：
| 参数 | L1-5 | L6-10 | L11-15 | L16-20 |
|------|------|-------|--------|--------|
| Duration | 30s | 45s | 60s | 90s |
| Change subtlety | 30% | 20% | 15% | 8% |
| Change count | 8 | 10 | 12 | 15 |
| ISI range | 2-5s | 3-8s | 4-12s | 5-15s |
| False alarms | 0 | 1 | 2 | 3 |

**文件**：`game/focus_track/` + `core/constants.dart`（FocusTrackConfig）

---

### 新增文件清单（每个模式）

```
game/xxx_game/
├── xxx_game.dart       # 继承 BaseGame 的主逻辑
└── xxx_xxx.dart        # 辅助类/渲染组件
```

每个模式遵循现有架构：
1. 在 `constants.dart` 添加配置类
2. 在 `game_mode.dart` 添加枚举值
3. 在 `game/base_game.dart`（不改，继承即可）
4. 在 `game/game_shell.dart` 的 switch 分支接入
5. 将音效资源放到 `assets/audio/`

---

## Phase 2 — 留存基础设施

### 2.1 得分趋势图

- 在 HomeScreen 添加"我的进步"区域
- 存储历史记录：`HistoryRecord` 模型（Hive），记录每次游戏的时间戳+分数+准确率
- 使用 CustomPainter 画折线图（无需第三方库）
- 展示三种模式各自的 7 天/30 天趋势

**新增文件**：
```
lib/models/history_record.dart
lib/widgets/trend_chart.dart
lib/providers/history_provider.dart
```

### 2.2 每日挑战

- 主页新增"今日挑战"入口卡片
- 基于日期生成确定性种子：`seed = yyyyMMdd`
- 每天一个挑战关卡，所有玩家相同
- 日历回溯：如果用户错过了每日挑战，可以补做（最多补 7 天）
- 完成送双倍星星

**新增文件**：
```
lib/screens/daily_challenge_screen.dart
lib/providers/daily_provider.dart
lib/widgets/daily_card.dart
```

### 2.3 成就系统

- 5 个基础成就，简单有正反馈
- 数据存储在 PlayerProgress 中

| 成就 | 条件 | 奖励 |
|------|------|------|
| 初出茅庐 | 完成任意 1 关 | 徽章 |
| 坚持不懈 | 累计玩 50 局 | 徽章 |
| 追求完美 | 10 次 3 星通关 | 徽章 |
| 连击大师 | 单局达到 20 连击 | 徽章 |
| 全收集 | 任意模式全部 3 星 | 徽章 |

### 2.4 本地排行榜

- 每个模式记录前 10 高分
- 存储在 Hive 中
- 在 LevelSelectScreen 添加排行榜入口
- 排行榜展示：排名、得分、日期、模式

**新增文件**：
```
lib/models/leaderboard_entry.dart
lib/providers/leaderboard_provider.dart
lib/screens/leaderboard_screen.dart
```

---

## Phase 3 — Game Center 集成（iOS）

- 使用 iOS `GameKit.framework` 通过 Platform Channel
- 每个模式一个 Leaderboard
- 在 ResultScreen 添加"提交分数到 Game Center"按钮
- Android 使用 Play Games Services（可选，可后补）

**新增文件**：
```
lib/services/game_center_service.dart
lib/services/platform_channel.dart (MethodChannel)
```

iOS 原生侧需要额外代码，我会创建 `GameCenterPlugin.swift`。

---

## 代码量估算

| 模块 | 文件数 | 代码行（估算） |
|------|--------|---------------|
| Dual N-Back | 3 文件 | ~400 行 |
| Visual Search | 3 文件 | ~350 行 |
| Focus Track | 3 文件 | ~400 行 |
| 趋势图 | 3 文件 | ~200 行 |
| 每日挑战 | 3 文件 | ~250 行 |
| 成就系统 | ~修改 PlayerProgress | ~100 行 |
| 本地排行榜 | 3 文件 | ~200 行 |
| Game Center | 2 文件 | ~150 行 |
| **总计** | **~20 文件** | **~2050 行** |

---

## 实施顺序

```
Phase 1a: Dual N-Back      → 第一个新模式，工作记忆金标准
Phase 1b: Visual Search    → 视觉注意力，与现有差异最大
Phase 1c: Focus Track      → 持续注意力 CPT 范式
Phase 2a: 趋势图 + 成就    → 留存闭环
Phase 2b: 每日挑战         → 习惯养成
Phase 2c: 本地排行榜       → 竞争动力
Phase 3:  Game Center      → iOS 社交
```

## 预期效果

扩展后预期提升：

| 指标 | 当前预测 | 扩展后预测 |
|------|---------|-----------|
| D1 | 30-40% | 35-45% |
| D7 | 8-12% | 20-25% |
| D30 | 2-3% | 8-12% |
| IAP 转化率 | 2-5% | 5-10% |
| 月收入（无推广） | $30-200 | $200-800 |
