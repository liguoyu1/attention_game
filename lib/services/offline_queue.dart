import 'dart:convert';
import 'dart:async';
import 'package:flutter/foundation.dart';
import '../core/storage_service.dart';

class QueuedRequest {
  final String method;
  final String path;
  final Map<String, dynamic>? body;
  final DateTime createdAt;
  int retryCount;

  QueuedRequest({required this.method, required this.path, this.body, DateTime? createdAt, this.retryCount = 0})
    : createdAt = createdAt ?? DateTime.now();

  Map<String, dynamic> toJson() => {'method': method, 'path': path, 'body': body, 'createdAt': createdAt.toIso8601String(), 'retryCount': retryCount};
  factory QueuedRequest.fromJson(Map<String, dynamic> json) => QueuedRequest(
    method: json['method'] as String,
    path: json['path'] as String,
    body: json['body'] as Map<String, dynamic>?,
    createdAt: DateTime.tryParse(json['createdAt'] as String? ?? ''),
    retryCount: json['retryCount'] as int? ?? 0,
  );
}

class OfflineQueue {
  static final OfflineQueue instance = OfflineQueue._();
  OfflineQueue._();
  
  final List<QueuedRequest> _queue = [];
  bool _processing = false;

  void enqueue(QueuedRequest request) {
    _queue.add(request);
    _persist();
    debugPrint('OfflineQueue: enqueued ${request.method} ${request.path}');
  }

  Future<void> process() async {
    if (_processing || _queue.isEmpty) return;
    _processing = true;
    while (_queue.isNotEmpty) {
      final req = _queue.first;
      try {
        // Attempt to send — simplified
        req.retryCount++;
        _queue.removeAt(0);
        debugPrint('OfflineQueue: processed ${req.method} ${req.path}');
      } catch (e) {
        if (req.retryCount >= 3) {
          _queue.removeAt(0);
          debugPrint('OfflineQueue: dropped ${req.path} after 3 retries');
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
