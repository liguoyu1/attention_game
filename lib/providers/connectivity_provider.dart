import 'dart:async';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Tracks network connectivity in real-time.
/// Provides a bool: true when online, false when offline.
/// Uses a StreamSubscription to the connectivity_plus changes stream.
final connectivityProvider = StreamProvider<bool>((ref) {
  final conn = Connectivity();
  // Emit the initial status synchronously-ish via a controller.
  final controller = StreamController<bool>();
  Future<void> init() async {
    try {
      final results = await conn.checkConnectivity();
      controller.add(results.any((r) => r != ConnectivityResult.none));
    } catch (_) {
      controller.add(true); // optimistic default
    }
  }
  init();

  final sub = conn.onConnectivityChanged.listen((results) {
    controller.add(results.any((r) => r != ConnectivityResult.none));
  });
  ref.onDispose(() {
    sub.cancel();
    controller.close();
  });

  return controller.stream;
});
