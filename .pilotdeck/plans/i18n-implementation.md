# i18n 实现计划 — Attention Forge

## 为什么

170+ 市场，当前零 i18n。全部 UI 字符串硬编码中文。阻碍全球发布。第一性原则：语言是核心 UX，不是功能。

## 语言策略

| 角色 | 语言 | 说明 |
|------|------|------|
| **源语言（source locale）** | `zh`（中文简体） | 当前代码即中文，ARB 源从代码提取 |
| **默认 locale** | `zh` | 用户未设置语言时显示中文 |
| **fallback locale** | `zh` | 任何语言缺失翻译 → 降级中文，不显示英文 |
| **目标语言 1** | `en`（英文） | 全球通用 |
| **目标语言 2** | `ja`（日文） | 东亚市场 |
| **目标语言 3** | `ko`（韩文） | 东亚市场 |

`localeResolutionCallback`: 优先匹配系统语言 → 匹配失败回退 `zh`。

## 当前状态

- **Widget 层**（screens/widgets）: ~120 条硬编码中文，通过 `Text()` / `AppBar` / `snackBar`
- **Canvas 层**（游戏引擎）: ~25 条硬编码中文，通过 `TextPainter` 在 `render()` 中绘制
- **Data 层**（`GameMode`, `GameVariant`）: 方法返回中文字符串（`displayName`, `description`）
- **基础设施**: 零 — 无 `flutter_localizations`、无 ARB、无 locale 配置

## 架构：双层本地化

| 层 | 技术 | 方式 |
|-------|------|------|
| Widget | Flutter gen-l10n + `AppLocalizations.of(context)` | 标准 ARB → 编译生成 Dart 代码 |
| Canvas | `GameStrings` 纯 Dart 类，通过 GameShell 注入 | GameShell 读取 `AppLocalizations` → 构建 `GameStrings` → 传给游戏引擎 |

### Canvas 为什么需要特殊处理

游戏引擎用 `TextPainter` 在原生 `Canvas` 上绘制，没有 `BuildContext`，没有 Widget 树。无法使用 `AppLocalizations.of(context)`。所以在 GameShell 边界处翻译好再注入。

## 阶段：4 步走

### Phase 1 — 基础设施（15 分钟配，10 分钟改）

新建/修改的文件：

1. **`pubspec.yaml`**
   - dependencies 添加 `flutter_localizations: sdk: flutter`
   - dependencies 添加 `intl: ^0.20.2`
   - `flutter:` 节添加 `generate: true`

2. **`lib/l10n/app_zh.arb`** — 中文（**源语言**，所有现有字符串迁移至此）
   - ~170 个 key，覆盖所有屏幕 + 游戏文字
   - 只用基础 ICU 格式，不需要复杂复数

3. **`lib/l10n/app_en.arb`** — 英文（从中文翻译）
4. **`lib/l10n/app_ja.arb`** — 日文（从中文翻译）
5. **`lib/l10n/app_ko.arb`** — 韩文（从中文翻译）

6. **`lib/app.dart`** — `MaterialApp.router` 添加：
   ```dart
   localizationsDelegates: AppLocalizations.localizationsDelegates,
   supportedLocales: AppLocalizations.supportedLocales,
   localeResolutionCallback: (locale, supportedLocales) {
     // 首选精确匹配，fallback 到 zh（不是 en）
     if (locale == null) return const Locale('zh');
     for (final supported in supportedLocales) {
       if (supported.languageCode == locale.languageCode) {
         return supported;
       }
     }
     return const Locale('zh'); // 未匹配 → 中文
   },
   ```

### Phase 2 — Widget 层迁移（~100 处替换）

每处字符串替换为 `AppLocalizations.of(context)!.keyName`

**屏幕清单**：

| 文件 | 字符串数 | 复杂度 |
|------|---------|--------|
| `home_screen.dart` | ~15 | 低 |
| `level_select_screen.dart` | ~3 | 低 |
| `game_screen.dart` | ~2 | 低 |
| `result_screen.dart` | ~10 | 低 |
| `store_screen.dart` | ~15 | 低 |
| `settings_screen.dart` | ~15 | 低 |
| `tournament_screen.dart` | ~10 | 低 |
| `challenge_screen.dart` | ~5 | 低 |
| `challenge_detail_screen.dart` | ~5 | 低 |
| `profile_screen.dart` | ~5 | 低 |
| `science_screen.dart` | ~5 | 低 |
| `tutorial_screen.dart` | ~10 | 低 |
| `pro_screen.dart` | ~10 | 低 |
| `login_screen.dart` | ~8 | 低 |
| `training_screen.dart` | ~15 | 低 |
| `achievement_screen.dart` | ~10 | 低 |
| `models/game_mode.dart` | ~15（displayName/description） | 中（enum getter + l10n 双兼容） |
| `models/game_variant.dart` | ~20（variant 描述） | 中 |
| `models/achievement.dart` | ~15 | 低 |

**替换模式**：
```dart
// 改前
Text('关卡通过！')

// 改后
Text(AppLocalizations.of(context)!.levelPassed)
```

**特殊处理**：`GameMode.displayName` / `description` 这类枚举 getter 当前被多处引用。方案：保留 getter 作为快捷访问，内部调用 `AppLocalizations` 静态方法。

### Phase 3 — Canvas 游戏层迁移（~25 字符串）

新建 **`lib/game/game_strings.dart`**：

```dart
class GameStrings {
  // Quick Tap
  final String combo;
  
  // Color Clash
  final String tapColor;
  
  // Dual N-Back  
  final String positionMatch;
  final String letterMatch;
  final String hintMatchPrevious;
  final String trialProgress;
  
  // Visual Search
  final String findDifferentOne;
  
  // Focus Track
  final String tapWhenDotChanges;
  
  // 共享
  final String hits;
  final String misses;
  final String falseAlarms;
  final String score;
}
```

**在 `game_shell.dart` 中**：用 `AppLocalizations` 构建 `GameStrings`：
```dart
final strings = GameStrings(
  positionMatch: AppLocalizations.of(context)!.positionMatch,
  letterMatch: AppLocalizations.of(context)!.letterMatch,
  ...
);
game.setGameStrings(strings);
```

**在每个游戏引擎中**：添加 `setGameStrings(GameStrings s)` → 存储 → 在 `render()` 中使用。

### Phase 4 — 测试

1. **`test/l10n/app_localizations_test.dart`**：
   - 加载每个 locale，验证全部 key 非空
   - 验证无缺失翻译

2. **`test/game/game_strings_test.dart`**：
   - 为 zh/en/ja/ko 创建 `GameStrings`
   - 验证所有字段非空

3. **`test/widget_screens/l10n_smoke_test.dart`**：
   - 用 en/zh locale pump 每个关键屏幕
   - 验证无 `Localization.of` 报错

## 文件变更统计

| 操作 | 数量 |
|------|------|
| **新建** ARB 文件 | 4 |
| **新建** `game_strings.dart` | 1 |
| **新建** i18n 测试 | 2 |
| **修改** `pubspec.yaml` | 1 |
| **修改** `app.dart` | 1 |
| **修改** widget 文件 | ~18 |
| **修改** 游戏引擎 | ~5 |
| **总计影响文件** | ~32 |

## 执行顺序

1. Phase 1 + 2 一次做完（基础设施 + 屏幕迁移）
2. `flutter analyze` 零错误
3. 人工验证每个屏幕中/英文正确渲染
4. Phase 3（Canvas 层迁移）第二次做
5. 验证每个游戏引擎在各 locale 下文字正确
6. Phase 4（测试）收尾

## 风险

- **ARB 维护成本**：~170 个 key。每加一种语言就多一个完整文件。4 种语言可接受。
- **Canvas 文字排版**：中日韩字符可能需不同字号。缓解：用同一 TextStyle，系统字体对 CJK 支持良好。
- **`GameVariant.displayName` 兼容性**：保留 getter 作为快捷访问，在实现中改用 l10n key。
