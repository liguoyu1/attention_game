import 'dart:convert';
import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive_flutter/hive_flutter.dart';
import '../models/game_mode.dart';

/// One session of the 5-stage ability check. The user plays 5
/// random-mode mini-games, each calibrated to their current skill
/// estimate. After the last stage, the session is marked `completed`
/// and the per-mode skill scores are updated.
class AssessmentSession {
  /// "YYYYMMDD" — at most one free session + one rewarded-ad bonus
  /// per day, persisted by date key.
  final String dateKey;
  final int stage;            // 1..5, 0 = not started
  final List<String> modeOrder; // length up to 5
  final List<int> levelOrder;   // level used at each stage
  final List<int> scores;        // score at each completed stage
  final List<double> accuracies;
  final List<int> stars;         // 0-3 per stage
  final bool completed;
  final bool isBonus;        // true when unlocked by rewarded ad

  const AssessmentSession({
    required this.dateKey,
    this.stage = 0,
    this.modeOrder = const [],
    this.levelOrder = const [],
    this.scores = const [],
    this.accuracies = const [],
    this.stars = const [],
    this.completed = false,
    this.isBonus = false,
  });

  AssessmentSession copyWith({
    int? stage,
    List<String>? modeOrder,
    List<int>? levelOrder,
    List<int>? scores,
    List<double>? accuracies,
    List<int>? stars,
    bool? completed,
    bool? isBonus,
  }) =>
      AssessmentSession(
        dateKey: dateKey,
        stage: stage ?? this.stage,
        modeOrder: modeOrder ?? this.modeOrder,
        levelOrder: levelOrder ?? this.levelOrder,
        scores: scores ?? this.scores,
        accuracies: accuracies ?? this.accuracies,
        stars: stars ?? this.stars,
        completed: completed ?? this.completed,
        isBonus: isBonus ?? this.isBonus,
      );
}

class AssessmentDailyState {
  final AssessmentSession freeSession;
  final AssessmentSession? bonusSession;
  const AssessmentDailyState({
    required this.freeSession,
    this.bonusSession,
  });

  bool get hasAnyCompleted => freeSession.completed ||
      (bonusSession?.completed ?? false);
  int get freeSessionsRemaining => freeSession.completed ? 0 : 1;
  int get bonusSessionsRemaining =>
      bonusSession == null ? 1 : (bonusSession!.completed ? 0 : 1);
}

/// Per-mode skill score 0-100, used to pick the next assessment
/// level. Persisted in `settings` box under key `ability_scores`.
class AbilityScores {
  final Map<String, int> byMode; // modeKey -> 0..100, default 50
  const AbilityScores({this.byMode = const {}});

  int forMode(GameMode mode) => byMode[mode.name] ?? 50;

  AbilityScores updated(GameMode mode, int newScore) {
    final next = Map<String, int>.from(byMode);
    next[mode.name] = newScore.clamp(0, 100);
    return AbilityScores(byMode: next);
  }

  /// Average across all modes that have been played. Used as the
  /// headline "ability score" on the home screen and report card.
  double get overall {
    if (byMode.isEmpty) return 50;
    final sum = byMode.values.fold<int>(0, (a, b) => a + b);
    return sum / byMode.length;
  }
}

/// One persisted assessment report — appended to the trend list
/// after a session completes. No Hive typeId (held in JSON-encoded
/// list inside the settings box, like `getAchievements`).
class AssessmentReport {
  final DateTime completedAt;
  final int overallScore;     // 0-100
  final Map<String, int> perMode; // modeKey -> score
  final int stagesCompleted;

  const AssessmentReport({
    required this.completedAt,
    required this.overallScore,
    required this.perMode,
    required this.stagesCompleted,
  });

  Map<String, dynamic> toJson() => {
        'completedAt': completedAt.toIso8601String(),
        'overallScore': overallScore,
        'perMode': perMode,
        'stagesCompleted': stagesCompleted,
      };

  factory AssessmentReport.fromJson(Map<String, dynamic> json) =>
      AssessmentReport(
        completedAt: DateTime.parse(json['completedAt'] as String),
        overallScore: json['overallScore'] as int,
        perMode: (json['perMode'] as Map).map(
          (k, v) => MapEntry(k.toString(), v as int),
        ),
        stagesCompleted: json['stagesCompleted'] as int,
      );
}

class AssessmentNotifier extends Notifier<AssessmentDailyState> {
  static const int _totalStages = 5;
  static const int _maxLevels = 20;

  @override
  AssessmentDailyState build() {
    final today = _dateKey(DateTime.now());
    final state = _loadDailyState(today);
    return state;
  }

  /// Whether the user is currently inside a session and on which
  /// stage (1..5) or 0 if not started.
  int get currentStage {
    final s = state.freeSession;
    if (s.completed) return 0;
    if (s.stage > 0) return s.stage;
    final b = state.bonusSession;
    if (b != null && !b.completed && b.stage > 0) return b.stage;
    return 0;
  }

  /// The session the user is currently playing through (or null
  /// when no session is in progress).
  AssessmentSession? get activeSession {
    if (!state.freeSession.completed && state.freeSession.stage > 0) {
      return state.freeSession;
    }
    final b = state.bonusSession;
    if (b != null && !b.completed && b.stage > 0) return b;
    return null;
  }

  /// Start a new free session. Returns false if the free session
  /// is already in progress or completed today.
  bool startFreeSession() {
    if (!state.freeSession.completed && state.freeSession.stage > 0) {
      return false; // already in progress
    }
    if (state.freeSession.completed) return false;
    _persist(
      state.freeSession.copyWith(stage: 1, isBonus: false),
      null,
    );
    return true;
  }

  /// Unlock a bonus session by watching a rewarded ad. Returns
  /// true when the bonus slot was created (i.e. wasn't already
  /// used today).
  bool unlockBonusSession() {
    if (state.bonusSession != null) return false;
    _persist(state.freeSession, AssessmentSession(
      dateKey: state.freeSession.dateKey,
      stage: 1,
      isBonus: true,
    ));
    return true;
  }

  /// Pick the mode + level for the next stage of the active
  /// session, calibrating to the user's current ability estimate.
  ({GameMode mode, int level}) nextStagePlan() {
    final session = activeSession;
    if (session == null) {
      throw StateError('nextStagePlan called with no active session');
    }
    final played = session.modeOrder.toSet();
    // Pick a mode the user hasn't been tested on in this session
    // yet, falling back to a random one if all 5 were already used.
    final candidates = GameMode.values
        .where((m) => m.totalLevels > 0 && !played.contains(m.name))
        .toList();
    final pool = candidates.isEmpty
        ? GameMode.values.where((m) => m.totalLevels > 0).toList()
        : candidates;
    final mode = pool[_rng.nextInt(pool.length)];
    final ability = abilityScores.forMode(mode);
    // Map ability 0-100 to level 1-20. 0-50 maps to levels 1-10
    // (easy/moderate), 50-100 maps to levels 10-20 (hard). Floors at
    // 1 to keep even a first-timer from being overwhelmed.
    final level = 1 + (ability * _maxLevels ~/ 100).clamp(0, _maxLevels - 1);
    return (mode: mode, level: level < 1 ? 1 : level);
  }

  /// Record the result of the most recent stage. `result` is the
  /// actual game outcome (score, accuracy, stars). Updates the
  /// session, the ability estimate for the played mode, and
  /// persists.
  void recordStageResult({
    required GameMode mode,
    required int level,
    required int score,
    required double accuracy,
    required int stars,
  }) {
    final session = activeSession;
    if (session == null) return;

    final newModeOrder = [...session.modeOrder, mode.name];
    final newLevelOrder = [...session.levelOrder, level];
    final newScores = [...session.scores, score];
    final newAcc = [...session.accuracies, accuracy];
    final newStars = [...session.stars, stars];

    final isLast = newModeOrder.length >= _totalStages;
    final updated = session.copyWith(
      stage: session.stage + 1,
      modeOrder: newModeOrder,
      levelOrder: newLevelOrder,
      scores: newScores,
      accuracies: newAcc,
      stars: newStars,
      completed: isLast,
    );

    if (session.isBonus) {
      _persist(state.freeSession, updated);
    } else {
      _persist(updated, state.bonusSession);
    }

    // Update ability estimate. A stage is "good" when the user got
    // 2+ stars AND accuracy >= 0.7. A stage is "poor" when 0 stars
    // OR accuracy < 0.3. Anything in between holds steady. We move
    // the ability score by ±5 per stage (one bucket of the 20-level
    // ladder) so the trend chart moves slowly enough to feel earned
    // but fast enough to react to real change.
    final prev = abilityScores.forMode(mode);
    int next;
    if (stars >= 2 && accuracy >= 0.7) {
      next = prev + 5;
    } else if (stars == 0 || accuracy < 0.3) {
      next = prev - 5;
    } else {
      next = prev;
    }
    _saveAbilityScores(abilityScores.updated(mode, next));

    // When the session completes, append a report to the trend.
    if (isLast) {
      _appendReport(updated);
    }
  }

  void abandonSession() {
    if (state.freeSession.stage > 0 && !state.freeSession.completed) {
      // Free session abandoned counts as completion (no retry). This
      // prevents the user from gaming the daily cap by starting
      // and quitting to reset state.
      final updated = state.freeSession.copyWith(completed: true);
      _persist(updated, state.bonusSession);
    }
    final b = state.bonusSession;
    if (b != null && b.stage > 0 && !b.completed) {
      _persist(state.freeSession, b.copyWith(completed: true));
    }
  }

  // ─── Persistence ─────────────────────────────────────

  AssessmentDailyState _loadDailyState(String today) {
    final box = Hive.box('assessment');
    final free = _readSession(box, '$today.free');
    final bonus = _readSession(box, '$today.bonus');
    return AssessmentDailyState(
      freeSession: free ??
          AssessmentSession(dateKey: today),
      bonusSession: bonus,
    );
  }

  AssessmentSession? _readSession(Box box, String key) {
    final raw = box.get(key);
    if (raw == null) return null;
    try {
      final json = Map<String, dynamic>.from(
          (raw as Map).map((k, v) => MapEntry(k.toString(), v)));
      return AssessmentSession(
        dateKey: json['dateKey'] as String,
        stage: json['stage'] as int? ?? 0,
        modeOrder: ((json['modeOrder'] as List?) ?? []).cast<String>(),
        levelOrder: ((json['levelOrder'] as List?) ?? []).cast<int>(),
        scores: ((json['scores'] as List?) ?? []).cast<int>(),
        accuracies: ((json['accuracies'] as List?) ?? [])
            .map((e) => (e as num).toDouble())
            .toList(),
        stars: ((json['stars'] as List?) ?? []).cast<int>(),
        completed: json['completed'] as bool? ?? false,
        isBonus: json['isBonus'] as bool? ?? false,
      );
    } catch (_) {
      return null;
    }
  }

  void _writeSession(Box box, String key, AssessmentSession s) {
    box.put(key, {
      'dateKey': s.dateKey,
      'stage': s.stage,
      'modeOrder': s.modeOrder,
      'levelOrder': s.levelOrder,
      'scores': s.scores,
      'accuracies': s.accuracies,
      'stars': s.stars,
      'completed': s.completed,
      'isBonus': s.isBonus,
    });
  }

  void _persist(AssessmentSession free, AssessmentSession? bonus) {
    final box = Hive.box('assessment');
    _writeSession(box, '${free.dateKey}.free', free);
    if (bonus != null) {
      _writeSession(box, '${free.dateKey}.bonus', bonus);
    } else {
      box.delete('${free.dateKey}.bonus');
    }
    state = AssessmentDailyState(freeSession: free, bonusSession: bonus);
  }

  // ─── Ability scores (persistent) ─────────────────────

  AbilityScores get abilityScores {
    final box = Hive.box('settings');
    final raw = box.get('ability_scores');
    if (raw is String) {
      try {
        final decoded = jsonDecode(raw) as Map;
        return AbilityScores(
          byMode: decoded.map(
            (k, v) => MapEntry(k.toString(), (v as num).toInt()),
          ),
        );
      } catch (_) {}
    }
    return const AbilityScores();
  }

  void _saveAbilityScores(AbilityScores scores) {
    final box = Hive.box('settings');
    box.put('ability_scores', jsonEncode(scores.byMode));
  }

  // ─── Report history (persistent) ─────────────────────

  List<AssessmentReport> get reportHistory {
    final box = Hive.box('settings');
    final raw = box.get('assessment_reports');
    if (raw is String) {
      try {
        final decoded = jsonDecode(raw) as List;
        return decoded
            .whereType<Map>()
            .map((e) => AssessmentReport.fromJson(
                Map<String, dynamic>.from(e.cast<String, dynamic>())))
            .toList();
      } catch (_) {}
    }
    return const [];
  }

  void _appendReport(AssessmentSession session) {
    final perMode = <String, int>{};
    for (var i = 0; i < session.modeOrder.length; i++) {
      perMode[session.modeOrder[i]] = session.scores[i];
    }
    final overall = perMode.isEmpty
        ? 0
        : (perMode.values.reduce((a, b) => a + b) / perMode.length).round();
    final report = AssessmentReport(
      completedAt: DateTime.now(),
      overallScore: overall,
      perMode: perMode,
      stagesCompleted: session.modeOrder.length,
    );
    final history = reportHistory..add(report);
    // Cap at 90 days of history so the box doesn't grow unbounded.
    final trimmed = history.length > 90
        ? history.sublist(history.length - 90)
        : history;
    final box = Hive.box('settings');
    box.put('assessment_reports',
        jsonEncode(trimmed.map((r) => r.toJson()).toList()));
  }

  // ─── Helpers ─────────────────────────────────────────

  static String _dateKey(DateTime d) {
    final y = d.year.toString().padLeft(4, '0');
    final m = d.month.toString().padLeft(2, '0');
    final day = d.day.toString().padLeft(2, '0');
    return '$y$m$day';
  }
}

final _rng = Random();

final assessmentProvider =
    NotifierProvider<AssessmentNotifier, AssessmentDailyState>(
  AssessmentNotifier.new,
);
