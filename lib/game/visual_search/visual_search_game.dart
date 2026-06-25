import 'dart:math';
import 'package:flutter/painting.dart';
import '../base_game.dart';
import '../components/particle_emitter.dart';
import '../components/score_display.dart';
import '../../core/constants.dart';
import '../../models/game_result.dart';

class _SearchItem {
  final Rect bounds;
  final Color color;
  final String shape;
  final double rotation;
  final bool isTarget;

  _SearchItem({
    required this.bounds,
    required this.color,
    required this.shape,
    this.rotation = 0,
    this.isTarget = false,
  });
}

class VisualSearchGame extends BaseGame {
  final Random _rng = Random();

  late final int _gridSize;
  late final int _diffType;
  late final double _diffAmount;
  late final int _timeLimitMs;
  late final int _totalTrials;

  final ParticleEmitter _emitter = ParticleEmitter();
  final List<FloatingScore> _floatingScores = [];

  List<_SearchItem> _items = [];
  bool _itemsGenerated = false;
  int _currentTrial = 0;
  bool _trialActive = false;
  double _trialTimer = 0;
  bool _showingFeedback = false;
  double _feedbackTimer = 0;
  bool _lastWasCorrect = false;
  Offset? _lastTargetCenter;
  int _hits = 0;
  int _misses = 0;
  int _timeouts = 0;

  static const List<Color> _baseColors = [
    Color(0xFF3B82F6),
    Color(0xFF8B5CF6),
    Color(0xFF10B981),
    Color(0xFFF59E0B),
    Color(0xFFEF4444),
    Color(0xFFEC4899),
    Color(0xFF06B6D4),
    Color(0xFFF97316),
  ];

  static const List<String> _shapes = [
    'circle',
    'square',
    'triangle',
    'diamond',
  ];

  VisualSearchGame({
    required super.mode,
    required super.level,
    super.variant,
  }) {
    _applyLevel(level);
  }

  void _applyLevel(int lvl) {
    final idx = (lvl - 1).clamp(0, VisualSearchConfig.totalLevels - 1);
    _gridSize = VisualSearchConfig.gridSize[idx];
    _diffType = VisualSearchConfig.diffType[idx];
    _diffAmount = VisualSearchConfig.diffAmount[idx];
    _timeLimitMs = VisualSearchConfig.timeLimitMs[idx];
    _totalTrials = VisualSearchConfig.trials[idx];
  }

  @override
  void setDifficulty(int d) {
    super.setDifficulty(d);
    final gameLevel = ((d - 1) ~/ 5 + 1).clamp(1, 20);
    _applyLevel(gameLevel);
  }

  @override
  void startGame() {
    gameState.reset();
    _items = [];
    _currentTrial = 0;
    _trialActive = false;
    _trialTimer = 0;
    _showingFeedback = false;
    _feedbackTimer = 0;
    _hits = _misses = _timeouts = 0;
    _emitter.clear();
    _floatingScores.clear();
    _itemsGenerated = false;
    // Defer _nextTrial() until canvasSize is known (set by painter).
    // If size is already known (e.g. hot reload), generate now.
    if (canvasSize.width > 0 && canvasSize.height > 0) {
      _nextTrial();
    }
  }

  void _nextTrial() {
    if (_currentTrial >= _totalTrials) {
      finishGame();
      return;
    }
    _currentTrial++;
    _trialActive = true;
    _trialTimer = 0;
    _showingFeedback = false;
    _items = _generateItems();
    _itemsGenerated = true;
  }

  Color _applyDiff(Color base, double amount) {
    final hslBase = HSLColor.fromColor(base);
    final hueShift = _rng.nextDouble() * 360 * amount;
    final newHue = (hslBase.hue + hueShift) % 360;
    return hslBase.withHue(newHue).toColor();
  }

  String _getRandomShape() => _shapes[_rng.nextInt(_shapes.length)];

  String _getDiffShape(String base) {
    String newShape;
    do {
      newShape = _shapes[_rng.nextInt(_shapes.length)];
    } while (newShape == base);
    return newShape;
  }

  double _getDiffRotation(double amount) {
    return pi * 2 * amount;
  }

  List<_SearchItem> _generateItems() {
    final items = <_SearchItem>[];
    final totalCells = _gridSize * _gridSize;
    if (totalCells < 2) return items;

    final targetIndex = _rng.nextInt(totalCells);
    final baseColor = _baseColors[_rng.nextInt(_baseColors.length)];
    final baseShape = _getRandomShape();
    final baseRotation = 0.0;

    final cellSize = (min(canvasSize.width, canvasSize.height * 0.7) - 40) /
        (_gridSize + 0.5);
    final gridPixelSize = cellSize * _gridSize;
    final startX = (canvasSize.width - gridPixelSize) / 2 + cellSize / 2;
    final startY = (canvasSize.height * 0.18) + cellSize / 2;

    for (int i = 0; i < totalCells; i++) {
      final row = i ~/ _gridSize;
      final col = i % _gridSize;
      final x = startX + col * cellSize;
      final y = startY + row * cellSize;
      final bounds = Rect.fromCenter(
        center: Offset(x, y),
        width: cellSize * 0.7,
        height: cellSize * 0.7,
      );

      final isTarget = i == targetIndex;

      Color itemColor;
      String itemShape;
      double itemRotation;

      if (isTarget) {
        switch (_diffType) {
          case 0:
            itemColor = _applyDiff(baseColor, _diffAmount);
            itemShape = baseShape;
            itemRotation = baseRotation;
            break;
          case 1:
            itemColor = baseColor;
            itemShape = _getDiffShape(baseShape);
            itemRotation = baseRotation;
            break;
          case 2:
            itemColor = baseColor;
            itemShape = baseShape;
            itemRotation = _getDiffRotation(_diffAmount);
            break;
          default:
            itemColor = _applyDiff(baseColor, _diffAmount * 0.7);
            itemShape = _getDiffShape(baseShape);
            itemRotation = baseRotation;
            break;
        }
      } else {
        itemColor = baseColor;
        itemShape = baseShape;
        itemRotation = baseRotation;
      }

      items.add(_SearchItem(
        bounds: bounds,
        color: itemColor,
        shape: itemShape,
        rotation: itemRotation,
        isTarget: isTarget,
      ));
    }

    return items;
  }

  @override
  void update(double dt) {
    if (!gameState.isRunning || gameState.isPaused) return;

    _emitter.update(dt);
    _floatingScores.removeWhere((fs) => fs.isDead);
    for (final fs in _floatingScores) {
      fs.update(dt);
    }

    if (_showingFeedback) {
      _feedbackTimer += dt * 1000;
      if (_feedbackTimer >= 500) {
        _showingFeedback = false;
        _nextTrial();
      }
      return;
    }

    if (_trialActive) {
      _trialTimer += dt * 1000;
      if (_trialTimer >= _timeLimitMs) {
        _timeouts++;
        _lastTargetCenter = _items.where((e) => e.isTarget).firstOrNull?.bounds.center;
        gameState.addWrong();
        gameState.addScore(VisualSearchConfig.timePenalty);
        onWrong?.call();
        _lastWasCorrect = false;
        _showingFeedback = true;
        _feedbackTimer = 0;
        _trialActive = false;
      }
    }
  }

  @override
  void render(Canvas canvas) {
    canvas.drawColor(const Color(0xFFF8FAFC), BlendMode.src);

    // Lazy-generate first trial once canvasSize is known.
    if (!_itemsGenerated && canvasSize.width > 0 && canvasSize.height > 0) {
      _nextTrial();
    }

    for (final item in _items) {
      _renderItem(canvas, item);
    }

    if (_showingFeedback) {
      _renderFeedback(canvas);
    }

    _emitter.render(canvas);
    for (final fs in _floatingScores) {
      fs.render(canvas);
    }

    _renderHUD(canvas);
  }

  void _renderItem(Canvas canvas, _SearchItem item) {
    final center = item.bounds.center;
    final size = item.bounds.width;

    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.rotate(item.rotation);

    final paint = Paint()
      ..color = item.color
      ..style = PaintingStyle.fill;

    switch (item.shape) {
      case 'circle':
        canvas.drawCircle(Offset.zero, size / 2, paint);
        break;
      case 'square':
        canvas.drawRect(
          Rect.fromCenter(center: Offset.zero, width: size, height: size),
          paint,
        );
        break;
      case 'triangle':
        final path = Path();
        path.moveTo(0, -size / 2);
        path.lineTo(-size / 2, size / 2);
        path.lineTo(size / 2, size / 2);
        path.close();
        canvas.drawPath(path, paint);
        break;
      case 'diamond':
        final path = Path();
        path.moveTo(0, -size / 2);
        path.lineTo(size / 2, 0);
        path.lineTo(0, size / 2);
        path.lineTo(-size / 2, 0);
        path.close();
        canvas.drawPath(path, paint);
        break;
    }

    canvas.restore();

    final borderPaint = Paint()
      ..color = item.color.withAlpha(60)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;
    canvas.drawCircle(center, size / 2 + 2, borderPaint);
  }

  void _renderFeedback(Canvas canvas) {
    final center = Offset(canvasSize.width / 2, canvasSize.height * 0.5);
    final text = _lastWasCorrect ? '✓' : '✗';
    final color = _lastWasCorrect
        ? const Color(0xFF10B981)
        : const Color(0xFFEF4444);

    final painter = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(
          color: color,
          fontSize: 72,
          fontWeight: FontWeight.w800,
        ),
      ),
      textDirection: TextDirection.ltr,
    );
    painter.layout();
    painter.paint(
      canvas,
      Offset(center.dx - painter.width / 2, center.dy - painter.height / 2),
    );

    // Show correct target location when wrong
    if (!_lastWasCorrect && _lastTargetCenter != null) {
      final target = _lastTargetCenter!;
      final ringPaint = Paint()
        ..color = AppColors.primary.withAlpha(180)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3;
      canvas.drawCircle(target, 24, ringPaint);
      // Arrow text
      final hint = TextPainter(
        text: TextSpan(
          text: strings.correctAnswer,
          style: TextStyle(color: AppColors.primary, fontSize: 13, fontWeight: FontWeight.w600),
        ),
        textDirection: TextDirection.ltr,
      );
      hint.layout();
      hint.paint(canvas, Offset(target.dx - hint.width - 30, target.dy - hint.height / 2));
    }
  }

  void _renderHUD(Canvas canvas) {
    final scorePainter = TextPainter(
      text: TextSpan(
        text: '${gameState.score}',
        style: TextStyle(
          color: const Color(0xFF1E293B),
          fontSize: 28,
          fontWeight: FontWeight.w800,
        ),
      ),
      textDirection: TextDirection.ltr,
    );
    scorePainter.layout();
    scorePainter.paint(canvas, Offset((canvasSize.width - scorePainter.width) / 2, 120));

    final progressPainter = TextPainter(
      text: TextSpan(
        text: '$_hits/${_hits + _misses + _timeouts}/$_totalTrials',
        style: TextStyle(
          color: const Color(0xFF64748B),
          fontSize: 14,
          fontWeight: FontWeight.w500,
        ),
      ),
      textDirection: TextDirection.ltr,
    );
    progressPainter.layout();
    progressPainter.paint(
      canvas,
      Offset(canvasSize.width - progressPainter.width - 20, 120),
    );

    final hintPainter = TextPainter(
      text: TextSpan(
        text: strings.findDifferentOne,
        style: TextStyle(
          color: const Color(0xFF64748B),
          fontSize: 13,
          fontWeight: FontWeight.w400,
        ),
      ),
      textDirection: TextDirection.ltr,
    );
    hintPainter.layout();
    hintPainter.paint(
      canvas,
      Offset((canvasSize.width - hintPainter.width) / 2, 10),
    );

    if (_trialActive && _timeLimitMs > 0) {
      final barWidth = canvasSize.width - 40;
      final barHeight = 4.0;
      final barX = 20.0;
      final barY = canvasSize.height - 30;
      final progress = (_trialTimer / _timeLimitMs).clamp(0.0, 1.0);

      final bgPaint = Paint()
        ..color = const Color(0xFFE2E8F0)
        ..style = PaintingStyle.fill;
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(barX, barY, barWidth, barHeight),
          const Radius.circular(2),
        ),
        bgPaint,
      );

      final fillColor = progress > 0.7
          ? const Color(0xFFEF4444)
          : progress > 0.4
              ? const Color(0xFFF59E0B)
              : const Color(0xFF3B82F6);
      final fillPaint = Paint()
        ..color = fillColor
        ..style = PaintingStyle.fill;
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(barX, barY, barWidth * (1 - progress), barHeight),
          const Radius.circular(2),
        ),
        fillPaint,
      );
    }
  }

  void handleTap(Offset position) {
    if (!gameState.isRunning || !_trialActive || _showingFeedback) return;

    for (final item in _items) {
      final center = item.bounds.center;
      final radius = item.bounds.width / 2;
      if ((position - center).distance <= radius + 4) {
        _trialActive = false;

        if (item.isTarget) {
          _hits++;
          gameState.addCorrect();
          onCorrect?.call();

          final timeBonus =
              ((_timeLimitMs - _trialTimer) / _timeLimitMs * 50).round();
          final points = VisualSearchConfig.correctScore + timeBonus;
          gameState.addScore(points);

          _floatingScores.add(FloatingScore(
            position: center - const Offset(0, 20),
            text: '+$points',
          ));
          _emitter.emit(
            position: center,
            count: 10,
            color: item.color,
            speed: 180,
          );
        } else {
          _misses++;
          _lastTargetCenter = _items.where((e) => e.isTarget).firstOrNull?.bounds.center;
          gameState.addWrong();
          onWrong?.call();
          gameState.addScore(VisualSearchConfig.wrongPenalty);

          _floatingScores.add(FloatingScore(
            position: center - const Offset(0, 20),
            text: '${VisualSearchConfig.wrongPenalty}',
            color: const Color(0xFFEF4444),
          ));
        }

        _lastWasCorrect = item.isTarget;
        _showingFeedback = true;
        _feedbackTimer = 0;
        return;
      }
    }
  }

  @override
  GameResult buildResult() {
    final accuracy = _totalTrials > 0 ? _hits / _totalTrials : 0.0;
    final maxPossible = (VisualSearchConfig.correctScore + 50) * _totalTrials;
    final ratio = maxPossible > 0
        ? gameState.score.clamp(0, maxPossible) / maxPossible
        : 0.0;

    int stars;
    if (ratio >= VisualSearchConfig.star3Threshold) {
      stars = 3;
    } else if (ratio >= VisualSearchConfig.star2Threshold) {
      stars = 2;
    } else if (ratio >= VisualSearchConfig.star1Threshold) {
      stars = 1;
    } else {
      stars = 0;
    }

    return GameResult(
      mode: mode,
      level: level,
      score: gameState.score,
      accuracy: accuracy,
      maxCombo: gameState.maxCombo,
      totalCorrect: _hits,
      totalWrong: _misses + _timeouts,
      duration: gameState.elapsed,
      stars: stars,
    );
  }
}
