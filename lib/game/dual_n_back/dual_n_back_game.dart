import 'dart:math';
import 'package:flutter/painting.dart';
import '../base_game.dart';
import '../components/particle_emitter.dart';
import '../components/score_display.dart';
import '../../core/constants.dart';
import '../../models/game_result.dart';

class _Stimulus {
  final int position; // index into grid (0..gridSize^2-1)
  final String letter;
  final int trialIndex;

  _Stimulus({
    required this.position,
    required this.letter,
    required this.trialIndex,
  });
}

class DualNBackGame extends BaseGame {
  final Random _rng = Random();

  late final int _nBack;
  late final int _gridSize;
  late final int _totalTrials;
  late final int _displayTimeMs;
  late final int _isiMs;

  final ParticleEmitter _emitter = ParticleEmitter();
  final List<FloatingScore> _floatingScores = [];

  // Trial state
  int _effectiveTrials = 0;
  final List<_Stimulus> _stimuli = [];
  int _currentTrial = 0;
  bool _isDisplaying = false;
  bool _inResponse = false;
  bool _inIsi = false;
  double _phaseTimer = 0;

  // Response tracking for current trial
  bool _positionAnswered = false;
  bool _letterAnswered = false;
  bool _positionShouldMatch = false;
  bool _letterShouldMatch = false;

  // Stats
  int _positionHits = 0;
  int _positionCorrectRejections = 0;
  int _positionFalseAlarms = 0;
  // ignore: unused_field
  int _positionMisses = 0;
  int _letterHits = 0;
  int _letterCorrectRejections = 0;
  int _letterFalseAlarms = 0;
  // ignore: unused_field
  int _letterMisses = 0;

  // Button state
  List<Rect> _buttonRects = [];
  String? _feedbackText;
  Color? _feedbackColor;
  double _feedbackTimer = 0;

  // Letters (consonants only for clarity)
  static const String _letters = 'BCDFGHJKLMNPRSTVWXZ';

  DualNBackGame({
    required super.mode,
    required super.level,
    super.variant,
  }) {
    _applyLevel(level);
  }

  void _applyLevel(int lvl) {
    final idx = (lvl - 1).clamp(0, DualNBackConfig.totalLevels - 1);
    _nBack = DualNBackConfig.nBack[idx];
    _gridSize = DualNBackConfig.gridSize[idx];
    _totalTrials = DualNBackConfig.trialCount[idx];
    _displayTimeMs = DualNBackConfig.displayTimeMs[idx];
    _isiMs = DualNBackConfig.isiMs[idx];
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
    _stimuli.clear();
    _currentTrial = 0;
    _effectiveTrials = 0;
    _isDisplaying = false;
    _inResponse = false;
    _inIsi = false;
    _phaseTimer = 0;
    _feedbackTimer = 0;
    _feedbackText = null;
    _buttonRects.clear();
    _emitter.clear();
    _floatingScores.clear();
    _positionHits = _positionCorrectRejections =
        _positionFalseAlarms = _positionMisses = 0;
    _letterHits = _letterCorrectRejections =
        _letterFalseAlarms = _letterMisses = 0;
    _generateStimuli();
    _effectiveTrials = _stimuli.length;
    _startTrial();
  }

  void _generateStimuli() {
    _stimuli.clear();

    // Standard Dual N-Back: 20 + n trials per block
    // Of the 20 experimental trials: 4 pos-only, 4 letter-only, 2 dual, 10 non-target
    // First N trials are filler (no target possible)
    final experimentalCount = 20;
    final totalCount = _nBack + experimentalCount;

    // Step 1: generate the full list using standard distribution
    // Target type assignment for the 20 experimental trials (indices nBack..nBack+19)
    // 0 = non-target, 1 = pos-only, 2 = letter-only, 3 = dual
    final targets = <int>[];
    for (int i = 0; i < 4; i++) targets.add(1); // pos-only
    for (int i = 0; i < 4; i++) targets.add(2); // letter-only
    for (int i = 0; i < 2; i++) targets.add(3); // dual
    for (int i = 0; i < 10; i++) targets.add(0); // non-target
    targets.shuffle(_rng);

    // Step 2: generate each trial with correct matching constraints
    for (int i = 0; i < totalCount; i++) {
      if (i < _nBack) {
        // Filler trial (no match possible)
        _stimuli.add(_Stimulus(
          position: _rng.nextInt(_gridSize * _gridSize),
          letter: _letters[_rng.nextInt(_letters.length)],
          trialIndex: i,
        ));
      } else {
        final targetType = targets[i - _nBack];
        // Reference stimulus from N positions back
        final ref = _stimuli[i - _nBack];
        late int pos;
        late String letter;

        switch (targetType) {
          case 1: // position-only match
            pos = ref.position;
            do { letter = _letters[_rng.nextInt(_letters.length)]; }
            while (letter == ref.letter);
            break;
          case 2: // letter-only match
            letter = ref.letter;
            do { pos = _rng.nextInt(_gridSize * _gridSize); }
            while (pos == ref.position);
            break;
          case 3: // dual match (both position + letter)
            pos = ref.position;
            letter = ref.letter;
            break;
          default: // non-target (neither matches)
            do {
              pos = _rng.nextInt(_gridSize * _gridSize);
              letter = _letters[_rng.nextInt(_letters.length)];
            } while (pos == ref.position || letter == ref.letter);
            break;
        }

        _stimuli.add(_Stimulus(
          position: pos,
          letter: letter,
          trialIndex: i,
        ));
      }
    }
  }

  bool _isPositionMatch(int trialIndex) {
    if (trialIndex < _nBack) return false;
    return _stimuli[trialIndex].position ==
        _stimuli[trialIndex - _nBack].position;
  }

  bool _isLetterMatch(int trialIndex) {
    if (trialIndex < _nBack) return false;
    return _stimuli[trialIndex].letter ==
        _stimuli[trialIndex - _nBack].letter;
  }

  void _startTrial() {
    if (_currentTrial >= _effectiveTrials) {
      finishGame();
      return;
    }

    _positionAnswered = false;
    _letterAnswered = false;
    _positionShouldMatch = _isPositionMatch(_currentTrial);
    _letterShouldMatch = _isLetterMatch(_currentTrial);
    _isDisplaying = true;
    _inResponse = true;
    _inIsi = false;
    _phaseTimer = 0;
  }

  @override
  void update(double dt) {
    if (!gameState.isRunning || gameState.isPaused) return;

    _emitter.update(dt);
    _floatingScores.removeWhere((fs) => fs.isDead);
    for (final fs in _floatingScores) {
      fs.update(dt);
    }

    // Feedback display period
    if (_feedbackText != null) {
      _feedbackTimer += dt * 1000;
      if (_feedbackTimer >= 500) {
        _feedbackText = null;
        _feedbackTimer = 0;
        _inIsi = true;
        _isDisplaying = false;
        _inResponse = false;
        _phaseTimer = 0;
      }
      return;
    }

    // ISI period
    if (_inIsi) {
      _phaseTimer += dt * 1000;
      if (_phaseTimer >= _isiMs) {
        _currentTrial++;
        _startTrial();
      }
      return;
    }

    // Display + Response period
    if (_isDisplaying && _inResponse) {
      _phaseTimer += dt * 1000;
      if (_phaseTimer >= _displayTimeMs) {
        // Timeout - score any unanswered dimensions as misses
        _handleTimeout();
        _showFeedback();
      }
    }
  }

  void _handleTimeout() {
    // Score unanswered position
    if (!_positionAnswered) {
      if (_positionShouldMatch) {
        _positionMisses++;
        gameState.addWrong();
        gameState.addScore(DualNBackConfig.missPenalty);
      } else {
        _positionCorrectRejections++;
        // Correct rejection: no penalty
      }
    }
    // Score unanswered letter
    if (!_letterAnswered) {
      if (_letterShouldMatch) {
        _letterMisses++;
        gameState.addWrong();
        gameState.addScore(DualNBackConfig.missPenalty);
      } else {
        _letterCorrectRejections++;
      }
    }
  }

  void _handlePositionTap() {
    if (!_inResponse || _positionAnswered) return;

    _positionAnswered = true;
    if (_positionShouldMatch) {
      // Hit!
      _positionHits++;
      gameState.addCorrect();
      onCorrect?.call();
      gameState.addScore(DualNBackConfig.correctScore);
      _floatingScores.add(FloatingScore(
        position: Offset(canvasSize.width * 0.3, canvasSize.height * 0.3),
        text: strings.bonusPosition(DualNBackConfig.correctScore),
      ));
      _emitter.emit(
        position: Offset(canvasSize.width * 0.3, canvasSize.height * 0.3),
        count: 6,
        color: const Color(0xFF10B981),
        speed: 120,
      );
    } else {
      // False alarm
      _positionFalseAlarms++;
      gameState.addWrong();
      onWrong?.call();
      gameState.addScore(DualNBackConfig.wrongPenalty);
      _floatingScores.add(FloatingScore(
        position: Offset(canvasSize.width * 0.3, canvasSize.height * 0.3),
        text: '${DualNBackConfig.wrongPenalty}',
        color: const Color(0xFFEF4444),
      ));
    }

    if (_positionAnswered && _letterAnswered) {
      _showFeedback();
    }
  }

  void _handleLetterTap() {
    if (!_inResponse || _letterAnswered) return;

    _letterAnswered = true;
    if (_letterShouldMatch) {
      // Hit!
      _letterHits++;
      gameState.addCorrect();
      onCorrect?.call();
      gameState.addScore(DualNBackConfig.correctScore);
      _floatingScores.add(FloatingScore(
        position: Offset(canvasSize.width * 0.7, canvasSize.height * 0.3),
        text: strings.bonusLetter(DualNBackConfig.correctScore),
      ));
      _emitter.emit(
        position: Offset(canvasSize.width * 0.7, canvasSize.height * 0.3),
        count: 6,
        color: const Color(0xFF10B981),
        speed: 120,
      );
    } else {
      // False alarm
      _letterFalseAlarms++;
      gameState.addWrong();
      onWrong?.call();
      gameState.addScore(DualNBackConfig.wrongPenalty);
      _floatingScores.add(FloatingScore(
        position: Offset(canvasSize.width * 0.7, canvasSize.height * 0.3),
        text: '${DualNBackConfig.wrongPenalty}',
        color: const Color(0xFFEF4444),
      ));
    }

    if (_positionAnswered && _letterAnswered) {
      _showFeedback();
    }
  }

  void _showFeedback() {
    _isDisplaying = false;
    _inResponse = false;

    final lastCorrect =
        (_positionAnswered && _positionShouldMatch) ||
        (_letterAnswered && _letterShouldMatch);
    _feedbackText = lastCorrect ? '✓' : '';
    _feedbackColor = lastCorrect
        ? const Color(0xFF10B981)
        : const Color(0xFFEF4444);
    _feedbackTimer = 0;
  }

  void handlePositionTap() => _handlePositionTap();
  void handleLetterTap() => _handleLetterTap();

  @override
  void render(Canvas canvas) {
    canvas.drawColor(const Color(0xFFF8FAFC), BlendMode.src);

    // Draw grid
    _renderGrid(canvas);

    // Draw letter
    if (_isDisplaying && _currentTrial < _stimuli.length) {
      _renderLetter(canvas);
    }

    // Draw response buttons during response phase
    if (_inResponse) {
      _renderButtons(canvas);
    }

    // Feedback
    if (_feedbackText != null && _feedbackText!.isNotEmpty) {
      _renderFeedback(canvas);
    }

    // Effects
    _emitter.render(canvas);
    for (final fs in _floatingScores) {
      fs.render(canvas);
    }

    _renderHUD(canvas);
  }

  void _renderGrid(Canvas canvas) {
    final totalGridSize = _gridSize * _gridSize;
    final cellSize = min(canvasSize.width, canvasSize.height * 0.55) /
        (_gridSize + 1);
    final gridPixelSize = cellSize * _gridSize;
    final startX = (canvasSize.width - gridPixelSize) / 2;
    final startY = canvasSize.height * 0.12;

    // Draw grid background
    final bgPaint = Paint()
      ..color = const Color(0xFFF1F5F9)
      ..style = PaintingStyle.fill;
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(startX - 8, startY - 8,
            gridPixelSize + 16, gridPixelSize + 16),
        const Radius.circular(12),
      ),
      bgPaint,
    );

    // Draw cells
    for (int i = 0; i < totalGridSize; i++) {
      final row = i ~/ _gridSize;
      final col = i % _gridSize;
      final x = startX + col * cellSize;
      final y = startY + row * cellSize;
      final rect = Rect.fromLTWH(x, y, cellSize, cellSize);

      // Check if this cell is the current highlight
      final isHighlighted = _isDisplaying &&
          _currentTrial < _stimuli.length &&
          _stimuli[_currentTrial].position == i;

      final cellPaint = Paint()
        ..color = isHighlighted
            ? const Color(0xFF3B82F6).withAlpha(200)
            : const Color(0xFFFFFFFF)
        ..style = PaintingStyle.fill;
      canvas.drawRRect(
        RRect.fromRectAndRadius(rect, const Radius.circular(8)),
        cellPaint,
      );

      if (isHighlighted) {
        // Glow effect
        final glowPaint = Paint()
          ..color = const Color(0xFF3B82F6).withAlpha(40)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8);
        canvas.drawRRect(
          RRect.fromRectAndRadius(rect, const Radius.circular(8)),
          glowPaint,
        );
      }

      // Border
      final borderPaint = Paint()
        ..color = const Color(0xFFE2E8F0)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1;
      canvas.drawRRect(
        RRect.fromRectAndRadius(rect, const Radius.circular(8)),
        borderPaint,
      );
    }

    // N-back label
    final nLabel = TextPainter(
      text: TextSpan(
        text: 'N = $_nBack',
        style: TextStyle(
          color: const Color(0xFF64748B),
          fontSize: 13,
          fontWeight: FontWeight.w500,
        ),
      ),
      textDirection: TextDirection.ltr,
    );
    nLabel.layout();
    nLabel.paint(
      canvas,
      Offset(startX, startY - nLabel.height - 8),
    );
  }

  void _renderLetter(Canvas canvas) {
    if (_currentTrial >= _stimuli.length) return;
    final letter = _stimuli[_currentTrial].letter;
    final centerX = canvasSize.width / 2;
    final centerY = canvasSize.height * 0.52;

    // Letter background
    final bgPaint = Paint()
      ..color = const Color(0xFF3B82F6).withAlpha(15)
      ..style = PaintingStyle.fill;
    canvas.drawCircle(Offset(centerX, centerY), 40, bgPaint);

    // Letter text
    final textPainter = TextPainter(
      text: TextSpan(
        text: letter,
        style: TextStyle(
          color: const Color(0xFF1E293B),
          fontSize: 48,
          fontWeight: FontWeight.w800,
        ),
      ),
      textDirection: TextDirection.ltr,
    );
    textPainter.layout();
    textPainter.paint(
      canvas,
      Offset(centerX - textPainter.width / 2, centerY - textPainter.height / 2),
    );
  }

  void _renderButtons(Canvas canvas) {
    final buttonY = canvasSize.height * 0.7;
    final buttonWidth = 140.0;
    final buttonHeight = 56.0;
    final totalWidth = buttonWidth * 2 + 16;
    final startX = (canvasSize.width - totalWidth) / 2;

    _buttonRects = [];

    // Position button
    final posRect = Rect.fromLTWH(startX, buttonY, buttonWidth, buttonHeight);
    _buttonRects.add(posRect);

    final posColor = _positionAnswered
        ? (_positionShouldMatch
            ? const Color(0xFF10B981)
            : const Color(0xFFCBD5E1))
        : const Color(0xFF3B82F6);

    final posPaint = Paint()
      ..color = posColor.withAlpha(_positionAnswered ? 180 : 255)
      ..style = PaintingStyle.fill;
    canvas.drawRRect(
      RRect.fromRectAndRadius(posRect, const Radius.circular(14)),
      posPaint,
    );

    final posText = TextPainter(
      text: TextSpan(
        text: strings.positionMatch,
        style: TextStyle(
          color: Color(0xFFFFFFFF),
          fontSize: 16,
          fontWeight: FontWeight.w600,
        ),
      ),
      textDirection: TextDirection.ltr,
    );
    posText.layout();
    posText.paint(
      canvas,
      Offset(
        posRect.center.dx - posText.width / 2,
        posRect.center.dy - posText.height / 2,
      ),
    );

    // Letter button
    final letterRect =
        Rect.fromLTWH(startX + buttonWidth + 16, buttonY, buttonWidth, buttonHeight);
    _buttonRects.add(letterRect);

    final letterColor = _letterAnswered
        ? (_letterShouldMatch
            ? const Color(0xFF10B981)
            : const Color(0xFFCBD5E1))
        : const Color(0xFF8B5CF6);

    final letterPaint = Paint()
      ..color = letterColor.withAlpha(_letterAnswered ? 180 : 255)
      ..style = PaintingStyle.fill;
    canvas.drawRRect(
      RRect.fromRectAndRadius(letterRect, const Radius.circular(14)),
      letterPaint,
    );

    final letterText = TextPainter(
      text: TextSpan(
        text: strings.letterMatch,
        style: TextStyle(
          color: Color(0xFFFFFFFF),
          fontSize: 16,
          fontWeight: FontWeight.w600,
        ),
      ),
      textDirection: TextDirection.ltr,
    );
    letterText.layout();
    letterText.paint(
      canvas,
      Offset(
        letterRect.center.dx - letterText.width / 2,
        letterRect.center.dy - letterText.height / 2,
      ),
    );

    // Progress indicator below buttons
    final progressText = TextPainter(
      text: TextSpan(
        text: strings.trialProgress(_currentTrial + 1, _totalTrials),
        style: TextStyle(
          color: const Color(0xFF64748B),
          fontSize: 13,
        ),
      ),
      textDirection: TextDirection.ltr,
    );
    progressText.layout();
    progressText.paint(
      canvas,
      Offset(
        (canvasSize.width - progressText.width) / 2,
        buttonY + buttonHeight + 16,
      ),
    );
  }

  void _renderFeedback(Canvas canvas) {
    if (_feedbackText == null || _feedbackText!.isEmpty) return;
    final center = Offset(canvasSize.width / 2, canvasSize.height * 0.85);
    final painter = TextPainter(
      text: TextSpan(
        text: _feedbackText,
        style: TextStyle(
          color: _feedbackColor,
          fontSize: 48,
          fontWeight: FontWeight.w800,
        ),
      ),
      textDirection: TextDirection.ltr,
    );
    painter.layout();
    painter.paint(
      canvas,
      Offset(
        center.dx - painter.width / 2,
        center.dy - painter.height / 2,
      ),
    );
  }

  void _renderHUD(Canvas canvas) {
    // Score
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

    // Instruction
    final hintPainter = TextPainter(
      text: TextSpan(
        text: strings.matchPrevious(_nBack),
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
      Offset(
        (canvasSize.width - hintPainter.width) / 2,
        10,
      ),
    );
  }

  /// Handle tap on a response button. Returns 'position' or 'letter' if hit.
  String? handleTap(Offset position) {
    if (!gameState.isRunning || !_inResponse) return null;

    for (int i = 0; i < _buttonRects.length; i++) {
      if (_buttonRects[i].contains(position)) {
        if (i == 0) {
          _handlePositionTap();
          return 'position';
        } else {
          _handleLetterTap();
          return 'letter';
        }
      }
    }
    return null;
  }

  @override
  GameResult buildResult() {
    final totalPositionTrials = _totalTrials;
    final totalLetterTrials = _totalTrials;
    final totalOpportunities = totalPositionTrials + totalLetterTrials;
    final totalHits = _positionHits + _letterHits +
        _positionCorrectRejections + _letterCorrectRejections;
    final accuracy = totalOpportunities > 0
        ? totalHits / totalOpportunities
        : 0.0;


    // Simpler: base max on total trials
    final simpleMax = DualNBackConfig.correctScore * _totalTrials * 2;
    final ratio = simpleMax > 0
        ? (gameState.score - DualNBackConfig.wrongPenalty * (_positionFalseAlarms + _letterFalseAlarms))
            .clamp(0, simpleMax) / simpleMax
        : 0.0;

    int stars;
    if (ratio >= DualNBackConfig.star3Threshold) {
      stars = 3;
    } else if (ratio >= DualNBackConfig.star2Threshold) {
      stars = 2;
    } else if (ratio >= DualNBackConfig.star1Threshold) {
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
      totalCorrect: gameState.correct,
      totalWrong: gameState.wrong,
      duration: gameState.elapsed,
      stars: stars,
    );
  }
}
