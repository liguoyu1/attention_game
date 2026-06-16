import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../core/constants.dart';
import '../i18n/app_localizations.dart';
import '../models/game_mode.dart';
import '../providers/progress_provider.dart';
import '../providers/iap_provider.dart';
import '../providers/subscription_provider.dart';
import '../widgets/level_card.dart';

class LevelSelectScreen extends ConsumerWidget {
  final GameMode mode;

  const LevelSelectScreen({super.key, required this.mode});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context)!;
    final progress = ref.watch(progressProvider);
    final isPurchased = ref.watch(iapProvider).purchased;
    final isPaidPro = ref.watch(subscriptionProvider).isPaidPro;
    final recommended = progress.adaptiveLevels[mode.name]?.recommendedLevel ?? -1;

    return Scaffold(
      appBar: AppBar(
        title: Text(mode.localizedDisplayName(l)),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded),
          onPressed: () => context.pop(),
        ),
      ),
      body: Padding(
        padding: const EdgeInsets.all(AppLayout.paddingLg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Mode info
            Container(
              padding: const EdgeInsets.all(AppLayout.paddingMd),
              decoration: BoxDecoration(
                color: mode.color.withAlpha(25),
                borderRadius: BorderRadius.circular(AppLayout.radiusLg),
                border: Border.all(color: mode.color.withAlpha(50)),
              ),
              child: Row(
                children: [
                  Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: mode.color,
                      borderRadius:
                          BorderRadius.circular(AppLayout.radiusMd),
                    ),
                    child: Icon(mode.icon, color: Colors.white, size: 24),
                  ),
                  const SizedBox(width: AppLayout.paddingMd),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          mode.localizedDisplayName(l),
                          style: Theme.of(context)
                              .textTheme
                              .titleMedium
                              ?.copyWith(color: mode.color),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          mode.localizedDescription(l),
                          style: Theme.of(context).textTheme.bodyMedium,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppLayout.paddingLg),
            // Stars summary
            _StarsSummary(mode: mode),
            const SizedBox(height: AppLayout.paddingSm),
            // Ad unlock banner
            _AdUnlockBanner(mode: mode),
            const SizedBox(height: AppLayout.paddingSm),
            // Level grid
            Expanded(
              child: GridView.builder(
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 5,
                  mainAxisSpacing: AppLayout.paddingSm,
                  crossAxisSpacing: AppLayout.paddingSm,
                  childAspectRatio: 0.85,
                ),
                itemCount: mode.totalLevels,
                itemBuilder: (_, index) {
                  final level = index + 1;
                  final ld = progress.getOrCreateLevel(mode, level);
                  final canPlay = progress.isLevelUnlocked(mode, level) &&
                      (level <= mode.freeLevelCount ||
                          isPurchased ||
                          isPaidPro);
                  if (level == recommended) {
                    return Stack(
                      children: [
                        LevelCard(
                          level: level,
                          stars: ld.stars,
                          unlocked: canPlay,
                          onTap: canPlay
                              ? () => context.push('/game/${mode.name}/$level')
                              : null,
                        ),
                        Positioned(
                          top: -2,
                          right: -2,
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
                            decoration: BoxDecoration(
                              color: const Color(0xFFEF4444),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(AppLocalizations.of(context)!.recommended,
                                style: const TextStyle(color: Colors.white, fontSize: 9, fontWeight: FontWeight.w700)),
                          ),
                        ),
                      ],
                    );
                  }
                  return LevelCard(
                    level: level,
                    stars: ld.stars,
                    unlocked: canPlay,
                    onTap: canPlay
                        ? () => context.push('/game/${mode.name}/$level')
                        : null,
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _StarsSummary extends ConsumerWidget {
  final GameMode mode;
  const _StarsSummary({required this.mode});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final progress = ref.watch(progressProvider);
    final earned = progress.getStarsForMode(mode);
    final total = mode.totalLevels * 3;

    return Row(
      children: [
        Icon(Icons.star_rounded, color: AppColors.warning, size: 20),
        const SizedBox(width: 4),
        Text(
          '$earned / $total',
          style: Theme.of(context).textTheme.titleMedium,
        ),
        const Spacer(),
        Text(
          '${AppLocalizations.of(context)!.unlocked} ${progress.getLevels(mode).where((l) => l.completed).length}/${mode.totalLevels}',
          style: Theme.of(context).textTheme.bodyMedium,
        ),
      ],
    );
  }
}

class _AdUnlockBanner extends ConsumerWidget {
  final GameMode mode;
  const _AdUnlockBanner({required this.mode});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context)!;
    final isPaidPro = ref.watch(subscriptionProvider).isPaidPro;
    final isPurchased = ref.watch(iapProvider).purchased;
    if (isPaidPro || isPurchased) return const SizedBox.shrink();

    final progress = ref.watch(progressProvider);
    final count = mode.adUnlockCount;

    // Check if there are any ad-unlockable levels
    final hasLockedLevels = List.generate(
      mode.totalLevels,
      (i) => i + 1,
    ).any((lvl) => ref.read(progressProvider.notifier).canAdUnlock(mode, lvl));

    if (!hasLockedLevels) return const SizedBox.shrink();

    return GestureDetector(
      onTap: () async {
        final notifier = ref.read(progressProvider.notifier);
        final unlocked = await notifier.watchAdToUnlockLevels(mode);
        if (unlocked > 0) {
          if (context.mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(l.unlockedNLevels(unlocked)),
                backgroundColor: AppColors.success,
                duration: const Duration(seconds: 2),
              ),
            );
          }
        }
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [
              const Color(0xFF6366F1).withAlpha(30),
              const Color(0xFF8B5CF6).withAlpha(20),
            ],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(AppLayout.radiusMd),
          border: Border.all(
            color: const Color(0xFF6366F1).withAlpha(60),
          ),
        ),
        child: Row(
          children: [
            const Icon(Icons.play_circle_fill_rounded,
                color: Color(0xFF6366F1), size: 20),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                l.adUnlockLevels(count),
                style: const TextStyle(
                  color: Color(0xFF4F46E5),
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            const Icon(Icons.chevron_right_rounded,
                color: Color(0xFF6366F1), size: 20),
          ],
        ),
      ),
    );
  }
}
