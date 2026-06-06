import 'package:flutter/material.dart';
import '../core/constants.dart';

class StarRating extends StatelessWidget {
  final int stars;
  final double size;

  const StarRating({super.key, this.stars = 0, this.size = 24});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: List.generate(3, (index) {
        final filled = index < stars;
        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 2),
          child: Icon(
            filled ? Icons.star_rounded : Icons.star_outline_rounded,
            color: filled ? AppColors.warning : AppColors.disabled,
            size: size,
          ),
        );
      }),
    );
  }
}
