import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../core/storage_service.dart';
import '../models/milestone.dart';

/// State for the one-shot milestone overlay.
///
/// - [pending] is the queue of celebrations to show next, in order.
///   The overlay widget pops the head, plays its animation, then calls
///   [acknowledge] to remove it from the queue and persist its id.
/// - [acknowledged] is the set of milestone ids the user has already
///   seen, persisted in [StorageService]. Used to suppress replays.
class MilestoneState {
  final List<MilestoneEvent> pending;
  final Set<String> acknowledged;

  const MilestoneState({
    this.pending = const [],
    this.acknowledged = const {},
  });

  MilestoneState copyWith({
    List<MilestoneEvent>? pending,
    Set<String>? acknowledged,
  }) =>
      MilestoneState(
        pending: pending ?? this.pending,
        acknowledged: acknowledged ?? this.acknowledged,
      );
}

class MilestoneNotifier extends Notifier<MilestoneState> {
  @override
  MilestoneState build() {
    final store = StorageService.instanceOrNull;
    final acked = store?.getMilestonesAck().toSet() ?? <String>{};
    // Dev-only sanity hook. Enable with
    //   flutter build ios --simulator --dart-define=SEED_MILESTONE=1
    // so the overlay can be verified end-to-end without playing a
    // round. In production this define is unset and the block is
    // tree-shaken to a no-op.
    const seed = bool.fromEnvironment('SEED_MILESTONE');
    if (seed && acked.isEmpty) {
      return MilestoneState(
        pending: const [
          MilestoneEvent(
            id: 'first_game',
            type: MilestoneType.firstGame,
            emoji: '🎉',
            title: 'First game complete!',
            subtitle: 'Your brain-age profile is being built.',
          ),
        ],
        acknowledged: acked,
      );
    }
    return MilestoneState(acknowledged: acked);
  }

  /// Evaluate the post-game context and enqueue any new milestone.
  ///
  /// - [gameCount] is the lifetime number of games (after this one).
  /// - [currentAge] is the brain age after this game's recompute.
  /// - [previousAge] is the brain age BEFORE this game's recompute.
  ///   When the player crosses at least one 5-year bucket to a younger
  ///   age, we emit [MilestoneType.ageBracketUp].
  /// - [streak] is the current daily-login streak.
  void evaluate({
    required int gameCount,
    required int? currentAge,
    required int? previousAge,
    required int streak,
  }) {
    final newOnes = <MilestoneEvent>[];

    // Lifetime-game-count milestones. The id embeds the count so the
    // same player can hit 10/30/100 once each across multiple
    // upgrades.
    if (gameCount == 1) {
      newOnes.add(_firstGame());
    } else if (gameCount == 10) {
      newOnes.add(_count(10, 'ten_games'));
    } else if (gameCount == 30) {
      newOnes.add(_count(30, 'thirty_games'));
    } else if (gameCount == 100) {
      newOnes.add(_count(100, 'hundred_games'));
    }

    // Age-bracket improvement. Trigger when the player crosses at
    // least one 5-year bucket younger (50 → 45 qualifies, 50 → 50
    // does not). We require both ages to be non-null so a player
    // who just opened the app for the first time doesn't fire this
    // with previousAge = 80 and currentAge = 70.
    if (currentAge != null && previousAge != null && previousAge > currentAge) {
      final bucketsImproved = ((previousAge - currentAge) / 5).floor();
      if (bucketsImproved >= 1) {
        newOnes.add(_ageBracketUp(previousAge, currentAge));
      }
    }

    // 7-day streak.
    if (streak >= 7 && !_seen('week_streak_7')) {
      newOnes.add(_weekStreak7(streak));
    }

    if (newOnes.isEmpty) return;

    // Filter out anything already acknowledged (safety net — the
    // `gameCount == N` guard above already prevents double-firing).
    final acked = state.acknowledged;
    final toEnqueue = newOnes.where((m) => !acked.contains(m.id)).toList();
    if (toEnqueue.isEmpty) return;

    state = state.copyWith(pending: [...state.pending, ...toEnqueue]);
  }

  /// Pop the head of the pending queue and mark it acknowledged.
  Future<void> acknowledge(MilestoneEvent event) async {
    final nextPending = state.pending.where((e) => e.id != event.id).toList();
    final nextAcked = {...state.acknowledged, event.id};
    state = state.copyWith(pending: nextPending, acknowledged: nextAcked);
    StorageService.instanceOrNull?.saveMilestonesAck(nextAcked.toList());
  }

  /// Clear the pending queue (called when the overlay widget mounts
  /// and consumes every pending event, or when the user closes the
  /// app mid-celebration so they don't see it again next launch).
  void clearPending() {
    if (state.pending.isEmpty) return;
    final acked = state.acknowledged.isEmpty
        ? <String>{}
        : {...state.acknowledged, ...state.pending.map((e) => e.id)};
    state = state.copyWith(pending: const [], acknowledged: acked);
    StorageService.instanceOrNull?.saveMilestonesAck(acked.toList());
  }

  bool _seen(String id) => state.acknowledged.contains(id);

  // ─── Event factories ─────────────────────────────────────
  // Titles are intentionally hard-coded English for now; Step 11
  // wires proper i18n. These strings only ever appear inside the
  // transient overlay (1.5s), so a tiny delay before adding
  // localized variants is acceptable.

  MilestoneEvent _firstGame() => const MilestoneEvent(
        id: 'first_game',
        type: MilestoneType.firstGame,
        emoji: '🎉',
        title: 'First game complete!',
        subtitle: 'Your brain-age profile is being built.',
      );

  MilestoneEvent _count(int n, String id) => MilestoneEvent(
        id: id,
        type: n == 10
            ? MilestoneType.tenGames
            : n == 30
                ? MilestoneType.thirtyGames
                : MilestoneType.hundredGames,
        emoji: '🏆',
        title: '$n games played',
        subtitle: 'Keep the streak going.',
        value: n,
      );

  MilestoneEvent _ageBracketUp(int prev, int curr) => MilestoneEvent(
        id: 'age_${prev}_$curr',
        type: MilestoneType.ageBracketUp,
        emoji: '🧠',
        title: 'Brain age: $prev → $curr',
        subtitle: 'You crossed a 5-year threshold.',
        value: curr,
      );

  MilestoneEvent _weekStreak7(int streak) => MilestoneEvent(
        id: 'week_streak_7',
        type: MilestoneType.weekStreak7,
        emoji: '🔥',
        title: '7-day streak!',
        subtitle: 'Consistency unlocks the deepest gains.',
        value: streak,
      );
}

final milestoneProvider =
    NotifierProvider<MilestoneNotifier, MilestoneState>(
  MilestoneNotifier.new,
);
