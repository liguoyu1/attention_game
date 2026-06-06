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

/// Rule-based training planner.
/// Algorithm: find weakest dimension → recommend best game mode for it.
class TrainingPlanner {
  static const _dimensionToMode = {
    'attention': GameMode.visualSearch,
    'memory': GameMode.dualNBack,
    'reaction': GameMode.quickTap,
    'inhibition': GameMode.colorClash,
    'focus': GameMode.focusTrack,
  };

  /// Get today's top recommendation.
  static TrainingRecommendation recommendDay(CognitiveProfile profile, int todayGamesPlayed) {
    final dims = _getOrderedDimensions(profile);

    if (dims.isEmpty || (dims.values.every((v) => v >= 70))) {
      final modes = GameMode.values;
      final mode = modes[todayGamesPlayed % modes.length];
      return TrainingRecommendation(
        mode: mode,
        level: _recommendLevel(profile, mode),
        reason: '综合训练 · 保持状态',
        priority: 1,
      );
    }

    final weakestDim = dims.entries.first;
    final mode = _dimensionToMode[weakestDim.key] ?? GameMode.quickTap;

    return TrainingRecommendation(
      mode: mode,
      level: _recommendLevel(profile, mode),
      reason: '提升${_dimLabel(weakestDim.key)}（当前 ${weakestDim.value}分）',
      priority: 1,
    );
  }

  /// Get a full week plan (5 days).
  static List<TrainingRecommendation> recommendWeek(CognitiveProfile profile) {
    final dims = _getOrderedDimensions(profile);
    final recommendations = <TrainingRecommendation>[];

    if (dims.isEmpty) {
      return GameMode.values.take(5).toList().asMap().entries.map((e) {
        return TrainingRecommendation(mode: e.value, level: 1, reason: '起步训练', priority: e.key + 1);
      }).toList();
    }

    final weakDims = dims.entries.take(3).toList();
    for (int i = 0; i < weakDims.length; i++) {
      final mode = _dimensionToMode[weakDims[i].key] ?? GameMode.quickTap;
      recommendations.add(TrainingRecommendation(
        mode: mode, level: _recommendLevel(profile, mode),
        reason: '强化${_dimLabel(weakDims[i].key)}', priority: i + 1,
      ));
    }

    final remainingModes = GameMode.values.where((m) => !recommendations.any((r) => r.mode == m)).toList();
    for (int i = 0; i < 2 && i < remainingModes.length; i++) {
      recommendations.add(TrainingRecommendation(
        mode: remainingModes[i], level: _recommendLevel(profile, remainingModes[i]),
        reason: '综合训练', priority: recommendations.length + 1,
      ));
    }
    return recommendations;
  }

  static Map<String, int> _getOrderedDimensions(CognitiveProfile profile) {
    final map = <String, int>{
      'attention': profile.attention, 'memory': profile.memory,
      'reaction': profile.reaction, 'inhibition': profile.inhibition,
      'focus': profile.focus,
    };
    final sorted = map.entries.toList()..sort((a, b) => a.value.compareTo(b.value));
    return {for (var e in sorted) e.key: e.value};
  }

  static int _recommendLevel(CognitiveProfile profile, GameMode mode) {
    final avg = (profile.attention + profile.memory + profile.reaction + profile.inhibition + profile.focus) ~/ 5;
    if (avg < 30) return (mode.difficulty * 2).round().clamp(1, 5);
    if (avg < 50) return (mode.difficulty * 3 + 2).round().clamp(3, 8);
    if (avg < 70) return (mode.difficulty * 4 + 4).round().clamp(5, 12);
    return (mode.difficulty * 5 + 6).round().clamp(8, 18);
  }

  static String _dimLabel(String key) {
    switch (key) {
      case 'attention': return '注意力'; case 'memory': return '记忆力';
      case 'reaction': return '反应力'; case 'inhibition': return '抑制力';
      case 'focus': return '专注力'; default: return key;
    }
  }
}
