import 'package:flutter/material.dart';
import '../core/constants.dart';

class GradientButton extends StatelessWidget {
  final String label;
  final IconData? icon;
  final Gradient gradient;
  final VoidCallback? onPressed;

  const GradientButton({
    super.key,
    required this.label,
    this.icon,
    this.gradient = const LinearGradient(
      colors: [AppColors.primary, AppColors.primaryDark],
    ),
    this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      height: AppLayout.buttonHeight,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AppLayout.radiusMd),
        gradient: onPressed != null ? gradient : null,
        color: onPressed == null ? AppColors.disabled : null,
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onPressed,
          borderRadius: BorderRadius.circular(AppLayout.radiusMd),
          child: Center(
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (icon != null) ...[
                  Icon(icon, color: Colors.white, size: 20),
                  const SizedBox(width: 8),
                ],
                Text(
                  label,
                  style: Theme.of(context).textTheme.labelLarge,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
