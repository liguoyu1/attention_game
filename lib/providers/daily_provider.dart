import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive/hive.dart';
import '../core/storage_service.dart';
import '../models/game_mode.dart';
import '../services/ad_service.dart';
import '../services/api_client.dart';

class DailyChallenge {
  final DateTime date;
  final GameMode mode;
  final int level;
  final int seed;
  final bool completed;
  final bool inProgress;
  final int? score;
  final int? stars;

  DailyChallenge({
    required this.date,
    required this.mode,
    required this.level,
    required this.seed,
    this.completed = false,
    this.inProgress = false,
    this.score,
    this.stars,
  });

  String get id =>
      '${date.year}${date.month.toString().padLeft(2, '0')}${date.day.toString().padLeft(2, '0')}';
}

class DailyCompletion {
  final String dateId;
  final int score;
  final int stars;

  DailyCompletion({
    required this.dateId,
    required this.score,
    required this.stars,
  });

  Map<String, dynamic> toJson() => {
        'dateId': dateId,
        'score': score,
        'stars': stars,
      };

  factory DailyCompletion.fromJson(Map<String, dynamic> json) =>
      DailyCompletion(
        dateId: json['dateId'] as String,
        score: json['score'] as int,
        stars: json['stars'] as int,
      );
}

class DailyCompletionAdapter extends TypeAdapter<DailyCompletion> {
  @override
  final int typeId = 201;

  @override
  DailyCompletion read(BinaryReader reader) {
    return DailyCompletion.fromJson(reader.readMap().cast<String, dynamic>());
  }

  @override
  void write(BinaryWriter writer, DailyCompletion obj) {
    writer.writeMap(obj.toJson());
  }
}

class DailyNotifier extends Notifier<DailyChallenge> {
  final ApiClient _api = ApiClient();

  @override
  DailyChallenge build() {
    final today = DateTime.now();
    final dateId =
        '${today.year}${today.month.toString().padLeft(2, '0')}${today.day.toString().padLeft(2, '0')}';

    debugPrint('🔵 [DailyNotifier.build] dateId=$dateId');

    // Try remote first
    _fetchRemote(today, dateId);

    // Fallback: determine locally
    final local = _buildLocal(today, dateId);
    debugPrint('🔵 [DailyNotifier.build] local: completed=${local.completed}, score=${local.score}, stars=${local.stars}, mode=${local.mode.name}, level=${local.level}');
    return local;
  }

  DailyChallenge _buildLocal(DateTime today, String dateId) {
    final seed = int.tryParse(dateId) ?? today.millisecondsSinceEpoch;
    // The newest training mode is today's priority challenge.
    const mode = GameMode.schulteGrid;
    final maxLvl = mode.totalLevels;
    final level = (seed % maxLvl) + 1;
    final box = Hive.box<DailyCompletion>('daily');
    final completion = box.get(dateId);

    // Debug: check extra attempt status
    final extraKey = 'extra_$dateId';
    final extraRaw = box.get(extraKey);
    debugPrint('🔵 [DailyNotifier._buildLocal] completion=$completion, extraKey=$extraKey, extraRaw=$extraRaw (type=${extraRaw.runtimeType})');

    final progressKey = 'daily_progress_$dateId';
    final settingsBox = Hive.box('settings');
    final inProgress = settingsBox.get(progressKey, defaultValue: false) == true;

    return DailyChallenge(
      date: today,
      mode: mode,
      level: level,
      seed: seed,
      completed: completion != null,
      inProgress: inProgress,
      score: completion?.score,
      stars: completion?.stars,
    );
  }

  Future<void> _fetchRemote(DateTime today, String dateId) async {
    try {
      debugPrint('🔵 [DailyNotifier._fetchRemote] fetching...');
      final data = await _api.getDailyChallenge();
      debugPrint('🔵 [DailyNotifier._fetchRemote] response: $data');
      // Keep the local latest-mode selection authoritative when an older
      // server response or malformed payload is returned.
      if (data['mode'] != GameMode.schulteGrid.name) {
        debugPrint('🔵 [DailyNotifier._fetchRemote] ignoring non-Schulte mode');
        return;
      }
      final level = data['level'];
      if (level is! int || level < 1 || level > GameMode.schulteGrid.totalLevels) {
        debugPrint('🔵 [DailyNotifier._fetchRemote] ignoring invalid level');
        return;
      }
      final completed = data['completed'] as bool? ?? false;
      final score = data['myScore'] as int?;
      final stars = data['myStars'] as int?;
      final local = _buildLocal(today, dateId);

      final seed = int.tryParse(dateId) ?? today.millisecondsSinceEpoch;

      debugPrint('🔵 [DailyNotifier._fetchRemote] setting state: completed=$completed, score=$score, stars=$stars');
      state = DailyChallenge(
        date: today,
        mode: GameMode.schulteGrid,
        level: level,
        seed: seed,
        completed: local.completed || completed,
        inProgress: local.inProgress,
        score: completed ? (score ?? local.score) : local.score,
        stars: completed ? (stars ?? local.stars) : local.stars,
      );
    } catch (e) {
      debugPrint('🔴 [DailyNotifier._fetchRemote] failed: $e');
    }
  }

  Future<void> completeChallenge(int score, int stars) async {
    debugPrint('🔵 [DailyNotifier.completeChallenge] score=$score, stars=$stars, dateId=${state.id}');
    // Save locally
    final box = Hive.box<DailyCompletion>('daily');
    await box.put(
      state.id,
      DailyCompletion(
        dateId: state.id,
        score: score,
        stars: stars,
      ),
    );
    debugPrint('🔵 [DailyNotifier.completeChallenge] saved to Hive, box key=${state.id}');

    // Clear in-progress flag
    final settingsBox = Hive.box('settings');
    await settingsBox.delete('daily_progress_${state.id}');

    // Increment daily challenge completion counter (for achievements)
    StorageService.instanceOrNull?.incrementDailyChallengeCount();

    // Submit to remote
    try {
      await _api.completeDailyChallenge(score: score, stars: stars);
    } catch (e) {
      debugPrint('🔴 [DailyNotifier.completeChallenge] failed to submit: $e');
    }

    ref.invalidateSelf();
  }

  /// Whether the user has already used the ad extra attempt today.
  /// Keyed by date — automatically expires the next day.
  /// Stored in 'settings' box to avoid type conflict with DailyCompletion box.
  bool get extraAttemptUsed {
    final box = Hive.box('settings');
    final key = 'daily_extra_${state.id}';
    final value = box.get(key, defaultValue: false);
    debugPrint('🔵 [DailyNotifier.extraAttemptUsed] key=$key, value=$value (type=${value.runtimeType}), state.id=${state.id}');
    return value == true;
  }

  /// Mark today's daily challenge as started. Once set, the user
  /// cannot re-enter without watching an ad, even if they exit mid-game.
  Future<void> markInProgress() async {
    final settingsBox = Hive.box('settings');
    await settingsBox.put('daily_progress_${state.id}', true);
    ref.invalidateSelf();
  }

  /// Watch a rewarded ad to earn one extra daily challenge attempt.
  /// Records the extra attempt mark instead of deleting the completion.
  /// The extra attempt expires at midnight (next day).
  /// Returns [AdRewardResult.completed] if the ad was watched fully.
  Future<AdRewardResult> watchAdForExtraAttempt({
    required String adUnitId,
  }) async {
    debugPrint('🔵 [DailyNotifier.watchAdForExtraAttempt] start, state.id=${state.id}');
    final result = await AdServiceManager.instance.showRewarded(
      adUnitId: adUnitId,
      onReward: () {},
    );

    debugPrint('🔵 [DailyNotifier.watchAdForExtraAttempt] ad result=$result');
    if (result == AdRewardResult.completed) {
      // Mark extra attempt as used for today (in settings box to avoid DailyCompletion type conflict)
      final settingsBox = Hive.box('settings');
      final extraKey = 'daily_extra_${state.id}';
      await settingsBox.put(extraKey, true);
      debugPrint('🔵 [DailyNotifier.watchAdForExtraAttempt] put $extraKey=true in settings box');
      // Clear completion so the user can play again
      final dailyBox = Hive.box<DailyCompletion>('daily');
      await dailyBox.delete(state.id);
      // Clear in-progress too
      await settingsBox.delete('daily_progress_${state.id}');
      debugPrint('🔵 [DailyNotifier.watchAdForExtraAttempt] deleted ${state.id} from daily box');
      ref.invalidateSelf();
    }

    return result;
  }
}

final dailyProvider = NotifierProvider<DailyNotifier, DailyChallenge>(
  DailyNotifier.new,
);
