import 'package:flutter/painting.dart';

class FloatingScore {
  Offset position;
  final String text;
  final Color color;
  double life;
  final double maxLife;
  final double startY;

  FloatingScore({
    required this.position,
    required this.text,
    this.color = const Color(0xFF10B981),
    this.life = 0.8,
    this.maxLife = 0.8,
  }) : startY = position.dy;

  bool get isDead => life <= 0;

  void update(double dt) {
    life -= dt;
    position = Offset(position.dx, startY - (1 - life / maxLife) * 60);
  }

  void render(Canvas canvas) {
    final alpha = (life / maxLife * 255).clamp(0, 255).toInt();
    final textPainter = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(
          color: color.withAlpha(alpha),
          fontSize: 24,
          fontWeight: FontWeight.w700,
        ),
      ),
      textDirection: TextDirection.ltr,
    );
    textPainter.layout();
    textPainter.paint(
      canvas,
      Offset(position.dx - textPainter.width / 2, position.dy),
    );
  }
}
