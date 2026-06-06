import 'dart:math';
import 'dart:ui';

class Particle {
  Offset position;
  Offset velocity;
  double size;
  double life;
  final double maxLife;
  final Color color;

  Particle({
    required this.position,
    required this.velocity,
    this.size = 4,
    this.life = 0.6,
    this.maxLife = 0.6,
    Color? color,
  }) : color = color ?? const Color(0xFFFFFFFF);

  bool get isDead => life <= 0;

  void update(double dt) {
    position += velocity * dt;
    velocity += Offset(0, 200 * dt);
    life -= dt;
  }

  void render(Canvas canvas) {
    final alpha = (life / maxLife * 255).clamp(0, 255).toInt();
    final paint = Paint()
      ..color = color.withAlpha(alpha)
      ..style = PaintingStyle.fill;
    canvas.drawCircle(position, size * (life / maxLife), paint);
  }
}

class ParticleEmitter {
  final List<Particle> particles = [];
  final Random _rng = Random();

  void emit({
    required Offset position,
    int count = 10,
    Color? color,
    double speed = 200,
    double size = 4,
    double life = 0.6,
  }) {
    final c = color ?? const Color(0xFF3B82F6);
    for (int i = 0; i < count; i++) {
      final angle = _rng.nextDouble() * 2 * pi;
      final spd = speed * (0.5 + _rng.nextDouble());
      particles.add(Particle(
        position: position,
        velocity: Offset(cos(angle) * spd, sin(angle) * spd),
        size: size * (0.5 + _rng.nextDouble()),
        life: life * (0.5 + _rng.nextDouble()),
        maxLife: life,
        color: c,
      ));
    }
  }

  void update(double dt) {
    for (final p in particles) {
      p.update(dt);
    }
    particles.removeWhere((p) => p.isDead);
  }

  void render(Canvas canvas) {
    for (final p in particles) {
      p.render(canvas);
    }
  }

  void clear() => particles.clear();
}
