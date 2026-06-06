/// One-shot celebration events surfaced by the cognitive / streak /
/// lifetime-game-count systems after a game completes. The overlay
/// shows them in order, then `clearPending()` forgets them.
///
/// Persisted acknowledgement lives in [StorageService.getMilestonesAck]
/// so a player who closes the app mid-celebration doesn't see the same
/// toast twice on next launch.
class MilestoneEvent {
  final String id;            // stable key, e.g. "first_game" or "age_50_45"
  final MilestoneType type;
  final String emoji;
  final String title;         // already-localized
  final String? subtitle;     // optional, already-localized
  final int? value;           // optional numeric context (e.g. game count)

  const MilestoneEvent({
    required this.id,
    required this.type,
    required this.emoji,
    required this.title,
    this.subtitle,
    this.value,
  });
}

enum MilestoneType {
  firstGame,
  tenGames,
  thirtyGames,
  hundredGames,
  ageBracketUp,  // brain age crossed a 5-year bucket to a younger one
  weekStreak7,
}
