import '../models/cognitive_profile.dart';

/// Computes a "brain age" from cognitive profile scores.
/// Lower age = better cognitive performance.
///
/// Algorithm (v2 — stair-step):
/// - Average all 6 dimension scores (0-100).
/// - Bucket the average into 6 bands → raw age in {25, 30, 40, 50, 60, 70}.
/// - Quantize the result to the nearest multiple of 5, clamped to [20, 80].
///
/// Why stair-step:
/// - Linear interpolation made the age move on every fractional point,
///   which made milestone detection (e.g. "you crossed 45!") jittery and
///   looked fake in marketing copy.
/// - 5-year buckets make the displayed age feel like a "grade" the
///   player can celebrate moving across, which is what drives the
///   "ageBracketUp" milestone in the post-game flow.
class CognitiveAgeService {
  static int computeAge(CognitiveProfile profile) {
    final avg = _computeAverage(profile);
    return _quantize(_bucket(avg));
  }

  static int computeAgeFromSnapshot(ProfileSnapshot snapshot) {
    final avg = _computeAverageFromSnapshot(snapshot);
    return _quantize(_bucket(avg));
  }

  /// 6-band mapping from average score (0-100) to a raw brain age.
  /// Each band is intentionally wide so the age doesn't drift on a
  /// single play session — the player has to commit to a few sessions
  /// before the displayed number changes.
  static int _bucket(double avg) {
    if (avg >= 90) return 25;
    if (avg >= 75) return 30;
    if (avg >= 60) return 40;
    if (avg >= 45) return 50;
    if (avg >= 30) return 60;
    return 70;
  }

  /// Round to the nearest multiple of 5, clamped to the supported
  /// display range [20, 80]. Buckets above already return multiples of
  /// 5, so this is mostly a safety net for any future linear code path.
  static int _quantize(int age) {
    final q = (age ~/ 5) * 5;
    return q.clamp(20, 80);
  }

  /// Returns the ARB key name for the age label.
  static String getAgeLabelKey(int age) {
    if (age <= 25) return 'peak';
    if (age <= 35) return 'excellent';
    if (age <= 50) return 'good';
    if (age <= 65) return 'needsExercise';
    return 'needsAttention';
  }

  /// Returns a localized age label string using the provided l10n instance.
  /// This is the single source of truth for age labels across the app.
  static String getAgeLabel(int age, dynamic l10n) {
    if (age <= 25) return l10n.peak;
    if (age <= 35) return l10n.excellent;
    if (age <= 50) return l10n.good;
    if (age <= 65) return l10n.needsExercise;
    return l10n.needsAttention;
  }

  /// Returns the ARB key name for the age comparison.
  static String compareAgesKey(int previousAge, int currentAge) {
    final diff = previousAge - currentAge;
    if (diff > 0) return 'youngerThanLast';
    if (diff < 0) return 'olderThanLast';
    return 'sameAsLast';
  }

  /// Positive diff = improvement (younger).
  static int ageDifference(int previousAge, int currentAge) {
    return previousAge - currentAge;
  }

  /// True if current age is same or younger than previous.
  static bool isAgeImprovement(int previousAge, int currentAge) {
    return previousAge - currentAge >= 0;
  }

  // Private helpers
  static double _computeAverage(CognitiveProfile profile) {
    final scores = <double>[
      profile.attention.toDouble(),
      profile.memory.toDouble(),
      profile.reaction.toDouble(),
      profile.inhibition.toDouble(),
      profile.focus.toDouble(),
      profile.concentration.toDouble(),
    ];
    return scores.reduce((a, b) => a + b) / scores.length;
  }

  static double _computeAverageFromSnapshot(ProfileSnapshot snapshot) {
    final scores = <double>[
      snapshot.attention.toDouble(),
      snapshot.memory.toDouble(),
      snapshot.reaction.toDouble(),
      snapshot.inhibition.toDouble(),
      snapshot.focus.toDouble(),
      snapshot.concentration.toDouble(),
    ];
    return scores.reduce((a, b) => a + b) / scores.length;
  }
}
