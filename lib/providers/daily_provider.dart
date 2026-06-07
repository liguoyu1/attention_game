import 'dart:math';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive/hive.dart';
import '../models/game_mode.dart';
import '../services/ad_service.dart';
import '../services/api_client.dart';

class DailyChallenge {
  final DateTime date;
  final GameMode mode;
  final int level;
  final int seed;
  final bool completed;
  final int? score;
  final int? stars;

  DailyChallenge({
    required this.date,
    required this.mode,
    required this.level,
    required this.seed,
    this.completed = false,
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

    // Try remote first
    _fetchRemote(today, dateId);

    // Fallback: determine locally
    return _buildLocal(today, dateId);
  }

  DailyChallenge _buildLocal(DateTime today, String dateId) {
    final seed = int.tryParse(dateId) ?? today.millisecondsSinceEpoch;
    final rng = Random(seed);

    final modes = GameMode.values.where((m) => m.totalLevels > 0).toList();
    final mode = modes[rng.nextInt(modes.length)];
    final maxLvl = mode.totalLevels;
    final level = (seed % maxLvl) + 1;
    final box = Hive.box<DailyCompletion>('daily');
    final completion = box.get(dateId);

    return DailyChallenge(
      date: today,
      mode: mode,
      level: level,
      seed: seed,
      completed: completion != null,
      score: completion?.score,
      stars: completion?.stars,
    );
  }

  Future<void> _fetchRemote(DateTime today, String dateId) async {
    try {
      final data = await _api.getDailyChallenge();
      final modeStr = data['mode'] as String?;
      final mode = GameMode.values.firstWhere(
        (m) => m.name == modeStr,
        orElse: () => _buildLocal(today, dateId).mode,
      );
      final level = data['level'] as int? ?? 1;
      final completed = data['completed'] as bool? ?? false;
      final score = data['myScore'] as int?;
      final stars = data['myStars'] as int?;

      final seed = int.tryParse(dateId) ?? today.millisecondsSinceEpoch;

      state = DailyChallenge(
        date: today,
        mode: mode,
        level: level,
        seed: seed,
        completed: completed,
        score: score,
        stars: stars,
      );
    } catch (e) {
      debugPrint('DailyNotifier: failed to fetch remote: $e');
    }
  }

  Future<void> completeChallenge(int score, int stars) async {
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

    // Submit to remote
    try {
      await _api.completeDailyChallenge(score: score, stars: stars);
    } catch (e) {
      debugPrint('DailyNotifier: failed to submit completion: $e');
    }

    ref.invalidateSelf();
  }

  /// Watch a rewarded ad to earn one extra daily challenge attempt.
  /// Clears today's completion record so the user can play again.
  /// Returns [AdRewardResult.completed] if the ad was watched fully.
  Future<AdRewardResult> watchAdForExtraAttempt({
    required String adUnitId,
  }) async {
    final result = await AdServiceManager.instance.showRewarded(
      adUnitId: adUnitId,
      onReward: () {
        // Reward is granted in the callback
      },
    );

    if (result == AdRewardResult.completed) {
      // Clear today's completion so user can play again
      final box = Hive.box<DailyCompletion>('daily');
      await box.delete(state.id);
      ref.invalidateSelf();
    }

    return result;
  }

  /// Whether the user has already used the ad extra attempt today.
  bool get extraAttemptUsed {
    // No extra attempt mechanism needed — the ad just clears completion.
    // Once cleared, the user plays again. If they complete again, it's
    // just a new completion. No limit on ad attempts (each requires
    // watching an ad).
    return false;
  }
}

final dailyProvider = NotifierProvider<DailyNotifier, DailyChallenge>(
  DailyNotifier.new,
);
