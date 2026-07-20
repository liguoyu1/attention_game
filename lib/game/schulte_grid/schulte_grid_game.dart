import 'dart:math';
import 'package:flutter/painting.dart';
import '../base_game.dart';
import '../../core/constants.dart';
import '../../models/game_result.dart';

class _Cell {
  final int number;
  final Rect bounds;
  bool tapped = false;

  _Cell({required this.number, required this.bounds});
}

class SchulteGridGame extends BaseGame {
  final Random _rng = Random();

  late final int _gridSize;
  late final int _totalRounds;

  List<_Cell> _cells = [];
  int _nextNumber = 1;
  int _currentRound = 0;
  bool _roundActive = false;
  int _roundScore = 0;
  int _totalScore = 0;
  double _roundTime = 0;
  double _totalTime = 0;
  double _bestRoundTime = double.infinity;

  // Feedback
  bool _showingFeedback = false;
  bool _lastCorrect = false;
  double _feedbackTimer = 0;
  bool _needsGenerate = false;

  // Stars
  int _correctTaps = 0;
  int _wrongTaps = 0;
  int _totalTaps = 0;

  SchulteGridGame({
    required super.mode,
    required super.level,
    super.variant,
  }) {
    _applyLevel(level);
  }

  void _applyLevel(int lvl) {
    _gridSize = SchulteGridConfig.getGridSize(lvl);
    _totalRounds = SchulteGridConfig.getRoundsPerLevel(lvl);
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
    _nextNumber = 1;
    _currentRound = 0;
    _roundScore = 0;
    _totalScore = 0;
    _roundTime = 0;
    _totalTime = 0;
    _bestRoundTime = double.infinity;
    _showingFeedback = false;
    _correctTaps = 0;
    _wrongTaps = 0;
    _totalTaps = 0;
    _cells = [];
    _needsGenerate = false;
    if (canvasSize.width > 0 && canvasSize.height > 0) {
      _startRound();
    }
  }

  void _startRound() {
    if (_currentRound >= _totalRounds) {
      finishGame();
      return;
    }
    _currentRound++;
    _nextNumber = 1;
    _roundScore = 0;
    _roundTime = 0;
    _roundActive = true;
    _showingFeedback = false;
    _cells = _generateCells();
    _needsGenerate = false;
  }

  List<_Cell> _generateCells() {
    final size = _gridSize;
    final count = size * size;
    final numbers = List.generate(count, (i) => i + 1)..shuffle(_rng);

    final cellArea = min(canvasSize.width, canvasSize.height * 0.75);
    final gap = SchulteGridConfig.cellGapFraction;
    final totalGaps = gap * (size - 1);
    final cellSize = (cellArea - 32) / (size + totalGaps);
    final actualGap = cellSize * gap;
    final totalWidth = size * cellSize + (size - 1) * actualGap;
    final startX = (canvasSize.width - totalWidth) / 2 + cellSize / 2;
    final topOffset = (canvasSize.height - cellSize * size - (size - 1) * actualGap) / 2;

    final cells = <_Cell>[];
    for (int i = 0; i < count; i++) {
      final row = i ~/ size;
      final col = i % size;
      final x = startX + col * (cellSize + actualGap);
      final y = topOffset + row * (cellSize + actualGap);
      cells.add(_Cell(
        number: numbers[i],
        bounds: Rect.fromCenter(
          center: Offset(x, y),
          width: cellSize,
          height: cellSize,
        ),
      ));
    }
    return cells;
  }

  @override
  void update(double dt) {
    if (!gameState.isRunning || gameState.isPaused) return;

    if (_showingFeedback) {
      _feedbackTimer += dt * 1000;
      if (_feedbackTimer >= SchulteGridConfig.wrongPenaltyMs) {
        _showingFeedback = false;
      }
      return;
    }

    if (_roundActive) {
      _roundTime += dt * 1000;
    }
  }

  @override
  void render(Canvas canvas) {
    canvas.drawColor(const Color(0xFFF8FAFC), BlendMode.src); // ignore: use_of_undefined_blend_mode

    if (!_needsGenerate && canvasSize.width > 0 && canvasSize.height > 0 && _cells.isEmpty) {
      _needsGenerate = true;
      _startRound();
    }

    // Draw cells
    for (final cell in _cells) {
      _renderCell(canvas, cell);
    }

    // Draw feedback (wrong tap flash)
    if (_showingFeedback && !_lastCorrect) {
      final tp = TextPainter(
        text: TextSpan(
          text: '✗',
          style: const TextStyle(color: Color(0xFFEF4444), fontSize: 48, fontWeight: FontWeight.w800),
        ),
        textDirection: TextDirection.ltr,
      );
      tp.layout();
      tp.paint(canvas, Offset(
        (canvasSize.width - tp.width) / 2,
        canvasSize.height * 0.15,
      ));
    }

    _renderHUD(canvas);

    // Show round number between rounds
    if (!_roundActive && !_showingFeedback && gameState.isRunning) {
      final tp = TextPainter(
        text: TextSpan(
          text: 'Round $_currentRound / $_totalRounds',
          style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700, color: Color(0xFF1E293B)),
        ),
        textDirection: TextDirection.ltr,
      );
      tp.layout();
      tp.paint(canvas, Offset(
        (canvasSize.width - tp.width) / 2,
        canvasSize.height * 0.4,
      ));
    }
  }

  void _renderCell(Canvas canvas, _Cell cell) {
    final rect = cell.bounds;
    final isNext = cell.number == _nextNumber && !cell.tapped;
    final radius = 8.0;

    // Background
    final bgColor = cell.tapped
        ? const Color(0xFFE2E8F0)
        : isNext
            ? const Color(0xFF0891B2).withAlpha(20)
            : const Color(0xFFFFFFFF);
    final borderColor = cell.tapped
        ? const Color(0xFFCBD5E1)
        : isNext
            ? const Color(0xFF0891B2)
            : const Color(0xFFE2E8F0);

    final bgPaint = Paint()..color = bgColor;
    canvas.drawRRect(RRect.fromRectAndRadius(rect, Radius.circular(radius)), bgPaint);

    final borderPaint = Paint()
      ..color = borderColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = isNext ? 2.5 : 1.0;
    canvas.drawRRect(RRect.fromRectAndRadius(rect, Radius.circular(radius)), borderPaint);

    // Number text (hidden after tapped)
    if (!cell.tapped) {
      final fontSize = rect.width * 0.35;
      final tp = TextPainter(
        text: TextSpan(
          text: '${cell.number}',
          style: TextStyle(
            fontSize: fontSize.clamp(14, 28),
            fontWeight: FontWeight.w700,
            color: const Color(0xFF1E293B),
          ),
        ),
        textDirection: TextDirection.ltr,
      );
      tp.layout();
      tp.paint(canvas, Offset(rect.center.dx - tp.width / 2, rect.center.dy - tp.height / 2));
    } else {
      // Small checkmark
      final fontSize = rect.width * 0.3;
      final tp = TextPainter(
        text: TextSpan(
          text: '✓',
          style: TextStyle(
            fontSize: fontSize.clamp(12, 24),
            fontWeight: FontWeight.w600,
            color: const Color(0xFF10B981),
          ),
        ),
        textDirection: TextDirection.ltr,
      );
      tp.layout();
      tp.paint(canvas, Offset(rect.center.dx - tp.width / 2, rect.center.dy - tp.height / 2));
    }
  }

  void _renderHUD(Canvas canvas) {
    // Timer
    final elapsedSec = (_roundTime / 1000).toStringAsFixed(1);
    // Round progress
    final tp = TextPainter(
      text: TextSpan(
        text: '$_currentRound / $_totalRounds',
        style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: const Color(0xFF64748B)),
      ),
      textDirection: TextDirection.ltr,
    );
    tp.layout();
    tp.paint(canvas, Offset((canvasSize.width - tp.width) / 2, 56));

    // Timer
    final timeColor = _roundTime > 5000 && _gridSize >= 5
        ? const Color(0xFFEF4444)
        : const Color(0xFF64748B);
    final timerTp = TextPainter(
      text: TextSpan(
        text: '⏱ ${elapsedSec}s',
        style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: timeColor),
      ),
      textDirection: TextDirection.ltr,
    );
    timerTp.layout();
    timerTp.paint(canvas, Offset((canvasSize.width - timerTp.width) / 2, 78));

    // Current target number
    if (_roundActive) {
      final targetTp = TextPainter(
        text: TextSpan(
          text: '→ Tap: $_nextNumber',
          style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: const Color(0xFF0891B2)),
        ),
        textDirection: TextDirection.ltr,
      );
      targetTp.layout();
      targetTp.paint(canvas, Offset((canvasSize.width - targetTp.width) / 2, 100));
    }
  }

  void handleTap(Offset position) {
    if (!gameState.isRunning || !_roundActive || _showingFeedback) return;

    for (final cell in _cells) {
      if (cell.tapped) continue;
      if (!cell.bounds.contains(position)) continue;

      _totalTaps++;
      if (cell.number == _nextNumber) {
        // Correct!
        cell.tapped = true;
        _correctTaps++;
        gameState.addCorrect();
        onCorrect?.call();

        final timeBonus = ((_nextNumber == 1) ? 0 : (2000 - _roundTime / _totalRounds)).clamp(0, 1000).toInt();
        _roundScore += 100 + timeBonus;
        _nextNumber++;

        // Check if round complete
        if (_nextNumber > _gridSize * _gridSize) {
          _roundActive = false;
          final roundTimeSec = _roundTime / 1000;
          _totalTime += _roundTime;
          if (roundTimeSec < _bestRoundTime) _bestRoundTime = roundTimeSec;
          _totalScore += _roundScore;

          // Auto-advance to next round after brief delay
          Future.delayed(const Duration(milliseconds: 400), () {
            if (gameState.isRunning) _startRound();
          });
        }
      } else {
        // Wrong tap
        _wrongTaps++;
        gameState.addWrong();
        onWrong?.call();
        _showingFeedback = true;
        _feedbackTimer = 0;
        _lastCorrect = false;
      }
      return;
    }
  }

  @override
  GameResult buildResult() {
    final totalCells = _gridSize * _gridSize;
    final maxRounds = _totalRounds;
    // Score: lower time = higher score (inverted)
    // Max theoretical: 100 * totalCells * maxRounds + time bonuses
    final maxPossibleScore = (100 + 1000) * totalCells * maxRounds;
    final ratio = maxPossibleScore > 0
        ? (_totalScore.clamp(0, maxPossibleScore) / maxPossibleScore).clamp(0.0, 1.0)
        : 0.0;

    int stars;
    if (ratio >= SchulteGridConfig.star3Threshold) {
      stars = 3;
    } else if (ratio >= SchulteGridConfig.star2Threshold) {
      stars = 2;
    } else if (ratio >= SchulteGridConfig.star1Threshold) {
      stars = 1;
    } else {
      stars = 0;
    }

    return GameResult(
      mode: mode,
      level: level,
      score: _totalScore,
      accuracy: _totalTaps > 0 ? _correctTaps / _totalTaps : 0.0,
      maxCombo: 0,
      totalCorrect: _correctTaps,
      totalWrong: _wrongTaps,
      duration: Duration(milliseconds: _totalTime.round()),
      stars: stars,
    );
  }
}
