import 'dart:math';
import 'package:flutter/painting.dart';
import '../base_game.dart';
import '../components/particle_emitter.dart';
import '../components/score_display.dart';
import '../../core/constants.dart';
import '../../models/game_result.dart';

class _ChangeEvent {
  final double timeMs; // when the change happens
  final bool isRealChange; // false = false alarm distractor
  bool detected;

  _ChangeEvent({
    required this.timeMs,
    this.isRealChange = true,
    // ignore: unused_element_parameter
    this.detected = false,
  });
}

class FocusTrackGame extends BaseGame {
  final Random _rng = Random();

  late final int _totalDurationMs;
  late final double _subtlety;
  late final int _changeCount;
  late final int _isiMinMs;
  late final int _isiMaxMs;
  late final int _falseAlarmCount;

  final ParticleEmitter _emitter = ParticleEmitter();
  final List<FloatingScore> _floatingScores = [];

  // Timing
  double _elapsedMs = 0;
  bool _gameActive = false;

  // Change events
  final List<_ChangeEvent> _events = [];
  int _nextEventIndex = 0;

  // Focus dot state
  double _dotRadius = 28;
  double _pulsePhase = 0;
  double _baseBrightness = 0.65; // 0-1 scale
  double _currentBrightness = 0.65;
  double _targetBrightness = 0.65;
  double _brightnessSmooth = 0.65;
  double _distractionAlpha = 0; // for false alarm visual effect

  // Stats
  int _hits = 0;
  int _misses = 0;
  int _falseAlarmResponses = 0;

  // Fan animation for distraction
  final List<_Distraction> _distractions = [];

  FocusTrackGame({
    required super.mode,
    required super.level,
    super.variant,
  }) {
    _applyLevel(level);
  }

  void _applyLevel(int lvl) {
    final idx = (lvl - 1).clamp(0, FocusTrackConfig.totalLevels - 1);
    _totalDurationMs = FocusTrackConfig.durationMs[idx];
    _subtlety = FocusTrackConfig.subtlety[idx];
    _changeCount = FocusTrackConfig.changeCount[idx];
    _isiMinMs = FocusTrackConfig.isiMin[idx];
    _isiMaxMs = FocusTrackConfig.isiMax[idx];
    _falseAlarmCount = FocusTrackConfig.falseAlarmCount[idx];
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
    _elapsedMs = 0;
    _gameActive = true;
    _nextEventIndex = 0;
    _events.clear();
    _distractions.clear();
    _emitter.clear();
    _floatingScores.clear();
    _hits = _misses = _falseAlarmResponses = 0;
    _dotRadius = 28;
    _pulsePhase = 0;
    _baseBrightness = 0.65;
    _currentBrightness = 0.65;
    _targetBrightness = 0.65;
    _brightnessSmooth = 0.65;
    _distractionAlpha = 0;

    // Generate change events with deterministic-ish timing
    _generateEvents();
  }

  void _generateEvents() {
    double currentTime = 2000 + _rng.nextDouble() * 1000; // start after 2-3s warmup

    // Generate real changes
    for (int i = 0; i < _changeCount; i++) {
      final isi = _isiMinMs + _rng.nextDouble() * (_isiMaxMs - _isiMinMs);
      currentTime += isi;
      if (currentTime >= _totalDurationMs - 1000) break;
      _events.add(_ChangeEvent(
        timeMs: currentTime,
        isRealChange: true,
      ));
    }

    // Generate false alarms (subtle visual distractions that are NOT changes)
    double faTime = 3000 + _rng.nextDouble() * 2000;
    for (int i = 0; i < _falseAlarmCount; i++) {
      faTime += 3000 + _rng.nextDouble() * 4000;
      if (faTime >= _totalDurationMs - 2000) break;
      // Ensure FA doesn't overlap with real change
      bool overlaps = false;
      for (final e in _events) {
        if ((faTime - e.timeMs).abs() < 1500) {
          overlaps = true;
          break;
        }
      }
      if (!overlaps) {
        _events.add(_ChangeEvent(
          timeMs: faTime,
          isRealChange: false,
        ));
      }
    }

    // Sort by time
    _events.sort((a, b) => a.timeMs.compareTo(b.timeMs));
  }

  @override
  void update(double dt) {
    if (!gameState.isRunning || gameState.isPaused) return;

    _emitter.update(dt);
    _floatingScores.removeWhere((fs) => fs.isDead);
    for (final fs in _floatingScores) {
      fs.update(dt);
    }

    if (!_gameActive) return;

    final dtMs = dt * 1000;
    _elapsedMs += dtMs;

    // Update pulse
    _pulsePhase += dtMs * 0.003;

    // Update brightness smoothly
    _brightnessSmooth += (_targetBrightness - _brightnessSmooth) * dtMs * 0.005;
    _currentBrightness = _brightnessSmooth;

    // Check for in-progress changes
    while (_nextEventIndex < _events.length) {
      final event = _events[_nextEventIndex];
      if (_elapsedMs >= event.timeMs - 50) {
        // Detect if event is a real change or false alarm
        if (event.isRealChange) {
          // Dim the dot slightly
          _targetBrightness =
              (_baseBrightness - _subtlety).clamp(0.1, 1.0);
          // After a brief moment, restore
          Future.delayed(const Duration(milliseconds: 300), () {
            _targetBrightness = _baseBrightness;
          });
        } else {
          // False alarm: flash a peripheral circle
          _distractionAlpha = 0.3;
          // Also create a visual fan
          _distractions.add(_Distraction(
            angle: _rng.nextDouble() * pi * 2,
            life: 0.5,
          ));
        }
        _nextEventIndex++;
      } else {
        break;
      }
    }

    // Check if event was missed
    for (final event in _events) {
      if (event.isRealChange &&
          !event.detected &&
          _elapsedMs > event.timeMs + 1000) {
        // Missed!
        event.detected = true; // mark so we don't double count
        _misses++;
        gameState.addWrong();
        gameState.addScore(FocusTrackConfig.missPenalty);
        onWrong?.call();
      }
    }

    // Update distractions
    _distractionAlpha *= (1 - dt * 3);
    if (_distractionAlpha < 0.01) _distractionAlpha = 0;
    for (final d in _distractions) {
      d.life -= dt;
    }
    _distractions.removeWhere((d) => d.life <= 0);

    // Check end condition
    if (_elapsedMs >= _totalDurationMs) {
      _gameActive = false;
      finishGame();
    }
  }

  /// Called when the user taps. Returns true if it was a valid hit.
  bool handleTap() {
    if (!gameState.isRunning || !_gameActive) return false;

    // Check if tap happened within 1000ms of a real change
    for (final event in _events) {
      if (event.isRealChange &&
          !event.detected &&
          (_elapsedMs - event.timeMs).abs() < 1000) {
        event.detected = true;

        _hits++;
        gameState.addCorrect();
        onCorrect?.call();

        // Score based on reaction speed
        final reactionMs = (_elapsedMs - event.timeMs).abs();
        final speedBonus = reactionMs < 500
            ? ((1 - reactionMs / 500) * 50).round()
            : 0;
        final points = FocusTrackConfig.hitScore + speedBonus;
        gameState.addScore(points);

        _floatingScores.add(FloatingScore(
          position: Offset(canvasSize.width / 2, canvasSize.height * 0.3),
          text: '+$points',
        ));
        _emitter.emit(
          position: Offset(canvasSize.width / 2, canvasSize.height * 0.4),
          count: 8,
          color: const Color(0xFF10B981),
          speed: 150,
        );

        // Reset dot brightness as positive feedback
        _targetBrightness = min(1.0, _baseBrightness + 0.1);
        return true;
      }
    }

    // If we didn't hit a change, check if it was a false alarm period
    bool wasInFAPeriod = false;
    for (final event in _events) {
      if (!event.isRealChange &&
          !event.detected &&
          (_elapsedMs - event.timeMs).abs() < 800) {
        event.detected = true;
        wasInFAPeriod = true;

        // Correct rejection of false alarm = good!
        // Actually this means the player correctly identified a fake
        // distraction but tapped - which is wrong
        // Actually a tap during a false alarm = false alarm response (bad)
        _falseAlarmResponses++;
        gameState.addWrong();
        onWrong?.call();
        gameState.addScore(FocusTrackConfig.falseAlarmPenalty);
        _floatingScores.add(FloatingScore(
          position: Offset(canvasSize.width / 2, canvasSize.height * 0.3),
          text: '${FocusTrackConfig.falseAlarmPenalty}',
          color: const Color(0xFFEF4444),
        ));

        return false;
      }
    }

    // Tap when nothing happened - false alarm
    if (!wasInFAPeriod) {
      _falseAlarmResponses++;
      gameState.addWrong();
      onWrong?.call();
      gameState.addScore(FocusTrackConfig.falseAlarmPenalty);
      _floatingScores.add(FloatingScore(
        position: Offset(canvasSize.width / 2, canvasSize.height * 0.3),
        text: '${FocusTrackConfig.falseAlarmPenalty}',
        color: const Color(0xFFEF4444),
      ));
    }

    return false;
  }

  @override
  void render(Canvas canvas) {
    canvas.drawColor(const Color(0xFFF8FAFC), BlendMode.src);

    // Draw distractions (peripheral flashes for false alarms)
    for (final d in _distractions) {
      final distPaint = Paint()
        ..color = const Color(0xFFF59E0B).withAlpha((d.life * 0.3 * 255).toInt())
        ..style = PaintingStyle.fill;
      final center = Offset(
        canvasSize.width / 2 + cos(d.angle) * canvasSize.width * 0.3,
        canvasSize.height * 0.4 + sin(d.angle) * canvasSize.height * 0.1,
      );
      canvas.drawCircle(center, 20 * d.life, distPaint);
    }

    // Draw focus dot
    _renderFocusDot(canvas);

    // Background glow
    final glowPaint = Paint()
      ..color = Color.fromARGB(
        ((_currentBrightness * 0.1) * 255).toInt(),
        59, 130, 246,
      )
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 30);
    canvas.drawCircle(
      Offset(canvasSize.width / 2, canvasSize.height * 0.4),
      _dotRadius * 2.5,
      glowPaint,
    );

    // HUD
    _renderHUD(canvas);

    // Effects
    _emitter.render(canvas);
    for (final fs in _floatingScores) {
      fs.render(canvas);
    }
  }

  void _renderFocusDot(Canvas canvas) {
    final center = Offset(canvasSize.width / 2, canvasSize.height * 0.4);

    // Scale dot based on pulse
    final pulseFactor = sin(_pulsePhase) * 0.05 + 1.0;
    final radius = _dotRadius * pulseFactor;

    // Brightness maps to alpha: 0.65 base → tweak
    final colorVal = (240 * _currentBrightness).round();
    final dotColor = Color.fromARGB(
      255,
      colorVal + 15,
      colorVal + 15,
      colorVal + 15,
    );

    // Outer glow
    final outerGlow = Paint()
      ..color = dotColor.withAlpha(30)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 15);
    canvas.drawCircle(center, radius * 2, outerGlow);

    // Main dot
    final dotPaint = Paint()
      ..color = dotColor
      ..style = PaintingStyle.fill;
    canvas.drawCircle(center, radius, dotPaint);

    // Inner bright spot
    final innerPaint = Paint()
      ..color = Color(0xFFFFFFFF).withAlpha(60)
      ..style = PaintingStyle.fill;
    canvas.drawCircle(
      Offset(center.dx - radius * 0.2, center.dy - radius * 0.2),
      radius * 0.35,
      innerPaint,
    );

    // Progress ring (shows elapsed time)
    final progress = (_elapsedMs / _totalDurationMs).clamp(0.0, 1.0);
    final ringPaint = Paint()
      ..color = const Color(0xFF3B82F6).withAlpha(60)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;
    canvas.drawCircle(center, radius + 12, ringPaint);

    if (progress > 0) {
      final progressPaint = Paint()
        ..color = const Color(0xFF3B82F6)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..strokeCap = StrokeCap.round;
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius + 12),
        -pi / 2,
        pi * 2 * progress,
        false,
        progressPaint,
      );
    }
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

    // Timer
    final remaining = max(0, _totalDurationMs - _elapsedMs);
    final seconds = (remaining / 1000).ceil();
    final timerPainter = TextPainter(
      text: TextSpan(
        text: '${seconds}s',
        style: TextStyle(
          color: seconds <= 10
              ? const Color(0xFFEF4444)
              : const Color(0xFF64748B),
          fontSize: 16,
          fontWeight: FontWeight.w600,
        ),
      ),
      textDirection: TextDirection.ltr,
    );
    timerPainter.layout();
    timerPainter.paint(
      canvas,
      Offset(canvasSize.width - timerPainter.width - 20, 120),
    );

    // Instruction
    if (_elapsedMs < 3000) {
      final hintPainter = TextPainter(
        text: TextSpan(
          text: strings.tapWhenDotChanges,
          style: TextStyle(
            color: const Color(0xFF64748B),
            fontSize: 14,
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
          canvasSize.height * 0.7,
        ),
      );
    }

    // Progress text at bottom
    final progressPainter = TextPainter(
      text: TextSpan(
        text: strings.hitRate(_hits, _misses, _falseAlarmResponses),
        style: TextStyle(
          color: const Color(0xFF94A3B8),
          fontSize: 12,
        ),
      ),
      textDirection: TextDirection.ltr,
    );
    progressPainter.layout();
    progressPainter.paint(
      canvas,
      Offset(
        (canvasSize.width - progressPainter.width) / 2,
        canvasSize.height - 40,
      ),
    );
  }

  @override
  GameResult buildResult() {
    final totalOpportunities = _changeCount;
    final accuracy = totalOpportunities > 0
        ? (_hits) / (totalOpportunities + _falseAlarmResponses * 0.5)
        : 0.0;
    final ratio = accuracy.clamp(0.0, 1.0);

    int stars;
    if (ratio >= FocusTrackConfig.star3Threshold) {
      stars = 3;
    } else if (ratio >= FocusTrackConfig.star2Threshold) {
      stars = 2;
    } else if (ratio >= FocusTrackConfig.star1Threshold) {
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
      totalWrong: _misses + _falseAlarmResponses,
      duration: gameState.elapsed,
      stars: stars,
    );
  }
}

class _Distraction {
  final double angle;
  double life;

  _Distraction({
    required this.angle,
    required this.life,
  });
}
