import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive/hive.dart';
import '../core/storage_service.dart';
import '../core/audio_manager.dart';
import '../services/ad_service.dart';
import '../services/admob_service.dart';
import '../services/ad_config.dart';
import '../services/notification_service.dart';
import '../services/analytics_service.dart';
import '../services/offline_queue.dart';
import '../services/api_client.dart';
import '../core/app_lifecycle.dart';

/// Box names used by providers that call [Hive.box] directly.
const _allHiveBoxes = [
  'settings', 'progress', 'history', 'daily', 'leaderboard',
  'streak', 'profile', 'profileHistory', 'assessment', 'ability_test',
  'debug_accounts', 'auth',
];

/// The very first widget Flutter paints — no GoRouter, no routing overhead.
///
/// Shows branded splash content immediately (matched to LaunchScreen).
/// Runs all app init in background. On completion, signals [AppLifecycle]
/// to swap from MaterialApp(home:) to MaterialApp.router(routerConfig:).
class SplashBody extends ConsumerStatefulWidget {
  const SplashBody({super.key});

  @override
  ConsumerState<SplashBody> createState() => _SplashBodyState();
}

class _SplashBodyState extends ConsumerState<SplashBody> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _initApp());
  }

  Future<void> _initApp() async {
    final startMs = DateTime.now().millisecondsSinceEpoch;

    await _initHive();
    await _initServices(startMs);

    if (!mounted) return;
    final elapsed = DateTime.now().millisecondsSinceEpoch - startMs;

    if (elapsed <= 500) {
      AppLifecycle.notifyReady();
    } else {
      // 慢于 0.5s → 弹插屏广告
      await _loadAndShowAd();
    }
  }

  Future<void> _initHive() async {
    try {
      Hive.init(Directory.systemTemp.path);
    } catch (e) {
      debugPrint('Splash: Hive init failed: $e');
    }
  }

  Future<void> _initServices([int? startMs]) async {
    try {
      await StorageService.init();
    } catch (e, st) {
      debugPrint('Splash: StorageService init failed: $e\n$st');
    }
    for (final name in _allHiveBoxes) {
      if (Hive.isBoxOpen(name)) continue;
      try {
        await Hive.openBox(name);
      } catch (e) {
        debugPrint('Splash: box "$name" unreachable: $e');
      }
    }
    if (StorageService.instanceOrNull == null) {
      try {
        await StorageService.init();
      } catch (_) {}
    }
    try {
      await AudioManager.init();
    } catch (e, st) {
      debugPrint('Splash: AudioManager init failed: $e\n$st');
    }
    if (kIsWeb) {
      AdServiceManager.init(NoOpAdService());
    } else {
      // 全部走 AdMob（Pangle 需要版号，无法接入）
      final service = GoogleAdMobService(
        rewardedAdUnitId: AdConfig.rewardedFreeze,
        interstitialAdUnitId: AdConfig.interstitialGame,
      );
      final ok = await service.initialize();
      if (ok) {
        AdServiceManager.init(service);
      } else {
        debugPrint('Splash: ${service.runtimeType} init failed');
      }
    }
    try {
      await NotificationService.instance.initialize();
      await NotificationService.instance.scheduleDailyReminder();
    } catch (e, st) {
      debugPrint('Splash: NotificationService setup failed: $e\n$st');
    }

    // Initialize analytics and offline queue (must be after ApiClient init)
    final api = ApiClient();
    AnalyticsService.instance.init(api);
    OfflineQueue.instance.init(api);
    final ttiMs = startMs != null
        ? DateTime.now().millisecondsSinceEpoch - startMs
        : 0;
    AnalyticsService.instance.track('app_open', params: {
      'tti_ms': ttiMs,
    });
  }

  Future<void> _loadAndShowAd() async {
    // 全部走 AdMob（Pangle 需要版号，无法接入）
    final adUnitId = AdConfig.splashInterstitial;
    AdServiceManager.instance.showSplashInterstitial(
      adUnitId: adUnitId,
      onComplete: () {
        if (!mounted) return;
        AppLifecycle.notifyReady();
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0A0A0A),
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Spacer(),
            ClipRRect(
              borderRadius: BorderRadius.circular(24),
              child: Image.asset(
                'assets/app_icon.png',
                width: 88,
                height: 88,
                fit: BoxFit.cover,
              ),
            ),
            const SizedBox(height: 28),
            const Text(
              'BrainGymG',
              style: TextStyle(
                fontSize: 30,
                fontWeight: FontWeight.w800,
                color: Color(0xFFC8A45C),
                letterSpacing: -0.5,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              '专注锻造',
              style: TextStyle(
                fontSize: 14,
                color: Colors.white.withAlpha(140),
                letterSpacing: 2,
              ),
            ),
            const Spacer(),
            SizedBox(
              width: 24,
              height: 24,
              child: CircularProgressIndicator(
                strokeWidth: 2.5,
                valueColor: AlwaysStoppedAnimation<Color>(
                  const Color(0xFFC8A45C).withAlpha(180),
                ),
              ),
            ),
            const SizedBox(height: 60),
          ],
        ),
      ),
    );
  }
}
