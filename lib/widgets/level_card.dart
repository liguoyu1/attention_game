import 'package:flutter/material.dart';
import '../core/constants.dart';
import 'star_rating.dart';

class LevelCard extends StatelessWidget {
  final int level;
  final int stars;
  final bool unlocked;
  final VoidCallback? onTap;

  const LevelCard({
    super.key,
    required this.level,
    this.stars = 0,
    this.unlocked = false,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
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
        onTap: unlocked ? onTap : null,
      child: Container(
        decoration: BoxDecoration(
          color: unlocked ? AppColors.surface : AppColors.disabled.withAlpha(30),
          borderRadius: BorderRadius.circular(AppLayout.radiusMd),
          border: Border.all(
            color: unlocked ? AppColors.border : Colors.transparent,
          ),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (unlocked) ...[
              Text(
                '$level',
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: AppColors.primary,
                    ),
              ),
              if (stars > 0) ...[
                const SizedBox(height: 2),
                StarRating(stars: stars, size: 12),
              ],
            ] else ...[
              Icon(
                level == 1 ? Icons.lock_open_rounded : Icons.lock_outline_rounded,
                color: AppColors.disabled,
                size: 20,
              ),
            ],
          ],
        ),
      ),
      ),
    );
  }
}
