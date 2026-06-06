import 'dart:convert';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive_flutter/hive_flutter.dart';
import '../models/game_mode.dart';

/// One mode's progress within an assessment session using
/// **bisection search** to find the user's ability ceiling.
///
/// Each mode uses an abstract difficulty ladder of 1-100. The
/// test starts at the midpoint (50), then halves the search range
/// based on the result: pass → search higher, fail → search lower.
/// After 5-7 iterations, the ability score converges to
/// `ceil((low + high) / 2)`.
class AssessmentModeRun {
  final String modeName;
  final int low;          // 0-100, lowest failed level
  final int high;         // 0-100, highest passed level
  final int current;      // 1-100, level being tested now
  final int attempts;     // number of attempts in this run
  final bool finished;    // true when search converged or user quit
  final List<int> tried;  // history of tested levels

  const AssessmentModeRun({
    required this.modeName,
    this.low = 0,
    this.high = 100,
    this.current = 50,
    this.attempts = 0,
    this.finished = false,
    this.tried = const [],
  });

  /// Final ability score 0-100 (midpoint of converged interval).
  int get ability => ((low + high) / 2).round();

  AssessmentModeRun copyWith({
    int? low,
    int? high,
    int? current,
    int? attempts,
    bool? finished,
    List<int>? tried,
  }) =>
      AssessmentModeRun(
        modeName: modeName,
        low: low ?? this.low,
        high: high ?? this.high,
        current: current ?? this.current,
        attempts: attempts ?? this.attempts,
        finished: finished ?? this.finished,
        tried: tried ?? this.tried,
      );
}

/// One assessment session: the order of modes to play and the
/// per-mode progress for each. Persisted in `assessment` box by date.
class AssessmentSession {
  /// "YYYYMMDD" — one free + one bonus per day
  final String dateKey;
  final List<String> modeOrder;     // order to play the 5 modes
  final int currentModeIndex;        // 0..4, -1 if not started
  final Map<String, AssessmentModeRun> modeProgress; // by mode name
  final bool completed;
  final bool isBonus;

  const AssessmentSession({
    required this.dateKey,
    this.modeOrder = const [],
    this.currentModeIndex = -1,
    this.modeProgress = const {},
    this.completed = false,
    this.isBonus = false,
  });

  AssessmentModeRun? get currentModeRun {
    if (currentModeIndex < 0 || currentModeIndex >= modeOrder.length) {
      return null;
    }
    final name = modeOrder[currentModeIndex];
    return modeProgress[name];
  }

  AssessmentSession copyWith({
    List<String>? modeOrder,
    int? currentModeIndex,
    Map<String, AssessmentModeRun>? modeProgress,
    bool? completed,
    bool? isBonus,
  }) =>
      AssessmentSession(
        dateKey: dateKey,
        modeOrder: modeOrder ?? this.modeOrder,
        currentModeIndex: currentModeIndex ?? this.currentModeIndex,
        modeProgress: modeProgress ?? this.modeProgress,
        completed: completed ?? this.completed,
        isBonus: isBonus ?? this.isBonus,
      );
}

class AssessmentDailyState {
  final AssessmentSession freeSession;
  final AssessmentSession? bonusSession;
  const AssessmentDailyState({required this.freeSession, this.bonusSession});

  bool get hasAnyCompleted => freeSession.completed ||
      (bonusSession?.completed ?? false);
  int get freeSessionsRemaining => freeSession.completed ? 0 : 1;
  int get bonusSessionsRemaining =>
      bonusSession == null ? 1 : (bonusSession!.completed ? 0 : 1);
}

/// Per-mode ability score 0-100, used to pick the next assessment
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

  /// Average across all modes that have been played.
  double get overall {
    if (byMode.isEmpty) return 50;
    final sum = byMode.values.fold<int>(0, (a, b) => a + b);
    return sum / byMode.length;
  }
}

/// Per-mode EMA-smoothed ability scores for trend tracking.
/// Stored as `ability_ema_short` and `ability_ema_long` JSON maps.
class AbilityTrend {
  final Map<String, double> emaShort; // α=0.4 (N≈3)
  final Map<String, double> emaLong;  // α=0.1 (N≈18)
  final Map<String, double> momentum; // emaShort - emaLong

  const AbilityTrend({
    this.emaShort = const {},
    this.emaLong = const {},
    this.momentum = const {},
  });

  AbilityTrend updated(String mode, double newScore) {
    final s = Map<String, double>.from(emaShort);
    final l = Map<String, double>.from(emaLong);
    final m = Map<String, double>.from(momentum);
    final prevS = s[mode] ?? newScore;
    final prevL = l[mode] ?? newScore;
    s[mode] = 0.4 * newScore + 0.6 * prevS;
    l[mode] = 0.1 * newScore + 0.9 * prevL;
    m[mode] = s[mode]! - l[mode]!;
    return AbilityTrend(emaShort: s, emaLong: l, momentum: m);
  }
}

/// One persisted assessment report — appended to the trend list
/// after a session completes.
class AssessmentReport {
  final DateTime completedAt;
  final int overallScore;     // 0-100 composite
  final Map<String, int> perMode; // modeKey -> 0-100 ability score
  final Map<String, int> maxLevels; // modeKey -> max level cleared (1-10)
  final int stagesCompleted;

  const AssessmentReport({
    required this.completedAt,
    required this.overallScore,
    required this.perMode,
    required this.maxLevels,
    required this.stagesCompleted,
  });

  Map<String, dynamic> toJson() => {
        'completedAt': completedAt.toIso8601String(),
        'overallScore': overallScore,
        'perMode': perMode,
        'maxLevels': maxLevels,
        'stagesCompleted': stagesCompleted,
      };

  factory AssessmentReport.fromJson(Map<String, dynamic> json) =>
      AssessmentReport(
        completedAt: DateTime.parse(json['completedAt'] as String),
        overallScore: json['overallScore'] as int,
        perMode: (json['perMode'] as Map).map(
          (k, v) => MapEntry(k.toString(), v as int),
        ),
        maxLevels: (json['maxLevels'] as Map?)?.map(
              (k, v) => MapEntry(k.toString(), v as int),
            ) ??
            {},
        stagesCompleted: json['stagesCompleted'] as int,
      );
}

class AssessmentNotifier extends Notifier<AssessmentDailyState> {
  static const int _totalModes = 5;        // 5 modes per session
  static const int _maxAttempts = 7;       // bisection: 2^7 = 128 partitions
  static const int _abstractMin = 1;       // abstract difficulty floor
  static const int _abstractMax = 100;     // abstract difficulty ceiling

  /// Per-mode consecutive-failure tolerance. Higher tolerance for
  /// modes with steeper learning curves (N-Back, Visual Search).
  static const Map<String, int> _failureTolerance = {
    'quickTap': 2,
    'colorClash': 2,
    'dualNBack': 4,
    'visualSearch': 3,
    'focusTrack': 3,
  };

  int _toleranceFor(String modeName) =>
      _failureTolerance[modeName] ?? 3;

  /// Map abstract difficulty 1-100 to game level 1-20.
  /// 1-20 → L1, 21-40 → L2, ..., 81-100 → L20. This gives 100
  /// discrete steps over 20 actual game levels, with each level
  /// representing ~5 abstract steps.
  int _abstractToGameLevel(int abstract) {
    final clamped = abstract.clamp(_abstractMin, _abstractMax);
    // (abstract-1)/5 + 1, clamped to 1-20
    return ((clamped - 1) ~/ 5 + 1).clamp(1, 20);
  }

  @override
  AssessmentDailyState build() {
    final today = _dateKey(DateTime.now());
    return _loadDailyState(today);
  }

  /// Whether the user is currently inside a session (free or bonus)
  /// in progress.
  int get currentModeIndex {
    final s = state.freeSession;
    if (s.completed) {
      final b = state.bonusSession;
      if (b != null && !b.completed) return b.currentModeIndex;
      return -1;
    }
    return s.currentModeIndex;
  }

  /// The session the user is currently playing through (or null
  /// when no session is in progress).
  AssessmentSession? get activeSession {
    if (!state.freeSession.completed && state.freeSession.currentModeIndex >= 0) {
      return state.freeSession;
    }
    final b = state.bonusSession;
    if (b != null && !b.completed && b.currentModeIndex >= 0) return b;
    return null;
  }

  /// Start a new free session. Picks a random order of 5 modes
  /// and seeds per-mode progress at level 1. Returns false if
  /// the free session is already in progress or completed today.
  bool startFreeSession() {
    if (state.freeSession.completed) return false;
    if (state.freeSession.currentModeIndex >= 0) return false;
    _persist(
      _buildFreshSession(state.freeSession.dateKey, isBonus: false),
      state.bonusSession,
    );
    return true;
  }

  /// Unlock a bonus session (placeholder; bonus flow not yet wired).
  bool unlockBonusSession() {
    if (state.bonusSession != null) return false;
    _persist(
      state.freeSession,
      _buildFreshSession(state.freeSession.dateKey, isBonus: true),
    );
    return true;
  }

  AssessmentSession _buildFreshSession(String dateKey, {required bool isBonus}) {
    final order = _shuffledModeOrder();
    final progress = <String, AssessmentModeRun>{};
    for (final m in order) {
      progress[m] = AssessmentModeRun(modeName: m);
    }
    return AssessmentSession(
      dateKey: dateKey,
      modeOrder: order,
      currentModeIndex: 0,
      modeProgress: progress,
      isBonus: isBonus,
    );
  }

  List<String> _shuffledModeOrder() {
    final names = GameMode.values
        .where((m) => m.totalLevels > 0)
        .map((m) => m.name)
        .toList();
    names.shuffle(Random());
    return names;
  }

  /// The level to play next for the currently-active mode run.
  /// Returns null when there's no active mode run or it's done.
  ({GameMode mode, int level})? nextStagePlan() {
    final session = activeSession;
    if (session == null) return null;
    final run = session.currentModeRun;
    if (run == null || run.finished) return null;

    final mode = GameMode.values.firstWhere(
      (m) => m.name == run.modeName,
      orElse: () => GameMode.quickTap,
    );
    // Map abstract difficulty 1-100 to game level 1-20.
    final gameLevel = _abstractToGameLevel(run.current);
    return (mode: mode, level: gameLevel);
  }

  /// Record the result of the most recent attempt. Uses **bisection
  /// search**: passed → narrow search upward; failed → narrow
  /// search downward. Search converges in log2(N) = 7 steps for
  /// N=100.
  void recordStageResult({
    required GameMode mode,
    required int gameLevel,
    required int score,
    required double accuracy,
    required int stars,
  }) {
    final session = activeSession;
    if (session == null) return;
    final run = session.currentModeRun;
    if (run == null || run.finished) return;

    final passed = stars >= 1;
    // Reverse-map: which abstract level did we just test?
    final tested = run.current;

    // Bisection update
    int newLow = run.low;
    int newHigh = run.high;
    if (passed) {
      newHigh = tested;
    } else {
      newLow = tested;
    }
    final newAttempts = run.attempts + 1;
    final newTried = [...run.tried, tested];

    // Pick next test point: midpoint of new interval, rounded.
    int nextCurrent;
    if (newAttempts >= _maxAttempts) {
      // Search converged; done.
      nextCurrent = tested;
    } else {
      nextCurrent = ((newLow + newHigh) / 2).round();
      // Avoid testing the same level twice
      if (newTried.contains(nextCurrent)) {
        nextCurrent = (nextCurrent + 1).clamp(_abstractMin, _abstractMax);
      }
    }

    final isFinished = newAttempts >= _maxAttempts ||
        (newHigh - newLow <= 2); // converged within ±2 points

    final updatedRun = run.copyWith(
      low: newLow,
      high: newHigh,
      current: nextCurrent,
      attempts: newAttempts,
      finished: isFinished,
      tried: newTried,
    );

    final newProgress = Map<String, AssessmentModeRun>.from(session.modeProgress);
    newProgress[run.modeName] = updatedRun;

    // Update ability score: per-mode ability = (low + high) / 2 (0-100)
    final newAbility = updatedRun.ability;
    _saveAbilityScores(abilityScores.updated(mode, newAbility));
    _saveAbilityTrend(abilityTrend.updated(mode.name, newAbility.toDouble()));

    // Check if current mode is done; if so, move to next mode
    var nextIndex = session.currentModeIndex;
    if (updatedRun.finished) {
      nextIndex = session.currentModeIndex + 1;
    }

    final sessionCompleted = nextIndex >= _totalModes;
    final updatedSession = session.copyWith(
      currentModeIndex: sessionCompleted ? session.currentModeIndex : nextIndex,
      modeProgress: newProgress,
      completed: sessionCompleted,
    );

    if (session.isBonus) {
      _persist(state.freeSession, updatedSession);
    } else {
      _persist(updatedSession, state.bonusSession);
    }

    if (sessionCompleted) {
      _appendReport(updatedSession);
      debugPrint('Assessment completed: composite=${compositeScore(updatedSession)}');
    }
  }

  /// Move to the next mode without playing the current one.
  /// Used when a user backs out of a level.
  void skipCurrentMode() {
    final session = activeSession;
    if (session == null) return;
    final run = session.currentModeRun;
    if (run == null || run.finished) return;

    final newProgress = Map<String, AssessmentModeRun>.from(session.modeProgress);
    newProgress[run.modeName] = run.copyWith(finished: true);

    final nextIndex = session.currentModeIndex + 1;
    final sessionCompleted = nextIndex >= _totalModes;
    final updatedSession = session.copyWith(
      currentModeIndex: sessionCompleted ? session.currentModeIndex : nextIndex,
      modeProgress: newProgress,
      completed: sessionCompleted,
    );

    if (session.isBonus) {
      _persist(state.freeSession, updatedSession);
    } else {
      _persist(updatedSession, state.bonusSession);
    }

    if (sessionCompleted) _appendReport(updatedSession);
  }

  void abandonSession() {
    final session = activeSession;
    if (session == null) return;
    final updated = session.copyWith(completed: true);
    if (session.isBonus) {
      _persist(state.freeSession, updated);
    } else {
      _persist(updated, state.bonusSession);
    }
  }

  // ─── Scoring (per-session composite) ───────────────────

  /// Composite ability score (0-100) using geometric mean of
  /// per-mode raw scores (0-100). GM penalizes the weakest mode.
  int compositeScore(AssessmentSession session) {
    final perMode = <int>[];
    for (final m in GameMode.values) {
      if (m.totalLevels <= 0) continue;
      final run = session.modeProgress[m.name];
      // per-mode ability 0-100 = midpoint of converged interval
      final score = run?.ability ?? 0;
      perMode.add(score);
    }
    if (perMode.isEmpty) return 0;
    // GM: (Π (s+1))^(1/n) - 1; +1 to avoid log(0)
    final product = perMode.fold<double>(1, (acc, s) => acc * (s + 1));
    final gm = pow(product, 1 / perMode.length) - 1;
    return gm.clamp(0, 100).round();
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
      final progress = <String, AssessmentModeRun>{};
      final progressRaw = json['modeProgress'];
      if (progressRaw is Map) {
        progressRaw.forEach((k, v) {
          if (v is Map) {
            final p = Map<String, dynamic>.from(
                v.map((kk, vv) => MapEntry(kk.toString(), vv)));
            progress[k.toString()] = AssessmentModeRun(
              modeName: k.toString(),
              low: p['low'] as int? ?? 0,
              high: p['high'] as int? ?? 100,
              current: p['current'] as int? ?? 50,
              attempts: p['attempts'] as int? ?? 0,
              finished: p['finished'] as bool? ?? false,
              tried: ((p['tried'] as List?) ?? []).cast<int>(),
            );
          }
        });
      }
      return AssessmentSession(
        dateKey: json['dateKey'] as String,
        currentModeIndex: json['currentModeIndex'] as int? ?? -1,
        modeOrder: ((json['modeOrder'] as List?) ?? []).cast<String>(),
        modeProgress: progress,
        completed: json['completed'] as bool? ?? false,
        isBonus: json['isBonus'] as bool? ?? false,
      );
    } catch (_) {
      return null;
    }
  }

  void _writeSession(Box box, String key, AssessmentSession s) {
    final progressJson = <String, dynamic>{};
    s.modeProgress.forEach((name, run) {
      progressJson[name] = {
        'low': run.low,
        'high': run.high,
        'current': run.current,
        'attempts': run.attempts,
        'finished': run.finished,
        'tried': run.tried,
      };
    });
    box.put(key, {
      'dateKey': s.dateKey,
      'modeOrder': s.modeOrder,
      'currentModeIndex': s.currentModeIndex,
      'modeProgress': progressJson,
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

  AbilityTrend get abilityTrend {
    final box = Hive.box('settings');
    final short = _readDoubleMap(box, 'ability_ema_short');
    final long = _readDoubleMap(box, 'ability_ema_long');
    final mom = _readDoubleMap(box, 'ability_momentum');
    return AbilityTrend(emaShort: short, emaLong: long, momentum: mom);
  }

  Map<String, double> _readDoubleMap(Box box, String key) {
    final raw = box.get(key);
    if (raw is String) {
      try {
        return (jsonDecode(raw) as Map).map(
          (k, v) => MapEntry(k.toString(), (v as num).toDouble()),
        );
      } catch (_) {}
    }
    return {};
  }

  void _saveAbilityTrend(AbilityTrend trend) {
    final box = Hive.box('settings');
    box.put('ability_ema_short', jsonEncode(trend.emaShort));
    box.put('ability_ema_long', jsonEncode(trend.emaLong));
    box.put('ability_momentum', jsonEncode(trend.momentum));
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
    final maxLevels = <String, int>{};
    for (final m in GameMode.values) {
      if (m.totalLevels <= 0) continue;
      final run = session.modeProgress[m.name];
      final ability = run?.ability ?? 0;
      perMode[m.name] = ability;
      maxLevels[m.name] = run?.high ?? 0;
    }
    final composite = compositeScore(session);
    final report = AssessmentReport(
      completedAt: DateTime.now(),
      overallScore: composite,
      perMode: perMode,
      maxLevels: maxLevels,
      stagesCompleted: session.modeProgress.values
          .where((r) => r.attempts > 0)
          .length,
    );
    final history = reportHistory..add(report);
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
