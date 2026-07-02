import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../i18n/app_localizations.dart';
import '../providers/ability_test_provider.dart';
import '../services/ad_config.dart';
import '../services/ad_service.dart';

/// "Ability Test" entry card on the home screen.
/// 5 modes in one session → per-dimension ability profile.
class AbilityTestCard extends ConsumerWidget {
  final bool compact;
  const AbilityTestCard({super.key, this.compact = false});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context)!;
    final session = ref.watch(abilityTestProvider);
    final hasCompletedToday = session?.completed == true;
    final inProgress = session != null && !session.completed;
    final extraAttemptUsed =
        ref.watch(abilityTestProvider.notifier).extraAttemptUsed;
    final showAdButton = hasCompletedToday && !extraAttemptUsed;

    if (compact) {
      return TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: 1),
        duration: const Duration(milliseconds: 400),
        curve: Curves.easeOutCubic,
        builder: (context, value, child) => Opacity(
          opacity: value,
          child: Transform.translate(
            offset: Offset(0, 20 * (1 - value)),
            child: child,
          ),
        ),
        child: GestureDetector(
          onTap: () async {
            if (hasCompletedToday) {
              if (showAdButton) {
                final result = await ref.read(abilityTestProvider.notifier)
                    .watchAdForExtraAttempt(adUnitId: AdConfig.rewardedFreeze);
                if (result == AdRewardResult.completed && context.mounted) {
                  context.push('/ability-test');
                }
              }
              return;
            }
            context.push('/ability-test');
          },
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [Color(0xFF0EA5E9), Color(0xFF38BDF8)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(16),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFF0EA5E9).withAlpha(40),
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
                  color: Colors.white.withAlpha(30),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.science_rounded,
                  color: Colors.white,
                  size: 22,
                ),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      l.abilityTest,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  if (inProgress)
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
                      decoration: BoxDecoration(
                        color: Colors.orange.withAlpha(180),
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: Text(
                        l.inProgress,
                        style: const TextStyle(color: Colors.white, fontSize: 9, fontWeight: FontWeight.w700),
                      ),
                    ),
                  if (hasCompletedToday && !showAdButton)
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
                      decoration: BoxDecoration(
                        color: Colors.green.withAlpha(180),
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: Text(
                        l.completed,
                        style: const TextStyle(color: Colors.white, fontSize: 9, fontWeight: FontWeight.w700),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                l.abilityTestSubtitle,
                style: TextStyle(
                  color: Colors.white.withAlpha(200),
                  fontSize: 11,
                ),
              ),
              const SizedBox(height: 10),
              SizedBox(
                height: 28,
                child: showAdButton
                    ? _buildWatchAdButton(context, ref, compact: true)
                    : hasCompletedToday
                        ? const SizedBox.shrink()
                        : Container(
                            padding: const EdgeInsets.symmetric(vertical: 6),
                            decoration: BoxDecoration(
                              color: Colors.white.withAlpha(25),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Center(
                              child: Text(
                                l.startTest,
                                style: const TextStyle(
                                  color: Colors.white,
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
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 400),
      curve: Curves.easeOutCubic,
      builder: (context, value, child) => Opacity(
        opacity: value,
        child: Transform.translate(
          offset: Offset(0, 20 * (1 - value)),
          child: child,
        ),
      ),
      child: GestureDetector(
        onTap: () {
          if (hasCompletedToday) return;
          context.push('/ability-test');
        },
        child: Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [Color(0xFF0EA5E9), Color(0xFF38BDF8)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(20),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFF0EA5E9).withAlpha(40),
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
                  color: Colors.white.withAlpha(30),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: const Icon(
                  Icons.science_rounded,
                  color: Colors.white,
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
                          l.abilityTest,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        if (inProgress)
                          Container(
                            margin: const EdgeInsets.only(left: 8),
                            padding: const EdgeInsets.symmetric(
                                horizontal: 6, vertical: 2),
                            decoration: BoxDecoration(
                              color: Colors.orange.withAlpha(180),
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: Text(
                              l.inProgress,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 10,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        if (hasCompletedToday && !showAdButton)
                          Container(
                            margin: const EdgeInsets.only(left: 8),
                            padding: const EdgeInsets.symmetric(
                                horizontal: 6, vertical: 2),
                            decoration: BoxDecoration(
                              color: Colors.green.withAlpha(180),
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: Text(
                              l.completed,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 10,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      l.abilityTestSubtitleFull,
                      style: TextStyle(
                        color: Colors.white.withAlpha(220),
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    if (showAdButton) ...[
                      const SizedBox(height: 8),
                      _buildWatchAdButton(context, ref, compact: false),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: Colors.white.withAlpha(30),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.arrow_forward_rounded,
                  color: Colors.white,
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
    return GestureDetector(
      onTap: () => _watchAdForExtraTest(context, ref),
      child: Container(
        padding: EdgeInsets.symmetric(
            horizontal: 8, vertical: compact ? 4 : 6),
        decoration: BoxDecoration(
          color: Colors.white.withAlpha(25),
          borderRadius: BorderRadius.circular(compact ? 6 : 8),
          border: Border.all(color: Colors.white.withAlpha(40)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.play_circle_fill_rounded,
                color: Colors.white, size: 14),
            const SizedBox(width: 4),
            Text(
              compact ? l.abilityTestAdButton : l.abilityTestAdButtonFull,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 11,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _watchAdForExtraTest(
      BuildContext context, WidgetRef ref) async {
    final l = AppLocalizations.of(context)!;
    final notifier = ref.read(abilityTestProvider.notifier);
    final result = await notifier.watchAdForExtraAttempt(
      adUnitId: AdConfig.rewardedFreeze,
    );

    if (!context.mounted) return;

    switch (result) {
      case AdRewardResult.completed:
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(l.adRewardAbilityTest)),
        );
        context.push('/ability-test');
      case AdRewardResult.skipped:
      case AdRewardResult.failed:
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(l.adFailed)),
        );
    }
  }
}
