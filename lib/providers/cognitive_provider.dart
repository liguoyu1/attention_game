import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive/hive.dart';
import '../models/cognitive_profile.dart';
import '../models/history_record.dart';
import '../services/cognitive_age.dart';

/// Computes the cognitive profile from game history.
///
/// Algorithm:
///   1. Take all game records from the last 14 days.
///   2. For each game record, compute a normalized score (0-100).
///   3. Map each game to its contributing dimensions with weights.
///   4. Average weighted scores per dimension.
///   5. Smooth with previous profile (60% current, 40% previous).
class CognitiveProfileNotifier extends Notifier<CognitiveProfile> {
  /// Brain age computed at the end of the most recent `_doRecompute`.
  /// Held in memory only (not persisted) so the post-game chain can
  /// ask "what was the age before this game?" without recomputing.
  int? _lastComputedAge;

  /// Brain age captured at the start of the most recent `_doRecompute`,
  /// i.e. the age BEFORE this game was applied. Used by the milestone
  /// evaluator to detect a 5+ year improvement (e.g. 50 → 45).
  int? _previousAge;

  /// Read-only accessor for the milestone evaluator.
  int? get lastComputedAge => _lastComputedAge;

  /// Read-only accessor for the previous-age value.
  int? get previousAge => _previousAge;

  /// Read-only accessor for the post-game chain.
  CognitiveProfile get currentProfile => state;

  @override
  CognitiveProfile build() {
    final box = Hive.box<CognitiveProfile>('profile');
    var existing = box.get('profile');

    // Detect a fresh / never-populated profile: every dimension is still
    // the default zero, but the user may already have a long history of
    // games recorded. In that case, trigger a one-shot recompute after
    // build() so the user sees real scores instead of placeholder zeros.
    final isFresh =
        existing == null ||
        (existing.attention == 0 &&
            existing.memory == 0 &&
            existing.reaction == 0 &&
            existing.inhibition == 0 &&
            existing.focus == 0 &&
            existing.concentration == 0);
    if (existing == null) {
      existing = CognitiveProfile();
      box.put('profile', existing);
    } else if (existing.readings >= 5) {
      // Returning user: apply time-based decay to all 6 dimensions
      // before deciding whether the profile is "fresh". This keeps
      // the displayed age honest for users who took a long break.
      _applyDecay(existing);
    }
    if (isFresh) {
      try {
        final historyBox = Hive.box<HistoryRecord>('history');
        final games = historyBox.values.toList();
        if (games.isNotEmpty) {
          // Defer until after build() returns — ref.invalidateSelf()
          // inside _doRecompute would otherwise error during build.
          Future.microtask(() {
            try {
              _doRecompute(games);
            } catch (_) {
              // swallow; will retry on next recompute() call
            }
          });
        }
      } catch (_) {
        // history box not yet open; will be recomputed on next game
      }
    }
    return existing;
  }

  /// Recompute the profile from recent game history.
  void recompute(List<HistoryRecord> recentGames) {
    _doRecompute(recentGames);
  }

  void _doRecompute(List<HistoryRecord> recentGames) {
    if (recentGames.isEmpty) return;

    // Prefer the last 14 days; fall back to all games if none are recent
    // (e.g. user installs new build but has older history).
    final cutoff = DateTime.now().subtract(const Duration(days: 14));
    final recent = recentGames.where((g) => g.date.isAfter(cutoff)).toList();
    final relevant = recent.isNotEmpty ? recent : recentGames;

    if (relevant.isEmpty) return;

    // Capture previous age BEFORE we mutate dimensions, so the
    // milestone evaluator can detect a bracket improvement (e.g. 50 → 45).
    final previousAge = CognitiveAgeService.computeAge(state);
    _previousAge = previousAge;

    final scores = _computeDimensionScores(relevant);

    // Pass `state.readings` into the smoother to choose fast-rise vs
    // steady blend; the smoother itself does not mutate the field.
    final r = state.readings;
    state.attention = _smooth(
      state.attention,
      scores['attention'] ?? 0,
      readings: r,
    );
    state.memory = _smooth(state.memory, scores['memory'] ?? 0, readings: r);
    state.reaction = _smooth(
      state.reaction,
      scores['reaction'] ?? 0,
      readings: r,
    );
    state.inhibition = _smooth(
      state.inhibition,
      scores['inhibition'] ?? 0,
      readings: r,
    );
    state.focus = _smooth(state.focus, scores['focus'] ?? 0, readings: r);
    state.concentration = _smooth(
      state.concentration,
      scores['concentration'] ?? 0,
      readings: r,
    );
    state.readings = r + 1;
    state.lastUpdated = DateTime.now();
    _lastComputedAge = CognitiveAgeService.computeAge(state);

    // Save weekly snapshot
    _saveWeeklySnapshot(state);
    state.save();
    // Re-put to guarantee the object is registered in the box (defense in
    // depth for older builds where the profile was never registered).
    final box = Hive.box<CognitiveProfile>('profile');
    box.put('profile', state);
    // Trigger Riverpod listeners (state is the same instance, but
    // reassigning forces UI consumers to rebuild). Safe to call from
    // microtask after build() has returned.
    state = state;
  }

  Map<String, int> _computeDimensionScores(List<HistoryRecord> games) {
    // Each game contributes its full normalized score to exactly one
    // "primary" dimension (the cognitive skill that mode most directly
    // trains). This prevents one mode from being double-counted across
    // multiple dimensions and keeps each dimension's score interpretable
    // as a real per-skill average.
    final buckets = <String, List<double>>{
      'attention': [],
      'memory': [],
      'reaction': [],
      'inhibition': [],
      'focus': [],
      'concentration': [],
    };

    for (final game in games) {
      final dim = DimensionWeights.primaryDimensionFor(game.modeKey);
      buckets[dim]!.add(_normalizeScore(game));
    }

    return {
      'attention': _safeAvgList(buckets['attention']!),
      'memory': _safeAvgList(buckets['memory']!),
      'reaction': _safeAvgList(buckets['reaction']!),
      'inhibition': _safeAvgList(buckets['inhibition']!),
      'focus': _safeAvgList(buckets['focus']!),
      'concentration': _safeAvgList(buckets['concentration']!),
    };
  }

  /// Normalize a game record to 0-100 scale.
  /// Stars and accuracy are weighted 50/50 — both are meaningful signals
  /// and treating them equally makes the score easier to explain.
  double _normalizeScore(HistoryRecord game) {
    final starScore = (game.stars / 3.0) * 50.0;
    final accBonus = game.accuracy * 50.0;
    return (starScore + accBonus).clamp(0, 100);
  }

  /// Smooth a new dimension score into the existing value.
  /// - On the very first non-zero reading, cap it at [firstReadingCap]
  ///   (75) so a single lucky run cannot push the profile to 100 and
  ///   produce a misleading 20-year-old "brain age".
  /// - During the first [firstReadingsThreshold] sessions, use a fast
  ///   blend (0.3 old / 0.7 new) so the player feels quick progress.
  /// - After that, settle into a steady 0.5/0.5 blend.
  int _smooth(
    int previous,
    int newVal, {
    int firstReadingCap = 75,
    int readings = 99,
    int firstReadingsThreshold = 3,
  }) {
    if (previous == 0) {
      return newVal.clamp(0, firstReadingCap);
    }
    final isEarly = readings < firstReadingsThreshold;
    final oldWeight = isEarly ? 0.3 : 0.5;
    final newWeight = 1.0 - oldWeight;
    return (previous * oldWeight + newVal * newWeight).round().clamp(0, 100);
  }

  /// Average a list of normalized game scores for one dimension.
  /// Returns 0 when the player has not yet played any game in that
  /// dimension, so the smoother can detect a "first reading" via the
  /// resulting zero.
  int _safeAvgList(List<double> values) {
    if (values.isEmpty) return 0;
    final mean = values.reduce((a, b) => a + b) / values.length;
    return mean.round().clamp(0, 100);
  }

  void _saveWeeklySnapshot(CognitiveProfile profile) {
    final historyBox = Hive.box<ProfileSnapshot>('profileHistory');
    final now = DateTime.now();
    // Monthly key: deterministic, no ISO week math required. Granularity
    // is monthly, capped at 12 entries — see retention below.
    final monthKey = '${now.year}-${now.month.toString().padLeft(2, '0')}';
    final monthStart = DateTime(now.year, now.month, 1);

    // Skip if a snapshot was already saved this month.
    for (final snap in profile.weeklyHistory) {
      final snapMonth = DateTime(snap.date.year, snap.date.month, 1);
      if (snapMonth == monthStart) return; // already saved this month
    }

    final snapshot = ProfileSnapshot(
      date: now,
      attention: profile.attention,
      memory: profile.memory,
      reaction: profile.reaction,
      inhibition: profile.inhibition,
      focus: profile.focus,
      concentration: profile.concentration,
    );
    profile.weeklyHistory.add(snapshot);

    // Keep max 12 entries.
    if (profile.weeklyHistory.length > 12) {
      profile.weeklyHistory.removeAt(0);
    }

    historyBox.put(monthKey, snapshot);
  }

  /// Apply time-based decay to all six dimensions when the player
  /// returns after a long absence. Idempotent and capped so a user
  /// returning from a 6-month vacation doesn't get a near-empty profile
  /// and feel like all progress was lost.
  ///
  /// Rules:
  /// - Only applies when the profile already has at least 5 readings
  ///   (i.e. a real history exists; brand-new users are not punished).
  /// - For every full day beyond the first 2 of idle time, subtract
  ///   0.5 from each dimension, clamped at 0.
  /// - Hard cap: total decay per dimension = 10 (so a 70-point attention
  ///   score can drop to 60 but never below 60 after a short break;
  ///   a 3-month absence caps out at -10).
  void _applyDecay(CognitiveProfile profile) {
    if (profile.readings < 5) return;
    final last = profile.lastUpdated;
    final daysIdle = DateTime.now().difference(last).inDays;
    if (daysIdle <= 2) return;
    final effectiveDays = daysIdle - 2;
    final decay = (effectiveDays * 0.5).round().clamp(0, 10);
    if (decay == 0) return;
    profile.attention = (profile.attention - decay).clamp(0, 100);
    profile.memory = (profile.memory - decay).clamp(0, 100);
    profile.reaction = (profile.reaction - decay).clamp(0, 100);
    profile.inhibition = (profile.inhibition - decay).clamp(0, 100);
    profile.focus = (profile.focus - decay).clamp(0, 100);
    profile.concentration = (profile.concentration - decay).clamp(0, 100);
    profile.lastUpdated = DateTime.now();
    final box = Hive.box<CognitiveProfile>('profile');
    box.put('profile', profile);
  }
}

final cognitiveProfileProvider =
    NotifierProvider<CognitiveProfileNotifier, CognitiveProfile>(
      CognitiveProfileNotifier.new,
    );
