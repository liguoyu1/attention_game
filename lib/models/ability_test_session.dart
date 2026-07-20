import '../models/game_mode.dart';
import '../i18n/app_localizations.dart';

/// One mode's result within an ability test session.
class AbilityTestModeResult {
  final GameMode mode;
  final int level;
  final int score;
  final double accuracy;
  final int stars;
  final int correct;
  final int wrong;
  final int maxCombo;
  final double normalizedScore; // 0-100

  const AbilityTestModeResult({
    required this.mode,
    required this.level,
    required this.score,
    required this.accuracy,
    required this.stars,
    required this.correct,
    required this.wrong,
    required this.maxCombo,
    required this.normalizedScore,
  });

  factory AbilityTestModeResult.fromGameResult({
    required GameMode mode,
    required int level,
    required int score,
    required double accuracy,
    required int stars,
    required int correct,
    required int wrong,
    required int maxCombo,
  }) {
    // Normalize: stars 50% + accuracy 50%
    final starScore = (stars / 3.0) * 50.0;
    final accBonus = accuracy * 50.0;
    final normalized = (starScore + accBonus).clamp(0.0, 100.0);
    return AbilityTestModeResult(
      mode: mode,
      level: level,
      score: score,
      accuracy: accuracy,
      stars: stars,
      correct: correct,
      wrong: wrong,
      maxCombo: maxCombo,
      normalizedScore: normalized,
    );
  }
}

/// 6-dimension ability profile computed from test results.
class AbilityTestProfile {
  /// Reaction speed & processing (Quick Tap)
  final int reaction;

  /// Inhibition control (Color Clash / Stroop)
  final int inhibition;

  /// Working memory (Dual N-Back)
  final int memory;

  /// Visual attention & search (Visual Search)
  final int visualAttention;

  /// Sustained attention & focus (Focus Track)
  final int focus;

  /// Visual concentration (optional; legacy tests do not provide it)
  final int concentration;

  const AbilityTestProfile({
    required this.reaction,
    required this.inhibition,
    required this.memory,
    required this.visualAttention,
    required this.focus,
    this.concentration = 0,
  });

  double get overall =>
      (reaction +
          inhibition +
          memory +
          visualAttention +
          focus +
          concentration) /
      6.0;

  /// Key of the highest-scoring dimension
  String get primaryDimension {
    final map = <String, int>{
      'reaction': reaction,
      'inhibition': inhibition,
      'memory': memory,
      'visualAttention': visualAttention,
      'focus': focus,
      'concentration': concentration,
    };
    final entries = map.entries.where((e) => e.value > 0).toList();
    if (entries.isEmpty) return '';
    entries.sort((a, b) => b.value.compareTo(a.value));
    return entries.first.key;
  }

  /// Key of the lowest-scoring dimension
  String get weakestDimension {
    final map = <String, int>{
      'reaction': reaction,
      'inhibition': inhibition,
      'memory': memory,
      'visualAttention': visualAttention,
      'focus': focus,
      'concentration': concentration,
    };
    final entries = map.entries.where((e) => e.value > 0).toList();
    if (entries.isEmpty) return '';
    entries.sort((a, b) => a.value.compareTo(b.value));
    return entries.last.key;
  }

  Map<String, int> toMap() => {
    'reaction': reaction,
    'inhibition': inhibition,
    'memory': memory,
    'visualAttention': visualAttention,
    'focus': focus,
    'concentration': concentration,
  };

  /// Compute profile from per-mode results.
  /// Each mode maps 1:1 to a dimension:
  ///   quickTap → reaction
  ///   colorClash → inhibition
  ///   dualNBack → memory
  ///   visualSearch → visualAttention
  ///   focusTrack → focus
  factory AbilityTestProfile.fromResults(List<AbilityTestModeResult> results) {
    final scores = <String, double>{};
    for (final r in results) {
      final dim = _dimensionForMode(r.mode);
      scores[dim] = r.normalizedScore;
    }
    return AbilityTestProfile(
      reaction: (scores['reaction'] ?? 0).round().clamp(0, 100),
      inhibition: (scores['inhibition'] ?? 0).round().clamp(0, 100),
      memory: (scores['memory'] ?? 0).round().clamp(0, 100),
      visualAttention: (scores['visualAttention'] ?? 0).round().clamp(0, 100),
      focus: (scores['focus'] ?? 0).round().clamp(0, 100),
      concentration: (scores['concentration'] ?? 0).round().clamp(0, 100),
    );
  }

  static String _dimensionForMode(GameMode mode) {
    switch (mode) {
      case GameMode.quickTap:
        return 'reaction';
      case GameMode.colorClash:
        return 'inhibition';
      case GameMode.dualNBack:
        return 'memory';
      case GameMode.visualSearch:
        return 'visualAttention';
      case GameMode.focusTrack:
        return 'focus';
      case GameMode.schulteGrid:
        return 'concentration';
    }
  }
}

/// Level label for ability test scores.
enum AbilityLevel {
  excellent,
  good,
  average,
  needsWork,
  beginner;

  static AbilityLevel forScore(int score) {
    if (score >= 85) return excellent;
    if (score >= 70) return good;
    if (score >= 50) return average;
    if (score >= 30) return needsWork;
    return beginner;
  }

  String get displayName => englishName;

  String get englishName {
    switch (this) {
      case excellent:
        return 'Excellent';
      case good:
        return 'Good';
      case average:
        return 'Average';
      case needsWork:
        return 'Needs Work';
      case beginner:
        return 'Beginner';
    }
  }

  String localizedDisplayName(AppLocalizations l10n) {
    switch (this) {
      case excellent:
        return l10n.abilityLevelExcellent;
      case good:
        return l10n.abilityLevelGood;
      case average:
        return l10n.abilityLevelAverage;
      case needsWork:
        return l10n.abilityLevelNeedsWork;
      case beginner:
        return l10n.abilityLevelBeginner;
    }
  }

  String get emoji {
    switch (this) {
      case excellent:
        return '🏆';
      case good:
        return '🌟';
      case average:
        return '👍';
      case needsWork:
        return '💪';
      case beginner:
        return '🌱';
    }
  }
}

/// An ability test session: the order of modes to play and
/// the per-mode results. Persisted in `ability_test` box.
class AbilityTestSession {
  /// "YYYYMMDD"
  final String dateKey;
  final List<GameMode> modeOrder;
  final int currentModeIndex; // 0..5, -1 if not started
  final Map<String, AbilityTestModeResult> modeResults; // by mode name
  final bool completed;
  final AbilityTestProfile? profile;
  final DateTime? completedAt;

  const AbilityTestSession({
    required this.dateKey,
    this.modeOrder = const [],
    this.currentModeIndex = -1,
    this.modeResults = const {},
    this.completed = false,
    this.profile,
    this.completedAt,
  });

  GameMode? get currentMode {
    if (currentModeIndex < 0 || currentModeIndex >= modeOrder.length) {
      return null;
    }
    return modeOrder[currentModeIndex];
  }

  AbilityTestSession copyWith({
    List<GameMode>? modeOrder,
    int? currentModeIndex,
    Map<String, AbilityTestModeResult>? modeResults,
    bool? completed,
    AbilityTestProfile? profile,
    DateTime? completedAt,
  }) => AbilityTestSession(
    dateKey: dateKey,
    modeOrder: modeOrder ?? this.modeOrder,
    currentModeIndex: currentModeIndex ?? this.currentModeIndex,
    modeResults: modeResults ?? this.modeResults,
    completed: completed ?? this.completed,
    profile: profile ?? this.profile,
    completedAt: completedAt ?? this.completedAt,
  );
}
