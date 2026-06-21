import 'dart:async';
import 'package:flutter/material.dart';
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
    if (_rewardedAd == null) {
      debugPrint('AdMob: no rewarded ad ready, waiting for load...');
      _loadRewarded();
      for (int i = 0; i < 30; i++) {
        await Future.delayed(const Duration(milliseconds: 500));
        if (_rewardedAd != null) break;
      }
    }

    // 先弹出确认弹窗，用户可选择退出
    final ctx = AdServiceManager.navigatorKey?.currentContext;
    if (ctx != null) {
      final shouldProceed = await showDialog<bool>(
        context: ctx,
        barrierDismissible: true,
        builder: (ctx) => AlertDialog(
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('🎬', style: TextStyle(fontSize: 40)),
              SizedBox(height: 12),
              Text('观看激励广告可获得奖励', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
              SizedBox(height: 4),
              Text('完整看完即可获得奖励，中途退出无奖励', style: TextStyle(fontSize: 13, color: Colors.grey.shade600)),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(false),
              child: Text('✕ 不看', style: TextStyle(color: Colors.grey.shade600)),
            ),
            FilledButton(
              onPressed: () => Navigator.of(ctx).pop(true),
              child: Text('开始观看'),
            ),
          ],
        ),
      );
      if (shouldProceed != true) return AdRewardResult.skipped;
    }

    final ad = _rewardedAd;
    if (ad == null) {
      debugPrint('AdMob: no ad available, returning failed');
      return AdRewardResult.failed;
    }

    final completer = Completer<AdRewardResult>();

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

    // 30s timeout, bail as skipped
    return completer.future.timeout(
      const Duration(seconds: 30),
      onTimeout: () {
        debugPrint('AdMob: rewarded ad timeout (30s) treating as skipped');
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
