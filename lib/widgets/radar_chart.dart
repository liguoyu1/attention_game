import 'dart:math';
import 'package:flutter/material.dart';
import '../core/constants.dart';
import '../i18n/app_localizations.dart';

/// A hexagon radar (spider) chart for the 6 cognitive dimensions.
class RadarChart extends StatelessWidget {
  final Map<String, int> scores;
  final double size;

  const RadarChart({super.key, required this.scores, this.size = 220});

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final labels = [
      l.attention,
      l.memory,
      l.reaction,
      l.inhibition,
      l.focus,
      l.gameSchulteGrid,
    ];
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _RadarPainter(
          scores: scores,
          labels: labels,
          centerLabel: l.comprehensive,
        ),
      ),
    );
  }
}

class _RadarPainter extends CustomPainter {
  final Map<String, int> scores;
  final List<String> labels;
  final String centerLabel;

  _RadarPainter({
    required this.scores,
    required this.labels,
    required this.centerLabel,
  });

  // Order: attention, memory, reaction, inhibition, focus, concentration
  List<double> get _values => [
    (scores['attention'] ?? 0) / 100.0,
    (scores['memory'] ?? 0) / 100.0,
    (scores['reaction'] ?? 0) / 100.0,
    (scores['inhibition'] ?? 0) / 100.0,
    (scores['focus'] ?? 0) / 100.0,
    (scores['concentration'] ?? 0) / 100.0,
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = min(size.width, size.height) / 2 - 16;
    final sides = 6;
    final angleStep = 2 * pi / sides;
    final startAngle = -pi / 2; // Start from top

    final bgPaint = Paint()
      ..color = Colors.grey.withAlpha(30)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;

    final fillPaint = Paint()
      ..color = const Color(0xFF6C63FF).withAlpha(60)
      ..style = PaintingStyle.fill;

    final linePaint = Paint()
      ..color = const Color(0xFF6C63FF)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.5
      ..strokeCap = StrokeCap.round;

    final dotPaint = Paint()
      ..color = const Color(0xFF6C63FF)
      ..style = PaintingStyle.fill;

    final labelPaint = Paint()
      ..color = AppColors.textSecondary
      ..style = PaintingStyle.fill;

    // Draw background hexagons (4 levels)
    for (int level = 1; level <= 4; level++) {
      final r = radius * level / 4;
      final path = Path();
      for (int i = 0; i < sides; i++) {
        final angle = startAngle + angleStep * i;
        final x = center.dx + r * cos(angle);
        final y = center.dy + r * sin(angle);
        if (i == 0) {
          path.moveTo(x, y);
        } else {
          path.lineTo(x, y);
        }
      }
      path.close();
      canvas.drawPath(path, bgPaint);
    }

    // Draw axes
    for (int i = 0; i < sides; i++) {
      final angle = startAngle + angleStep * i;
      final x = center.dx + radius * cos(angle);
      final y = center.dy + radius * sin(angle);
      canvas.drawLine(center, Offset(x, y), bgPaint);

      // Draw label
      final labelR = radius + 20;
      final lx = center.dx + labelR * cos(angle);
      final ly = center.dy + labelR * sin(angle);
      _drawLabel(canvas, labels[i], Offset(lx, ly), labelPaint);
    }

    // Draw data polygon
    final values = _values;
    final dataPath = Path();
    for (int i = 0; i < sides; i++) {
      final angle = startAngle + angleStep * i;
      final r = radius * values[i].clamp(0.0, 1.0);
      final x = center.dx + r * cos(angle);
      final y = center.dy + r * sin(angle);
      if (i == 0) {
        dataPath.moveTo(x, y);
      } else {
        dataPath.lineTo(x, y);
      }
    }
    dataPath.close();

    // Fill
    canvas.drawPath(dataPath, fillPaint);

    // Stroke
    canvas.drawPath(dataPath, linePaint);

    // Dots
    for (int i = 0; i < sides; i++) {
      final angle = startAngle + angleStep * i;
      final r = radius * values[i].clamp(0.0, 1.0);
      final x = center.dx + r * cos(angle);
      final y = center.dy + r * sin(angle);
      canvas.drawCircle(Offset(x, y), 4, dotPaint);
      canvas.drawCircle(
        Offset(x, y),
        4,
        Paint()
          ..color = Colors.white
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.5,
      );
    }

    // Center score
    final overall = values.reduce((a, b) => a + b) / sides * 100;
    final textPainter = TextPainter(
      text: TextSpan(
        text: '${overall.round()}',
        style: const TextStyle(
          fontSize: 26,
          fontWeight: FontWeight.w800,
          color: AppColors.text,
        ),
      ),
      textDirection: TextDirection.ltr,
    );
    textPainter.layout();
    textPainter.paint(canvas, center - Offset(textPainter.width / 2, 18));

    final subPainter = TextPainter(
      text: TextSpan(
        text: centerLabel,
        style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
      ),
      textDirection: TextDirection.ltr,
    );
    subPainter.layout();
    subPainter.paint(canvas, center - Offset(subPainter.width / 2, 2));
  }

  void _drawLabel(Canvas canvas, String text, Offset pos, Paint paint) {
    final tp = TextPainter(
      text: TextSpan(
        text: text,
        style: const TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: AppColors.textSecondary,
        ),
      ),
      textDirection: TextDirection.ltr,
    );
    tp.layout();
    tp.paint(canvas, pos - Offset(tp.width / 2, tp.height / 2));
  }

  @override
  bool shouldRepaint(covariant _RadarPainter old) => old.scores != scores;
}
