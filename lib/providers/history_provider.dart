import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive/hive.dart';
import '../models/history_record.dart';
import '../models/game_result.dart';
import '../models/game_mode.dart';
import '../services/offline_queue.dart';

class HistoryNotifier extends Notifier<List<HistoryRecord>> {
  @override
  List<HistoryRecord> build() {
    final box = Hive.box<HistoryRecord>('history');
    return box.values.toList().reversed.toList();
  }

  Future<void> recordGame(GameResult result, {bool isDaily = false}) async {
    // Save locally
    final box = Hive.box<HistoryRecord>('history');
    final record = HistoryRecord(
      modeKey: result.mode.name,
      level: result.level,
      score: result.score,
      accuracy: result.accuracy,
      stars: result.stars,
      date: DateTime.now(),
      durationSeconds: result.duration.inSeconds,
      isDaily: isDaily,
    );
    await box.add(record);
    ref.invalidateSelf();

    // Enqueue score submission via OfflineQueue (retried on network restore)
    _enqueueScoreSync(result);
  }

  void _enqueueScoreSync(GameResult result) {
    final req = QueuedRequest(
      method: 'POST',
      path: '/v1/scores',
      body: {
        'mode': result.mode.name,
        'score': result.score,
        'accuracy': result.accuracy,
        'stars': result.stars,
        'level': result.level,
      },
    );
    OfflineQueue.instance.enqueue(req);
  }

  List<HistoryRecord> getTrend(GameMode mode, {int days = 7}) {
    final cutoff = DateTime.now().subtract(Duration(days: days));
    return state
        .where((r) => r.modeKey == mode.name && r.date.isAfter(cutoff))
        .toList()
        .reversed
        .toList();
  }

  int get totalGames => state.length;

  int totalGamesForMode(GameMode mode) =>
      state.where((r) => r.modeKey == mode.name).length;
}

final historyProvider =
    NotifierProvider<HistoryNotifier, List<HistoryRecord>>(
  HistoryNotifier.new,
);
