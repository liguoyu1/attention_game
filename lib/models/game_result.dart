import 'game_mode.dart';

class GameResult {
  final GameMode mode;
  final int level;
  final int score;
  final double accuracy;
  final int maxCombo;
  final int totalCorrect;
  final int totalWrong;
  final Duration duration;
  final int stars;

  GameResult({
    required this.mode,
    required this.level,
    required this.score,
    required this.accuracy,
    this.maxCombo = 0,
    this.totalCorrect = 0,
    this.totalWrong = 0,
    this.duration = Duration.zero,
    this.stars = 0,
  });

  bool get isPassed => stars >= 1;
  bool get isPerfected => stars >= 3;
}
