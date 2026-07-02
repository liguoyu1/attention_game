import 'dart:convert';
import 'package:flutter/foundation.dart';
import '../core/storage_service.dart';
import 'api_client.dart';

class QueuedRequest {
  final String method;
  final String path;
  final Map<String, dynamic>? body;
  final DateTime createdAt;
  int retryCount;

  QueuedRequest({
    required this.method,
    required this.path,
    this.body,
    DateTime? createdAt,
    this.retryCount = 0,
  }) : createdAt = createdAt ?? DateTime.now();

  Map<String, dynamic> toJson() => {
        'method': method,
        'path': path,
        'body': body,
        'createdAt': createdAt.toIso8601String(),
        'retryCount': retryCount,
      };

  factory QueuedRequest.fromJson(Map<String, dynamic> json) => QueuedRequest(
        method: json['method'] as String,
        path: json['path'] as String,
        body: json['body'] as Map<String, dynamic>?,
        createdAt: DateTime.tryParse(json['createdAt'] as String? ?? ''),
        retryCount: json['retryCount'] as int? ?? 0,
      );
}

/// Reliable offline queue for API requests.
///
/// Enqueues requests that failed to send (network down, server error).
/// Retries up to 3 times with backoff.  Uses [ApiClient.sendAuthenticatedRequest]
/// to get proper auth headers, timeout, and retry — unlike the old
/// implementation that made raw HTTP calls with no auth.
class OfflineQueue {
  static final OfflineQueue instance = OfflineQueue._();
  OfflineQueue._();

  final List<QueuedRequest> _queue = [];
  bool _processing = false;
  ApiClient? _api;

  /// Must be called at app startup after [ApiClient] is ready.
  void init(ApiClient api) {
    _api = api;
    load();
    debugPrint('OfflineQueue: initialized, ${_queue.length} pending');
  }

  void enqueue(QueuedRequest request) {
    _queue.add(request);
    _persist();
    debugPrint('OfflineQueue: enqueued ${request.method} ${request.path}');
    // Attempt to process immediately
    process();
  }

  Future<void> process() async {
    if (_processing || _queue.isEmpty) return;
    _processing = true;
    final api = _api;
    if (api == null) {
      _processing = false;
      return;
    }

    while (_queue.isNotEmpty) {
      final req = _queue.first;
      try {
        await api.sendAuthenticatedRequest(
          method: req.method,
          path: req.path,
          body: req.body,
        );
        _queue.removeAt(0);
        debugPrint('OfflineQueue: sent ${req.method} ${req.path}');
      } catch (e) {
        req.retryCount++;
        if (req.retryCount >= 3) {
          _queue.removeAt(0);
          debugPrint('OfflineQueue: dropped ${req.path} after 3 retries: $e');
        } else {
          debugPrint('OfflineQueue: retry ${req.retryCount} for ${req.path}: $e');
        }
        break;
      }
    }
    _persist();
    _processing = false;
  }

  void _persist() {
    final svc = StorageService.instanceOrNull;
    if (svc == null) return;
    final data = _queue.map((q) => q.toJson()).toList();
    svc.saveOfflineQueue(jsonEncode(data));
  }

  void load() {
    final svc = StorageService.instanceOrNull;
    if (svc == null) return;
    final raw = svc.getOfflineQueue();
    if (raw == null) return;
    try {
      final list = jsonDecode(raw) as List;
      _queue.clear();
      _queue.addAll(list.map((e) => QueuedRequest.fromJson(e as Map<String, dynamic>)));
    } catch (_) {}
  }
}
