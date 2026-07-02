import 'package:flutter/material.dart';

/// Result of a rewarded ad
enum AdRewardResult { completed, skipped, failed }

/// Abstract ad service. Implementations:
/// - NoOpAdService (default, no ads shown)
/// - GoogleAdMobService (Google AdMob, overseas)
/// - PangleAdService (穿山甲, China mainland)
abstract class AdService {
  /// Initialize the ad SDK. Returns true on success.
  /// Must be called before any show* method.
  Future<bool> initialize();

  /// Show a rewarded video ad. User gets reward only on [completed].
  Future<AdRewardResult> showRewarded({
    required String adUnitId,
    required VoidCallback onReward,
  });

  /// Show an interstitial ad (non-rewarded, between levels).
  Future<void> showInterstitial({required String adUnitId});

  /// Show a splash interstitial at startup. Calls [onComplete] when the ad
  /// is dismissed, fails, or times out (3s safety timeout).
  Future<void> showSplashInterstitial({
    required String adUnitId,
    required VoidCallback onComplete,
  });

  /// Build a banner ad Widget. The returned widget manages its own lifecycle.
  /// Returns SizedBox.shrink() when banner ads are not supported.
  Widget buildBannerAd({required String adUnitId});

  /// True if a rewarded ad is ready to show
  bool get isRewardedReady;

  /// Dispose all ads
  void dispose();
}

/// No-op implementation: simulates a timed ad in debug mode.
/// Shows a 3s countdown, auto-completes if user waits, returns
/// [skipped] if the overlay is dismissed early.
/// In release mode returns [AdRewardResult.skipped] (ad SDK not integrated).
class NoOpAdService implements AdService {
  @override
  Future<bool> initialize() async {
    debugPrint('AdService: no-op initialize');
    return true;
  }

  @override
  Future<AdRewardResult> showRewarded({
    required String adUnitId,
    required VoidCallback onReward,
  }) async {
    final ctx = AdServiceManager._navigatorKey?.currentContext;
    if (ctx != null) {
      final result = await showDialog<AdRewardResult>(
        context: ctx,
        barrierDismissible: false,
        builder: (ctx) => _MockAdDialog(),
      );
      if (result != AdRewardResult.completed) {
        return AdRewardResult.skipped;
      }
      onReward();
      return AdRewardResult.completed;
    }
    debugPrint('AdService: no-op rewarded ad (no context)');
    return AdRewardResult.skipped;
  }

  @override
  Future<void> showInterstitial({required String adUnitId}) async {
    debugPrint('AdService: no-op interstitial ad');
  }

  @override
  Future<void> showSplashInterstitial({
    required String adUnitId,
    required VoidCallback onComplete,
  }) async {
    debugPrint('AdService: no-op splash interstitial');
    onComplete();
  }

  @override
  bool get isRewardedReady => false;

  @override
  Widget buildBannerAd({required String adUnitId}) {
    return const SizedBox.shrink();
  }

  @override
  void dispose() {}
}

/// Mock ad overlay — 3s countdown, auto-completes when timer finishes.
/// Tapping the close button or dismissing returns [skipped].
class _MockAdDialog extends StatefulWidget {
  @override
  State<_MockAdDialog> createState() => _MockAdDialogState();
}

class _MockAdDialogState extends State<_MockAdDialog>
    with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(vsync: this, duration: const Duration(seconds: 3));
    _ctrl.addListener(() => setState(() {}));
    _ctrl.addStatusListener((s) {
      if (s == AnimationStatus.completed && context.mounted) {
        Navigator.of(context).pop(AdRewardResult.completed);
      }
    });
    _ctrl.forward();
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: true,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) Navigator.of(context).pop(AdRewardResult.skipped);
      },
      child: AlertDialog(
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Align(
              alignment: Alignment.topRight,
              child: GestureDetector(
                onTap: () => Navigator.of(context).pop(AdRewardResult.skipped),
                child: Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Colors.grey.shade200,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: const Icon(Icons.close, size: 20, color: Colors.black54),
                ),
              ),
            ),
            const Text('🎬', style: TextStyle(fontSize: 40)),
            const SizedBox(height: 12),
            const Text('观看激励广告...'),
            const SizedBox(height: 16),
            SizedBox(
              width: 200,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: LinearProgressIndicator(
                  value: _ctrl.value,
                  minHeight: 6,
                  backgroundColor: Colors.grey.shade200,
                ),
              ),
            ),
            const SizedBox(height: 8),
            Text('${3 - (_ctrl.value * 3).toInt()}s',
                style: const TextStyle(fontSize: 12, color: Colors.grey)),
            const SizedBox(height: 8),
            TextButton(
              onPressed: () => Navigator.of(context).pop(AdRewardResult.skipped),
              child: const Text('跳过广告', style: TextStyle(color: Colors.grey)),
            ),
          ],
        ),
      ),
    );
  }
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

  /// Root navigator key for showing dialogs from non-widget contexts.
  static GlobalKey<NavigatorState>? get navigatorKey => _navigatorKey;

  static void init(AdService service) {
    _instance = service;
    debugPrint('AdService: initialized with ${service.runtimeType}');
  }
}
