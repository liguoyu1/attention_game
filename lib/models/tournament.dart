/// Model for the weekly tournament.
class Tournament {
  final int id;
  final DateTime weekStart;
  final DateTime weekEnd;
  final String? themeMode;
  final String status;

  Tournament({
    required this.id,
    required this.weekStart,
    required this.weekEnd,
    this.themeMode,
    this.status = 'active',
  });

  factory Tournament.fromJson(Map<String, dynamic> json) {
    return Tournament(
      id: json['id'] as int,
      weekStart: DateTime.parse(json['weekStart'] as String),
      weekEnd: DateTime.parse(json['weekEnd'] as String),
      themeMode: json['themeMode'] as String?,
      status: json['status'] as String? ?? 'active',
    );
  }
}

/// A single entry in the tournament leaderboard.
class TournamentEntry {
  final String playerId;
  final int score;
  final double accuracy;
  final int stars;
  final int rank;

  TournamentEntry({
    required this.playerId,
    required this.score,
    required this.accuracy,
    required this.stars,
    required this.rank,
  });

  factory TournamentEntry.fromJson(Map<String, dynamic> json) {
    return TournamentEntry(
      playerId: json['playerId'] as String,
      score: json['score'] as int,
      accuracy: (json['accuracy'] as num?)?.toDouble() ?? 0,
      stars: json['stars'] as int? ?? 0,
      rank: json['rank'] as int? ?? 0,
    );
  }
}
