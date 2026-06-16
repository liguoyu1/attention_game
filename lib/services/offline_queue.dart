import 'dart:convert';
import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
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

  static const String _baseUrl = 'https://attention-api-production.up.railway.app';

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
        final uri = Uri.parse('$_baseUrl${req.path}');
        late http.Response response;
        switch (req.method.toUpperCase()) {
          case 'GET':
            response = await http.get(uri).timeout(const Duration(seconds: 10));
          case 'POST':
            response = await http
                .post(uri, headers: {'Content-Type': 'application/json'}, body: req.body != null ? jsonEncode(req.body) : null)
                .timeout(const Duration(seconds: 10));
          case 'PUT':
            response = await http
                .put(uri, headers: {'Content-Type': 'application/json'}, body: req.body != null ? jsonEncode(req.body) : null)
                .timeout(const Duration(seconds: 10));
          case 'DELETE':
            response = await http.delete(uri).timeout(const Duration(seconds: 10));
          default:
            throw UnsupportedError('Unsupported HTTP method: ${req.method}');
        }
        if (response.statusCode >= 200 && response.statusCode < 300) {
          _queue.removeAt(0);
          debugPrint('OfflineQueue: sent ${req.method} ${req.path} (${response.statusCode})');
        } else {
          throw http.ClientException('HTTP ${response.statusCode}: ${response.body}');
        }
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
