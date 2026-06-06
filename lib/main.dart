import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'core/storage_service.dart';
import 'core/audio_manager.dart';
import 'services/ad_service.dart';
import 'services/admob_service.dart';
import 'app.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
  ]);

  SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    statusBarIconBrightness: Brightness.dark,
  ));

  // Initialize core services with graceful degradation.
  // A single service failure must not prevent the app from launching.
  try {
    await StorageService.init();
  } catch (e, st) {
    debugPrint('StorageService init failed: $e\n$st');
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

  runApp(const ProviderScope(child: AttentionForgeApp()));
}
