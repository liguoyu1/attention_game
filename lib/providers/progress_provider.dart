import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/game_mode.dart';
import '../models/player_progress.dart';
import '../models/game_result.dart';
import '../core/storage_service.dart';
import '../providers/subscription_provider.dart';

class ProgressNotifier extends Notifier<PlayerProgress> {
  @override
  PlayerProgress build() {
    return StorageService.instance.loadProgress();
  }

  Future<void> save() async {
    await StorageService.instance.saveProgress(state);
  }

  bool canPlayLevel(GameMode mode, int level) {
    if (level == 1) return true;

    // IAP or Pro subscription unlocks all paid-mode levels beyond free tier
    if (!mode.isFree && level > mode.freeLevelCount) {
      if (StorageService.instance.loadIsPurchased()) return true;
      // Pro subscribers also get access to all levels
      if (ref.read(subscriptionProvider).isPro) return true;
    }

    // Sequential unlock: previous level must be completed
    return state.getOrCreateLevel(mode, level).unlocked;
  }

  Future<GameResult> recordResult(GameResult result, {bool isDaily = false}) async {
    state.recordGame(
      result.mode,
      result.level,
      result.score,
      result.accuracy,
      isDaily: isDaily,
    );

    // Daily-challenge runs share the same `GameMode` as a regular
    // training level, but they live on an independent daily ladder
    // (see `DailyChallenge.level`). Marking a daily pass as a
    // training-mode star or unlocking the next training level here
    // would let the user skip training by spamming dailies. So we
    // only touch the per-mode level progress for non-daily runs.
    if (!isDaily) {
      final ld = state.getOrCreateLevel(result.mode, result.level);
      ld.setStars(result.stars);

      if (result.isPassed && result.level < result.mode.totalLevels) {
        final nextLd = state.getOrCreateLevel(result.mode, result.level + 1);
        nextLd.unlocked = true;
      }
    }

    // Trigger Riverpod update by creating new instance that preserves
    // every field (including the previously-discarded `adaptiveLevels`).
    state = PlayerProgress.copyWith(state)..ensureInitialUnlocks();

    await save();
    return result;
  }

  /// Update adaptive level based on performance
  void updateAdaptiveLevel(String modeKey, int score, int maxScore) {
    final ratio = maxScore > 0 ? score / maxScore : 0.0;
    final current = state.adaptiveLevels.putIfAbsent(
      modeKey,
      () => AdaptiveLevel(),
    );

    if (ratio >= 0.8) {
      current.consecutiveHigh++;
      current.consecutiveLow = 0;
      if (current.consecutiveHigh >= 3 && current.recommendedLevel < 20) {
        current.recommendedLevel++;
        current.consecutiveHigh = 0;
      }
    } else if (ratio < 0.4) {
      current.consecutiveLow++;
      current.consecutiveHigh = 0;
      if (current.consecutiveLow >= 3 && current.recommendedLevel > 1) {
        current.recommendedLevel--;
        current.consecutiveLow = 0;
      }
    } else {
      current.consecutiveHigh = 0;
      current.consecutiveLow = 0;
    }
  }

  int getTotalStars() => state.totalStars;
  int getCompletedLevels() => state.completedLevels;
}

final progressProvider =
    NotifierProvider<ProgressNotifier, PlayerProgress>(
  ProgressNotifier.new,
);
