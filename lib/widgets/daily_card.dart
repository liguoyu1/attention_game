import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../core/constants.dart';
import '../core/storage_service.dart';
import '../i18n/app_localizations.dart';
import '../models/game_mode.dart';
import '../providers/daily_provider.dart';
import '../services/ad_config.dart';
import '../services/ad_service.dart';

class DailyCard extends ConsumerWidget {
  final bool compact;
  const DailyCard({super.key, this.compact = false});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context)!;
    final challenge = ref.watch(dailyProvider);
    final storage = StorageService.instanceOrNull;
    final extraAttemptUsed =
        ref.watch(dailyProvider.notifier).extraAttemptUsed;
    final showAdButton = challenge.completed && !extraAttemptUsed || challenge.inProgress;

    debugPrint('🟢 [DailyCard.build] completed=${challenge.completed}, extraAttemptUsed=$extraAttemptUsed, showAdButton=$showAdButton, score=${challenge.score}, stars=${challenge.stars}, mode=${challenge.mode.name}, level=${challenge.level}, compact=$compact');

    final bgColors = challenge.completed
        ? [AppColors.success.withAlpha(18), AppColors.modeDualNBack.withAlpha(10)]
        : [AppColors.text, AppColors.text];
    final shadowColor = (challenge.completed
            ? AppColors.success
            : AppColors.text)
        .withAlpha(40);

    if (compact) {
      return TweenAnimationBuilder<double>(
        tween: Tween(begin: 0.0, end: 1.0),
        duration: const Duration(milliseconds: 400),
        curve: Curves.easeOutCubic,
        builder: (context, value, child) {
          return Opacity(
            opacity: value,
            child: Transform.translate(
              offset: Offset(0, 20 * (1 - value)),
              child: child,
            ),
          );
        },
              child: GestureDetector(
        onTap: () {
            if (challenge.completed || challenge.inProgress) {
              _watchAdForDaily(context, ref);
              return;
            }
            if (storage?.hasSeenDailyTutorial() ?? false) {
              ref.read(dailyProvider.notifier).markInProgress();
              _startDailyChallenge(context, challenge.mode, challenge.level);
            } else {
              storage?.markDailyTutorialSeen();
              context.push('/tutorial/daily');
            }
          },
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: bgColors,
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(16),
            boxShadow: [
              BoxShadow(
                color: shadowColor,
                blurRadius: 8,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: challenge.completed
                      ? AppColors.success.withAlpha(35)
                      : Colors.white.withAlpha(20),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  challenge.completed
                      ? Icons.emoji_events_rounded
                      : Icons.auto_awesome_rounded,
                  color: challenge.completed
                      ? AppColors.success
                      : AppColors.warning,
                  size: 22,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                l.dailyChallenge,
                style: TextStyle(
                  color: challenge.completed
                      ? const Color(0xFF064E3B)
                      : Colors.white.withAlpha(230),
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 4),
              if (challenge.completed)
                Text(
                  '${challenge.score}${l.scorePoints} · ${challenge.stars ?? 0}/3⭐',
                  style: const TextStyle(
                    color: Color(0xFF047857),
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                )
              else
                Text(
                  '${challenge.mode.localizedDisplayName(l)} Lv.${challenge.level}',
                  style: TextStyle(
                    color: Colors.white.withAlpha(180),
                    fontSize: 11,
                  ),
                ),
              const SizedBox(height: 10),
              // Bottom area: always same height for alignment with AbilityTestCard
              SizedBox(
                height: 28,
                child: showAdButton
                    ? _buildWatchAdButton(context, ref, compact: true)
                    : challenge.completed
                        ? const SizedBox.shrink()
                        : Container(
                            padding: const EdgeInsets.symmetric(vertical: 6),
                            decoration: BoxDecoration(
                              color: AppColors.warning.withAlpha(30),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Center(
                              child: Text(
                                l.dailyNew,
                                style: const TextStyle(
                                  color: AppColors.warning,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                ),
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

    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0.0, end: 1.0),
      duration: const Duration(milliseconds: 400),
      curve: Curves.easeOutCubic,
      builder: (context, value, child) {
        return Opacity(
          opacity: value,
          child: Transform.translate(
            offset: Offset(0, 20 * (1 - value)),
            child: child,
          ),
        );
      },
      child: GestureDetector(
        onTap: () {
            if (challenge.completed || challenge.inProgress) {
              _watchAdForDaily(context, ref);
              return;
            }
            if (storage?.hasSeenDailyTutorial() ?? false) {
              ref.read(dailyProvider.notifier).markInProgress();
              _startDailyChallenge(context, challenge.mode, challenge.level);
            } else {
              storage?.markDailyTutorialSeen();
              context.push('/tutorial/daily');
            }
          },
      child: Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: bgColors,
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
              color: shadowColor,
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Row(
          children: [
            Container(
              width: 52,
              height: 52,
              decoration: BoxDecoration(
                color: challenge.completed
                    ? AppColors.success.withAlpha(35)
                    : Colors.white.withAlpha(20),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Icon(
                challenge.completed
                    ? Icons.emoji_events_rounded
                    : Icons.auto_awesome_rounded,
                color: challenge.completed
                    ? AppColors.success
                    : AppColors.warning,
                size: 26,
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(
                        l.dailyChallenge,
                        style: TextStyle(
                          color: Colors.white.withAlpha(230),
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: challenge.completed
                              ? AppColors.success.withAlpha(40)
                              : AppColors.warning.withAlpha(40),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          challenge.completed ? l.completed : l.dailyNew,
                          style: TextStyle(
                            color: challenge.completed
                                ? AppColors.success
                                : AppColors.warning,
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 0.5,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  if (challenge.completed) ...[
                    Row(
                      children: [
                        _ScoreChip(
                          icon: Icons.bolt_rounded,
                          value: '${challenge.score}',
                          color: AppColors.warning,
                        ),
                        const SizedBox(width: 10),
                        _ScoreChip(
                          icon: Icons.star_rounded,
                          value: '${challenge.stars ?? 0}/3',
                          color: AppColors.warning,
                        ),
                        const Spacer(),
                        if (showAdButton)
                          _buildWatchAdButton(context, ref, compact: false),
                      ],
                    ),
                  ] else ...[
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: challenge.mode.color.withAlpha(60),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                challenge.mode.icon,
                                color: Colors.white,
                                size: 12,
                              ),
                              const SizedBox(width: 4),
                              Text(
                                challenge.mode.localizedDisplayName(l),
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          'Lv.${challenge.level}',
                          style: TextStyle(
                            color: Colors.white.withAlpha(160),
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: challenge.completed
                    ? AppColors.success.withAlpha(35)
                    : Colors.white.withAlpha(15),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(
                challenge.completed
                    ? Icons.check_rounded
                    : Icons.arrow_forward_rounded,
                color: challenge.completed
                    ? AppColors.success
                    : Colors.white.withAlpha(180),
                size: 20,
              ),
            ),
          ],
        ),
      ),
      ),
    );
  }

  Widget _buildWatchAdButton(
      BuildContext context, WidgetRef ref, {required bool compact}) {
    final l = AppLocalizations.of(context)!;
    final accentColor = AppColors.modeDualNBack;
    return GestureDetector(
      onTap: () => _watchAdForDaily(context, ref),
      child: Container(
        padding: EdgeInsets.symmetric(horizontal: compact ? 6 : 10, vertical: compact ? 4 : 6),
        decoration: BoxDecoration(
          color: accentColor.withAlpha(25),
          borderRadius: BorderRadius.circular(compact ? 6 : 8),
          border: Border.all(color: accentColor.withAlpha(80)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.play_circle_fill_rounded,
                color: accentColor, size: 14),
            const SizedBox(width: 4),
            Text(
              compact ? l.dailyAdButton : l.dailyAdButtonFull,
              style: TextStyle(
                color: accentColor,
                fontSize: 11,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _watchAdForDaily(BuildContext context, WidgetRef ref) async {
    final l = AppLocalizations.of(context)!;
    debugPrint('🟢 [DailyCard._watchAdForDaily] start');

    // Capture mode/level BEFORE ad call — after ad completes, ref.invalidateSelf()
    // in the notifier rebuilds the provider; reading it again after may get a
    // different challenge state. We cache what we need for navigation.
    final challenge = ref.read(dailyProvider);
    final cachedMode = challenge.mode;
    final cachedLevel = challenge.level;
    final hasSeenTutorial = StorageService.instanceOrNull?.hasSeenDailyTutorial() ?? false;

    final notifier = ref.read(dailyProvider.notifier);
    final result = await notifier.watchAdForExtraAttempt(
      adUnitId: AdConfig.rewardedFreeze,
    );

    debugPrint('🟢 [DailyCard._watchAdForDaily] result=$result');
    if (!context.mounted) return;

    switch (result) {
      case AdRewardResult.completed:
        debugPrint('🟢 [DailyCard._watchAdForDaily] after ad: cachedMode=${cachedMode.name}, cachedLevel=$cachedLevel');
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(l.adRewardDaily)),
        );
        if (hasSeenTutorial) {
          _startDailyChallenge(context, cachedMode, cachedLevel);
        } else {
          StorageService.instanceOrNull?.markDailyTutorialSeen();
          context.push('/tutorial/daily');
        }
      case AdRewardResult.skipped:
      case AdRewardResult.failed:
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(l.adFailed)),
        );
    }
  }

  void _startDailyChallenge(BuildContext context, GameMode mode, int level) {
    context.goNamed(
      'game',
      pathParameters: {
        'mode': mode.name,
        'level': '$level',
      },
      extra: {'isDaily': true},
    );
  }
}

class _ScoreChip extends StatelessWidget {
  final IconData icon;
  final String value;
  final Color color;

  const _ScoreChip({
    required this.icon,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.white.withAlpha(20),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: color, size: 13),
          const SizedBox(width: 3),
          Text(
            value,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 12,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}
