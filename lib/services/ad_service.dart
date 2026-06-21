import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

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

/// No-op implementation: shows a mock dialog in debug mode.
/// In release mode returns [AdRewardResult.skipped] (ad SDK not integrated).
class NoOpAdService implements AdService {
  @override
  Future<AdRewardResult> showRewarded({
    required String adUnitId,
    required VoidCallback onReward,
  }) async {
    if (kDebugMode) {
      // Show a mock ad dialog so dev can test both paths
      final ctx = AdServiceManager._navigatorKey?.currentContext;
      if (ctx != null) {
        final result = await showDialog<AdRewardResult>(
          context: ctx,
          barrierDismissible: false,
          builder: (_) => AlertDialog(
            title: const Text('🧪 模拟激励广告'),
            content: const Text('选择操作来模拟广告结果'),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(ctx).pop(AdRewardResult.skipped),
                child: const Text('跳过 (不给奖励)'),
              ),
              FilledButton(
                onPressed: () => Navigator.of(ctx).pop(AdRewardResult.completed),
                child: const Text('完整看完 (给奖励)'),
              ),
            ],
          ),
        );
        if (result == AdRewardResult.completed) {
          onReward();
          return AdRewardResult.completed;
        }
        return AdRewardResult.skipped;
      }
      // Fallback: auto-complete if no context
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

  static GlobalKey<NavigatorState>? _navigatorKey;

  /// Must be called during app initialization (e.g. in main.dart) to
  /// register the root navigator key for debug-mode mock ad dialogs.
  static void registerNavigatorKey(GlobalKey<NavigatorState> key) {
    _navigatorKey = key;
  }

  static void init(AdService service) {
    _instance = service;
    debugPrint('AdService: initialized with ${service.runtimeType}');
  }
}
