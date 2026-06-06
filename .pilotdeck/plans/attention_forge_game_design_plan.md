# 🎯 专注锻造（Attention Forge）— 完整游戏设计方案与实施计划

> 设计状态：**选型完成，待实施**
> 最后更新：2026-06-03

---

## 一、方案概览

| 维度 | 决策 |
|------|------|
| **游戏名称** | 专注锻造 (Attention Forge) |
| **技术栈** | Flutter 3.x + Flame 1.20+ |
| **设计语言** | 极简几何风（瑞士平面设计） |
| **目标平台** | iOS / Android（单机离线） |
| **商业化** | 免费下载 + 一次性 IAP 解锁完整模式 |
| **MVP 范围** | 2 个游戏模式 × 20 关，含完整 UI 和进度系统 |
| **预估工期** | 约 6-7 天（单人开发） |

---

## 二、第一性原理拆解

### 本质问题
> 打造一款以认知科学为基础的注意力训练手机游戏，让用户在游戏过程中自然提升注意力能力，同时具有科学依据和可量化的进步追踪。

### 基本元素解构

```
游戏       = 刺激呈现 + 用户响应 + 反馈 + 进展追踪
注意力训练 = 目标刺激 + 干扰管理 + 正确抑制 + 阈值挑战
商业化     = 免费体验价值 + 付费增值价值
```

### 核心假设

1. ✅ 注意力是可以被训练和测量的认知能力
2. ✅ 游戏化的训练比枯燥练习更易坚持
3. ✅ 不同类型的注意力需要不同的训练模式
4. ✅ 玩家愿意为有科学价值的训练工具付费
5. ✅ 极简视觉风格减少干扰，提升训练专注度

---

## 三、游戏模式详细设计（MVP × 2）

### 模式 A：极速反应（Quick Tap）

| 属性 | 内容 |
|------|------|
| **科学依据** | 持续操作测试 (CPT) + 反应时间测试 |
| **认知功能** | 持续注意力、警觉维持、反应抑制 |
| **入门难度** | ★☆☆☆☆ |

**规则：**
1. 几何图形（圆形/方形/三角形）在屏幕随机位置出现
2. 每个图形有存活时间（Level 1: 2000ms → Level 20: 800ms）
3. 玩家必须在图形消失前点击它
4. 正确点击 → 粒子爆炸动效 + 加分
5. 点击空白区域 → 震动反馈 + 扣分
6. 每 5 次连续正确触发连击奖励（得分×2）

**难度渐进（20 关关键节点）：**

| Level | 目标数 | 存活时间 | 图形大小 | 干扰图形 | 出现间隔 |
|-------|--------|----------|----------|----------|----------|
| 1     | 10     | 2000ms   | 80px     | 0        | 1500ms   |
| 5     | 15     | 1800ms   | 60px     | 1-2      | 1200ms   |
| 10    | 20     | 1500ms   | 50px     | 3-4      | 1000ms   |
| 15    | 25     | 1200ms   | 40px     | 5-6      | 800ms    |
| 20    | 30     | 800ms    | 35px     | 8+       | 600ms    |

**计分公式：**
```
基础分 = 100
速度奖励 = max(0, (存活时间 - 实际反应时间) × 0.05)
连击乘数 = 1.0 + (连击数 ÷ 10)
单次得分 = (基础分 + 速度奖励) × 连击乘数
```

---

### 模式 B：色彩冲突（Color Clash）

| 属性 | 内容 |
|------|------|
| **科学依据** | Stroop 效应测试 |
| **认知功能** | 抑制控制、认知灵活性、选择性注意 |
| **入门难度** | ★★☆☆☆ |

**规则：**
1. 屏幕中央显示一个颜色词（红/蓝/绿/黄/紫/橙）
2. 词的显示颜色与其词义不一致（如"红"字显示为蓝色）
3. 玩家必须点击底部的纯色按钮，选择**字的显示颜色**，而非词义
4. 即时反馈：正确/错误各有不同视觉反馈

**难度渐进：**

| Level | 颜色数 | 显示时间 | 干扰机制 | 题目数 |
|-------|--------|----------|----------|--------|
| 1     | 3      | 3000ms   | 基础冲突 | 10     |
| 5     | 4      | 2500ms   | —        | 15     |
| 10    | 5      | 2000ms   | —        | 20     |
| 15    | 6      | 1800ms   | —        | 25     |
| 20    | 6      | 1500ms   | 负启动效应 | 30    |

**高级机制（Level 15+）：负启动效应**
上一题的正确答案与本题的干扰词义相同时，增加认知冲突难度。

---

## 四、技术架构

### 整体分层

```
┌─────────────────────────────────────────┐
│           Flutter UI Layer              │
│  HomeScreen | LevelSelect | Result     │
│  Store | Settings                       │
└──────────────┬─────────────────────────┘
               │ Riverpod Providers
┌──────────────▼─────────────────────────┐
│        State Management Layer          │
│  ProgressProvider | IapProvider |       │
│  SettingsProvider                       │
└──────┬────────────────────┬────────────┘
       │                    │
┌──────▼──────┐    ┌───────▼────────────┐
│  Game Shell │    │ Persistence (Hive) │
│  (Flutter   │    │ progress/settings  │
│   Widget)   │    │ purchase status    │
└──────┬──────┘    └────────────────────┘
       │
┌──────▼──────┐
│ Flame Game  │
│  update()   │
│  render()   │
│  input()    │
└─────────────┘
```

### 依赖选型

| 用途 | 包 | 理由 |
|------|----|------|
| 游戏引擎 | `flame: ^1.20.0` | 成熟稳定的 Flutter 2D 引擎 |
| 状态管理 | `flutter_riverpod: ^2.6.1` | 编译安全，无 BuildContext 依赖 |
| 本地存储 | `hive_flutter: ^1.1.0` + `hive: ^2.2.3` | 轻量飞快，支持对象序列化 |
| 音频 | `flame_audio: ^2.10.4` | 与 Flame 深度集成 |
| 导航 | `go_router: ^14.8.0` | 声明式路由，类型安全 |
| IAP | `in_app_purchase: ^3.2.0` | Flutter 官方跨平台支付 |
| 动画 | `flutter_animate: ^4.5.2` | 声明式 UI 动画 |
| 相等判断 | `equatable: ^2.0.7` | 简化数据对象比较 |

### 数据模型

```
GameMode (enum)
├── quickTap
├── colorClash
└── [future: memoryTrace, dualFocus, changeBlind, distraction]

LevelData
├── int stars (0-3)
├── int highScore
├── double bestAccuracy
├── int gamesPlayed
└── bool unlocked

PlayerProgress
├── Map<String, List<LevelData>> levelProgress
├── int totalStars
├── int totalGames
└── DateTime lastPlayed

GameResult
├── GameMode mode
├── int level
├── int score
├── double accuracy
├── int stars
└── DateTime timestamp
```

### 目录结构

```
attention_game/
├── lib/
│   ├── main.dart                   # 入口 + ProviderScope + Hive init
│   ├── app.dart                    # MaterialApp.router + GoRouter
│   │
│   ├── core/
│   │   ├── constants.dart          # 颜色/间距/难度参数常量
│   │   ├── theme.dart              # 极简几何风 ThemeData
│   │   ├── audio_manager.dart      # 音效管理
│   │   └── storage_service.dart    # Hive 封装
│   │
│   ├── models/
│   │   ├── game_mode.dart          # GameMode enum + 元数据
│   │   ├── level_data.dart         # 关卡数据 + HiveAdapter
│   │   ├── game_result.dart        # 单局结果
│   │   └── player_progress.dart    # 玩家总进度 + HiveAdapter
│   │
│   ├── providers/
│   │   ├── progress_provider.dart  # Riverpod Notifier
│   │   ├── iap_provider.dart       # IAP 状态
│   │   └── settings_provider.dart  # 音效/震动
│   │
│   ├── screens/
│   │   ├── home_screen.dart        # 主界面：模式网格
│   │   ├── level_select_screen.dart # 关卡选择
│   │   ├── game_screen.dart        # 游戏容器（Flutter 包裹 Flame）
│   │   ├── result_screen.dart      # 结算页面
│   │   ├── store_screen.dart       # IAP 商店
│   │   └── settings_screen.dart    # 设置页
│   │
│   ├── game/
│   │   ├── game_shell.dart         # Flutter ↔ Flame 桥接组件
│   │   ├── base_game.dart          # BaseFlameGame 基类
│   │   ├── components/
│   │   │   ├── geometric_node.dart # 几何图形绘制组件
│   │   │   ├── particle_emitter.dart # 粒子爆炸效果
│   │   │   ├── score_display.dart  # 浮动分数
│   │   │   └── shake_effect.dart   # 震动效果
│   │   ├── quick_tap/
│   │   │   ├── quick_tap_game.dart  # Quick Tap 游戏逻辑
│   │   │   └── target_shape.dart    # 可点击目标组件
│   │   └── color_clash/
│   │       ├── color_clash_game.dart # Color Clash 游戏逻辑
│   │       └── color_word.dart       # Stroop 文字组件
│   │
│   └── widgets/
│       ├── star_rating.dart         # 1-3 星显示
│       ├── level_card.dart          # 关卡卡片
│       ├── mode_card.dart           # 模式卡片
│       ├── gradient_button.dart     # 统一按钮
│       └── animated_counter.dart    # 数字动画
│
├── assets/
│   ├── fonts/                      # 可选：Inter 字体
│   └── audio/                      # CC0 音效文件
│
├── test/                           # 单元测试
├── pubspec.yaml
└── analysis_options.yaml
```

---

## 五、视觉设计系统

### 色彩系统

```
主色 Primary    #3B82F6 (蓝500)    — 冷静专注
次要 Secondary  #8B5CF6 (紫500)    — 创造力/神秘
成功 Success    #10B981 (绿500)    — 正确反馈
错误 Error      #EF4444 (红500)    — 错误反馈
警告 Warning    #F59E0B (琥珀)     — 连击/成就
背景 Background #F8FAFC (灰50)     — 极浅灰
表面 Surface    #FFFFFF            — 白色卡片
文字 Text       #1E293B (灰800)    — 深灰近黑
```

### 几何语言

- **圆形**：关卡节点、按钮、反馈动效
- **圆角矩形**：卡片、容器、弹窗
- **三角形**：提示、警告
- **线条**：分割、进度指示

### 动画原则

- 所有过渡 ≤ 300ms，使用 `easeInOutCubic`
- 点击反馈：缩放 0.95→1.0（轻微下沉）
- 正确反馈：粒子爆炸 + 分数上浮消失
- 错误反馈：左右 shake（±3px, 3次）
- 页面过渡：交叉淡入淡出

---

## 六、星级与进度系统

```
1星 → 完成关卡（达到最低通过分数）
2星 → 达到最高可能分数的 65%
3星 → 达到最高可能分数的 90%

解锁规则：
  - 获得 1 星 → 解锁下一关
  - 模式内累计 X 星 → 解锁特殊成就
```

---

## 七、商业化设计（MVP 最小集）

| 内容 | 免费用户 | 付费用户 (IAP: full_unlock) |
|------|----------|----------------------------|
| 极速反应 (Quick Tap) | ✅ 全部 20 关 | ✅ 全部 20 关 |
| 色彩冲突 (Color Clash) | ❌ 仅前 5 关 | ✅ 全部 20 关 |
| 统计数据 | ✅ 基础 | ✅ 详细趋势 |
| 未来模式 | ❌ | ✅ |

### MVP 不包含
- ❌ 无广告（所有用户 0 广告）
- ❌ 无订阅
- ❌ 无消耗品内购
- ❌ 无社交/排行榜
- ❌ 无账户系统

---

## 八、分阶段实施方案

### Phase 0 — 环境初始化（~0.5 天）

| # | 步骤 | 产出 |
|---|------|------|
| 0.1 | `flutter create attention_game` | 基础 Flutter 项目 |
| 0.2 | 配置 pubspec.yaml（全部依赖） | 依赖安装完成 |
| 0.3 | 配置 analysis_options.yaml | lint 规则 |
| 0.4 | 创建完整目录结构 | 空文件夹就绪 |
| 0.5 | 配置 assets（占位音效/字体） | 资源目录 |
| 0.6 | main.dart 初始化（Hive + ProviderScope） | App 入口 |

### Phase 1 — 核心架构（~1 天）

| # | 步骤 | 文件 |
|---|------|------|
| 1.1 | GameMode enum + 元数据 | `models/game_mode.dart` |
| 1.2 | LevelData + PlayerProgress + HiveAdapter | `models/level_data.dart`, `models/player_progress.dart` |
| 1.3 | StorageService 封装 | `core/storage_service.dart` |
| 1.4 | ProgressProvider (Riverpod Notifier) | `providers/progress_provider.dart` |
| 1.5 | SettingsProvider | `providers/settings_provider.dart` |
| 1.6 | AppTheme（ThemeData+Colors） | `core/theme.dart`, `core/constants.dart` |
| 1.7 | GoRouter 路由配置 | `app.dart` |
| 1.8 | 占位 Screen（Home/LevelSelect/Store/Settings） | `screens/*.dart` |

### Phase 2 — Quick Tap 游戏模式（~1.5 天）

| # | 步骤 | 文件 |
|---|------|------|
| 2.1 | BaseGame 基类（计时/计分/暂停/结果） | `game/base_game.dart` |
| 2.2 | GeometricNode 组件 | `game/components/geometric_node.dart` |
| 2.3 | TargetShape 组件（点击检测+存活计时） | `game/quick_tap/target_shape.dart` |
| 2.4 | QuickTapGame（生成/难度/循环） | `game/quick_tap/quick_tap_game.dart` |
| 2.5 | GameShell（Flutter ↔ Flame 桥接） | `game/game_shell.dart` |
| 2.6 | GameScreen（含暂停/分数 HUD） | `screens/game_screen.dart` |
| 2.7 | ResultScreen（星级+分数+操作） | `screens/result_screen.dart` |
| 2.8 | ParticleEmitter | `game/components/particle_emitter.dart` |
| 2.9 | ShakeEffect | `game/components/shake_effect.dart` |
| **验证** | Quick Tap 20 关完整可玩 | 手动测试 |

### Phase 3 — Color Clash 游戏模式（~1.5 天）

| # | 步骤 | 文件 |
|---|------|------|
| 3.1 | ColorWord 组件（Stroop 刺激） | `game/color_clash/color_word.dart` |
| 3.2 | 颜色按钮行（底部响应式布局） | `game/color_clash/color_clash_game.dart` |
| 3.3 | ColorClashGame（题目生成+冲突逻辑+计分） | `game/color_clash/color_clash_game.dart` |
| 3.4 | 与 GameShell 集成 | 复用 Phase 2 |
| 3.5 | 难度参数映射 | `core/constants.dart` |
| **验证** | Color Clash 20 关完整可玩 | 手动测试 |

### Phase 4 — UI 打磨与流程贯通（~1 天）

| # | 步骤 | 文件 |
|---|------|------|
| 4.1 | HomeScreen：模式网格+进度概览 | `screens/home_screen.dart` |
| 4.2 | LevelSelectScreen：关卡选择（星/锁） | `screens/level_select_screen.dart` |
| 4.3 | StarRating 组件 | `widgets/star_rating.dart` |
| 4.4 | LevelCard / ModeCard | `widgets/level_card.dart`, `widgets/mode_card.dart` |
| 4.5 | GradientButton | `widgets/gradient_button.dart` |
| 4.6 | AnimatedCounter | `widgets/animated_counter.dart` |
| 4.7 | 页面过渡动画 | `app.dart` 路由配置 |
| 4.8 | 响应式适配（小屏/大屏） | 各 Screen |
| **验证** | 完整用户流程可跑通 | 主页→选关→游戏→结算→选关→... |

### Phase 5 — 精细打磨（~1 天）

| # | 步骤 |
|---|------|
| 5.1 | 粒子效果优化（正确/错误/通关 三种粒子）|
| 5.2 | 音效集成（全部 6+ 音效 + 播放时机）|
| 5.3 | Haptic 反馈（iOS HapticFeedback + Android Vibrator）|
| 5.4 | 浮动分数动画 |
| 5.5 | 连击文字提示弹窗 |
| 5.6 | 游戏暂停菜单（继续/重开/退出）|
| 5.7 | 背景细微动画（不干扰游戏） |
| **验证** | 感官体验闭环 |

### Phase 6 — 商业化与发布准备（~1 天）

| # | 步骤 | 说明 |
|---|------|------|
| 6.1 | IapProvider（in_app_purchase 封装） | Mock 模式先开发 |
| 6.2 | StoreScreen（IAP 产品展示） | 含恢复购买按钮 |
| 6.3 | 付费锁定逻辑 | 免费：QuickTap 全开 + ColorClash 仅5关 |
| 6.4 | App Icon + 启动屏 | 极简几何风图标 |
| 6.5 | iOS Xcode 配置 | Bundle ID / 能力 / Info.plist |
| 6.6 | Android Gradle 配置 | package / 权限 / 打包 |
| 6.7 | 全面回归测试 | 7 项验收标准 |

---

## 九、关键设计决策记录

| 决策 | 选项 | 选择理由 |
|------|------|---------|
| 状态管理 | Riverpod vs Provider | Riverpod 编译期安全检查，无 Context 依赖 |
| 游戏内 UI | Flutter 包裹 vs 纯 Flame | 按钮/菜单使用 Flutter Widget 更高效，Flame 只做游戏渲染 |
| 难度系统 | 固定参数 vs 完全自适应 | 固定为主+动态微调：关卡有基准难度，但根据当次表现做 ±10% 微调 |
| 存储引擎 | Hive vs SharedPrefs | Hive 支持复杂对象，TypeAdapter 高性能序列化 |
| 计分对比 | 绝对分 vs 相对分 | 绝对分数（可对比）+ 星级评价（相对阈值，不受绝对数值影响）|
| 首屏引导 | 无教学 vs 交互式教学 | 第一次玩 Quick Tap 时，用半透明提示指示"点击出现的图形"，3 秒后消失 |

---

## 十、风险评估与缓解

| 风险 | 可能性 | 影响 | 缓解方案 |
|------|--------|------|---------|
| Flame 版本兼容性问题 | 中 | 高 | 锁定 pubspec.yaml 版本号，提前测试 |
| IAP 沙箱审核延迟 | 高 | 中 | Mock IAP 模式开发，真机验证集中处理 |
| 内存/粒子性能 | 低 | 高 | 粒子数量上限 50，超出回收 |
| Stroop 中文认知效果 | 低 | 中 | 颜色词使用高对比度纯色，字体加粗 |
| 首日留存率低 | 中 | 中 | 首次体验 < 10 秒进入游戏，前 3 关降速 |

---

## 十一、MVP 验收标准

1. ✅ **2 个游戏模式**，各 20 关完整可玩
2. ✅ **3 星评价系统**：逻辑正确，关卡解锁正常
3. ✅ **本地持久化**：进度在 App 重启后保持
4. ✅ **帧率稳定**：中端设备 ≥ 55fps
5. ✅ **IAP 流程**：购买/恢复/锁定/解锁 完整
6. ✅ **首次体验**：安装打开 → 第一次点击 ≤ 10 秒
7. ✅ **零崩溃**：模拟 200 次游戏会话无 crash

---

## 十二、实施顺序（总览）

```
Phase 0 ──→ Phase 1 ──→ Phase 2 ──→ Phase 3 ──→ Phase 4 ──→ Phase 5 ──→ Phase 6
 0.5天       1天         1.5天       1.5天       1天         1天         1天
                                                                               
 初始化      架构搭建     Quick Tap   Color Clash UI 贯通      打磨        商业化
                                                                               
                                  ←—— MVP 核心可玩 ——→      ←—— 精细 ——→ ←—— 发布
```

**预期总工期：约 6-7 天（单人全栈）**

---

## 十三、下一步行动

当本计划获得批准后（通过 `exit_plan_mode`），将按以下顺序启动实施：

1. 执行 Phase 0：`flutter create` + 依赖安装 + 目录结构
2. 执行 Phase 1：定义数据模型 + 存储服务 + 状态管理 + 路由
3. 执行 Phase 2：实现 Quick Tap 游戏模式（首个可玩游戏）
4. 执行 Phase 3：实现 Color Clash 游戏模式
5. 执行 Phase 4：UI 屏幕全面构建与流程贯通
6. 执行 Phase 5：音频/粒子/触觉反馈精细打磨
7. 执行 Phase 6：IAP 集成 + 双平台发布配置
