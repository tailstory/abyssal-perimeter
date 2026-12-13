import 'dart:math';
import 'dart:ui';

import 'package:flame/components.dart';

import 'config.dart';
import 'enemy.dart';
import 'game.dart';

/// Draws a circle outline as a polyline. Large stroked circles render as
/// filled boxes under some GL drivers (software GL, Xvfb); lines never do.
void strokeRing(Canvas canvas, Offset c, double r, Paint paint) {
  if (r <= 0) return;
  final n = (r / 4).clamp(24, 160).round();
  final pts = [
    for (var i = 0; i <= n; i++)
      c + Offset(cos(i * 2 * pi / n) * r, sin(i * 2 * pi / n) * r),
  ];
  canvas.drawPoints(PointMode.polygon, pts, paint..strokeCap = StrokeCap.round);
}

/// An expanding sonar ring. Any creature it passes over is revealed.
class SonarRing extends PositionComponent with HasGameReference<AbyssalGame> {
  final double maxRadius;
  final double speed;
  final double reveal;
  final Color color;
  double radius = 0;
  final Set<Enemy> _seen = {};

  SonarRing(
    Vector2 pos,
    this.maxRadius, {
    this.speed = 260,
    required this.reveal,
    required this.color,
  }) : super(position: pos, priority: 2);

  @override
  void update(double dt) {
    radius += speed * dt;
    for (final e in game.enemies) {
      if (_seen.contains(e)) continue;
      if (e.position.distanceTo(position) <= radius + e.spec.radius) {
        e.reveal(reveal);
        _seen.add(e);
      }
    }
    if (radius >= maxRadius) removeFromParent();
  }

  @override
  void render(Canvas canvas) {
    final fade = 1 - radius / maxRadius;
    strokeRing(
      canvas,
      Offset.zero,
      radius,
      Paint()
        ..strokeWidth = 2.5
        ..color = color.withValues(alpha: 0.55 * fade),
    );
    strokeRing(
      canvas,
      Offset.zero,
      radius * 0.85,
      Paint()
        ..strokeWidth = 1
        ..color = color.withValues(alpha: 0.2 * fade),
    );
  }
}

/// A quick expanding flash for builds, kills and explosions.
class Splash extends PositionComponent {
  final Color color;
  final double maxSize;
  double _t = 0;
  static const _life = 0.45;

  Splash(Vector2 pos, this.color, {double size = 30})
    : maxSize = size,
      super(position: pos, priority: 6);

  @override
  void update(double dt) {
    _t += dt;
    if (_t >= _life) removeFromParent();
  }

  @override
  void render(Canvas canvas) {
    final k = _t / _life;
    canvas.drawCircle(
      Offset.zero,
      maxSize * (0.3 + 0.7 * k),
      Paint()
        ..color = color.withValues(alpha: 0.5 * (1 - k))
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6),
    );
  }
}

class Harpoon extends PositionComponent with HasGameReference<AbyssalGame> {
  final Enemy target;
  final double damage;
  Vector2 _last;
  Vector2 _dir = Vector2(1, 0);
  static const speed = 520.0;

  Harpoon(Vector2 pos, this.target, this.damage)
    : _last = target.position.clone(),
      super(position: pos, priority: 4);

  @override
  void update(double dt) {
    if (target.isMounted && !target.dead) _last = target.position.clone();
    final to = _last - position;
    final step = speed * dt;
    if (to.length <= step + 4) {
      if (target.isMounted && !target.dead) target.hit(damage);
      removeFromParent();
      return;
    }
    _dir = to.normalized();
    position += _dir * step;
  }

  @override
  void render(Canvas canvas) {
    canvas.drawLine(
      Offset.zero,
      Offset(-_dir.x * 10, -_dir.y * 10),
      Paint()
        ..color = const Color(0xFFFFE6A8)
        ..strokeWidth = 2,
    );
  }
}

class DepthCharge extends PositionComponent with HasGameReference<AbyssalGame> {
  final Vector2 from;
  final Vector2 to;
  final double damage;
  final double splash;
  double _t = 0;
  late final double _dur;

  DepthCharge(this.from, this.to, this.damage, this.splash)
    : super(position: from.clone(), priority: 4) {
    _dur = max(0.25, from.distanceTo(to) / 260);
  }

  @override
  void update(double dt) {
    _t += dt;
    final k = (_t / _dur).clamp(0.0, 1.0);
    position = from + (to - from) * k;
    if (k >= 1) {
      // The blast doesn't care whether you can see them.
      for (final e in game.enemies.toList()) {
        if (e.position.distanceTo(to) <= splash + e.spec.radius) e.hit(damage);
      }
      game.world.add(Splash(to.clone(), const Color(0xFFFF8F6B), size: splash));
      removeFromParent();
    }
  }

  @override
  void render(Canvas canvas) {
    final wobble = sin(_t * 30) * 1.5;
    canvas.drawCircle(
      Offset(wobble, 0),
      4.5,
      Paint()..color = const Color(0xFFFF6B6B),
    );
    canvas.drawCircle(
      Offset(wobble, 0),
      2,
      Paint()..color = const Color(0xFFFFE0D0),
    );
  }
}

/// Drifting specks so the water feels alive.
class MarineSnow extends Component with HasGameReference<AbyssalGame> {
  final List<Vector3> _flakes = []; // x, y, size
  final _paint = Paint()..color = const Color(0x33BFE8FF);

  MarineSnow() : super(priority: 8);

  @override
  Future<void> onLoad() async {
    for (var i = 0; i < 90; i++) {
      _flakes.add(
        Vector3(
          game.rng.nextDouble() * worldW,
          game.rng.nextDouble() * worldH,
          0.5 + game.rng.nextDouble() * 1.4,
        ),
      );
    }
  }

  @override
  void update(double dt) {
    for (final f in _flakes) {
      f.y += (6 + f.z * 6) * dt;
      f.x += sin(f.y * 0.03) * 4 * dt;
      if (f.y > worldH) {
        f.y = -2;
        f.x = game.rng.nextDouble() * worldW;
      }
    }
  }

  @override
  void render(Canvas canvas) {
    for (final f in _flakes) {
      canvas.drawCircle(Offset(f.x, f.y), f.z, _paint);
    }
  }
}
