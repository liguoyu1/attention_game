class Challenge {
  final String id;
  final String challengerId;
  final String? challengeeId;
  final String mode;
  final int level;
  final int challengerScore;
  final int challengerStars;
  final int? challengeeScore;
  final int? challengeeStars;
  final String status;
  final String code;
  final DateTime createdAt;
  final DateTime expiresAt;

  Challenge({
    required this.id,
    required this.challengerId,
    this.challengeeId,
    required this.mode,
    required this.level,
    required this.challengerScore,
    required this.challengerStars,
    this.challengeeScore,
    this.challengeeStars,
    required this.status,
    required this.code,
    required this.createdAt,
    required this.expiresAt,
  });

  factory Challenge.fromJson(Map<String, dynamic> json) {
    return Challenge(
      id: json['id'] as String,
      challengerId: json['challengerId'] as String,
      challengeeId: json['challengeeId'] as String?,
      mode: json['mode'] as String,
      level: json['level'] as int,
      challengerScore: json['challengerScore'] as int,
      challengerStars: json['challengerStars'] as int,
      challengeeScore: json['challengeeScore'] as int?,
      challengeeStars: json['challengeeStars'] as int?,
      status: json['status'] as String? ?? 'pending',
      code: json['code'] as String,
      createdAt: DateTime.parse(json['createdAt'] as String),
      expiresAt: DateTime.parse(json['expiresAt'] as String),
    );
  }

  /// Empty placeholder used when challenge is not found.
  factory Challenge.empty() {
    return Challenge(
      id: '',
      challengerId: '',
      mode: '',
      level: 0,
      challengerScore: 0,
      challengerStars: 0,
      status: 'unknown',
      code: '',
      createdAt: DateTime.now(),
      expiresAt: DateTime.now(),
    );
  }
}
