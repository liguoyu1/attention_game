import 'package:flutter/foundation.dart';

/// Result of a rewarded ad
enum AdRewardResult { completed, skipped, failed }

/// Abstract ad service. Implementations:
/// - NoOpAdService (default, no ads shown)
/// - GoogleAdMobService (requires google_mobile_ads package)
abstract class AdService {
  /// Show a rewarded video ad. User gets reward only on [completed].
  Future<AdRewardResult> showRewarded({
    required String adUnitId,
    required VoidCallback onReward,
  });

  /// Show an interstitial ad (non-rewarded, between levels).
  Future<void> showInterstitial({required String adUnitId});

  /// True if a rewarded ad is ready to show
  bool get isRewardedReady;

  /// Dispose all ads
  void dispose();
}

/// No-op implementation: simulates a completed ad in debug mode.
/// Returns [AdRewardResult.completed] in debug mode so dev/test flows work.
/// In release mode returns [AdRewardResult.skipped] (ad SDK not integrated).
/// Used when ad SDK is not integrated yet.
class NoOpAdService implements AdService {
  @override
  Future<AdRewardResult> showRewarded({
    required String adUnitId,
    required VoidCallback onReward,
  }) async {
    if (kDebugMode) {
      debugPrint('AdService: debug mode — simulating completed rewarded ad');
      onReward();
      return AdRewardResult.completed;
    }
    debugPrint('AdService: no-op rewarded ad');
    return AdRewardResult.skipped;
  }

  @override
  Future<void> showInterstitial({required String adUnitId}) async {
    debugPrint('AdService: no-op interstitial ad');
  }

  @override
  bool get isRewardedReady => false;

  @override
  void dispose() {}
}

/// Singleton accessor (can be swapped at app startup)
class AdServiceManager {
  static AdService _instance = NoOpAdService();

  static AdService get instance => _instance;

  static void init(AdService service) {
    _instance = service;
    debugPrint('AdService: initialized with ${service.runtimeType}');
  }
}
