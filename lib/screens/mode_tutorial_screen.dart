import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../core/constants.dart';
import '../core/storage_service.dart';
import '../i18n/app_localizations.dart';
import '../models/game_mode.dart';

/// Tutorial screen shown before entering a game mode for the first time.
/// Explains the gameplay mechanics with visual examples.
class ModeTutorialScreen extends StatefulWidget {
  final GameMode mode;

  const ModeTutorialScreen({super.key, required this.mode});

  @override
  State<ModeTutorialScreen> createState() => _ModeTutorialScreenState();
}

class _ModeTutorialScreenState extends State<ModeTutorialScreen> {
  final _pageController = PageController();
  int _currentPage = 0;

  int get _totalPages => 2;

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final mode = widget.mode;
    final pages = _buildPages(l, mode);

    return Scaffold(
      backgroundColor: const Color(0xFF0F172A),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.close_rounded, color: Colors.white70),
          onPressed: () => context.pop(),
        ),
        actions: [
          TextButton(
            onPressed: () => _onSkip(mode),
            child: Text(
              l.skip,
              style: const TextStyle(color: Colors.white54, fontSize: 14),
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          // Progress indicator
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 40, vertical: 8),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(_totalPages, (i) {
                return AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  margin: const EdgeInsets.symmetric(horizontal: 4),
                  width: _currentPage == i ? 28 : 8,
                  height: 8,
                  decoration: BoxDecoration(
                    color: _currentPage == i ? mode.color : Colors.white24,
                    borderRadius: BorderRadius.circular(4),
                  ),
                );
              }),
            ),
          ),
          // Pages
          Expanded(
            child: PageView(
              controller: _pageController,
              onPageChanged: (i) => setState(() => _currentPage = i),
              children: pages,
            ),
          ),
          // Bottom button
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 16, 24, 40),
            child: SizedBox(
              width: double.infinity,
              height: 52,
              child: ElevatedButton(
                onPressed: _currentPage < _totalPages - 1
                    ? () => _pageController.nextPage(
                        duration: const Duration(milliseconds: 300),
                        curve: Curves.easeInOut,
                      )
                    : () => _onStart(mode),
                style: ElevatedButton.styleFrom(
                  backgroundColor: mode.color,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                  elevation: 0,
                ),
                child: Text(
                  _currentPage < _totalPages - 1 ? l.next : l.startChallenge,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  List<Widget> _buildPages(AppLocalizations l, GameMode mode) {
    return [_buildIntroPage(l, mode), _buildGameplayPage(l, mode)];
  }

  /// Page 1: Mode introduction
  Widget _buildIntroPage(AppLocalizations l, GameMode mode) {
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 32),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const SizedBox(height: 24),
          // Icon
          Container(
            width: 88,
            height: 88,
            decoration: BoxDecoration(
              color: mode.color.withAlpha(30),
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: mode.color.withAlpha(60), width: 2),
            ),
            child: Icon(mode.icon, size: 44, color: mode.color),
          ),
          const SizedBox(height: 28),
          // Title
          Text(
            mode.localizedDisplayName(l),
            style: const TextStyle(
              fontSize: 26,
              fontWeight: FontWeight.w800,
              color: Colors.white,
              letterSpacing: -0.5,
            ),
          ),
          const SizedBox(height: 10),
          // Difficulty badge
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
            decoration: BoxDecoration(
              color: mode.color.withAlpha(25),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              '${l.difficulty} ${'⭐' * mode.difficulty}',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: mode.color,
              ),
            ),
          ),
          const SizedBox(height: 20),
          // Description
          Text(
            _getModeDescription(mode, l),
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 15,
              height: 1.6,
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 28),
          // What it trains
          _buildBenefitChip(
            icon: Icons.psychology_rounded,
            label: _getCognitiveSkill(mode, l),
            color: mode.color,
          ),
        ],
      ),
    );
  }

  /// Page 2: How to play
  Widget _buildGameplayPage(AppLocalizations l, GameMode mode) {
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 32),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const SizedBox(height: 16),
          Text(
            l.howToPlay,
            style: const TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w700,
              color: Colors.white,
            ),
          ),
          const SizedBox(height: 24),
          ..._getGameplaySteps(mode, l).asMap().entries.map((entry) {
            final i = entry.key;
            final step = entry.value;
            return _buildStepCard(i + 1, step, mode.color);
          }),
          const SizedBox(height: 20),
          // Tip box
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppColors.warning.withAlpha(15),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.warning.withAlpha(30)),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.lightbulb_rounded,
                  color: AppColors.warning,
                  size: 22,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    _getTip(mode, l),
                    style: const TextStyle(
                      fontSize: 13,
                      height: 1.4,
                      color: Color(0xFFFCD34D),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBenefitChip({
    required IconData icon,
    required String label,
    required Color color,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      decoration: BoxDecoration(
        color: color.withAlpha(15),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 18, color: color),
          const SizedBox(width: 8),
          Text(
            label,
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: color,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStepCard(int number, String text, Color color) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white.withAlpha(8),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.white.withAlpha(12)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 28,
            height: 28,
            decoration: BoxDecoration(
              color: color,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Center(
              child: Text(
                '$number',
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                  color: Colors.white,
                ),
              ),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Text(
              text,
              style: const TextStyle(
                fontSize: 14,
                height: 1.5,
                color: AppColors.disabled,
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _onSkip(GameMode mode) {
    StorageService.instanceOrNull?.markModeTutorialSeen(mode.name);
    context.pushReplacement('/level-select/${mode.name}');
  }

  void _onStart(GameMode mode) {
    StorageService.instanceOrNull?.markModeTutorialSeen(mode.name);
    context.pushReplacement('/level-select/${mode.name}');
  }

  // ─── Content helpers ────────────────────────────────────────

  String _getModeDescription(GameMode mode, AppLocalizations l) {
    switch (mode) {
      case GameMode.quickTap:
        return l.tutorialQuickTapDesc;
      case GameMode.colorClash:
        return l.tutorialColorClashDesc;
      case GameMode.dualNBack:
        return l.tutorialDualNBackDesc;
      case GameMode.visualSearch:
        return l.tutorialVisualSearchDesc;
      case GameMode.focusTrack:
        return l.tutorialFocusTrackDesc;
      case GameMode.schulteGrid:
        return l.tutorialSchulteGridDesc;
    }
  }

  String _getCognitiveSkill(GameMode mode, AppLocalizations l) {
    switch (mode) {
      case GameMode.quickTap:
        return l.trainsReaction;
      case GameMode.colorClash:
        return l.trainsInhibition;
      case GameMode.dualNBack:
        return l.trainsWorkingMemory;
      case GameMode.visualSearch:
        return l.trainsVisualAttention;
      case GameMode.focusTrack:
        return l.trainsSustainedAttention;
      case GameMode.schulteGrid:
        return l.trainsConcentration;
    }
  }

  List<String> _getGameplaySteps(GameMode mode, AppLocalizations l) {
    switch (mode) {
      case GameMode.quickTap:
        return [
          l.tutorialQuickTapStep1,
          l.tutorialQuickTapStep2,
          l.tutorialQuickTapStep3,
        ];
      case GameMode.colorClash:
        return [
          l.tutorialColorClashStep1,
          l.tutorialColorClashStep2,
          l.tutorialColorClashStep3,
        ];
      case GameMode.dualNBack:
        return [
          l.tutorialDualNBackStep1,
          l.tutorialDualNBackStep2,
          l.tutorialDualNBackStep3,
        ];
      case GameMode.visualSearch:
        return [
          l.tutorialVisualSearchStep1,
          l.tutorialVisualSearchStep2,
          l.tutorialVisualSearchStep3,
        ];
      case GameMode.focusTrack:
        return [
          l.tutorialFocusTrackStep1,
          l.tutorialFocusTrackStep2,
          l.tutorialFocusTrackStep3,
        ];
      case GameMode.schulteGrid:
        return [
          l.tutorialSchulteGridStep1,
          l.tutorialSchulteGridStep2,
          l.tutorialSchulteGridStep3,
        ];
    }
  }

  String _getTip(GameMode mode, AppLocalizations l) {
    switch (mode) {
      case GameMode.quickTap:
        return l.tutorialQuickTapTip;
      case GameMode.colorClash:
        return l.tutorialColorClashTip;
      case GameMode.dualNBack:
        return l.tutorialDualNBackTip;
      case GameMode.visualSearch:
        return l.tutorialVisualSearchTip;
      case GameMode.focusTrack:
        return l.tutorialFocusTrackTip;
      case GameMode.schulteGrid:
        return l.tutorialSchulteGridTip;
    }
  }
}
