/// Android 广告位独立配置。
///
/// iOS 请勿修改此文件，反之亦然。
class AdConfigAndroid {
  AdConfigAndroid._();

  static const bool useTestAds = false;

  // ── App ID ──
  static const String admobAppId = 'ca-app-pub-6426641989736114~2455938213';
  static const String pangleAppId = '123456789';

  // ── 测试 ID ──
  static const _testBanner = 'ca-app-pub-3940256099942544/6300978111';
  static const _testInterstitial = 'ca-app-pub-3940256099942544/1033173712';
  static const _testRewarded = 'ca-app-pub-3940256099942544/5224354917';

  // ── AdMob 正式 ID ──
  static const _prodBanner = 'ca-app-pub-6426641989736114/1167328736';
  static const _prodInterstitial = 'ca-app-pub-6426641989736114/2368308306';
  static const _prodRewarded = 'ca-app-pub-6426641989736114/1327110831';
  static const _prodSplash = 'ca-app-pub-6426641989736114/1761305233';

  // ── Pangle（穿山甲）— 测试 ID ──
  static const String pangleRewarded = '90000000';
  static const String pangleInterstitial = '90000000';
  static const String pangleBanner = '90000000';

  // ── 公开 Getter ──
  static String get bannerGame => useTestAds ? _testBanner : _prodBanner;
  static String get interstitialGame => useTestAds ? _testInterstitial : _prodInterstitial;
  static String get rewardedFreeze => useTestAds ? _testRewarded : _prodRewarded;
  static String get rewardedUnlockLevels => useTestAds ? _testRewarded : _prodRewarded;
  static String get splashInterstitial => useTestAds ? _testInterstitial : _prodSplash;
}
