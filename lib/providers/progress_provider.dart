import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/game_mode.dart';
import '../models/player_progress.dart';
import '../models/game_result.dart';
import '../core/storage_service.dart';
import '../providers/subscription_provider.dart';
import '../services/ad_config.dart';
import '../services/ad_service.dart';

class ProgressNotifier extends Notifier<PlayerProgress> {
  @override
  PlayerProgress build() {
    final store = StorageService.instanceOrNull;
    if (store == null) return PlayerProgress();
    return store.loadProgress();
  }

  Future<void> save() async {
    final store = StorageService.instanceOrNull;
    if (store == null) return;
    await store.saveProgress(state);
  }

  bool canPlayLevel(GameMode mode, int level) {
    if (level == 1) return true;

    // Paid Pro or IAP unlocks all levels beyond free tier.
    // Trial-only Pro does NOT unlock paid-mode levels.
    if (level > mode.freeLevelCount) {
      if ((StorageService.instanceOrNull?.loadIsPurchased() ?? false)) return true;
      if (ref.read(subscriptionProvider).isPaidPro) return true;
    }

    // Sequential unlock: previous level must be completed
    return state.getOrCreateLevel(mode, level).unlocked;
  }

  /// Check whether a level is locked and can be unlocked via ad
  bool canAdUnlock(GameMode mode, int level) {
    if (level == 1) return false;
    // Already unlocked
    if (canPlayLevel(mode, level)) return false;
    // Must be beyond free tier
    if (level <= mode.freeLevelCount) return false;
    // IAP/paid-Pro users don't need ad unlock
    if ((StorageService.instanceOrNull?.loadIsPurchased() ?? false)) return false;
    if (ref.read(subscriptionProvider).isPaidPro) return false;
    return true;
  }

  /// Unlock the next [count] locked levels in this mode via ad reward.
  /// Returns the number of levels actually unlocked.
  int unlockLevelsViaAd(GameMode mode, int count) {
    int unlocked = 0;
    for (int level = 1; level <= mode.totalLevels; level++) {
      if (unlocked >= count) break;
      if (!canAdUnlock(mode, level)) continue;
      final ld = state.getOrCreateLevel(mode, level);
      ld.unlocked = true;
      unlocked++;
    }
    if (unlocked > 0) {
      state = PlayerProgress.copyWith(state)..ensureInitialUnlocks();
      save();
    }
    return unlocked;
  }

  /// Show rewarded ad to unlock levels. Returns number of levels unlocked (-1 on failure).
  Future<int> watchAdToUnlockLevels(GameMode mode) async {
    final count = mode.adUnlockCount;
    final result = await AdServiceManager.instance.showRewarded(
      adUnitId: AdConfig.rewardedUnlockLevels,
      onReward: () {
        unlockLevelsViaAd(mode, count);
      },
    );
    if (result == AdRewardResult.completed) {
      return count;
    }
    return -1;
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
