import 'package:flutter/material.dart';
import '../core/constants.dart';

class GradientButton extends StatefulWidget {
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
  State<GradientButton> createState() => _GradientButtonState();
}

class _GradientButtonState extends State<GradientButton>
    with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;
  late Animation<double> _scale;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 150),
      lowerBound: 0.95,
      upperBound: 1.0,
    );
    _scale = _ctrl;
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _scale,
      builder: (context, child) => Transform.scale(
        scale: _scale.value,
        child: child,
      ),
      child: GestureDetector(
        onTapDown: widget.onPressed != null ? (_) => _ctrl.reverse() : null,
        onTapUp: widget.onPressed != null
            ? (_) {
                _ctrl.forward();
                widget.onPressed!();
              }
            : null,
        onTapCancel: () => _ctrl.forward(),
        child: Container(
          width: double.infinity,
          height: AppLayout.buttonHeight,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppLayout.radiusMd),
            gradient: widget.onPressed != null ? widget.gradient : null,
            color: widget.onPressed == null ? AppColors.disabled : null,
            boxShadow: widget.onPressed != null
                ? [
                    BoxShadow(
                      color: AppColors.primary.withAlpha(60),
                      blurRadius: 12,
                      offset: const Offset(0, 4),
                    ),
                  ]
                : null,
          ),
          child: Material(
            color: Colors.transparent,
            child: Center(
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  if (widget.icon != null) ...[
                    Icon(widget.icon, color: Colors.white, size: 20),
                    const SizedBox(width: 8),
                  ],
                  Text(
                    widget.label,
                    style: Theme.of(context).textTheme.labelLarge,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
