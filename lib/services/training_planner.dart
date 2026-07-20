import '../models/cognitive_profile.dart';
import '../models/game_mode.dart';

/// A recommended training item.
class TrainingRecommendation {
  final GameMode mode;
  final int level;
  final String reason;
  final int priority;

  TrainingRecommendation({
    required this.mode,
    required this.level,
    required this.reason,
    required this.priority,
  });
}

/// Dimension labels (used by planner, displayed via i18n in UI).
const Map<String, String> dimLabelMap = {
  'attention': 'attention',
  'memory': 'memory',
  'reaction': 'reaction',
  'inhibition': 'inhibition',
  'focus': 'focus',
  'concentration': 'concentration',
};

/// Rule-based training planner.
/// Algorithm: find weakest dimension → recommend best game mode for it.
/// NOTE: reason strings are i18n keys. Callers should translate them
/// using AppLocalizations before displaying.
class TrainingPlanner {
  static const _dimensionToMode = {
    'attention': GameMode.visualSearch,
    'memory': GameMode.dualNBack,
    'reaction': GameMode.quickTap,
    'inhibition': GameMode.colorClash,
    'focus': GameMode.focusTrack,
    'concentration': GameMode.schulteGrid,
  };

  /// Get today's top recommendation.
  /// reason uses keys: 'trainingReasonKeepFit', 'trainingReasonImprove'
  static TrainingRecommendation recommendDay(
    CognitiveProfile profile,
    int todayGamesPlayed,
  ) {
    final dims = _getOrderedDimensions(profile);

    if (dims.isEmpty || (dims.values.every((v) => v >= 70))) {
      final modes = GameMode.values;
      final mode = modes[todayGamesPlayed % modes.length];
      return TrainingRecommendation(
        mode: mode,
        level: _recommendLevel(profile, mode),
        reason: 'trainingReasonKeepFit',
        priority: 1,
      );
    }

    final weakestDim = dims.entries.first;
    final mode = _dimensionToMode[weakestDim.key] ?? GameMode.quickTap;

    return TrainingRecommendation(
      mode: mode,
      level: _recommendLevel(profile, mode),
      reason:
          'trainingReasonImprove:${dimLabelMap[weakestDim.key] ?? weakestDim.key}:${weakestDim.value}',
      priority: 1,
    );
  }

  /// Get a full mode plan.
  /// reason uses keys: 'trainingReasonBeginner', 'trainingReasonStrengthen', 'trainingReasonComprehensive'
  static List<TrainingRecommendation> recommendWeek(CognitiveProfile profile) {
    final dims = _getOrderedDimensions(profile);
    final recommendations = <TrainingRecommendation>[];

    if (dims.isEmpty) {
      return GameMode.values.toList().asMap().entries.map((e) {
        return TrainingRecommendation(
          mode: e.value,
          level: 1,
          reason: 'trainingReasonBeginner',
          priority: e.key + 1,
        );
      }).toList();
    }

    final weakDims = dims.entries.take(3).toList();
    for (int i = 0; i < weakDims.length; i++) {
      final mode = _dimensionToMode[weakDims[i].key] ?? GameMode.quickTap;
      recommendations.add(
        TrainingRecommendation(
          mode: mode,
          level: _recommendLevel(profile, mode),
          reason:
              'trainingReasonStrengthen:${dimLabelMap[weakDims[i].key] ?? weakDims[i].key}',
          priority: i + 1,
        ),
      );
    }

    final remainingModes = GameMode.values
        .where((m) => !recommendations.any((r) => r.mode == m))
        .toList();
    for (int i = 0; i < 2 && i < remainingModes.length; i++) {
      recommendations.add(
        TrainingRecommendation(
          mode: remainingModes[i],
          level: _recommendLevel(profile, remainingModes[i]),
          reason: 'trainingReasonComprehensive',
          priority: recommendations.length + 1,
        ),
      );
    }
    return recommendations;
  }

  static Map<String, int> _getOrderedDimensions(CognitiveProfile profile) {
    final map = <String, int>{
      'attention': profile.attention,
      'memory': profile.memory,
      'reaction': profile.reaction,
      'inhibition': profile.inhibition,
      'focus': profile.focus,
      'concentration': profile.concentration,
    };
    final sorted = map.entries.toList()
      ..sort((a, b) => a.value.compareTo(b.value));
    return {for (var e in sorted) e.key: e.value};
  }

  static int _recommendLevel(CognitiveProfile profile, GameMode mode) {
    final avg =
        (profile.attention +
            profile.memory +
            profile.reaction +
            profile.inhibition +
            profile.focus +
            profile.concentration) ~/
        6;
    if (avg < 30) return (mode.difficulty * 2).round().clamp(1, 5);
    if (avg < 50) return (mode.difficulty * 3 + 2).round().clamp(3, 8);
    if (avg < 70) return (mode.difficulty * 4 + 4).round().clamp(5, 12);
    return (mode.difficulty * 5 + 6).round().clamp(8, 18);
  }
}

/// Resolve a reason string from TrainingPlanner into a displayable i18n string.
String resolveReason(String reason, dynamic l10n) {
  // Map dimension key to localized name
  String localizedDimension(String key) {
    switch (key) {
      case 'attention':
        return l10n.attention;
      case 'memory':
        return l10n.memory;
      case 'reaction':
        return l10n.reaction;
      case 'inhibition':
        return l10n.inhibition;
      case 'focus':
        return l10n.focus;
      case 'concentration':
        return l10n.gameSchulteGrid;
      default:
        return key;
    }
  }

  if (reason == 'trainingReasonKeepFit') {
    return l10n.trainingReasonKeepFit;
  }
  if (reason == 'trainingReasonBeginner') {
    return l10n.trainingReasonBeginner;
  }
  if (reason == 'trainingReasonComprehensive') {
    return l10n.trainingReasonComprehensive;
  }
  if (reason.startsWith('trainingReasonImprove:')) {
    final parts = reason.split(':');
    final dim = parts.length > 1 ? localizedDimension(parts[1]) : '';
    final score = parts.length > 2 ? parts[2] : '';
    return '${l10n.trainingReasonImprove(dim)}（${l10n.trainingReasonCurrentScore(score)}）';
  }
  if (reason.startsWith('trainingReasonStrengthen:')) {
    final parts = reason.split(':');
    final dim = parts.length > 1 ? localizedDimension(parts[1]) : '';
    return l10n.trainingReasonStrengthen(dim);
  }
  return reason;
}
