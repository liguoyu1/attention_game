import 'dart:ui';
import 'game_strings.dart';
import '../models/game_result.dart';
import '../models/game_mode.dart';

class GameState {
  int score = 0;
  int correct = 0;
  int wrong = 0;
  int maxCombo = 0;
  int currentCombo = 0;
  int totalTrials = 0;
  bool isRunning = true;
  bool isPaused = false;

  // Use Stopwatch for more efficient elapsed-time tracking (avoids
  // DateTime.now() allocation every frame). The elapsed getter returns
  // the total wall-clock time the game has been running.
  final Stopwatch _stopwatch = Stopwatch()..start();

  Duration get elapsed => _stopwatch.elapsed;

  double get accuracy => totalTrials > 0 ? correct / totalTrials : 0.0;

  void addCorrect() {
    correct++;
    totalTrials++;
    currentCombo++;
    if (currentCombo > maxCombo) maxCombo = currentCombo;
  }

  void addWrong() {
    wrong++;
    totalTrials++;
    currentCombo = 0;
  }

  void addScore(int points) {
    score = (score + points).clamp(0, 999999);
  }

  void reset() {
    score = 0;
    correct = 0;
    wrong = 0;
    maxCombo = 0;
    currentCombo = 0;
    totalTrials = 0;
    isRunning = true;
    isPaused = false;
    _stopwatch
      ..reset()
      ..start();
  }
}

/// Pure game logic class — no Flame dependency
abstract class BaseGame {
  final GameMode mode;
  final int level;
  final GameVariant variant;
  final GameState gameState = GameState();
  Size canvasSize = Size.zero;
  GameStrings strings = GameStrings.dummy();

  /// Abstract difficulty 1-100 used by assessment tests.
  /// Subclasses should re-derive internal parameters when this changes.
  int difficulty = 50;

  void Function(GameResult result)? onGameOver;

  /// Inject localized game strings (called after widget build).
  void setStrings(GameStrings s) {
    strings = s;
  }

  /// Event callbacks for audio/haptic feedback
  VoidCallback? onCorrect;
  VoidCallback? onWrong;
  VoidCallback? onCombo;

  BaseGame({
    required this.mode,
    required this.level,
    this.variant = const GameVariant(
      id: 'standard',
      displayName: '标准',
      description: '标准模式',
      icon: 'play_arrow',
      gameMode: GameMode.quickTap,
    ),
  });

  /// Apply new abstract difficulty 1-100. Subclasses should update
  /// internal parameters (target count, speed, distractor count, etc.)
  /// and reset the current run state. Called between bisection
  /// rounds in the assessment test.
  void setDifficulty(int d) {
    difficulty = d.clamp(1, 100);
  }

  void startGame();
  void update(double dt);
  void render(Canvas canvas);
  void dispose() {}

  void finishGame() {
    if (!gameState.isRunning) return;
    gameState.isRunning = false;
    onGameOver?.call(buildResult());
  }

  /// Assessment hot-reload: apply difficulty without stopping the game.
  /// Resets spawn state, score, and begins a new round seamlessly.
  void continueDifficulty(int d) {
    setDifficulty(d);
    gameState.reset();
  }

  int calculateStars(int score, double accuracy, int maxPossible) {
    final ratio = maxPossible > 0 ? score / maxPossible : 0.0;
    if (ratio >= 0.90) return 3;
    if (ratio >= 0.65) return 2;
    if (ratio >= 0.40) return 1;
    return 0;
  }

  GameResult buildResult() => GameResult(
        mode: mode,
        level: level,
        score: gameState.score,
        accuracy: gameState.accuracy,
        maxCombo: gameState.maxCombo,
        totalCorrect: gameState.correct,
        totalWrong: gameState.wrong,
        duration: gameState.elapsed,
        stars: calculateStars(gameState.score, gameState.accuracy, _computeMaxPossible()),
      );

  /// Override in subclass if max possible score differs.
  int _computeMaxPossible() => gameState.correct + gameState.wrong;
}
