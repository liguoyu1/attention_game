import 'dart:math';
import 'dart:ui';

enum GeometricShape { circle, square, triangle }

class GeometricNode {
  final GeometricShape shape;
  final double size;
  final Color color;
  final double strokeWidth;
  final Color? strokeColor;

  GeometricNode({
    this.shape = GeometricShape.circle,
    this.size = 50,
    this.color = const Color(0xFF3B82F6),
    this.strokeWidth = 0,
    this.strokeColor,
  });

  void render(Canvas canvas, Offset position, {double? customSize}) {
    final s = customSize ?? size;
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.fill;

    if (strokeWidth > 0 && strokeColor != null) {
      paint
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth
        ..color = strokeColor!;
    }

    switch (shape) {
      case GeometricShape.circle:
        canvas.drawCircle(position, s / 2, paint);
        break;
      case GeometricShape.square:
        final rect = Rect.fromCenter(center: position, width: s, height: s);
        canvas.drawRect(rect, paint);
        break;
      case GeometricShape.triangle:
        final path = Path();
        path.moveTo(position.dx, position.dy - s / 2);
        path.lineTo(position.dx - s / 2, position.dy + s / 2);
        path.lineTo(position.dx + s / 2, position.dy + s / 2);
        path.close();
        canvas.drawPath(path, paint);
        break;
    }
  }

  static GeometricShape random() =>
      GeometricShape.values[Random().nextInt(GeometricShape.values.length)];
}
