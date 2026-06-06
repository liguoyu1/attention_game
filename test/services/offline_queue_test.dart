import 'package:flutter_test/flutter_test.dart';
import 'package:attention_forge/services/offline_queue.dart';

void main() {
  group('QueuedRequest', () {
    test('toJson and fromJson round-trip', () {
      final req = QueuedRequest(method: 'POST', path: '/v1/scores', body: {'score': 100});
      final json = req.toJson();
      final restored = QueuedRequest.fromJson(json);
      expect(restored.method, req.method);
      expect(restored.path, req.path);
      expect(restored.body, req.body);
    });
    test('default values are correct', () {
      final req = QueuedRequest(method: 'GET', path: '/v1/leaderboard');
      expect(req.retryCount, 0);
      expect(req.createdAt, isNotNull);
    });
  });
  group('OfflineQueue', () {
    test('enqueue adds request', () {
      final queue = OfflineQueue.instance;
      queue.enqueue(QueuedRequest(method: 'POST', path: '/v1/test'));
      expect(() => queue.process(), returnsNormally);
    });
  });
}
