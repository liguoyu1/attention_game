import 'dart:async';
import 'package:flutter/widgets.dart';
import 'package:pangle_flutter/pangle_flutter.dart';
import 'ad_service.dart';
import 'ad_config.dart';

/// Pangle (穿山甲) ad service for China mainland.
///
/// API mirrors [GoogleAdMobService] so callers need zero changes —
/// [AdServiceManager.init] picks the right impl at startup.
class PangleAdService implements AdService {
  RewardedAd? _rewardedAd;
  FullscreenAd? _interstitialAd;
  bool _initialized = false;

  @override
  bool get isRewardedReady => _rewardedAd?.isLoaded ?? false;

  @override
  Future<bool> initialize() async {
    if (_initialized) return true;
    try {
      final result = await pangle.init(
        iOS: IOSConfig(appId: AdConfig.pangleAppId),
        android: AndroidConfig(
          appId: AdConfig.pangleAppId,
          debug: AdConfig.useTestAds,
        ),
      );
      if (!result.ok) {
        debugPrint('PangleAdService: init failed: ${result.code} ${result.message}');
        return false;
      }
      _initialized = true;
      debugPrint('PangleAdService: initialized');
      return true;
    } catch (e) {
      debugPrint('PangleAdService: init error: $e');
      return false;
    }
  }

  // ─── Rewarded (激励视频) ─────────────────────────────────

  Future<void> _loadRewarded() async {
    try {
      _rewardedAd = await RewardedAd.load(slotId: AdConfig.pangleRewarded);
      debugPrint('PangleAdService: rewarded loaded');
    } on AdLoadException catch (e) {
      debugPrint('PangleAdService: rewarded load failed: $e');
    }
  }

  @override
  Future<AdRewardResult> showRewarded({
    required String adUnitId,
    required VoidCallback onReward,
  }) async {
    if (!_initialized) return AdRewardResult.failed;

    if (_rewardedAd?.isLoaded != true) {
      await _loadRewarded();
      if (_rewardedAd?.isLoaded != true) {
        debugPrint('PangleAdService: no rewarded ad, skipping');
        return AdRewardResult.failed;
      }
    }

    final completer = Completer<AdRewardResult>();

    try {
      final ad = _rewardedAd!;
      _rewardedAd = null;

      ad.show(onEvent: (event) {
        switch (event) {
          case AdRewardEvent(:final verified):
            if (verified) {
              onReward();
              if (!completer.isCompleted) {
                completer.complete(AdRewardResult.completed);
              }
            }
          case AdClosedEvent():
            if (!completer.isCompleted) {
              completer.complete(AdRewardResult.skipped);
            }
          case AdErrorEvent():
            if (!completer.isCompleted) {
              completer.complete(AdRewardResult.failed);
            }
          default:
            break;
        }
      });
      _loadRewarded();

      final result = await completer.future.timeout(
        const Duration(seconds: 30),
        onTimeout: () {
          debugPrint('PangleAdService: rewarded timeout');
          return AdRewardResult.skipped;
        },
      );
      return result;
    } catch (e) {
      debugPrint('PangleAdService: rewarded show failed: $e');
      _loadRewarded();
      return AdRewardResult.failed;
    }
  }

  // ─── Interstitial (插屏) ─────────────────────────────────

  Future<void> _loadInterstitial() async {
    try {
      _interstitialAd = await FullscreenAd.load(slotId: AdConfig.pangleInterstitial);
      debugPrint('PangleAdService: interstitial loaded');
    } on AdLoadException catch (e) {
      debugPrint('PangleAdService: interstitial load failed: $e');
    }
  }

  @override
  Future<void> showInterstitial({required String adUnitId}) async {
    if (!_initialized) return;

    if (_interstitialAd?.isLoaded != true) {
      await _loadInterstitial();
      if (_interstitialAd?.isLoaded != true) return;
    }

    try {
      final ad = _interstitialAd!;
      _interstitialAd = null;
      ad.show();
      _loadInterstitial();
    } catch (e) {
      debugPrint('PangleAdService: interstitial show failed: $e');
      _interstitialAd = null;
    }
  }

  // ─── Splash Interstitial (启动插屏) ──────────────────────

  @override
  Future<void> showSplashInterstitial({
    required String adUnitId,
    required VoidCallback onComplete,
  }) async {
    if (!_initialized) { onComplete(); return; }

    FullscreenAd? ad;
    try {
      ad = await FullscreenAd.load(slotId: AdConfig.pangleInterstitial);
    } on AdLoadException catch (e) {
      debugPrint('PangleAdService: splash interstitial load failed: $e');
      onComplete();
      return;
    }

    if (!ad.isLoaded) {
      onComplete();
      return;
    }

    ad.show(onEvent: (event) {
      switch (event) {
        case AdClosedEvent():
          onComplete();
        case AdErrorEvent():
          debugPrint('PangleAdService: splash interstitial error');
          onComplete();
        default:
          break;
      }
    });

    Future.delayed(const Duration(seconds: 3), onComplete);
  }

  // ─── Banner Ad (横幅) ───────────────────────────────────

  @override
  Widget buildBannerAd({required String adUnitId}) {
    return BannerView(
      iOS: IOSBannerConfig(
        slotId: AdConfig.pangleBanner,
        expressSize: PangleExpressSize(width: 320, height: 50),
      ),
      android: AndroidBannerConfig(
        slotId: AdConfig.pangleBanner,
        expressSize: PangleExpressSize(width: 320, height: 50),
      ),
    );
  }

  // ─── Lifecycle ──────────────────────────────────────────

  @override
  void dispose() {
    // pangle_flutter manages disposal internally per-ad instance.
    _rewardedAd = null;
    _interstitialAd = null;
  }
}
