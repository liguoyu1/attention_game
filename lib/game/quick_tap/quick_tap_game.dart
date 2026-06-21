import 'dart:math';
import 'package:flutter/painting.dart';
import '../base_game.dart';
import '../components/geometric_node.dart';
import '../components/particle_emitter.dart';
import '../components/score_display.dart';
import '../components/shake_effect.dart';
import '../../core/constants.dart';
import '../../models/game_result.dart';
import 'target_shape.dart';

class QuickTapGame extends BaseGame {
  final Random _rng = Random();

  late final int _totalTargets;
  late final int _lifetimeMs;
  late final double _targetSize;
  late final int _distractors;
  late final int _intervalMs;

  final List<TargetShape> _targets = [];
  final ParticleEmitter _emitter = ParticleEmitter();
  final List<FloatingScore> _floatingScores = [];
  final ShakeEffect _shake = ShakeEffect();

  double _spawnTimer = 0;
  int _spawnedCount = 0;
  bool _started = false;

  QuickTapGame({
    required super.mode,
    required super.level,
    super.variant,
  }) {
    _applyLevel(level);
  }

  /// Map game level 1-20 to internal config.
  /// Called by both constructor and setDifficulty.
  void _applyLevel(int lvl) {
    final idx = (lvl - 1).clamp(0, QuickTapConfig.totalLevels - 1);
    _totalTargets = QuickTapConfig.targetCount[idx];
    _lifetimeMs = QuickTapConfig.lifetimeMs[idx];
    _targetSize = QuickTapConfig.targetSize[idx];
    _distractors = QuickTapConfig.distractorCount[idx];
    _intervalMs = QuickTapConfig.intervalMs[idx];
  }

  /// Apply new abstract difficulty 1-100. Maps to game level 1-20
  /// and re-derives all internal parameters; the next spawned
  /// target uses the new params. No game state is reset.
  @override
  void setDifficulty(int d) {
    super.setDifficulty(d);
    // 1-100 abstract → 1-20 game level (every 5 abstract = 1 game)
    final gameLevel = ((d - 1) ~/ 5 + 1).clamp(1, 20);
    _applyLevel(gameLevel);
  }

  @override
  void render(Canvas canvas) {
    // Background
    canvas.drawColor(const Color(0xFFF8FAFC), BlendMode.src);

    // Draw targets
    for (final t in _targets) {
      t.render(canvas);
    }

    // Particles
    _emitter.render(canvas);

    // Floating scores
    for (final fs in _floatingScores) {
      fs.render(canvas);
    }

    // Shake offset
    if (_shake.isShaking) {
      canvas.translate(_shake.currentOffset, 0);
      // Re-render with shake? Actually we draw the shake at the end
    }

    // HUD
    _renderHUD(canvas);
  }

  void _renderHUD(Canvas canvas) {
    final textPainter = TextPainter(
      text: TextSpan(
        text: '${gameState.score}',
        style: TextStyle(
          color: Color(0xFF1E293B),
          fontSize: 32,
          fontWeight: FontWeight.w800,
        ),
      ),
      textDirection: TextDirection.ltr,
    );
    textPainter.layout();
    textPainter.paint(canvas, Offset((canvasSize.width - textPainter.width) / 2, 120));

    // Progress
    if (_started) {
      final progressText = TextPainter(
        text: TextSpan(
          text: '${gameState.correct}/$_totalTargets',
          style: TextStyle(
            color: Color(0xFF64748B),
            fontSize: 16,
            fontWeight: FontWeight.w500,
          ),
        ),
        textDirection: TextDirection.ltr,
      );
      progressText.layout();
      progressText.paint(
        canvas,
        Offset(canvasSize.width - progressText.width - 20, 120),
      );

      // Combo
      if (gameState.currentCombo >= 3) {
        final comboText = TextPainter(
          text: TextSpan(
            text: strings.comboDisplay(gameState.currentCombo),
            style: TextStyle(
              color: Color(0xFFF59E0B),
              fontSize: 18,
              fontWeight: FontWeight.w700,
            ),
          ),
          textDirection: TextDirection.ltr,
        );
        comboText.layout();
        comboText.paint(
          canvas,
          Offset(
            (canvasSize.width - comboText.width) / 2,
            50,
          ),
        );
      }

    }
  }

  @override
  void update(double dt) {
    if (!gameState.isRunning || gameState.isPaused) return;

    final dtMs = dt * 1000;

    // Update targets
    for (final t in _targets) {
      t.update(dtMs);
    }

    // Remove expired targets
    _targets.removeWhere((t) => !t.isAlive);

    // Update effects
    _emitter.update(dt);
    _shake.update(dt);

    // Update floating scores
    for (final fs in _floatingScores) {
      fs.update(dt);
    }
    _floatingScores.removeWhere((fs) => fs.isDead);

    // Spawn logic
    if (!_started) {
      _started = true;
      _spawnTimer = 0;
    }

    _spawnTimer += dtMs;
    final spawnInterval = _intervalMs + (_rng.nextDouble() * _intervalMs * 0.3);

    if (_spawnTimer >= spawnInterval && _spawnedCount < _totalTargets) {
      _spawnTimer = 0;
      _spawnTarget();
    }

    // Variant: timeAttack → 30s timer
    if (variant.id == 'timeAttack' && gameState.elapsed.inSeconds >= 30) {
      finishGame();
      return;
    }

    // Check win condition: all targets spawned and none left.
    // Finish immediately — no grace window needed.
    if (_spawnedCount >= _totalTargets && _targets.isEmpty) {
      finishGame();
      return;
    }
  }


  void _spawnTarget() {
    _spawnedCount++;
    final isTarget = _distractors == 0 || _rng.nextDouble() > 0.25;

    final size = _targetSize + (_rng.nextDouble() - 0.5) * 10;
    final margin = size + 20;
    final x = margin + _rng.nextDouble() * (canvasSize.width - 2 * margin);
    final y = margin +
        80 + // below HUD
        _rng.nextDouble() * (canvasSize.height - margin - 80 - 40);

    final target = TargetShape(
      bounds: Rect.fromCenter(
        center: Offset(x, y),
        width: size,
        height: size,
      ),
      node: GeometricNode(
        shape: GeometricNode.random(),
        size: size,
        color: isTarget
            ? _randomColor()
            : const Color(0xFFCBD5E1), // distractors are gray
      ),
      lifetimeMs: _lifetimeMs.toDouble(),
      isTarget: isTarget,
    );

    _targets.add(target);
  }

  Color _randomColor() {
    const colors = [
      Color(0xFF3B82F6), // blue
      Color(0xFF8B5CF6), // purple
      Color(0xFF10B981), // green
      Color(0xFFF59E0B), // amber
      Color(0xFFEF4444), // red
      Color(0xFFEC4899), // pink
    ];
    return colors[_rng.nextInt(colors.length)];
  }

  /// Handle tap at the given position
  void handleTap(Offset position) {
    if (!gameState.isRunning) return;

    // Variant: timeAttack → 30s countdown handled in update()
    if (variant.id == 'colorCondition') {
      // Only allow hitting red/blue targets in color condition mode
    }

    // Check if any target was hit
    TargetShape? hitTarget;
    for (final t in _targets) {
      if (t.containsPoint(position) && t.isTarget) {
        hitTarget = t;
        break;
      }
    }

    if (hitTarget != null) {
      // Variant: doubleTap → require 2 hits
      if (variant.id == 'doubleTap') {
        if (!hitTarget.isHit) {
          hitTarget.markHit();
          _floatingScores.add(FloatingScore(
            position: hitTarget.bounds.center - Offset(0, 20),
            text: strings.tapOneMore,
            color: const Color(0xFFF59E0B),
          ));
          return;
        }
      }

      // Hit!
      hitTarget.markHit();
      gameState.addCorrect();
      onCorrect?.call();
      if (gameState.currentCombo >= 5) {
        onCombo?.call();
      }
      final reactionMs = hitTarget.remainingMs;
      final speedBonus = (reactionMs * 0.05).clamp(0, 200).toInt();
      // Progressive combo multiplier per plan: 1.0 + (combo / 10)
      final comboBonus = gameState.currentCombo >= 3
          ? 1.0 + (gameState.currentCombo / 10.0)
          : 1.0;
      final points = ((QuickTapConfig.baseScore + speedBonus) * comboBonus)
          .toInt();
      gameState.addScore(points);

      // Effects
      _emitter.emit(
        position: hitTarget.bounds.center,
        count: 12,
        color: hitTarget.node.color,
        speed: 250,
      );
      _floatingScores.add(FloatingScore(
        position: hitTarget.bounds.center - Offset(0, 20),
        text: '+$points',
        color: const Color(0xFF10B981),
      ));

      // Combo milestone popup at 5/10/15/20...
      if (gameState.currentCombo >= 5 &&
          gameState.currentCombo % 5 == 0) {
        _floatingScores.add(FloatingScore(
          position: Offset(canvasSize.width / 2, canvasSize.height * 0.35),
          text: strings.comboDisplay(gameState.currentCombo),
          color: const Color(0xFFF59E0B),
        ));
      }

      // Remove hit target
      _targets.remove(hitTarget);
    } else {
      // Miss
      gameState.addWrong();
      onWrong?.call();
      gameState.addScore(QuickTapConfig.penaltyScore);
      _shake.trigger(5, 0.2);
      _floatingScores.add(FloatingScore(
        position: position - Offset(0, 20),
        text: '${QuickTapConfig.penaltyScore}',
        color: const Color(0xFFEF4444),
      ));
    }
  }

  @override
  void startGame() {
    gameState.reset();
    _targets.clear();
    _emitter.clear();
    _floatingScores.clear();
    _spawnedCount = 0;
    _spawnTimer = 0;
    _started = false;
    _shake.update(999); // clear any pending shake
  }

  @override
  GameResult buildResult() {
    final maxPossible = QuickTapConfig.baseScore * _totalTargets;
    final stars = calculateStars(gameState.score, gameState.accuracy, maxPossible);
    return GameResult(
      mode: mode,
      level: level,
      score: gameState.score,
      accuracy: gameState.accuracy,
      maxCombo: gameState.maxCombo,
      totalCorrect: gameState.correct,
      totalWrong: gameState.wrong,
      duration: gameState.elapsed,
      stars: stars,
    );
  }
}
