import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive_flutter/hive_flutter.dart';
import '../models/history_record.dart';
import '../models/game_result.dart';
import '../models/game_mode.dart';
import '../services/api_client.dart';

class HistoryNotifier extends Notifier<List<HistoryRecord>> {
  final ApiClient _api = ApiClient();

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

    // Sync to server (fire-and-forget)
    _syncToServer(result);
  }

  Future<void> _syncToServer(GameResult result) async {
    try {
      await _api.submitScore(
        mode: result.mode,
        score: result.score,
        accuracy: result.accuracy,
        stars: result.stars,
        level: result.level,
      );
    } catch (e) {
      debugPrint('HistoryNotifier: sync to server failed: $e');
    }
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
