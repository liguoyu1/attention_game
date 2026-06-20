import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../core/constants.dart';
import '../i18n/app_localizations.dart';
import '../providers/streak_provider.dart';
import '../services/ad_config.dart';
import '../services/ad_service.dart';

class StreakCard extends ConsumerWidget {
  const StreakCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context)!;
    final info = ref.watch(streakInfoProvider);
    final fireEmoji = info.currentStreak >= 30
        ? '👑'
        : info.currentStreak >= 7
            ? '🔥'
            : info.currentStreak >= 3
                ? '⭐'
                : '🔥';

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
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 20, vertical: 6),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [
              AppColors.streakFire.withAlpha(45),
              AppColors.streakFireLight.withAlpha(30),
            ],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: AppColors.streakFire.withAlpha(30),
          ),
        ),
      child: Row(
        children: [
          // Fire/streak icon
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: AppColors.streakFire.withAlpha(25),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Center(
              child: Text(fireEmoji, style: const TextStyle(fontSize: 22)),
            ),
          ),
          const SizedBox(width: 12),
          // Streak info
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  '${info.currentStreak} ${l.dayUnit} · ${_streakLabel(info.currentStreak, l)}',
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: AppColors.text,
                  ),
                  overflow: TextOverflow.ellipsis,
                  maxLines: 1,
                ),
                const SizedBox(height: 2),
                Text(
                  info.checkedInToday
                      ? l.completedToday
                      : l.startChallenge,
                  style: TextStyle(fontSize: 12, color: Colors.grey[500]),
                  overflow: TextOverflow.ellipsis,
                  maxLines: 1,
                ),
              ],
            ),
          ),
          // Freeze / Ad button
          if (info.frozenDays > 0)
            _FreezeBadge(count: info.frozenDays)
          else
            _AdFreezeButton(ref: ref),
        ],
      ),
    ),
  );
}

  String _streakLabel(int days, AppLocalizations l) {
    if (days >= 30) return l.legendary;
    if (days >= 14) return l.master;
    if (days >= 7) return l.persister;
    if (days >= 3) return l.beginnerStreak;
    return l.startChallenge;
  }
}

class _FreezeBadge extends StatelessWidget {
  final int count;
  const _FreezeBadge({required this.count});

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: AppColors.primary.withAlpha(20),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.ac_unit_rounded, size: 14, color: AppColors.primary),
          const SizedBox(width: 3),
          Text(
            '${l.freeze} $count',
            style: const TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: AppColors.primary,
            ),
          ),
        ],
      ),
    );
  }
}

class _AdFreezeButton extends ConsumerWidget {
  final WidgetRef ref;
  const _AdFreezeButton({required this.ref});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context)!;
    return GestureDetector(
      onTap: () => _watchAdForFreeze(context, ref),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: AppColors.streakFire.withAlpha(20),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: AppColors.streakFire.withAlpha(40),
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.play_circle_outline_rounded,
                size: 14, color: AppColors.streakFire),
            const SizedBox(width: 4),
            Text(
              l.adFreeze,
              style: const TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: AppColors.streakFire,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _watchAdForFreeze(BuildContext context, WidgetRef ref) async {
    final l = AppLocalizations.of(context)!;
    final result = await AdServiceManager.instance.showRewarded(
      adUnitId: AdConfig.rewardedFreeze,
      onReward: () {
        ref.read(streakProvider.notifier).addFreeze(1);
      },
    );

    if (context.mounted && result == AdRewardResult.skipped) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(l.adNotCompleted),
          duration: const Duration(seconds: 2),
        ),
      );
    }
  }
}
