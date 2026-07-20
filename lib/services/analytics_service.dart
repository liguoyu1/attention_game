import 'dart:async';
import 'dart:convert';
import 'dart:math';
import 'package:flutter/foundation.dart';
import '../core/device_info.dart';
import '../core/storage_service.dart';
import 'api_client.dart';

/// An analytics event to be tracked.
class AnalyticsEvent {
  final String name;
  final Map<String, dynamic> params;
  final DateTime timestamp;

  AnalyticsEvent({
    required this.name,
    this.params = const {},
    DateTime? timestamp,
  }) : timestamp = timestamp ?? DateTime.now();

  Map<String, dynamic> toJson() => {
        'name': name,
        'params': params,
        'timestamp': timestamp.toIso8601String(),
      };

  factory AnalyticsEvent.fromJson(Map<String, dynamic> json) => AnalyticsEvent(
        name: json['name'] as String,
        params: (json['params'] as Map<String, dynamic>?) ?? {},
        timestamp: DateTime.parse(json['timestamp'] as String),
      );
}

/// Lightweight analytics service.
///
/// Buffers events in memory, flushes to server in batches (every 30 s
/// or when the buffer reaches 10 events).  Persists to Hive so no
/// events are lost across app restarts.  Does NOT depend on any
/// external analytics SDK — works via the existing Railway backend.
class AnalyticsService {
  static final AnalyticsService instance = AnalyticsService._();
  AnalyticsService._();

  final List<AnalyticsEvent> _buffer = [];
  Timer? _flushTimer;
  String _sessionId = '';
  ApiClient? _api;
  bool _initialized = false;
  String _deviceId = '';
  String _devicePlatform = '';
  String _deviceOsVersion = '';
  String _deviceLanguage = '';

  /// Must be called once at app startup after [ApiClient] is ready.
  void init(ApiClient api) {
    if (_initialized) return;
    _api = api;
    _sessionId = _generateSessionId();
    _loadDeviceId();
    _collectDeviceInfo();
    _loadBuffer();
    _flushTimer = Timer.periodic(const Duration(seconds: 30), (_) => flush());
    _initialized = true;
    debugPrint('AnalyticsService: initialized, session=$_sessionId');
  }

  static String _generateSessionId() {
    final ts = DateTime.now().millisecondsSinceEpoch;
    final r = Random().nextInt(99999);
    return '$ts-$r';
  }

  /// Track an event.  Flushes automatically when buffer reaches 10.
  void track(String name, {Map<String, dynamic> params = const {}}) {
    if (!_initialized) {
      debugPrint('AnalyticsService: not initialized, dropping $name');
      return;
    }
    _buffer.add(AnalyticsEvent(name: name, params: params));
    debugPrint('AnalyticsService: $name ${params.isNotEmpty ? params : ''}');
    if (_buffer.length >= 10) flush();
  }

  /// Flush buffered events to the server immediately.
  Future<void> flush() async {
    if (_buffer.isEmpty || _api == null) return;
    final batch = List<AnalyticsEvent>.from(_buffer);
    _buffer.clear();
    _persistBuffer();

    try {
      final eventsJson = batch.map((e) => e.toJson()).toList();
      debugPrint('AnalyticsService: flushing ${eventsJson.length} events');
      await _api!.sendAnalyticsEvents(
        events: eventsJson,
        sessionId: _sessionId,
        deviceId: _deviceId,
        platform: _devicePlatform,
        osVersion: _deviceOsVersion,
        language: _deviceLanguage,
      );
    } catch (e) {
      // Put events back on failure — they will be retried on next flush.
      _buffer.insertAll(0, batch);
      _persistBuffer();
      debugPrint('AnalyticsService: flush failed ($e), ${batch.length} events requeued');
    }
  }

  /// Load or generate a persistent device ID.
  void _loadDeviceId() {
    final svc = StorageService.instanceOrNull;
    if (svc == null) {
      _deviceId = _generateDeviceId();
      return;
    }
    final stored = svc.getSetting('analytics_device_id');
    if (stored != null && stored.isNotEmpty) {
      _deviceId = stored;
    } else {
      _deviceId = _generateDeviceId();
      svc.saveSetting('analytics_device_id', _deviceId);
    }
  }

  static String _generateDeviceId() {
    final ts = DateTime.now().millisecondsSinceEpoch;
    final r = Random().nextInt(99999999);
    return '${ts}_${r}_${_randomHex()}';
  }

  static String _randomHex() {
    final bytes = List<int>.generate(8, (_) => Random().nextInt(256));
    return bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();
  }

  void _collectDeviceInfo() {
    _devicePlatform = DeviceInfo.platform;
    _deviceOsVersion = DeviceInfo.osVersion;
    _deviceLanguage = DeviceInfo.language;
    debugPrint('AnalyticsService: deviceInfo platform=$_devicePlatform os=$_deviceOsVersion lang=$_deviceLanguage');
  }

  /// Dispose the flush timer.  Call on app shutdown if possible.
  void dispose() {
    _flushTimer?.cancel();
    _flushTimer = null;
  }

  // ─── Persistence (Hive) ─────────────────────────────────

  void _persistBuffer() {
    final svc = StorageService.instanceOrNull;
    if (svc == null) return;
    final raw = jsonEncode(_buffer.map((e) => e.toJson()).toList());
    svc.saveSetting('analytics_buffer', raw);
  }

  void _loadBuffer() {
    final svc = StorageService.instanceOrNull;
    if (svc == null) return;
    final raw = svc.getSetting('analytics_buffer');
    if (raw == null) return;
    try {
      final list = jsonDecode(raw) as List;
      _buffer.addAll(list.map((e) => AnalyticsEvent.fromJson(e as Map<String, dynamic>)));
      debugPrint('AnalyticsService: loaded ${_buffer.length} cached events');
    } catch (_) {
      debugPrint('AnalyticsService: failed to decode cached events');
    }
  }
}

/// FlutterError handler that reports to [AnalyticsService].
void reportFlutterError(FlutterErrorDetails details) {
  debugPrint('FlutterError: ${details.exception}\n${details.stack}');
  AnalyticsService.instance.track('app_error', params: {
    'error': details.exception.toString(),
    'stack': details.stack?.toString() ?? '',
    'context': details.context?.toString() ?? '',
  });
}

/// PlatformDispatcher error handler that reports to [AnalyticsService].
bool reportPlatformError(Object error, StackTrace stack) {
  debugPrint('PlatformError: $error\n$stack');
  AnalyticsService.instance.track('app_error', params: {
    'error': error.toString(),
    'stack': stack.toString(),
  });
  return true; // let Flutter handle it normally too
}
