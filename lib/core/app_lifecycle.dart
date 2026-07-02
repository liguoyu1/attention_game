import 'package:flutter/foundation.dart';

/// Signalling mechanism for [App] to swap phase: splash → full app.
///
/// [SplashBody] calls [notifyReady] when initialization is complete,
/// which causes [AttentionForgeApp] to rebuild with the GoRouter.
class AppLifecycle {
  AppLifecycle._();
  static final ValueNotifier<bool> _readyNotifier = ValueNotifier<bool>(false);
  static ValueListenable<bool> get readyListenable => _readyNotifier;

  /// Called by [SplashBody] when init is complete.
  static void notifyReady() {
    _readyNotifier.value = true;
  }
}
