import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../core/constants.dart';
import '../core/storage_service.dart';
import '../models/game_result.dart';
import '../models/game_mode.dart';
import '../providers/achievement_provider.dart';
import '../providers/cognitive_provider.dart';
import '../providers/progress_provider.dart';
import '../providers/streak_provider.dart';
import '../providers/challenge_provider.dart';
import '../services/cognitive_age.dart';
import '../widgets/star_rating.dart';
import '../widgets/gradient_button.dart';
import '../widgets/banner_ad_widget.dart';
import '../i18n/app_localizations.dart';

class ResultScreen extends ConsumerStatefulWidget {
  final GameResult result;
  final int level;
  final GameMode mode;
  final bool isDaily;

  const ResultScreen({
    super.key,
    required this.result,
    required this.level,
    required this.mode,
    this.isDaily = false,
  });

  @override
  ConsumerState<ResultScreen> createState() => _ResultScreenState();
}

class _ResultScreenState extends ConsumerState<ResultScreen> {
  bool _hasRecorded = false;

  void _recordResult() {
    if (!mounted) return;
    ref.read(progressProvider.notifier).recordResult(widget.result, isDaily: widget.isDaily);

    // Update adaptive level
    final modeKey = widget.mode.name;
    ref.read(progressProvider.notifier)
        .updateAdaptiveLevel(modeKey, widget.result.accuracy.round(), 100);

    // Check achievements
    final streak = ref.read(streakProvider).currentStreak;
    final progress = ref.read(progressProvider);
    final totalGames = progress.totalGames;
    final modeLevels = Map<String, int>.fromEntries(
      progress.levelProgress.entries
          .map((e) => MapEntry(e.key, e.value.length)),
    );
    final dailyCount = StorageService.instanceOrNull?.getDailyChallengeCount() ?? 0;
    ref.read(achievementProvider.notifier)
        .checkAndUnlock(widget.result, totalGames, streak, modeLevels,
            dailyCompletedCount: dailyCount);
  }

  @override
  Widget build(BuildContext context) {
    if (!_hasRecorded) {
      _hasRecorded = true;
      WidgetsBinding.instance.addPostFrameCallback((_) => _recordResult());
    }

    final isLastLevel = widget.level >= widget.mode.totalLevels;
    final nextLevel = widget.level + 1;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          children: [
            // Scrollable content
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(AppLayout.paddingLg),
                child: Column(
                  children: [
                    const SizedBox(height: 24),

                    // Result header
                    Text(
                      widget.result.isPassed ? AppLocalizations.of(context)!.levelPassed : AppLocalizations.of(context)!.levelFailed,
                      style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                            color: widget.result.isPassed ? AppColors.success : AppColors.error,
                          ),
                    ),
                    const SizedBox(height: AppLayout.paddingLg),

                    // Stars
                    StarRating(stars: widget.result.stars, size: 48),
                    const SizedBox(height: AppLayout.paddingXl),

                    // Score
                    Text(
                      '${widget.result.score}',
                      style: Theme.of(context).textTheme.headlineLarge?.copyWith(
                            fontSize: 56,
                            fontWeight: FontWeight.w800,
                            color: AppColors.text,
                          ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      AppLocalizations.of(context)!.highScore,
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                    const SizedBox(height: AppLayout.paddingLg),

                    // Stats
                    Container(
                      padding: const EdgeInsets.all(AppLayout.paddingMd),
                      decoration: BoxDecoration(
                        color: AppColors.surface,
                        borderRadius: BorderRadius.circular(AppLayout.radiusLg),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    Expanded(
                      child: _ResultStat(
                        label: AppLocalizations.of(context)!.accuracy,
                        value: '${(widget.result.accuracy * 100).toInt()}%',
                        color: AppColors.success,
                      ),
                    ),
                    Expanded(
                      child: _ResultStat(
                        label: AppLocalizations.of(context)!.correct,
                        value: '${widget.result.totalCorrect}',
                        color: AppColors.primary,
                      ),
                    ),
                    Expanded(
                      child: _ResultStat(
                        label: AppLocalizations.of(context)!.incorrect,
                        value: '${widget.result.totalWrong}',
                        color: AppColors.error,
                      ),
                    ),
                    Expanded(
                      child: _ResultStat(
                        label: AppLocalizations.of(context)!.maxCombo,
                        value: '${widget.result.maxCombo}',
                        color: AppColors.warning,
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 12),

              // ─── Banner Ad ───
              const BannerAdWidget(),
              const SizedBox(height: 12),

              // ─── 大脑年龄变化 ───
              Consumer(builder: (context, ref, _) {
                final profile = ref.watch(cognitiveProfileProvider);
                final age = CognitiveAgeService.computeAge(profile);
                final prevAge = profile.weeklyHistory.isNotEmpty
                    ? (80 - (profile.weeklyHistory.last.overall * 0.6)).round().clamp(20, 80)
                    : age + 1;
                final diff = prevAge - age;
                String label;
                final l10n = AppLocalizations.of(context)!;
                if (diff > 0) {
                  label = l10n.youngerThanLast(diff);
                } else if (diff < 0) {
                  label = l10n.olderThanLast(-diff);
                } else {
                  label = l10n.sameAsLast;
                }
                final isImprovement = diff >= 0;
                return Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(AppLayout.radiusLg),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Text('🧠', style: TextStyle(fontSize: 20)),
                      const SizedBox(width: 8),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('${l10n.brainAge} $age ${l10n.brainAgeUnit}',
                            style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: AppColors.text)),
                          Text(label,
                            style: TextStyle(fontSize: 11,
                              color: isImprovement ? AppColors.success : AppColors.warning)),
                        ],
                      ),
                    ],
                  ),
                );
              }),
                  const SizedBox(height: 24),
                ],
              ),
            ),
          ),

              // Action buttons
              SafeArea(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(AppLayout.paddingLg, 0, AppLayout.paddingLg, AppLayout.paddingSm),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (widget.result.isPassed && !isLastLevel &&
                          ref.read(progressProvider.notifier).canPlayLevel(widget.mode, nextLevel))
                        GradientButton(
                          label: AppLocalizations.of(context)!.nextLevel,
                          icon: Icons.arrow_forward_rounded,
                          gradient: const LinearGradient(
                            colors: [AppColors.primary, AppColors.primaryDark],
                          ),
                          onPressed: () => context.go('/game/${widget.mode.name}/$nextLevel'),
                        ),
                      const SizedBox(height: AppLayout.paddingMd),
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton.icon(
                              onPressed: () =>
                                  context.go('/game/${widget.mode.name}/${widget.level}'),
                              icon: const Icon(Icons.replay_rounded),
                              label: Text(AppLocalizations.of(context)!.retry),
                              style: OutlinedButton.styleFrom(
                                foregroundColor: AppColors.text,
                                side: const BorderSide(color: AppColors.border),
                                padding: const EdgeInsets.symmetric(
                                  vertical: AppLayout.paddingMd,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius:
                                      BorderRadius.circular(AppLayout.radiusMd),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: AppLayout.paddingMd),
                          Expanded(
                            child: OutlinedButton.icon(
                              onPressed: () => context.go('/'),
                              icon: const Icon(Icons.exit_to_app_rounded),
                              label: Text(AppLocalizations.of(context)!.exit),
                              style: OutlinedButton.styleFrom(
                                foregroundColor: AppColors.error,
                                side: BorderSide(color: AppColors.error.withAlpha(80)),
                                padding: const EdgeInsets.symmetric(
                                  vertical: AppLayout.paddingMd,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius:
                                      BorderRadius.circular(AppLayout.radiusMd),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: AppLayout.paddingSm),

                      // Challenge a friend
                      if (widget.result.isPassed && widget.result.score > 0)
                        SizedBox(
                          width: double.infinity,
                          child: OutlinedButton.icon(
                            onPressed: () async {
                              final code = await ref.read(challengeProvider.notifier).createChallenge(
                                mode: widget.mode.name,
                                level: widget.level,
                                score: widget.result.score,
                                stars: widget.result.stars,
                              );
                              if (code != null && context.mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(content: Text(AppLocalizations.of(context)!.challengeCodeCreated(code)), duration: const Duration(seconds: 4)),
                                );
                              } else if (context.mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(content: Text(AppLocalizations.of(context)!.createChallengeFailed)),
                                );
                              }
                            },
                            icon: const Icon(Icons.emoji_events_rounded),
                            label: Text(AppLocalizations.of(context)!.friendChallenge),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: const Color(0xFF6C63FF),
                              side: const BorderSide(color: Color(0xFF6C63FF)),
                              padding: const EdgeInsets.symmetric(vertical: AppLayout.paddingMd),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(AppLayout.radiusMd),
                              ),
                            ),
                          ),
                        ),
                      const SizedBox(height: AppLayout.paddingSm),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
    );
  }
}

class _ResultStat extends StatelessWidget {
  final String label;
  final String value;
  final Color color;

  const _ResultStat({
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            value,
            maxLines: 1,
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  color: color,
                  fontWeight: FontWeight.w700,
                ),
          ),
        ),
        const SizedBox(height: 2),
        Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(fontSize: 11),
        ),
      ],
    );
  }
}
