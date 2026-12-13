import 'dart:math';
import 'dart:ui';

import 'package:flame/components.dart';

import 'config.dart';
import 'effects.dart';
import 'game.dart';

class Enemy extends PositionComponent with HasGameReference<AbyssalGame> {
  final EnemyKind kind;
  final EnemySpec spec;
  late double hp;
  double travelled = 0;
  double revealTimer = 0;
  double _t = 0; // animation clock
  Vector2 _dir = Vector2(1, 0);

  Enemy(this.kind)
    : spec = enemySpecs[kind]!,
      super(anchor: Anchor.center, priority: 5) {
    hp = spec.hp;
  }

  bool get revealed => revealTimer > 0;
  bool get dead => hp <= 0;

  /// 0 = invisible, 1 = fully lit by sonar.
  double get visibility => (revealTimer / 0.6).clamp(0.0, 1.0);

  void reveal(double seconds) => revealTimer = max(revealTimer, seconds);

  void hit(double dmg) {
    if (dead) return;
    hp -= dmg;
    reveal(0.5); // getting shot makes you flinch into view
    if (dead) {
      game.earn(spec.reward);
      game.world.add(
        Splash(
          position.clone(),
          const Color(0xFF9EF0FF),
          size: spec.radius * 2.5,
        ),
      );
      removeFromParent();
    }
  }

  @override
  Future<void> onLoad() async {
    _t = game.rng.nextDouble() * 10;
    position = game.path.positionAt(0);
  }

  @override
  void update(double dt) {
    _t += dt;
    if (revealTimer > 0) revealTimer -= dt;
    travelled += spec.speed * dt;
    if (travelled >= game.path.length) {
      game.leak(this);
      removeFromParent();
      return;
    }
    position = game.path.positionAt(travelled);
    _dir = game.path.directionAt(travelled);
  }

  @override
  void render(Canvas canvas) {
    final v = visibility;
    canvas.save();
    canvas.rotate(atan2(_dir.y, _dir.x));
    switch (kind) {
      case EnemyKind.angler:
        _angler(canvas, v);
      case EnemyKind.eel:
        _eel(canvas, v);
      case EnemyKind.isopod:
        _isopod(canvas, v);
      case EnemyKind.leviathan:
        _leviathan(canvas, v);
    }
    canvas.restore();
    if (v > 0 && hp < spec.hp) _healthBar(canvas, v);
  }

  Paint _p(Color c, double a) =>
      Paint()..color = c.withValues(alpha: a.clamp(0, 1));

  void _angler(Canvas c, double v) {
    final r = spec.radius;
    // The lure is always faintly visible: little lights in the dark.
    final lure = Offset(r * 1.6, -r * 0.9 + sin(_t * 4) * 2);
    final glow = 0.35 + 0.15 * sin(_t * 5);
    c.drawCircle(
      lure,
      5,
      _p(const Color(0xFFB6FF6B), glow * 0.4)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4),
    );
    c.drawCircle(lure, 1.8, _p(const Color(0xFFE8FFB0), max(glow, v)));
    if (v <= 0) return;
    final body = _p(const Color(0xFF3B4A6B), v);
    c.drawLine(
      Offset(r * 0.4, -r * 0.4),
      lure,
      _p(const Color(0xFF7A8BB0), v)..strokeWidth = 1,
    );
    c.drawOval(
      Rect.fromCenter(center: Offset.zero, width: r * 2.4, height: r * 1.8),
      body,
    );
    final tail = Path()
      ..moveTo(-r * 1.1, 0)
      ..lineTo(-r * 1.9, -r * 0.7 + sin(_t * 8) * 2)
      ..lineTo(-r * 1.9, r * 0.7 + sin(_t * 8) * 2)
      ..close();
    c.drawPath(tail, body);
    // Jaw full of teeth.
    for (var i = -2; i <= 2; i++) {
      c.drawLine(
        Offset(r * 0.9, i * 2.5),
        Offset(r * 1.25, i * 2.5 + 1),
        _p(const Color(0xFFEFEFEF), v)..strokeWidth = 1,
      );
    }
    c.drawCircle(Offset(r * 0.4, -r * 0.35), 2, _p(const Color(0xFFFFFFFF), v));
  }

  void _eel(Canvas c, double v) {
    if (v <= 0) return;
    final path = Path();
    const segs = 10;
    for (var i = 0; i <= segs; i++) {
      final x = spec.radius - i * 3.2;
      final y = sin(_t * 12 - i * 0.8) * (1 + i * 0.45);
      i == 0 ? path.moveTo(x, y) : path.lineTo(x, y);
    }
    c.drawPath(
      path,
      _p(const Color(0xFF5FD3A6), v)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4
        ..strokeCap = StrokeCap.round,
    );
    c.drawCircle(Offset(spec.radius, -1), 1.5, _p(const Color(0xFFFF4040), v));
  }

  void _isopod(Canvas c, double v) {
    if (v <= 0) return;
    final r = spec.radius;
    final shell = _p(const Color(0xFF8C7A6B), v);
    final edge = _p(const Color(0xFF3A2F28), v)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;
    final rect = Rect.fromCenter(
      center: Offset.zero,
      width: r * 2.4,
      height: r * 1.7,
    );
    c.drawOval(rect, shell);
    c.drawOval(rect, edge);
    for (var i = -2; i <= 2; i++) {
      c.drawLine(
        Offset(i * r * 0.35, -r * 0.8),
        Offset(i * r * 0.35, r * 0.8),
        edge,
      );
    }
    // Legs scuttling.
    for (var i = -2; i <= 2; i++) {
      final wiggle = sin(_t * 14 + i) * 2;
      c.drawLine(
        Offset(i * r * 0.35, r * 0.8),
        Offset(i * r * 0.35 + wiggle, r * 1.15),
        edge,
      );
      c.drawLine(
        Offset(i * r * 0.35, -r * 0.8),
        Offset(i * r * 0.35 - wiggle, -r * 1.15),
        edge,
      );
    }
  }

  void _leviathan(Canvas c, double v) {
    final r = spec.radius;
    // The silhouette is always faintly there. You *know* it's coming.
    final a = max(0.13, v);
    final body = _p(const Color(0xFF1C2B3A), a);
    const segs = 9;
    for (var i = segs; i >= 0; i--) {
      final x = -i * r * 0.55;
      final y = sin(_t * 1.6 - i * 0.6) * (i * 1.6);
      final rad = r * (1 - i / (segs + 3));
      c.drawCircle(Offset(x, y), rad, body);
    }
    // Jaw.
    final jaw = Path()
      ..moveTo(r * 0.6, -r * 0.6)
      ..lineTo(r * 1.6, -r * 0.15 - sin(_t * 2).abs() * 6)
      ..lineTo(r * 0.8, 0)
      ..lineTo(r * 1.6, r * 0.15 + sin(_t * 2).abs() * 6)
      ..lineTo(r * 0.6, r * 0.6)
      ..close();
    c.drawPath(jaw, body);
    // Eyes glow even in the dark.
    final eye = _p(const Color(0xFFFF3B3B), max(0.55, v))
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2);
    c.drawCircle(Offset(r * 0.5, -r * 0.45), 3.5, eye);
    c.drawCircle(Offset(r * 0.5, r * 0.45), 3.5, eye);
    if (v > 0) {
      final rim = _p(const Color(0xFF4DFFE1), v * 0.6)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2;
      for (var i = segs; i >= 0; i -= 2) {
        final x = -i * r * 0.55;
        final y = sin(_t * 1.6 - i * 0.6) * (i * 1.6);
        c.drawCircle(Offset(x, y), r * (1 - i / (segs + 3)), rim);
      }
    }
  }

  void _healthBar(Canvas c, double v) {
    final w = spec.radius * 2.2;
    final top = -spec.radius - 10;
    c.drawRect(
      Rect.fromLTWH(-w / 2, top, w, 3),
      _p(const Color(0xFF330000), v),
    );
    c.drawRect(
      Rect.fromLTWH(-w / 2, top, w * (hp / spec.hp), 3),
      _p(const Color(0xFF6BFF8E), v),
    );
  }
}
