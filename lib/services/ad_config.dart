/// AdMob 广告位集中配置。
///
/// ## 使用方式
///
/// 1. 在 AdMob 后台添加你的 App，获取 App ID。
/// 2. 将 App ID 填入 [androidAppId] 和 [iosAppId]。
/// 3. 在 AdMob 后台创建广告单元，获取 Ad Unit ID。
/// 4. 将 Ad Unit ID 填入下方对应字段。
///
/// ## AdMob 控制台
///
/// 发布商 ID: pub-6426641989736114
/// URL: https://apps.admob.com
///
/// ## 测试阶段
///
/// 测试时请使用 Google 提供的测试 ID：
/// - Banner: ca-app-pub-3940256099942544/6300978111
/// - Interstitial: ca-app-pub-3940256099942544/1033173712
/// - Rewarded: ca-app-pub-3940256099942544/5224354917
///
/// 真实 ID 上架前替换即可。
class AdConfig {
  AdConfig._();

  /// Whether to use Google test ad units instead of production.
  /// Set false for release builds or when AdMob account has live traffic.
  static const bool useTestAds = true;

  // ──────────────────────────────────────────────
  // App ID（平台级）
  // ──────────────────────────────────────────────
  static const String androidAppId = 'ca-app-pub-6426641989736114~6337347633';
  static const String iosAppId = 'ca-app-pub-6426641989736114~6337347633';

  // ──────────────────────────────────────────────
  // Banner 广告位
  // ──────────────────────────────────────────────
  /// 游戏内底部 banner
  static String get bannerGame => useTestAds
      ? 'ca-app-pub-3940256099942544/6300978111'
      : 'ca-app-pub-6426641989736114/8974846198';

  // ──────────────────────────────────────────────
  // 插页广告位（Interstitial）
  // ──────────────────────────────────────────────
  /// 每3局游戏后展示
  static String get interstitialGame => useTestAds
      ? 'ca-app-pub-3940256099942544/1033173712'
      : 'ca-app-pub-6426641989736114/9098969272';

  // ──────────────────────────────────────────────
  // 激励广告位（Rewarded）
  // ──────────────────────────────────────────────
  /// 看广告解除冻结
  static String get rewardedFreeze => useTestAds
      ? 'ca-app-pub-3940256099942544/5224354917'
      : 'ca-app-pub-6426641989736114/1096356175';

  /// 看广告解锁关卡
  static String get rewardedUnlockLevels => useTestAds
      ? 'ca-app-pub-3940256099942544/5224354917'
      : 'ca-app-pub-6426641989736114/1096356175';
}
