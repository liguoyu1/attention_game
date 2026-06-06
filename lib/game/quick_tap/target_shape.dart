import 'dart:ui';
import 'dart:math';
import 'package:flutter/painting.dart';
import '../components/geometric_node.dart';

class TargetShape {
  final Rect bounds;
  final GeometricNode node;
  final double lifetimeMs;
  final bool isTarget; // false = distractor
  double _elapsedMs = 0;
  bool _hit = false;

  TargetShape({
    required this.bounds,
    required this.node,
    required this.lifetimeMs,
    this.isTarget = true,
  });

  bool get isAlive => _elapsedMs < lifetimeMs + 200 && !_hit;
  bool get isHit => _hit;
  double get elapsedRatio => _elapsedMs / lifetimeMs;
  double get remainingMs => lifetimeMs - _elapsedMs;

  void update(double dtMs) {
    if (_hit) return; // hit targets freeze in place
    if (_elapsedMs >= lifetimeMs + 200) return;
    _elapsedMs += dtMs;
  }

  void markHit() => _hit = true;

  bool containsPoint(Offset point) {
    if (!isAlive) return false;
    // Simple circle-based hit detection
    final center = bounds.center;
    final radius = bounds.width / 2;
    return (point - center).distance <= radius;
  }

  void render(Canvas canvas) {
    if (!isAlive) return;
    final center = bounds.center;

    // Fade out in last 20% of life
    final fadeStart = lifetimeMs * 0.8;
    double alpha = 1.0;
    if (_elapsedMs > fadeStart && lifetimeMs > 0) {
      alpha = 1.0 - (_elapsedMs - fadeStart) / (lifetimeMs - fadeStart);
    }

    final renderColor = node.color.withAlpha((alpha * 255).toInt());
    final renderNode = GeometricNode(
      shape: node.shape,
      size: node.size,
      color: renderColor,
    );
    renderNode.render(canvas, center);

    // Pulse effect
    final pulse = sin(_elapsedMs / 200) * 0.03 + 1.0;
    final pulseSize = node.size * pulse;
    final pulseNode = GeometricNode(
      shape: node.shape,
      size: pulseSize,
      color: Color(0xFFFFFFFF).withAlpha(30),
    );
    pulseNode.render(canvas, center);
  }
}
