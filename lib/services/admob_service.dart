import 'dart:async';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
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
    required this.rewardedAdUnitId,
    required this.interstitialAdUnitId,
  });

  static const _attChannel = MethodChannel('app.attentionforge.att');

  @override
  Future<bool> initialize() async {
    try {
      // 请求 ATT 权限（iOS），等待用户响应后再初始化 AdMob
      try {
        final status = await _attChannel.invokeMethod<int>('requestTrackingAuthorization');
        debugPrint('AdMob: ATT status=$status');
      } catch (e) {
        debugPrint('AdMob: ATT channel call failed: $e');
      }

      final status = await MobileAds.instance.initialize();
      debugPrint('AdMob: initialized: ${status.adapterStatuses}');
    } catch (e, st) {
      debugPrint('AdMob: init failed: $e\n$st');
      return false;
    }
    _loadRewarded();
    _loadInterstitial();
    return true;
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

    final ad = _rewardedAd;
    if (ad == null) {
      debugPrint('AdMob: no ad available, skipping');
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

  // ─── Splash Interstitial ─────────────────────────────────

  @override
  Future<void> showSplashInterstitial({
    required String adUnitId,
    required VoidCallback onComplete,
  }) async {
    AppOpenAd? ad;
    AppOpenAd.load(
      adUnitId: adUnitId,
      request: const AdRequest(),
      adLoadCallback: AppOpenAdLoadCallback(
        onAdLoaded: (loadedAd) {
          ad = loadedAd;
          loadedAd.fullScreenContentCallback = FullScreenContentCallback(
            onAdDismissedFullScreenContent: (_) {
              ad?.dispose();
              ad = null;
              onComplete();
            },
            onAdFailedToShowFullScreenContent: (_, error) {
              debugPrint('AdMob: app open ad failed to show: $error');
              ad?.dispose();
              ad = null;
              onComplete();
            },
          );
          loadedAd.show();
        },
        onAdFailedToLoad: (error) {
          debugPrint('AdMob: app open ad failed to load: $error');
          onComplete();
        },
      ),
    );
    Future.delayed(const Duration(seconds: 3), () {
      ad?.dispose();
      onComplete();
    });
  }

  // ─── Banner Ad ──────────────────────────────────────────

  @override
  Widget buildBannerAd({required String adUnitId}) {
    return _AdMobBannerWidget(adUnitId: adUnitId);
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

/// Internal banner ad widget for Google AdMob.
/// Loads a [BannerAd] on init and displays an [AdWidget] when ready.
class _AdMobBannerWidget extends StatefulWidget {
  final String adUnitId;
  const _AdMobBannerWidget({required this.adUnitId});

  @override
  State<_AdMobBannerWidget> createState() => _AdMobBannerWidgetState();
}

class _AdMobBannerWidgetState extends State<_AdMobBannerWidget> {
  BannerAd? _bannerAd;
  bool _isLoaded = false;

  @override
  void initState() {
    super.initState();
    _createBannerAd();
  }

  void _createBannerAd() {
    _bannerAd?.dispose();
    _bannerAd = BannerAd(
      adUnitId: widget.adUnitId,
      size: AdSize.largeBanner,
      request: const AdRequest(),
      listener: BannerAdListener(
        onAdLoaded: (_) {
          if (mounted) setState(() => _isLoaded = true);
        },
        onAdFailedToLoad: (ad, error) {
          ad.dispose();
          debugPrint('AdMob: banner ad failed to load: $error');
        },
      ),
    );
    _bannerAd!.load();
  }

  @override
  void dispose() {
    _bannerAd?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!_isLoaded || _bannerAd == null) return const SizedBox(height: 120);
    return SizedBox(
      width: double.infinity,
      height: _bannerAd!.size.height.toDouble(),
      child: AdWidget(ad: _bannerAd!),
    );
  }
}
