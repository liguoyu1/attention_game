import 'dart:async';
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
import '../providers/ability_test_provider.dart';

enum _TestStage { intro, playing, roundResult, finalResult }

class AbilityTestPlayScreen extends ConsumerStatefulWidget {
  const AbilityTestPlayScreen({super.key});

  @override
  ConsumerState<AbilityTestPlayScreen> createState() =>
      _AbilityTestPlayScreenState();
}

class _AbilityTestPlayScreenState extends ConsumerState<AbilityTestPlayScreen>
    with TickerProviderStateMixin {
  _TestStage _stage = _TestStage.intro;

  // Game engine
  BaseGame? _game;
  bool _gameOver = false;
  Ticker? _ticker;
  double _lastTickUs = 0;
  int _repaintGen = 0;

  // Current state
  GameMode? _currentMode;
  int _currentLevel = 1;
  GameResult? _lastResult;
  int _roundNumber = 0;

  // Countdown before each round
  int _countdown = 3;
  Timer? _countdownTimer;

  @override
  void dispose() {
    _ticker?.dispose();
    _game?.dispose();
    _countdownTimer?.cancel();
    super.dispose();
  }

  void _startTest() {
    final result = ref.read(abilityTestProvider.notifier).startSession();

    switch (result) {
      case StartSessionResult.ok:
        _startNextRound();
      case StartSessionResult.dailyLimitReached:
        if (mounted) {
          final l10n = AppLocalizations.of(context)!;
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(SnackBar(content: Text(l10n.dailyTestLimitReached)));
        }
      case StartSessionResult.alreadyInProgress:
        // Resume existing session
        _startNextRound();
    }
  }

  void _startNextRound() {
    final session = ref.read(abilityTestProvider);
    if (session == null || session.completed) return;

    final mode = session.currentMode;
    if (mode == null) return;

    _roundNumber = session.currentModeIndex + 1;
    final level = ref.read(abilityTestProvider.notifier).suggestLevel(mode);

    _currentMode = mode;
    _currentLevel = level;
    _lastResult = null;

    // Dispose old game instance
    _game?.dispose();
    _game = _createGame(mode, level);
    _game!.onGameOver = _onGameOver;
    _game!.onCorrect = () {};
    _game!.onWrong = () {};
    _game!.onCombo = () {};
    _game!.setStrings(GameStrings.from(AppLocalizations.of(context)!));
    _gameOver = false;

    // Start countdown then play
    _countdown = 3;
    _stage = _TestStage.intro;
    _countdownTimer?.cancel();
    _countdownTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      setState(() {
        _countdown--;
        if (_countdown <= 0) {
          timer.cancel();
          _beginPlaying();
        }
      });
    });
  }

  void _beginPlaying() {
    if (_game == null) return;
    _game!.canvasSize = MediaQuery.of(context).size;
    _stage = _TestStage.playing;

    // Start ticker
    _ticker?.dispose();
    _ticker = createTicker(_onTick)..start();
    _lastTickUs = 0;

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
    _ticker?.stop();
    _lastResult = result;

    final mode = _currentMode!;
    ref
        .read(abilityTestProvider.notifier)
        .recordModeResult(
          mode: mode,
          level: _currentLevel,
          score: result.score,
          accuracy: result.accuracy,
          stars: result.stars,
          correct: result.totalCorrect,
          wrong: result.totalWrong,
          maxCombo: result.maxCombo,
        );

    final session = ref.read(abilityTestProvider);
    if (session == null || session.completed) {
      // All modes done
      setState(() => _stage = _TestStage.finalResult);
      _game?.dispose();
      _game = null;
      return;
    }

    // Show round result briefly, then go to next round
    setState(() => _stage = _TestStage.roundResult);
    _game?.dispose();
    _game = null;

    Future.delayed(const Duration(seconds: 2), () {
      if (!mounted) return;
      _startNextRound();
    });
  }

  void _handleQuit() {
    _ticker?.stop();
    _game?.dispose();
    _game = null;
    ref.read(abilityTestProvider.notifier).abandonSession();
    if (mounted) context.pop();
  }

  void _finishTest() {
    if (mounted) context.go('/ability-test-result');
  }

  void _onTapUp(TapUpDetails details) {
    final game = _game;
    if (game == null || _gameOver) return;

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
        appBar: AppBar(
          leading: IconButton(
            icon: const Icon(Icons.arrow_back_ios_new_rounded),
            onPressed: () => _showQuitDialog(AppLocalizations.of(context)!),
          ),
          backgroundColor: Colors.transparent,
          elevation: 0,
          foregroundColor: AppColors.text,
        ),
        body: SafeArea(child: _buildBody(l)),
      ),
    );
  }

  Widget _buildBody(AppLocalizations l) {
    switch (_stage) {
      case _TestStage.intro:
        // If countdown is active, show countdown; else show welcome
        if (_countdown > 0 && _currentMode != null) {
          return _buildCountdown(l);
        }
        return _buildWelcome(l);
      case _TestStage.playing:
        return _buildPlaying(l);
      case _TestStage.roundResult:
        return _buildRoundResult(l);
      case _TestStage.finalResult:
        return _buildFinalResult(l);
    }
  }

  Widget _buildWelcome(AppLocalizations l) {
    final session = ref.read(abilityTestProvider);
    final modeOrder = session?.modeOrder ?? [];
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        children: [
          const SizedBox(height: 40),
          const Text('🧪', style: TextStyle(fontSize: 64)),
          const SizedBox(height: 20),
          Text(
            l.abilityTestWelcome,
            style: const TextStyle(
              fontSize: 28,
              fontWeight: FontWeight.w800,
              color: AppColors.text,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            l.abilityTestWelcomeSub,
            style: const TextStyle(
              fontSize: 16,
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 32),
          _infoCard('🎯', l.infoCardRandom, l.infoCardRandomDesc),
          const SizedBox(height: 12),
          _infoCard('📊', l.infoCardAssessment, l.infoCardAssessmentDesc),
          const SizedBox(height: 12),
          _infoCard('📈', l.infoCardReport, l.infoCardReportDesc),
          const SizedBox(height: 12),
          if (modeOrder.isNotEmpty)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppColors.border),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    l.testOrder,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 8),
                  ...List.generate(modeOrder.length, (i) {
                    final m = modeOrder[i];
                    return Padding(
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      child: Row(
                        children: [
                          Container(
                            width: 24,
                            height: 24,
                            decoration: BoxDecoration(
                              color: m.color.withAlpha(30),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Center(
                              child: Text(
                                '${i + 1}',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                  color: m.color,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Icon(m.icon, size: 18, color: m.color),
                          const SizedBox(width: 8),
                          Text(
                            m.localizedDisplayName(l),
                            style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w500,
                              color: AppColors.text,
                            ),
                          ),
                        ],
                      ),
                    );
                  }),
                ],
              ),
            ),
          const SizedBox(height: 24),
          SizedBox(
            width: double.infinity,
            height: 52,
            child: FilledButton(
              onPressed: _startTest,
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.secondary,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              child: Text(
                l.startTest,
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

  Widget _infoCard(String emoji, String title, String desc) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          Text(emoji, style: const TextStyle(fontSize: 28)),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: AppColors.text,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  desc,
                  style: const TextStyle(
                    fontSize: 13,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCountdown(AppLocalizations l) {
    return Stack(
      children: [
        // Mode info background
        if (_currentMode != null)
          Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  _currentMode!.icon,
                  size: 64,
                  color: _currentMode!.color.withAlpha(40),
                ),
                const SizedBox(height: 16),
                Text(
                  _currentMode!.localizedDisplayName(l),
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w700,
                    color: _currentMode!.color,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  l.roundNOf5(_roundNumber),
                  style: const TextStyle(
                    fontSize: 14,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        // Countdown overlay
        Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              AnimatedSwitcher(
                duration: const Duration(milliseconds: 300),
                child: Text(
                  '$_countdown',
                  key: ValueKey(_countdown),
                  style: const TextStyle(
                    fontSize: 96,
                    fontWeight: FontWeight.w900,
                    color: AppColors.secondary,
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Text(
                l.ready,
                style: const TextStyle(
                  fontSize: 16,
                  color: AppColors.textSecondary,
                ),
              ),
            ],
          ),
        ),
        // Progress bar
        Positioned(top: 12, left: 12, right: 12, child: _buildProgressBar()),
        // Quit button
        Positioned(
          top: 12,
          right: 12,
          child: SafeArea(
            child: GestureDetector(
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
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildPlaying(AppLocalizations l) {
    return Stack(
      children: [
        // Game canvas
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
        // Top HUD
        Positioned(top: 12, left: 12, right: 12, child: _buildPlayingHud()),
      ],
    );
  }

  Widget _buildPlayingHud() {
    final l = AppLocalizations.of(context)!;
    return Row(
      children: [
        _buildProgressBar(),
        const Spacer(),
        if (_currentMode != null)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: AppColors.surface.withAlpha(220),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(_currentMode!.icon, size: 16, color: _currentMode!.color),
                const SizedBox(width: 6),
                Text(
                  _currentMode!.localizedDisplayName(l),
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: _currentMode!.color,
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }

  Widget _buildProgressBar() {
    final session = ref.read(abilityTestProvider);
    final idx = session?.currentModeIndex ?? 0;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: AppColors.surface.withAlpha(220),
        borderRadius: BorderRadius.circular(10),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withAlpha(15),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            AppLocalizations.of(context)!.roundNOf5(_roundNumber),
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: AppColors.text,
            ),
          ),
          const SizedBox(width: 8),
          SizedBox(
            width: 60,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(2),
              child: LinearProgressIndicator(
                value: (idx).clamp(0, GameMode.values.length - 1) /
                    (GameMode.values.length - 1),
                minHeight: 4,
                backgroundColor: AppColors.border,
                valueColor: const AlwaysStoppedAnimation<Color>(
                  AppColors.secondary,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRoundResult(AppLocalizations l) {
    final result = _lastResult;
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text('✅', style: TextStyle(fontSize: 48)),
          const SizedBox(height: 16),
          Text(
            l.roundComplete(_roundNumber),
            style: const TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w700,
              color: AppColors.text,
            ),
          ),
          const SizedBox(height: 8),
          if (result != null)
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppColors.border),
              ),
              child: Column(
                children: [
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: List.generate(
                      3,
                      (i) => Icon(
                        i < result.stars ? Icons.star : Icons.star_border,
                        color: AppColors.warning,
                        size: 28,
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    l.scoreLabel(result.score),
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: AppColors.text,
                    ),
                  ),
                  Text(
                    l.accuracyLabel((result.accuracy * 100).toInt()),
                    style: const TextStyle(
                      fontSize: 14,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
          const SizedBox(height: 24),
          Text(
            l.preparingNextRound,
            style: const TextStyle(
              fontSize: 14,
              color: AppColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFinalResult(AppLocalizations l) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text('🎉', style: TextStyle(fontSize: 56)),
          const SizedBox(height: 16),
          Text(
            l.testComplete,
            style: const TextStyle(
              fontSize: 28,
              fontWeight: FontWeight.w800,
              color: AppColors.text,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            l.generatingReport,
            style: const TextStyle(
              fontSize: 16,
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 32),
          SizedBox(
            width: 220,
            height: 52,
            child: FilledButton(
              onPressed: _finishTest,
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.secondary,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              child: Text(
                l.viewReport,
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _showQuitDialog(AppLocalizations l) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l.confirmQuit),
        content: Text(l.confirmQuitMsg),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: Text(l.continueTest),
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
