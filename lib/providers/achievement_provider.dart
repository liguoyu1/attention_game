import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../core/storage_service.dart';
import '../models/achievement.dart';
import '../models/game_result.dart';

class AchievementNotifier extends Notifier<Map<String, AchievementState>> {
  @override
  Map<String, AchievementState> build() {
    _load();
    return {};
  }

  void _load() {
    final store = StorageService.instanceOrNull;
    if (store == null) return;
    final raw = store.getAchievements();
    if (raw == null) {
      final map = <String, AchievementState>{};
      for (final a in allAchievements) {
        map[a.id] = AchievementState(id: a.id);
      }
      state = map;
      _save();
      return;
    }
    try {
      final decoded = jsonDecode(raw) as List;
      state = {
        for (final e in decoded)
          (e as Map)['id'] as String:
              AchievementState.fromJson(e.cast<String, dynamic>())
      };
    } catch (_) {
      state = {};
    }
  }

  void _save() {
    final store = StorageService.instanceOrNull;
    if (store == null) return;
    final list = state.values.map((s) => s.toJson()).toList();
    store.saveAchievements(jsonEncode(list));
  }

  /// Check and unlock achievements after a game result.
  void checkAndUnlock(
    GameResult result,
    int totalGames,
    int streak,
    Map<String, int> modeLevels, {
    int dailyCompletedCount = 0,
  }) {
    bool changed = false;

    for (final def in allAchievements) {
      if (state[def.id]?.unlocked == true) continue;

      bool meets = false;
      switch (def.type) {
        case AchievementType.totalGames:
          meets = totalGames >= def.threshold;
          break;
        case AchievementType.levelComplete:
          meets = modeLevels.values.any((l) => l >= def.threshold);
          break;
        case AchievementType.streak:
          meets = streak >= def.threshold;
          break;
        case AchievementType.accuracy:
          meets = (result.accuracy * 100).round() >= def.threshold;
          break;
        case AchievementType.combo:
          meets = result.maxCombo >= def.threshold;
          break;
        case AchievementType.modeMaster:
          meets = (modeLevels[def.gameMode] ?? 0) >= def.threshold;
          break;
        case AchievementType.dailyChallenge:
          meets = dailyCompletedCount >= def.threshold;
          break;
        case AchievementType.totalScore:
          meets = result.score >= def.threshold;
          break;
      }

      if (meets) {
        state = {
          ...state,
          def.id:
              AchievementState(id: def.id, unlocked: true, unlockedAt: DateTime.now()),
        };
        changed = true;
        debugPrint('Achievement unlocked: ${def.title}');
      }
    }

    if (changed) _save();
  }

  int get unlockedCount => state.values.where((s) => s.unlocked).length;
  int get totalCount => allAchievements.length;
}

final achievementProvider =
    NotifierProvider<AchievementNotifier, Map<String, AchievementState>>(
  AchievementNotifier.new,
);
