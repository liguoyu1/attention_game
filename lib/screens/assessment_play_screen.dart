import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../core/constants.dart';
import '../game/base_game.dart';
import '../game/color_clash/color_clash_game.dart';
import '../game/dual_n_back/dual_n_back_game.dart';
import '../game/focus_track/focus_track_game.dart';
import '../game/game_strings.dart';
import '../game/quick_tap/quick_tap_game.dart';
import '../game/schulte_grid/schulte_grid_game.dart';
import '../game/visual_search/visual_search_game.dart';
import '../i18n/app_localizations.dart';
import '../models/game_mode.dart';
import '../models/game_result.dart';
import '../providers/assessment_provider.dart';

enum _AssessStage { intro, playing, finalResult }

class AssessmentPlayScreen extends ConsumerStatefulWidget {
  const AssessmentPlayScreen({super.key});

  @override
  ConsumerState<AssessmentPlayScreen> createState() =>
      _AssessmentPlayScreenState();
}

class _AssessmentPlayScreenState extends ConsumerState<AssessmentPlayScreen>
    with TickerProviderStateMixin {
  _AssessStage _stage = _AssessStage.intro;

  // Game engine state — single instance, never recreated across rounds
  BaseGame? _game;
  bool _gameOver = false;

  // Ticker for the embedded game
  Ticker? _ticker;
  double _lastTickUs = 0;
  int _repaintGen = 0;

  // Mode/mirror state for HUD
  GameMode? _currentMode;
  int _low = 0;
  int _high = 100;
  int _attempts = 0;
  int _currentAbstract = 50;

  @override
  void dispose() {
    _ticker?.dispose();
    _game?.dispose();
    super.dispose();
  }

  // ─── Lifecycle ─────────────────────────────────────────

  void _startAssessment() {
    final ok = ref.read(assessmentProvider.notifier).startFreeSession();
    if (!ok) return;
    setState(() => _stage = _AssessStage.playing);
    _startNextMode();
  }

  void _startNextMode() {
    final session = ref.read(assessmentProvider).freeSession;
    final run = session.currentModeRun;
    if (run == null) {
      if (session.completed) {
        setState(() => _stage = _AssessStage.finalResult);
        return;
      }
      return;
    }
    final mode = GameMode.values.firstWhere(
      (m) => m.name == run.modeName,
      orElse: () => GameMode.quickTap,
    );

    // ONE game instance lives for the entire assessment. We never
    // recreate it. Between modes we swap its setDifficulty to
    // reset internal parameters and call startGame to reset state.
    final isFirstTime = _game == null;
    if (isFirstTime) {
      _game = _createGame(mode, ((run.current - 1) ~/ 5 + 1).clamp(1, 20));
      _game!.canvasSize = MediaQuery.of(context).size;
      _game!.onGameOver = _onGameOver;
      _game!.setStrings(GameStrings.from(AppLocalizations.of(context)!));
    }
    // Always re-apply the new mode's difficulty & start a fresh
    // session of the same game instance. No instance recreation.
    _game!.setDifficulty(run.current);

    _gameOver = false;

    setState(() {
      _currentMode = mode;
      _currentAbstract = run.current;
      _low = run.low;
      _high = run.high;
      _attempts = run.attempts;
    });

    if (isFirstTime) {
      _startTicker();
    } else {
      // Ticker keeps running; just reset the game state.
    }
    _game!.startGame();
  }

  BaseGame _createGame(GameMode mode, int level) {
    switch (mode) {
      case GameMode.quickTap:
        return QuickTapGame(mode: mode, level: level);
      case GameMode.colorClash:
        return ColorClashGame(mode: mode, level: level);
      case GameMode.dualNBack:
        return DualNBackGame(mode: mode, level: level);
      case GameMode.visualSearch:
        return VisualSearchGame(mode: mode, level: level);
      case GameMode.focusTrack:
        return FocusTrackGame(mode: mode, level: level);
      case GameMode.schulteGrid:
        return SchulteGridGame(mode: mode, level: level);
    }
  }

  void _startTicker() {
    _ticker?.dispose();
    _ticker = createTicker(_onTick)..start();
    _lastTickUs = 0;
  }

  void _onTick(Duration elapsed) {
    if (!mounted) return;
    final now = elapsed.inMicroseconds.toDouble();
    final dt = _lastTickUs == 0 ? 0.0 : (now - _lastTickUs) / 1000000.0;
    _lastTickUs = now;

    final game = _game;
    if (game != null && game.gameState.isRunning && dt > 0) {
      try {
        game.update(dt);
      } catch (e) {
        debugPrint('Game update threw: $e');
        game.gameState.isRunning = false;
        _onGameOver(game.buildResult());
      }
    }
    _repaintGen++;
    setState(() {});
  }

  void _onGameOver(GameResult result) {
    if (_gameOver) return;
    _gameOver = true;

    final mode = _currentMode;
    if (mode == null) return;
    final gameLevel = ((_currentAbstract - 1) ~/ 5 + 1).clamp(1, 20);
    ref
        .read(assessmentProvider.notifier)
        .recordStageResult(
          mode: mode,
          gameLevel: gameLevel,
          score: result.score,
          accuracy: result.accuracy,
          stars: result.stars,
        );

    final session = ref.read(assessmentProvider).freeSession;
    final run = session.currentModeRun;

    setState(() {
      _low = run?.low ?? _low;
      _high = run?.high ?? _high;
      _attempts = run?.attempts ?? _attempts;
    });

    if (run == null || run.finished) {
      if (session.completed) {
        setState(() => _stage = _AssessStage.finalResult);
        _stopGame();
        return;
      }
      // Mode finished, start next mode
      _game?.dispose();
      _game = null;
      _startNextMode();
    } else {
      // Continue seamlessly: same game instance, new difficulty, no restart.
      // continueDifficulty resets gameState and keeps isRunning true
      // so the next frame's update() works immediately.
      _currentAbstract = run.current;
      _game!.continueDifficulty(run.current);
      _gameOver = false;
    }
  }

  void _stopGame() {
    _ticker?.stop();
    _game?.dispose();
    _game = null;
  }

  void _handleQuit() {
    _stopGame();
    ref.read(assessmentProvider.notifier).abandonSession();
    if (mounted) context.pop();
  }

  void _finishAssessment() {
    _stopGame();
    context.go('/');
  }

  // ─── UI ───────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        _showQuitDialog(l);
      },
      child: Scaffold(
        backgroundColor: AppColors.background,
        body: SafeArea(child: _buildBody(l)),
      ),
    );
  }

  Widget _buildBody(AppLocalizations l) {
    switch (_stage) {
      case _AssessStage.intro:
        return _buildIntro(l);
      case _AssessStage.playing:
        return _buildPlaying(l);
      case _AssessStage.finalResult:
        return _buildFinalResult(l);
    }
  }

  Widget _buildIntro(AppLocalizations l) {
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        children: [
          const SizedBox(height: 40),
          const Text('🧠', style: TextStyle(fontSize: 64)),
          const SizedBox(height: 20),
          Text(
            l.abilityAssessment,
            style: const TextStyle(
              fontSize: 28,
              fontWeight: FontWeight.w800,
              color: AppColors.text,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            l.abilityTestSubtitleFull,
            style: const TextStyle(
              fontSize: 16,
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 32),
          _bullet(l.assessBullet1),
          _bullet(l.assessBullet2),
          _bullet(l.assessBullet3),
          _bullet(l.assessBullet4),
          _bullet(l.assessBullet5),
          const Spacer(),
          SizedBox(
            width: double.infinity,
            height: 52,
            child: FilledButton(
              onPressed: _startAssessment,
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.secondary,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              child: Text(
                l.assessmentStart,
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
          const SizedBox(height: 24),
        ],
      ),
    );
  }

  Widget _bullet(String text) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 4),
    child: Row(
      children: [
        const Icon(
          Icons.check_circle_outline,
          color: AppColors.secondary,
          size: 18,
        ),
        const SizedBox(width: 10),
        Text(text, style: const TextStyle(fontSize: 14, color: AppColors.text)),
      ],
    ),
  );

  Widget _buildPlaying(AppLocalizations l) {
    return Stack(
      children: [
        // Game canvas (the only full-screen area; never leaves this view)
        Positioned.fill(
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTapUp: _onTapUp,
            child: SizedBox.expand(
              child: CustomPaint(
                painter: _GamePainter(_game, _repaintGen),
                size: Size.infinite,
              ),
            ),
          ),
        ),
        // Top HUD: abstract level + bisection interval
        Positioned(top: 12, left: 12, right: 12, child: _buildHud()),
        // Quit button
        Positioned(
          top: 12,
          right: 12,
          child: SafeArea(child: _buildQuitButton(l)),
        ),
      ],
    );
  }

  void _onTapUp(TapUpDetails details) {
    final game = _game;
    if (game == null || _gameOver) return;
    // Each game type exposes a handleTap method
    switch (_currentMode!) {
      case GameMode.quickTap:
        (game as QuickTapGame).handleTap(details.localPosition);
        break;
      case GameMode.colorClash:
        (game as ColorClashGame).handleTap(details.localPosition);
        break;
      case GameMode.dualNBack:
        (game as DualNBackGame).handleTap(details.localPosition);
        break;
      case GameMode.visualSearch:
        (game as VisualSearchGame).handleTap(details.localPosition);
        break;
      case GameMode.focusTrack:
        (game as FocusTrackGame).handleTap();
        break;
      case GameMode.schulteGrid:
        (game as SchulteGridGame).handleTap(details.localPosition);
        break;
    }
  }

  Widget _buildHud() {
    final l = AppLocalizations.of(context)!;
    final session = ref.watch(assessmentProvider).freeSession;
    final modeIdx = session.currentModeIndex;
    final totalModes = session.modeOrder.length;
    final composite = ref
        .read(assessmentProvider.notifier)
        .compositeScore(session);
    final ability = ((_low + _high) / 2).round();

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: AppColors.surface.withAlpha(220),
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withAlpha(15),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  _currentMode?.localizedDisplayName(l) ?? '',
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: AppColors.text,
                  ),
                ),
                Text(
                  l.abstractLevel(_currentAbstract, _low, _high),
                  style: const TextStyle(
                    fontSize: 10,
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 4),
                ClipRRect(
                  borderRadius: BorderRadius.circular(2),
                  child: LinearProgressIndicator(
                    value: (modeIdx + 1) / totalModes,
                    minHeight: 3,
                    backgroundColor: AppColors.border,
                    valueColor: const AlwaysStoppedAnimation<Color>(
                      AppColors.secondary,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
            decoration: BoxDecoration(
              color: AppColors.secondary.withAlpha(20),
              borderRadius: BorderRadius.circular(6),
            ),
            child: Text(
              '$_attempts/7',
              style: const TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w800,
                color: AppColors.secondary,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                '$ability',
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                  color: AppColors.text,
                  height: 1,
                ),
              ),
              Text(
                l.compositeHud(composite),
                style: const TextStyle(
                  fontSize: 9,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textSecondary,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildQuitButton(AppLocalizations l) {
    return GestureDetector(
      onTap: () => _showQuitDialog(l),
      child: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: AppColors.surface.withAlpha(200),
          borderRadius: BorderRadius.circular(8),
        ),
        child: const Icon(
          Icons.close,
          size: 18,
          color: AppColors.textSecondary,
        ),
      ),
    );
  }

  void _showQuitDialog(AppLocalizations l) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l.assessmentConfirmQuit),
        content: Text(l.assessmentConfirmQuit),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: Text(l.cancel),
          ),
          TextButton(
            onPressed: () {
              Navigator.of(ctx).pop();
              _handleQuit();
            },
            style: TextButton.styleFrom(foregroundColor: AppColors.error),
            child: Text(l.exit),
          ),
        ],
      ),
    );
  }

  Widget _buildFinalResult(AppLocalizations l) {
    final session = ref.read(assessmentProvider).freeSession;
    final composite = ref
        .read(assessmentProvider.notifier)
        .compositeScore(session);
    final reports = ref.read(assessmentProvider.notifier).reportHistory;
    final prevOverall = reports.length >= 2
        ? reports[reports.length - 2].overallScore
        : null;
    final trendDelta = prevOverall != null ? composite - prevOverall : null;

    final perMode = <(GameMode, int)>[];
    for (final m in GameMode.values) {
      if (m.totalLevels <= 0) continue;
      final run = session.modeProgress[m.name];
      final ability = run?.ability ?? 0;
      perMode.add((m, ability));
    }

    final trend = ref.read(assessmentProvider.notifier).abilityTrend;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        children: [
          const SizedBox(height: 12),
          const Text('🎯', style: TextStyle(fontSize: 56)),
          const SizedBox(height: 12),
          Text(
            l.assessmentCompleted,
            style: const TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.w800,
              color: AppColors.text,
            ),
          ),
          const SizedBox(height: 18),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFF6366F1), AppColors.secondary],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Column(
              children: [
                Text(
                  '$composite',
                  style: const TextStyle(
                    fontSize: 48,
                    fontWeight: FontWeight.w800,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  l.assessmentOverallLabel,
                  style: const TextStyle(fontSize: 14, color: Colors.white70),
                ),
                if (trendDelta != null) ...[
                  const SizedBox(height: 6),
                  Text(
                    trendDelta >= 0
                        ? l.assessmentTrendBetter(trendDelta)
                        : l.assessmentTrendWorse(-trendDelta),
                    style: TextStyle(
                      fontSize: 14,
                      color: trendDelta >= 0
                          ? Colors.greenAccent
                          : Colors.orangeAccent,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 18),
          ...perMode.map(
            (e) => _modeRow(e.$1, e.$2, trend.momentum[e.$1.name] ?? 0.0),
          ),
          const SizedBox(height: 24),
          // Bonus session button — only after free session completed
          SizedBox(
            width: double.infinity,
            height: 52,
            child: FilledButton(
              onPressed: () {
                ref.read(assessmentProvider.notifier).unlockBonusSession();
                ref.invalidate(assessmentProvider);
                // Refresh screen to start bonus session
              },
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.secondary,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              child: Text(
                '${l.abilityAssessment}（+）',
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            height: 52,
            child: FilledButton(
              onPressed: _finishAssessment,
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.secondary,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              child: Text(
                l.returnString,
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
          const SizedBox(height: 24),
        ],
      ),
    );
  }

  Widget _modeRow(GameMode mode, int ability, double momentum) {
    final l = AppLocalizations.of(context)!;
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: mode.color.withAlpha(22),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(mode.icon, color: mode.color, size: 18),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  mode.localizedDisplayName(l),
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: AppColors.text,
                  ),
                ),
                Text(
                  l.abilityHud(ability),
                  style: const TextStyle(
                    fontSize: 11,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
            decoration: BoxDecoration(
              color: (momentum >= 0 ? AppColors.success : AppColors.error)
                  .withAlpha(20),
              borderRadius: BorderRadius.circular(6),
            ),
            child: Text(
              '${momentum >= 0 ? '+' : ''}${momentum.toStringAsFixed(1)}',
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: momentum >= 0 ? AppColors.success : AppColors.error,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _GamePainter extends CustomPainter {
  final BaseGame? game;
  final int generation;
  _GamePainter(this.game, this.generation);

  @override
  void paint(Canvas canvas, Size size) {
    if (game != null) {
      game!.canvasSize = size;
      game!.render(canvas);
    }
  }

  @override
  bool shouldRepaint(covariant _GamePainter oldDelegate) =>
      oldDelegate.generation != generation;
}
