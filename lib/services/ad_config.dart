import 'dart:io' show Platform;
import 'ad_config_android.dart' show AdConfigAndroid;
import 'ad_config_ios.dart' show AdConfigIos;

/// 广告位配置入口。
///
/// 运行时根据平台自动委托到：
/// - [AdConfigAndroid]（Android 独立管理）
/// - [AdConfigIos]（iOS 独立管理）
///
/// 各平台请修改各自的独立文件，互不影响。
class AdConfig {
  AdConfig._();

  static bool get _isAndroid => Platform.operatingSystem == 'android';

  /// AdMob App ID — 各平台独立。
  static String get admobAppId =>
      _isAndroid ? AdConfigAndroid.admobAppId : AdConfigIos.admobAppId;

  // ── 广告单元 ID（运行时按平台委托）──

  static String get bannerGame =>
      _isAndroid ? AdConfigAndroid.bannerGame : AdConfigIos.bannerGame;

  static String get interstitialGame =>
      _isAndroid ? AdConfigAndroid.interstitialGame : AdConfigIos.interstitialGame;

  static String get rewardedFreeze =>
      _isAndroid ? AdConfigAndroid.rewardedFreeze : AdConfigIos.rewardedFreeze;

  static String get rewardedUnlockLevels =>
      _isAndroid ? AdConfigAndroid.rewardedUnlockLevels : AdConfigIos.rewardedUnlockLevels;

  static String get splashInterstitial =>
      _isAndroid ? AdConfigAndroid.splashInterstitial : AdConfigIos.splashInterstitial;

  // ── Pangle（穿山甲）— 各平台独立预留 ──

  static bool get useTestAds => _isAndroid
      ? AdConfigAndroid.useTestAds
      : AdConfigIos.useTestAds;
  static String get pangleAppId => _isAndroid
      ? AdConfigAndroid.pangleAppId
      : AdConfigIos.pangleAppId;
  static String get pangleRewarded => _isAndroid
      ? AdConfigAndroid.pangleRewarded
      : AdConfigIos.pangleRewarded;
  static String get pangleInterstitial => _isAndroid
      ? AdConfigAndroid.pangleInterstitial
      : AdConfigIos.pangleInterstitial;
  static String get pangleBanner => _isAndroid
      ? AdConfigAndroid.pangleBanner
      : AdConfigIos.pangleBanner;
}
