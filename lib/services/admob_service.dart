import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'ad_config.dart';
import 'ad_service.dart';

/// Google AdMob 广告服务实现。
///
/// Ad Unit ID 统一从 [AdConfig] 读取。
class GoogleAdMobService implements AdService {
  final String rewardedAdUnitId;
  final String interstitialAdUnitId;

  RewardedAd? _rewardedAd;
  InterstitialAd? _interstitialAd;
  bool _isLoadingRewarded = false;
  bool _isLoadingInterstitial = false;

  GoogleAdMobService({
    this.rewardedAdUnitId = AdConfig.rewardedFreeze,
    this.interstitialAdUnitId = AdConfig.interstitialGame,
  }) {
    _loadRewarded();
    _loadInterstitial();
  }

  // ─── Rewarded Ad ────────────────────────────────────────

  void _loadRewarded() {
    if (_isLoadingRewarded) return;
    _isLoadingRewarded = true;

    RewardedAd.load(
      adUnitId: rewardedAdUnitId,
      request: const AdRequest(),
      rewardedAdLoadCallback: RewardedAdLoadCallback(
        onAdLoaded: (ad) {
          _rewardedAd = ad;
          _isLoadingRewarded = false;
          debugPrint('AdMob: rewarded ad loaded');

          ad.fullScreenContentCallback = FullScreenContentCallback(
            onAdDismissedFullScreenContent: (ad) {
              _rewardedAd = null;
              _loadRewarded();
            },
            onAdFailedToShowFullScreenContent: (ad, error) {
              _rewardedAd = null;
              _loadRewarded();
              debugPrint('AdMob: rewarded failed to show: $error');
            },
          );
        },
        onAdFailedToLoad: (error) {
          _isLoadingRewarded = false;
          debugPrint('AdMob: rewarded failed to load: $error');
          Future.delayed(const Duration(seconds: 30), _loadRewarded);
        },
      ),
    );
  }

  @override
  Future<AdRewardResult> showRewarded({
    required String adUnitId,
    required VoidCallback onReward,
  }) async {
    final ad = _rewardedAd;
    if (ad == null) {
      debugPrint('AdMob: no rewarded ad ready, loading one...');
      _loadRewarded();
      return AdRewardResult.failed;
    }

    final completer = Completer<AdRewardResult>();

    // Set callbacks BEFORE show() to avoid race (user closing ad before override)
    ad.fullScreenContentCallback = FullScreenContentCallback(
      onAdDismissedFullScreenContent: (dismissedAd) {
        _rewardedAd = null;
        _loadRewarded();
        if (!completer.isCompleted) {
          completer.complete(AdRewardResult.skipped);
        }
      },
      onAdFailedToShowFullScreenContent: (failedAd, error) {
        _rewardedAd = null;
        _loadRewarded();
        if (!completer.isCompleted) {
          completer.complete(AdRewardResult.failed);
        }
      },
    );

    ad.show(
      onUserEarnedReward: (ad, reward) {
        debugPrint('AdMob: user earned reward: ${reward.amount} ${reward.type}');
        onReward();
        completer.complete(AdRewardResult.completed);
      },
    );

    // 1s timeout: 广告1s不返回则跳过，避免卡UI
    return completer.future.timeout(
      const Duration(seconds: 1),
      onTimeout: () {
        debugPrint('AdMob: rewarded ad timeout (1s) treating as skipped');
        _rewardedAd = null;
        _loadRewarded();
        return AdRewardResult.skipped;
      },
    );
  }

  @override
  bool get isRewardedReady => _rewardedAd != null;

  // ─── Interstitial Ad ─────────────────────────────────────

  void _loadInterstitial() {
    if (_isLoadingInterstitial) return;
    _isLoadingInterstitial = true;

    InterstitialAd.load(
      adUnitId: interstitialAdUnitId,
      request: const AdRequest(),
      adLoadCallback: InterstitialAdLoadCallback(
        onAdLoaded: (ad) {
          _interstitialAd = ad;
          _isLoadingInterstitial = false;
          debugPrint('AdMob: interstitial ad loaded');

          ad.fullScreenContentCallback = FullScreenContentCallback(
            onAdDismissedFullScreenContent: (ad) {
              _interstitialAd = null;
              _loadInterstitial();
            },
            onAdFailedToShowFullScreenContent: (ad, error) {
              _interstitialAd = null;
              _loadInterstitial();
              debugPrint('AdMob: interstitial failed to show: $error');
            },
          );
        },
        onAdFailedToLoad: (error) {
          _isLoadingInterstitial = false;
          debugPrint('AdMob: interstitial failed to load: $error');
          Future.delayed(const Duration(seconds: 30), _loadInterstitial);
        },
      ),
    );
  }

  @override
  Future<void> showInterstitial({required String adUnitId}) async {
    final ad = _interstitialAd;
    if (ad == null) {
      debugPrint('AdMob: no interstitial ad ready');
      _loadInterstitial();
      return;
    }
    ad.show();
  }

  // ─── Lifecycle ──────────────────────────────────────────

  @override
  void dispose() {
    _rewardedAd?.dispose();
    _interstitialAd?.dispose();
    _rewardedAd = null;
    _interstitialAd = null;
  }
}
