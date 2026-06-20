import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../core/constants.dart';
import '../core/design_tokens.dart';
import '../core/storage_service.dart';
import '../i18n/app_localizations.dart';
import '../models/game_mode.dart';
import '../providers/progress_provider.dart';

class ModeCard extends ConsumerWidget {
  final GameMode mode;

  const ModeCard({super.key, required this.mode});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context)!;
    final progress = ref.watch(progressProvider);
    final earnedStars = progress.getStarsForMode(mode);
    final totalStars = mode.totalLevels * 3;
    final completed = progress.getLevels(mode).where((l) => l.completed).length;
    final progressFraction = mode.totalLevels > 0
        ? completed / mode.totalLevels
        : 0.0;
    final recommendedLevel = progress.adaptiveLevels[mode.name]?.recommendedLevel;
    final nextLevel = recommendedLevel ?? (completed + 1).clamp(1, mode.totalLevels);
    // First-time users see the tutorial; returning users go straight
    // to the level picker. The tutorial is still reachable from the
    // "?" badge on the right edge of the card.
    final hasSeenTutorial = StorageService.instanceOrNull?.hasSeenModeTutorial(mode.name) ?? false;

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
          if (hasSeenTutorial) {
            context.push('/level-select/${mode.name}');
          } else {
            context.push('/tutorial/${mode.name}');
          }
        },
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.border),
            boxShadow: [
              ...DesignShadows.card,
              BoxShadow(
                color: mode.color.withAlpha(12),
                blurRadius: 8,
                offset: const Offset(0, 2),
              ),
            ],
          ),
        child: Row(
          children: [
            // Mode icon
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: mode.color.withAlpha(22),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Icon(mode.icon, color: mode.color, size: 24),
            ),
            const SizedBox(width: 14),
            // Info
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(
                        mode.localizedDisplayName(l),
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: AppColors.text,
                        ),
                      ),
                      const SizedBox(width: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: mode.color.withAlpha(20),
                          borderRadius: BorderRadius.circular(5),
                        ),
                        child: Text(
                          mode.localizedDisplayName(l),
                          style: TextStyle(
                            fontSize: 9,
                            fontWeight: FontWeight.w600,
                            color: mode.color,
                          ),
                        ),
                      ),
                      const SizedBox(width: 6),
                      if (recommendedLevel != null)
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.error.withAlpha(20),
                            borderRadius: BorderRadius.circular(5),
                          ),
                          child: Text(
                            AppLocalizations.of(context)!.recommendedTag,
                            style: TextStyle(
                              fontSize: 8,
                              fontWeight: FontWeight.w800,
                              color: AppColors.error,
                              letterSpacing: 0.5,
                            ),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  // Progress bar
                  ClipRRect(
                    borderRadius: BorderRadius.circular(3),
                    child: LinearProgressIndicator(
                      value: progressFraction,
                      minHeight: 4,
                      backgroundColor: mode.color.withAlpha(18),
                      valueColor: AlwaysStoppedAnimation<Color>(mode.color),
                    ),
                  ),
                  const SizedBox(height: 6),
                  // Stars + progress text
                  Row(
                    children: [
                      ...List.generate(3, (i) {
                        final threshold = (i + 1) * (totalStars ~/ 3);
                        return Padding(
                          padding: const EdgeInsets.only(right: 2),
                          child: Icon(
                            Icons.star_rounded,
                            size: 14,
                            color: earnedStars > threshold
                                ? AppColors.warning
                                : AppColors.disabled.withAlpha(80),
                          ),
                        );
                      }),
                      const SizedBox(width: 6),
                      Text(
                        '$completed/${mode.totalLevels}',
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textSecondary,
                        ),
                      ),
                      const Spacer(),
                      Text(
                        'Lv.$nextLevel',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: mode.color,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            // Right-edge "?" badge — re-opens the tutorial on demand
            // even after the first-time gating has been dismissed.
            GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => context.push('/tutorial/${mode.name}'),
              child: Container(
                width: 28,
                height: 28,
                decoration: BoxDecoration(
                  color: mode.color.withAlpha(15),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.help_outline_rounded,
                  size: 16,
                  color: mode.color,
                ),
              ),
            ),
            const SizedBox(width: 4),
            Icon(
              Icons.chevron_right_rounded,
              color: AppColors.textSecondary.withAlpha(120),
              size: 20,
            ),
          ],
      ),
        ),
      ),
      );
   }
}
