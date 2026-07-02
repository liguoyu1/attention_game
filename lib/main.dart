import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'app.dart';

/// Brain Gym G — 专注锻造
///
/// Main entry point: calls runApp() immediately to avoid the white-screen
/// period that occurred when heavy async init (Hive, StorageService,
/// AudioManager, AdMob, NotificationService) ran before the first frame.
///
/// All heavy initialization is deferred to [SplashScreen], which shows a
/// branded loading UI while init runs in the background, then optionally
/// displays a splash interstitial ad before navigating to the home screen.
void main() {
  WidgetsFlutterBinding.ensureInitialized();

  SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
  ]);

  SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    statusBarIconBrightness: Brightness.light,
  ));

  runApp(const ProviderScope(child: AttentionForgeApp()));
}
