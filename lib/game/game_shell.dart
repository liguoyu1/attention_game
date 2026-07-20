import 'dart:math';
import 'dart:ui' show ImageFilter;
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../core/constants.dart';
import '../core/design_tokens.dart';
import '../core/audio_manager.dart';
import '../models/game_mode.dart';
import '../models/game_result.dart';
import '../screens/result_screen.dart';
import '../providers/assessment_provider.dart';
import '../providers/history_provider.dart';
import '../providers/daily_provider.dart';
import '../providers/cognitive_provider.dart';
import '../providers/tournament_provider.dart';
import '../providers/streak_provider.dart';
import '../providers/milestone_provider.dart';
import '../core/storage_service.dart';
import '../services/ad_config.dart';
import 'base_game.dart';
import 'quick_tap/quick_tap_game.dart';
import 'color_clash/color_clash_game.dart';
import 'dual_n_back/dual_n_back_game.dart';
import 'visual_search/visual_search_game.dart';
import 'focus_track/focus_track_game.dart';
import 'schulte_grid/schulte_grid_game.dart';
import '../services/ad_service.dart';
import '../services/analytics_service.dart';
import '../i18n/app_localizations.dart';
import 'game_strings.dart';

class GameShell extends ConsumerStatefulWidget {
  final GameMode mode;
  final int level;
  final bool isDaily;
  final bool isAssessment;
  final GameVariant variant;

  const GameShell({
    super.key,
    required this.mode,
    required this.level,
    this.isDaily = false,
    this.isAssessment = false,
    this.variant = GameVariants.standard,
  });

  @override
  ConsumerState<GameShell> createState() => _GameShellState();
}

class _GameShellState extends ConsumerState<GameShell>
    with TickerProviderStateMixin {
  GameResult? _result;
  GameStrings _strings = GameStrings.dummy();
  BaseGame? _game;
  late Ticker _ticker;
  double _lastTickUs = 0;

  // Pause
  bool _isPaused = false;

  // Tutorial
  bool _showTutorial = true;

  // Background animation (rendered in Canvas for performance)
  final List<_BgDot> _bgDots = [];
  final Random _rng = Random();

  // Repaint tracking
  int _repaintGeneration = 0;

  @override
  void initState() {
    super.initState();
    _gameCount = _loadGameCount();
    _initBgDots();
    _initGame();
    _ticker = createTicker(_onTick)..start();

    // Track game start
    AnalyticsService.instance.track(
      'game_start',
      params: {
        'mode': widget.mode.name,
        'level': widget.level,
        'isDaily': widget.isDaily,
        'isAssessment': widget.isAssessment,
      },
    );
    _showTutorial = widget.mode == GameMode.quickTap;
    if (_showTutorial) {
      Future.delayed(const Duration(seconds: 3), () {
        if (mounted) setState(() => _showTutorial = false);
      });
    }
  }

  void _initBgDots() {
    for (int i = 0; i < 12; i++) {
      _bgDots.add(
        _BgDot(
          x: _rng.nextDouble(),
          y: _rng.nextDouble(),
          size: 3 + _rng.nextDouble() * 4,
          speed: 0.02 + _rng.nextDouble() * 0.03,
          phase: _rng.nextDouble() * 100,
          color: const Color(
            0xFF3B82F6,
          ).withAlpha((15 + _rng.nextDouble() * 20).toInt()),
        ),
      );
    }
  }

  BaseGame _createGame(GameMode mode) {
    switch (mode) {
      case GameMode.quickTap:
        return QuickTapGame(
          mode: widget.mode,
          level: widget.level,
          variant: widget.variant,
        );
      case GameMode.colorClash:
        return ColorClashGame(
          mode: widget.mode,
          level: widget.level,
          variant: widget.variant,
        );
      case GameMode.dualNBack:
        return DualNBackGame(
          mode: widget.mode,
          level: widget.level,
          variant: widget.variant,
        );
      case GameMode.visualSearch:
        return VisualSearchGame(
          mode: widget.mode,
          level: widget.level,
          variant: widget.variant,
        );
      case GameMode.focusTrack:
        return FocusTrackGame(
          mode: widget.mode,
          level: widget.level,
          variant: widget.variant,
        );
      case GameMode.schulteGrid:
        return SchulteGridGame(
          mode: widget.mode,
          level: widget.level,
          variant: widget.variant,
        );
    }
  }

  void _initGame() {
    _game = _createGame(widget.mode)
      ..onGameOver = _onGameOver
      ..onCorrect = () {
        AudioManager.instance.playCorrect();
        HapticFeedback.lightImpact();
      }
      ..onWrong = () {
        AudioManager.instance.playWrong();
        HapticFeedback.heavyImpact();
      }
      ..onCombo = () {
        AudioManager.instance.playCombo();
        HapticFeedback.mediumImpact();
      }
      ..startGame();
  }

  void _onTick(Duration elapsed) {
    if (!mounted) return;
    final now = elapsed.inMicroseconds.toDouble();
    // First frame: skip update (dt = 0), just set baseline.
    final dt = _lastTickUs == 0 ? 0.0 : (now - _lastTickUs) / 1000000.0;
    _lastTickUs = now;

    bool needsRepaint = false;

    // Update background dots
    for (final dot in _bgDots) {
      dot.update(dt);
    }

    if (!_isPaused && dt > 0) {
      final game = _game;
      if (game != null && game.gameState.isRunning) {
        try {
          game.update(dt);
          needsRepaint = true;
        } catch (e, st) {
          debugPrint('Game update threw: $e\n$st');
          game.gameState.isRunning = false;
          _ticker.stop();
          if (_result == null) {
            _onGameOver(game.buildResult());
          }
          return;
        }
      }
    }

    if (needsRepaint) {
      _repaintGeneration++;
    }
    // Always setState for background dots animation + potential state changes
    setState(() {});
  }

  void _onGameOver(GameResult result) {
    if (_result != null) return;
    _result = result;
    _ticker.stop();

    void safe(String label, void Function() fn) {
      try {
        fn();
      } catch (e, st) {
        debugPrint('Post-game step "$label" failed: $e\n$st');
      }
    }

    safe('history.recordGame', () {
      ref
          .read(historyProvider.notifier)
          .recordGame(result, isDaily: widget.isDaily);
    });
    safe('cognitive.recompute', () {
      final history = ref.read(historyProvider);
      ref.read(cognitiveProfileProvider.notifier).recompute(history);
    });

    // Track game end
    AnalyticsService.instance.track(
      'game_end',
      params: {
        'mode': result.mode.name,
        'level': result.level,
        'score': result.score,
        'accuracy': result.accuracy,
        'stars': result.stars,
        'duration_ms': result.duration.inMilliseconds,
        'passed': result.isPassed,
        'isDaily': widget.isDaily,
      },
    );

    // Assessment mode: record stage result and return result to caller
    if (widget.isAssessment) {
      safe('assessment.recordStageResult', () {
        ref
            .read(assessmentProvider.notifier)
            .recordStageResult(
              mode: result.mode,
              gameLevel: result.level,
              score: result.score,
              accuracy: result.accuracy,
              stars: result.stars,
            );
      });
      safe('audio.levelComplete', () {
        AudioManager.instance.playLevelComplete();
      });
      Future.delayed(const Duration(milliseconds: 400), () {
        if (!mounted) return;
        Navigator.of(context).pop(result);
      });
      return;
    }

    // Normal (non-assessment) flow
    safe('tournament.submitScore', () {
      ref
          .read(tournamentProvider.notifier)
          .submitScore(
            score: result.score,
            accuracy: result.accuracy,
            stars: result.stars,
          );
    });
    safe('milestones.evaluate', () {
      final cognitiveNotifier = ref.read(cognitiveProfileProvider.notifier);
      final currentAge = cognitiveNotifier.lastComputedAge;
      final previousAge = cognitiveNotifier.previousAge;
      final streakData = ref.read(streakProvider);
      final gameCount =
          (StorageService.instanceOrNull?.loadGameCount() ?? 0) + 1;
      ref
          .read(milestoneProvider.notifier)
          .evaluate(
            gameCount: gameCount,
            currentAge: currentAge,
            previousAge: previousAge,
            streak: streakData.currentStreak,
          );
    });
    // Check in on every game completion (not just daily)
    safe('streak.checkIn', () {
      ref.read(streakProvider.notifier).checkIn();
    });

    if (widget.isDaily) {
      safe('daily.completeChallenge', () {
        ref
            .read(dailyProvider.notifier)
            .completeChallenge(result.score, result.stars);
      });
    }
    safe('audio.levelComplete', () {
      AudioManager.instance.playLevelComplete();
    });
    safe('interstitial', _tryShowInterstitial);
    safe('gameCount.persist', _persistGameCount);

    Future.delayed(const Duration(milliseconds: 400), () {
      if (!mounted) return;
      try {
        context.pushReplacement(
          '/result',
          extra: {
            'result': result,
            'mode': widget.mode,
            'level': widget.level,
            'isDaily': widget.isDaily,
            'variant': widget.variant,
          },
        );
      } catch (_) {
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(
            builder: (_) => ResultScreen(
              result: result,
              mode: widget.mode,
              level: widget.level,
            ),
          ),
        );
      }
    });
  }

  // Persist game count so it survives app restarts
  int _loadGameCount() {
    try {
      return StorageService.instanceOrNull?.loadGameCount() ?? 0;
    } catch (_) {
      return 0;
    }
  }

  void _persistGameCount() {
    try {
      StorageService.instanceOrNull?.saveGameCount(_gameCount);
    } catch (e) {
      debugPrint('Failed to persist game count: $e');
    }
  }

  late int _gameCount;

  void _tryShowInterstitial() {
    _gameCount++;
    if (_gameCount % 3 == 0) {
      AdServiceManager.instance.showInterstitial(
        adUnitId: AdConfig.interstitialGame,
      );
    }
  }

  /// Handle back button press — shows confirm dialog during active game,
  /// exits immediately after game over.
  Future<void> _onBackPressed() async {
    if (_result != null) {
      // Game already over, just leave
      _ticker.stop();
      if (context.mounted) context.go('/');
      return;
    }
    // Game in progress — confirm quit
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(AppLocalizations.of(context)!.confirmQuit),
        content: Text(AppLocalizations.of(context)!.confirmQuitMsg),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(AppLocalizations.of(context)!.cancel),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(AppLocalizations.of(context)!.confirmQuit),
          ),
        ],
      ),
    );
    if (confirmed == true && context.mounted) {
      _ticker.stop();
      context.go('/');
    }
  }

  void _togglePause() {
    // Don't allow unpausing if game is already over
    if (_isPaused && _result != null) {
      debugPrint(
        '🔵 [GameShell._togglePause] game already over, ignoring resume',
      );
      return;
    }
    debugPrint(
      '🔵 [GameShell._togglePause] _isPaused=$_isPaused → ${!_isPaused}, _result=$_result, gameState.isRunning=${_game?.gameState.isRunning}, gameState.isPaused=${_game?.gameState.isPaused}',
    );
    final willPause = !_isPaused;
    setState(() => _isPaused = willPause);
    if (_game != null) {
      _game!.gameState.isPaused = willPause;
    }
    // Stop ticker when paused to avoid unnecessary rebuilds; restart on resume
    if (willPause) {
      _ticker.stop();
    } else {
      _ticker.start();
    }
  }

  void _handleTapUp(TapUpDetails details) {
    if (_result != null || _isPaused) return;

    final topBarBottom = MediaQuery.of(context).padding.top + 8 + 44;
    if (details.localPosition.dy < topBarBottom) return;

    switch (widget.mode) {
      case GameMode.quickTap:
        (_game as QuickTapGame?)?.handleTap(details.localPosition);
        break;
      case GameMode.colorClash:
        (_game as ColorClashGame?)?.handleTap(details.localPosition);
        break;
      case GameMode.dualNBack:
        (_game as DualNBackGame?)?.handleTap(details.localPosition);
        break;
      case GameMode.visualSearch:
        (_game as VisualSearchGame?)?.handleTap(details.localPosition);
        break;
      case GameMode.focusTrack:
        (_game as FocusTrackGame?)?.handleTap();
        break;
      case GameMode.schulteGrid:
        (_game as SchulteGridGame?)?.handleTap(details.localPosition);
        break;
    }
  }

  @override
  void dispose() {
    _ticker.dispose();
    _game?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    _strings = GameStrings.from(l10n);
    _game?.setStrings(_strings);

    return PopScope(
      canPop: _result != null,
      onPopInvokedWithResult: (didPop, result) {
        if (didPop || _result != null) return;
        _onBackPressed();
      },
      child: Container(
        color: AppColors.background,
        child: Stack(
          children: [
            // Game render with background dots painted via Canvas
            Positioned.fill(
              child: IgnorePointer(
                ignoring: _isPaused,
                child: GestureDetector(
                  behavior: HitTestBehavior.translucent,
                  onTapUp: _handleTapUp,
                  child: SizedBox.expand(
                    child: CustomPaint(
                      painter: _GamePainter(
                        game: _game,
                        bgDots: _bgDots,
                        mode: widget.mode,
                        generation: _repaintGeneration,
                      ),
                      size: Size.infinite,
                    ),
                  ),
                ),
              ),
            ),

            // Top bar (back / pause / level)
            Positioned(
              top: MediaQuery.of(context).padding.top + 8,
              left: 0,
              right: 0,
              child: _buildTopBar(),
            ),

            // Pause overlay
            if (_isPaused) _buildPauseOverlay(),

            // Tutorial overlay
            if (_showTutorial) _buildTutorialOverlay(),
          ],
        ),
      ),
    );
  }

  Widget _buildTopBar() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppLayout.paddingMd),
      child: Row(
        children: [
          _FrostedButton(
            padding: const EdgeInsets.all(8),
            onTap: _onBackPressed,
            child: const Icon(
              Icons.arrow_back_ios_new_rounded,
              color: AppColors.textSecondary,
              size: 20,
            ),
          ),
          const SizedBox(width: 8),
          _FrostedButton(
            padding: const EdgeInsets.all(8),
            onTap: _togglePause,
            child: Icon(
              _isPaused ? Icons.play_arrow_rounded : Icons.pause_rounded,
              color: AppColors.textSecondary,
              size: 22,
            ),
          ),
          const Spacer(),
        ],
      ),
    );
  }

  Widget _buildPauseOverlay() {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () {},
      child: Container(
        color: Colors.black.withAlpha(80),
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(AppLayout.radiusXl),
                child: BackdropFilter(
                  filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
                  child: Container(
                    padding: const EdgeInsets.all(AppLayout.paddingXl),
                    decoration: BoxDecoration(
                      color: Colors.white.withAlpha(220),
                      borderRadius: BorderRadius.circular(AppLayout.radiusXl),
                      boxShadow: DesignShadows.modal,
                    ),
                    child: Column(
                      children: [
                        Text(
                          _strings.pause,
                          style: const TextStyle(
                            color: AppColors.text,
                            fontSize: 24,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: AppLayout.paddingLg),
                        _PauseButton(
                          icon: Icons.play_arrow_rounded,
                          label: _strings.resume,
                          onTap: _togglePause,
                        ),
                        const SizedBox(height: AppLayout.paddingSm),
                        _PauseButton(
                          icon: Icons.replay_rounded,
                          label: _strings.restart,
                          color: AppColors.warning,
                          onTap: () {
                            _ticker.stop();
                            context.pushReplacement(
                              '/game/${widget.mode.name}/${widget.level}',
                            );
                          },
                        ),
                        const SizedBox(height: AppLayout.paddingSm),
                        _PauseButton(
                          icon: Icons.exit_to_app_rounded,
                          label: _strings.exit,
                          color: AppColors.error,
                          onTap: () {
                            _ticker.stop();
                            context.go('/');
                          },
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTutorialOverlay() {
    return GestureDetector(
      onTap: () => setState(() => _showTutorial = false),
      child: Container(
        color: Colors.black.withAlpha(80),
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(AppLayout.radiusLg),
                child: BackdropFilter(
                  filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
                  child: Container(
                    margin: const EdgeInsets.symmetric(horizontal: 48),
                    padding: const EdgeInsets.all(AppLayout.paddingXl),
                    decoration: BoxDecoration(
                      color: Colors.white.withAlpha(230),
                      borderRadius: BorderRadius.circular(AppLayout.radiusLg),
                      boxShadow: DesignShadows.elevated,
                    ),
                    child: Column(
                      children: [
                        const Icon(
                          Icons.touch_app_rounded,
                          size: 48,
                          color: AppColors.primary,
                        ),
                        const SizedBox(height: AppLayout.paddingMd),
                        Text(
                          _strings.tapAppearingShape,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            color: AppColors.text,
                            fontSize: 18,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: AppLayout.paddingSm),
                        Text(
                          _strings.tapHint,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            color: AppColors.textSecondary,
                            fontSize: 14,
                            height: 1.5,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(height: AppLayout.paddingLg),
              Text(
                _strings.tapToClose,
                style: TextStyle(
                  color: Colors.white.withAlpha(200),
                  fontSize: 13,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _FrostedButton extends StatelessWidget {
  final EdgeInsetsGeometry? padding;
  final VoidCallback? onTap;
  final Widget child;
  const _FrostedButton({this.padding, this.onTap, required this.child});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(AppLayout.radiusSm),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 8, sigmaY: 8),
          child: Container(
            padding: padding ?? const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: Colors.white.withAlpha(180),
              borderRadius: BorderRadius.circular(AppLayout.radiusSm),
            ),
            child: child,
          ),
        ),
      ),
    );
  }
}

class _PauseButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;
  const _PauseButton({
    required this.icon,
    required this.label,
    this.color = AppColors.primary,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 200,
      child: TextButton.icon(
        onPressed: onTap,
        icon: Icon(icon, color: color, size: 20),
        label: Text(label),
        style: TextButton.styleFrom(
          foregroundColor: color,
          padding: const EdgeInsets.symmetric(vertical: 12),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppLayout.radiusMd),
            side: BorderSide(color: color.withAlpha(60)),
          ),
        ),
      ),
    );
  }
}

class _BgDot {
  double x, y;
  final double size;
  final double speed;
  final double phase;
  final Color color;
  double _t = 0;

  _BgDot({
    required this.x,
    required this.y,
    required this.size,
    required this.speed,
    required this.phase,
    required this.color,
  });

  void update(double dt) {
    _t += dt;
    y += sin(_t * speed + phase) * 0.0003;
    x += cos(_t * speed * 0.7 + phase) * 0.0002;
    x = x.clamp(0.0, 1.0);
    y = y.clamp(0.0, 1.0);
  }
}

class _GamePainter extends CustomPainter {
  final BaseGame? game;
  final List<_BgDot> bgDots;
  final GameMode mode;
  final int generation;

  _GamePainter({
    this.game,
    required this.bgDots,
    required this.mode,
    required this.generation,
  });

  @override
  void paint(Canvas canvas, Size size) {
    // Draw background dots on Canvas (instead of Widgets)
    final paint = Paint();
    for (final d in bgDots) {
      paint.color = d.color;
      canvas.drawCircle(
        Offset(d.x * size.width, d.y * size.height),
        d.size / 2,
        paint,
      );
    }

    // Draw game
    if (game != null) {
      game!.canvasSize = size;
      game!.render(canvas);
    }
  }

  @override
  bool shouldRepaint(covariant _GamePainter oldDelegate) {
    return oldDelegate.generation != generation;
  }
}
