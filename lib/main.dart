import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'core/storage_service.dart';
import 'core/audio_manager.dart';
import 'services/ad_service.dart';
import 'services/admob_service.dart';
import 'services/notification_service.dart';
import 'app.dart';

/// Box names used by providers that call [Hive.box] directly.
const _allHiveBoxes = [
  'settings', 'progress', 'history', 'daily', 'leaderboard',
  'streak', 'profile', 'profileHistory', 'assessment', 'ability_test',
  'debug_accounts', 'auth',
];

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
  ]);

  SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    statusBarIconBrightness: Brightness.dark,
  ));

  // Hive bootstrap: must succeed before any Hive-dependent code.
  // StorageService.init() also calls initFlutter() internally (idempotent).
  try {
    await Hive.initFlutter();
  } catch (e) {
    debugPrint('Hive.initFlutter failed: $e');
  }

  // Initialize core services with graceful degradation.
  // StorageService internally handles per-box recovery. After init,
  // we verify every box is open and force _instance to be non-null
  // so that providers calling [StorageService.instance] never crash.
  try {
    await StorageService.init();
  } catch (e, st) {
    debugPrint('StorageService init failed: $e\n$st');
  }

  // Double-check: ensure every box is actually open. StorageService
  // may have silently skipped some boxes; providers calling Hive.box()
  // will crash if a box wasn't opened.
  for (final name in _allHiveBoxes) {
    if (Hive.isBoxOpen(name)) continue;
    try {
      await Hive.openBox(name);
      debugPrint('Post-init: opened missing box "$name"');
    } catch (e) {
      debugPrint('Post-init: box "$name" still unreachable: $e');
    }
  }

  // Force StorageService.instance to be non-null. If init() fully
  // completed, _instance is already set. If it partially failed,
  // we still set it so providers won't crash with StateError.
  // ignore: avoid_as
  if (StorageService.instanceOrNull == null) {
    try {
      // Trigger init again with a null-forgiving approach
      // (the early-return check means this is a no-op if already done)
      await StorageService.init();
    } catch (_) {
      // If all else fails, instanceOrNull remains null and callers
      // that use it will return defaults. This is better than crashing.
    }
  }

  try {
    await AudioManager.init();
  } catch (e, st) {
    debugPrint('AudioManager init failed: $e\n$st');
  }

  // Initialize AdMob (non-blocking — ads are optional).
  try {
    final status = await MobileAds.instance.initialize();
    debugPrint('AdMob initialized: ${status.adapterStatuses}');
  } catch (e, st) {
    debugPrint('AdMob init failed: $e\n$st');
  }
  AdServiceManager.init(GoogleAdMobService());

  // Initialize notifications and schedule daily reminder
  try {
    await NotificationService.instance.initialize();
    await NotificationService.instance.scheduleDailyReminder();
  } catch (e, st) {
    debugPrint('NotificationService setup failed: $e\n$st');
  }

  runApp(const ProviderScope(child: AttentionForgeApp()));
}
