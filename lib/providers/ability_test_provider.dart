import 'dart:convert';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive/hive.dart';

import '../models/ability_test_session.dart';
import '../models/game_mode.dart';
import '../services/ad_service.dart';

/// Persisted ability test report.
class AbilityTestReport {
  final DateTime completedAt;
  final AbilityTestProfile profile;
  final Map<String, int> perModeScores; // modeKey -> 0-100

  const AbilityTestReport({
    required this.completedAt,
    required this.profile,
    required this.perModeScores,
  });

  Map<String, dynamic> toJson() => {
        'completedAt': completedAt.toIso8601String(),
        'profile': profile.toMap(),
        'perModeScores': perModeScores,
      };

  factory AbilityTestReport.fromJson(Map<String, dynamic> json) {
    final profileMap = (json['profile'] as Map).map(
      (k, v) => MapEntry(k.toString(), (v as num).toInt()),
    );
    return AbilityTestReport(
      completedAt: DateTime.parse(json['completedAt'] as String),
      profile: AbilityTestProfile(
        reaction: profileMap['reaction'] ?? 0,
        inhibition: profileMap['inhibition'] ?? 0,
        memory: profileMap['memory'] ?? 0,
        visualAttention: profileMap['visualAttention'] ?? 0,
        focus: profileMap['focus'] ?? 0,
        concentration: profileMap['concentration'] ?? 0,
      ),
      perModeScores: (json['perModeScores'] as Map).map(
        (k, v) => MapEntry(k.toString(), (v as num).toInt()),
      ),
    );
  }
}

/// Result of attempting to start an ability test session.
enum StartSessionResult {
  /// Session started successfully.
  ok,
  /// Non-Pro user has already completed a test today and used extra attempt.
  dailyLimitReached,
  /// A session is already in progress today.
  alreadyInProgress,
}

class AbilityTestNotifier extends Notifier<AbilityTestSession?> {

  /// Suggested game level for a mode based on ability test history.
  /// Uses the latest test report to adapt difficulty.
  /// Defaults to level 10 (midpoint) if no history.
  int suggestLevel(GameMode mode) {
    final history = reportHistory;
    if (history.isNotEmpty) {
      final last = history.last;
      final score = last.perModeScores[mode.name] ?? 50;
      // Map ability score 1-100 → game level 1-20
      return ((score - 1) ~/ 5 + 1).clamp(1, 20);
    }
    return 10; // default mid-level for first-time test
  }

  @override
  AbilityTestSession? build() {
    final today = _dateKey(DateTime.now());
    return _loadSession(today);
  }

  /// Start a new ability test session with random mode order.
  /// Free users are limited to 1 completed test per day + 1 ad extra attempt.
  StartSessionResult startSession() {
    final today = _dateKey(DateTime.now());

    // Check if already completed today and extra attempt also used
    if (hasCompletedToday && extraAttemptUsed) {
      return StartSessionResult.dailyLimitReached;
    }

    // Check if there's already an active (in-progress) session today
    final existing = _loadSession(today);
    if (existing != null && !existing.completed) {
      return StartSessionResult.alreadyInProgress;
    }

    // Shuffle all six modes
    final modes = List<GameMode>.from(GameMode.values);
    modes.shuffle(Random());

    final session = AbilityTestSession(
      dateKey: today,
      modeOrder: modes,
      currentModeIndex: 0,
    );
    _persist(session);
    return StartSessionResult.ok;
  }

  /// Record the result of the current mode and advance to next.
  void recordModeResult({
    required GameMode mode,
    required int level,
    required int score,
    required double accuracy,
    required int stars,
    required int correct,
    required int wrong,
    required int maxCombo,
  }) {
    final session = state;
    if (session == null || session.completed) return;

    final result = AbilityTestModeResult.fromGameResult(
      mode: mode,
      level: level,
      score: score,
      accuracy: accuracy,
      stars: stars,
      correct: correct,
      wrong: wrong,
      maxCombo: maxCombo,
    );

    final newResults = Map<String, AbilityTestModeResult>.from(session.modeResults);
    newResults[mode.name] = result;

    final nextIndex = session.currentModeIndex + 1;
    final isCompleted = nextIndex >= session.modeOrder.length;

    AbilityTestProfile? profile;
    if (isCompleted) {
      profile = AbilityTestProfile.fromResults(newResults.values.toList());
    }

    final updated = session.copyWith(
      currentModeIndex: nextIndex,
      modeResults: newResults,
      completed: isCompleted,
      profile: profile,
      completedAt: isCompleted ? DateTime.now() : null,
    );

    _persist(updated);

    if (isCompleted && profile != null) {
      _saveReport(updated, profile);
      debugPrint('Ability test completed: overall=${profile.overall}');
    }
  }

  /// Skip current mode (mark as unfinished, zero score).
  void skipCurrentMode() {
    final session = state;
    if (session == null || session.completed) return;
    final mode = session.currentMode;
    if (mode == null) return;

    final result = AbilityTestModeResult(
      mode: mode,
      level: 1,
      score: 0,
      accuracy: 0,
      stars: 0,
      correct: 0,
      wrong: 0,
      maxCombo: 0,
      normalizedScore: 0,
    );

    final newResults = Map<String, AbilityTestModeResult>.from(session.modeResults);
    newResults[mode.name] = result;

    final nextIndex = session.currentModeIndex + 1;
    final isCompleted = nextIndex >= session.modeOrder.length;

    AbilityTestProfile? profile;
    if (isCompleted) {
      profile = AbilityTestProfile.fromResults(newResults.values.toList());
    }

    final updated = session.copyWith(
      currentModeIndex: nextIndex,
      modeResults: newResults,
      completed: isCompleted,
      profile: profile,
      completedAt: isCompleted ? DateTime.now() : null,
    );

    _persist(updated);

    if (isCompleted && profile != null) {
      _saveReport(updated, profile);
    }
  }

  /// Abandon current session.
  void abandonSession() {
    if (state == null) return;
    final updated = state!.copyWith(completed: true);
    _persist(updated);
  }

  /// Get test report history.
  List<AbilityTestReport> get reportHistory {
    try {
      final box = Hive.box('settings');
      final raw = box.get('ability_test_reports');
      if (raw is String) {
        final decoded = jsonDecode(raw) as List;
        return decoded
            .whereType<Map>()
            .map((e) => AbilityTestReport.fromJson(
                Map<String, dynamic>.from(e.cast<String, dynamic>())))
            .toList();
      }
    } catch (_) {}
    return [];
  }

  /// Whether a test has been completed today.
  bool get hasCompletedToday {
    final today = _dateKey(DateTime.now());
    return state?.completed == true && state?.dateKey == today;
  }

  /// Whether the user has already used the ad extra attempt today.
  /// Keyed by date — automatically expires the next day.
  bool get extraAttemptUsed {
    final today = _dateKey(DateTime.now());
    final box = Hive.box('ability_test');
    return box.get('extra_$today', defaultValue: false) == true;
  }

  /// Watch a rewarded ad to earn one extra ability test attempt today.
  /// Records the extra attempt mark so the user can start a new test.
  /// The extra attempt expires at midnight (next day).
  /// Returns [AdRewardResult.completed] if the ad was watched fully.
  Future<AdRewardResult> watchAdForExtraAttempt({
    required String adUnitId,
  }) async {
    final result = await AdServiceManager.instance.showRewarded(
      adUnitId: adUnitId,
      onReward: () {},
    );

    if (result == AdRewardResult.completed) {
      final today = _dateKey(DateTime.now());
      final box = Hive.box('ability_test');
      // Clear today's completed session so startSession() allows a new one
      await box.delete(today);
      await box.put('extra_$today', true);
      ref.invalidateSelf();
    }

    return result;
  }

  // ─── Persistence ────────────────────────────────────

  void _persist(AbilityTestSession session) {
    final box = Hive.box('ability_test');
    final resultsJson = <String, dynamic>{};
    session.modeResults.forEach((name, r) {
      resultsJson[name] = {
        'mode': r.mode.name,
        'level': r.level,
        'score': r.score,
        'accuracy': r.accuracy,
        'stars': r.stars,
        'correct': r.correct,
        'wrong': r.wrong,
        'maxCombo': r.maxCombo,
        'normalizedScore': r.normalizedScore,
      };
    });

    box.put(session.dateKey, {
      'dateKey': session.dateKey,
      'modeOrder': session.modeOrder.map((m) => m.name).toList(),
      'currentModeIndex': session.currentModeIndex,
      'modeResults': resultsJson,
      'completed': session.completed,
      'profile': session.profile?.toMap(),
      'completedAt': session.completedAt?.toIso8601String(),
    });
    state = session;
  }

  AbilityTestSession? _loadSession(String today) {
    try {
      final box = Hive.box('ability_test');
      final raw = box.get(today);
      if (raw == null) return null;

      final json = Map<String, dynamic>.from(
          (raw as Map).map((k, v) => MapEntry(k.toString(), v)));

      final modeOrder = ((json['modeOrder'] as List?) ?? [])
          .cast<String>()
          .map((name) => GameMode.values.firstWhere(
                (m) => m.name == name,
                orElse: () => GameMode.quickTap,
              ))
          .toList();

      final results = <String, AbilityTestModeResult>{};
      final resultsRaw = json['modeResults'];
      if (resultsRaw is Map) {
        resultsRaw.forEach((k, v) {
          if (v is Map) {
            final r = Map<String, dynamic>.from(
                v.map((kk, vv) => MapEntry(kk.toString(), vv)));
            final modeName = r['mode'] as String? ?? k.toString();
            final mode = GameMode.values.firstWhere(
              (m) => m.name == modeName,
              orElse: () => GameMode.quickTap,
            );
            results[k.toString()] = AbilityTestModeResult(
              mode: mode,
              level: r['level'] as int? ?? 1,
              score: r['score'] as int? ?? 0,
              accuracy: (r['accuracy'] as num?)?.toDouble() ?? 0,
              stars: r['stars'] as int? ?? 0,
              correct: r['correct'] as int? ?? 0,
              wrong: r['wrong'] as int? ?? 0,
              maxCombo: r['maxCombo'] as int? ?? 0,
              normalizedScore: (r['normalizedScore'] as num?)?.toDouble() ?? 0,
            );
          }
        });
      }

      AbilityTestProfile? profile;
      final profileMap = json['profile'];
      if (profileMap is Map) {
        profile = AbilityTestProfile(
          reaction: (profileMap['reaction'] as num?)?.toInt() ?? 0,
          inhibition: (profileMap['inhibition'] as num?)?.toInt() ?? 0,
          memory: (profileMap['memory'] as num?)?.toInt() ?? 0,
          visualAttention: (profileMap['visualAttention'] as num?)?.toInt() ?? 0,
          focus: (profileMap['focus'] as num?)?.toInt() ?? 0,
          concentration: (profileMap['concentration'] as num?)?.toInt() ?? 0,
        );
      }

      return AbilityTestSession(
        dateKey: json['dateKey'] as String,
        modeOrder: modeOrder,
        currentModeIndex: json['currentModeIndex'] as int? ?? -1,
        modeResults: results,
        completed: json['completed'] as bool? ?? false,
        profile: profile,
        completedAt: json['completedAt'] != null
            ? DateTime.tryParse(json['completedAt'] as String)
            : null,
      );
    } catch (e) {
      debugPrint('Failed to load ability test session: $e');
      return null;
    }
  }

  void _saveReport(AbilityTestSession session, AbilityTestProfile profile) {
    final perModeScores = <String, int>{};
    session.modeResults.forEach((name, r) {
      perModeScores[name] = r.normalizedScore.round();
    });

    final report = AbilityTestReport(
      completedAt: DateTime.now(),
      profile: profile,
      perModeScores: perModeScores,
    );

    final history = reportHistory..add(report);
    final trimmed = history.length > 90
        ? history.sublist(history.length - 90)
        : history;

    final box = Hive.box('settings');
    box.put(
      'ability_test_reports',
      jsonEncode(trimmed.map((r) => r.toJson()).toList()),
    );
  }

  static String _dateKey(DateTime d) {
    final y = d.year.toString().padLeft(4, '0');
    final m = d.month.toString().padLeft(2, '0');
    final day = d.day.toString().padLeft(2, '0');
    return '$y$m$day';
  }
}

final abilityTestProvider =
    NotifierProvider<AbilityTestNotifier, AbilityTestSession?>(
  AbilityTestNotifier.new,
);
