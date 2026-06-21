import 'dart:math';
import 'package:flutter/painting.dart';
import '../base_game.dart';
import '../game_strings.dart';
import '../components/particle_emitter.dart';
import '../components/score_display.dart';
import '../../core/constants.dart';
import '../../models/game_result.dart';
import 'color_word.dart';

class ColorClashGame extends BaseGame {
  final Random _rng = Random();

  late final int _colorCount;
  late final int _displayTimeMs;
  late final int _totalTrials;
  late final bool _useNegativePriming;

  final ParticleEmitter _emitter = ParticleEmitter();
  final List<FloatingScore> _floatingScores = [];

  // Current trial
  ColorWord? _currentWord;
  int _currentTrialIndex = 0;
  int? _lastCorrectColorIndex;
  bool _roundActive = false;
  double _roundTimer = 0;
  double _feedbackTimer = 0;
  bool _showingFeedback = false;
  bool _lastWasCorrect = false;

  // Available colors for this level (indices into StroopColors.colorValues)
  late List<int> _availableIndices;

  ColorClashGame({
    required super.mode,
    required super.level,
    super.variant,
  }) {
    _applyLevel(level);
  }

  @override
  void setStrings(GameStrings s) {
    final wasDummy = strings.colorNames.every((n) => n.isEmpty);
    super.setStrings(s);
    if (wasDummy && _currentWord != null && _wordIndex >= 0) {
      _currentWord = ColorWord(
        word: strings.colorNames[_wordIndex],
        displayColor: _currentWord!.displayColor,
        meaningColor: _currentWord!.meaningColor,
      );
    }
  }

  int _wordIndex = -1;

  void _applyLevel(int lvl) {
    final idx = (lvl - 1).clamp(0, ColorClashConfig.totalLevels - 1);
    _colorCount = ColorClashConfig.colorCount[idx];
    _displayTimeMs = ColorClashConfig.displayTimeMs[idx];
    _totalTrials = ColorClashConfig.trialsPerLevel[idx];
    _useNegativePriming = lvl >= ColorClashConfig.negativePrimingStartLevel;
    _availableIndices = List.generate(_colorCount, (i) => i);
  }

  @override
  void setDifficulty(int d) {
    super.setDifficulty(d);
    final gameLevel = ((d - 1) ~/ 5 + 1).clamp(1, 20);
    _applyLevel(gameLevel);
  }

  @override
  void render(Canvas canvas) {
    // Background
    canvas.drawColor(const Color(0xFFF8FAFC), BlendMode.src);

    // Draw current word
    if (_currentWord != null && _roundActive) {
      _renderWord(canvas);
    }

    // Draw color buttons
    _renderButtons(canvas);

    // Feedback overlay
    if (_showingFeedback) {
      _renderFeedback(canvas);
    }

    // Particles
    _emitter.render(canvas);
    for (final fs in _floatingScores) {
      fs.render(canvas);
    }

    // HUD
    _renderHUD(canvas);
  }

  void _renderHUD(Canvas canvas) {
    // Score
    final scorePainter = TextPainter(
      text: TextSpan(
        text: '${gameState.score}',
        style: TextStyle(
          color: Color(0xFF1E293B),
          fontSize: 28,
          fontWeight: FontWeight.w800,
        ),
      ),
      textDirection: TextDirection.ltr,
    );
    scorePainter.layout();
    scorePainter.paint(canvas, Offset((canvasSize.width - scorePainter.width) / 2, 120));

    // Progress
    final progressPainter = TextPainter(
      text: TextSpan(
        text: '${_currentTrialIndex.clamp(0, _totalTrials)}/$_totalTrials',
        style: TextStyle(
          color: Color(0xFF64748B),
          fontSize: 16,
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

    // Instruction text
    final instructionPainter = TextPainter(
      text: TextSpan(
        text: strings.tapColorInstruction,
        style: TextStyle(
          color: Color(0xFF64748B),
          fontSize: 14,
          fontWeight: FontWeight.w400,
        ),
      ),
      textDirection: TextDirection.ltr,
    );
    instructionPainter.layout();
    instructionPainter.paint(
      canvas,
      Offset(
        (canvasSize.width - instructionPainter.width) / 2,
        20,
      ),
    );
  }

  void _renderWord(Canvas canvas) {
    if (_currentWord == null) return;
    final center = Offset(canvasSize.width / 2, canvasSize.height * 0.35);
    final wordColor = _currentWord!.displayColor;
    final meaningColor = _currentWord!.meaningColor;

    // Background circle — conflict color (word's meaning, not display)
    final bgPaint = Paint()
      ..color = meaningColor.withAlpha(20)
      ..style = PaintingStyle.fill;
    canvas.drawCircle(center, 80, bgPaint);

    // Word text — display color
    final textPainter = TextPainter(
      text: TextSpan(
        text: _currentWord!.word,
        style: TextStyle(
          color: wordColor,
          fontSize: 48,
          fontWeight: FontWeight.w800,
        ),
      ),
      textDirection: TextDirection.ltr,
    );
    textPainter.layout();
    textPainter.paint(
      canvas,
      Offset(
        center.dx - textPainter.width / 2,
        center.dy - textPainter.height / 2,
      ),
    );
  }

  void _renderButtons(Canvas canvas) {
    final buttonCount = _availableIndices.length;
    final buttonWidth = 56.0;
    final spacing = 12.0;
    final totalWidth = buttonCount * buttonWidth + (buttonCount - 1) * spacing;
    final startX = (canvasSize.width - totalWidth) / 2;
    final y = canvasSize.height * 0.7;

    final buttonRects = <Rect>[];

    for (int i = 0; i < buttonCount; i++) {
      final x = startX + i * (buttonWidth + spacing);
      final rect = Rect.fromLTWH(x, y, buttonWidth, buttonWidth);
      buttonRects.add(rect);

      final color = StroopColors.colorValues[_availableIndices[i]];
      final paint = Paint()
        ..color = color
        ..style = PaintingStyle.fill;
      canvas.drawRRect(
        RRect.fromRectAndRadius(rect, const Radius.circular(12)),
        paint,
      );

      // Border
      final borderPaint = Paint()
        ..color = color.withAlpha(100)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2;
      canvas.drawRRect(
        RRect.fromRectAndRadius(rect, const Radius.circular(12)),
        borderPaint,
      );
    }

    _buttonRects = buttonRects;
  }

  List<Rect> _buttonRects = [];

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
          fontSize: 64,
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

    // When wrong: highlight the correct button
    if (!_lastWasCorrect && _currentWord != null) {
      final correctIdx = StroopColors.colorValues.indexOf(_currentWord!.displayColor);
      final btnIdx = _availableIndices.indexOf(correctIdx);
      if (btnIdx >= 0 && btnIdx < _buttonRects.length) {
        final rect = _buttonRects[btnIdx];
        final ringPaint = Paint()
          ..color = AppColors.success.withAlpha(180)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 4;
        canvas.drawRRect(RRect.fromRectAndRadius(rect, const Radius.circular(12)), ringPaint);
      }
    }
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
      if (_feedbackTimer >= 400) {
        _showingFeedback = false;
        _nextTrial();
      }
      return;
    }

    if (_roundActive && _currentWord != null) {
      _roundTimer += dt * 1000;
      if (_roundTimer >= _displayTimeMs) {
        // Timeout - treat as wrong
        _handleTimeout();
      }
    }
  }

  void _handleTimeout() {
    gameState.addWrong();
    gameState.addScore(ColorClashConfig.wrongPenalty);
    onWrong?.call();
    _roundActive = false;
    _showFeedback(false);
  }

  void _nextTrial() {
    if (_currentTrialIndex >= _totalTrials) {
      finishGame();
      return;
    }

    _currentTrialIndex++;
    _roundTimer = 0;
    _roundActive = true;

    // Generate Stroop stimulus
    final wordIndex = _availableIndices[_rng.nextInt(_availableIndices.length)];

    // Variant: reverse → word and display color should MATCH (tap text meaning)
    int finalDisplayIndex;
    if (variant.id == 'reverse') {
      // In reverse mode, word and display are the same (user taps the MEANING)
      finalDisplayIndex = wordIndex;
    } else {
      // Ensure conflict: word and display must be different
      do {
        finalDisplayIndex =
            _availableIndices[_rng.nextInt(_availableIndices.length)];
      } while (finalDisplayIndex == wordIndex);
    }

    // Negative priming (L15+)
    if (_useNegativePriming &&
        _lastCorrectColorIndex != null &&
        wordIndex == _lastCorrectColorIndex) {
      // The word matches last answer - this creates the negative priming effect
      // which means the conflict is harder to resolve
    }

    _currentWord = ColorWord(
      word: strings.colorNames[wordIndex],
      displayColor: StroopColors.colorValues[finalDisplayIndex],
      meaningColor: StroopColors.colorValues[wordIndex],
    );
    _wordIndex = wordIndex;
  }

  void _showFeedback(bool correct) {
    _showingFeedback = true;
    _feedbackTimer = 0;
    _lastWasCorrect = correct;

    if (correct) {
      _emitter.emit(
        position: Offset(canvasSize.width / 2, canvasSize.height * 0.35),
        count: 8,
        color: const Color(0xFF10B981),
        speed: 150,
      );
    }
  }

  /// Handle a button tap at the given position
  String? handleTap(Offset position) {
    if (!gameState.isRunning || _showingFeedback || !_roundActive) return null;

    for (int i = 0; i < _buttonRects.length; i++) {
      if (_buttonRects[i].contains(position)) {
        final selectedColorIndex = _availableIndices[i];
        final selectedColor =
            StroopColors.colorValues[selectedColorIndex];

        if (_currentWord != null && selectedColor == _currentWord!.displayColor) {
          // Correct!
          gameState.addCorrect();
          onCorrect?.call();
          _lastCorrectColorIndex = selectedColorIndex;

          final speedBonus = (_displayTimeMs - _roundTimer).clamp(0, _displayTimeMs);
          final points = ColorClashConfig.correctScore +
              (speedBonus / ColorClashConfig.speedBonusMs * 50).round();
          gameState.addScore(points);

          _floatingScores.add(FloatingScore(
            position: Offset(canvasSize.width / 2, canvasSize.height * 0.35),
            text: '+$points',
          ));

          _roundActive = false;
          _showFeedback(true);
        } else {
          // Wrong!
          gameState.addWrong();
          onWrong?.call();
          _lastCorrectColorIndex = null;
          gameState.addScore(ColorClashConfig.wrongPenalty);

          _floatingScores.add(FloatingScore(
            position: Offset(canvasSize.width / 2, canvasSize.height * 0.35),
            text: '${ColorClashConfig.wrongPenalty}',
            color: const Color(0xFFEF4444),
          ));

          _roundActive = false;
          _showFeedback(false);
        }
        return strings.colorNames[selectedColorIndex];
      }
    }
    return null;
  }

  @override
  void startGame() {
    gameState.reset();
    _currentTrialIndex = 0;
    _currentWord = null;
    _roundActive = false;
    _showingFeedback = false;
    _lastCorrectColorIndex = null;
    _buttonRects.clear();
    _emitter.clear();
    _floatingScores.clear();
    _nextTrial();
  }

  @override
  GameResult buildResult() {
    final maxPossible = ColorClashConfig.correctScore * _totalTrials;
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
