import 'dart:math';
import 'dart:ui';

import 'package:flame/components.dart';

import 'config.dart';
import 'creature_art.dart';
import 'effects.dart';
import 'game.dart';

class Enemy extends PositionComponent with HasGameReference<AbyssalGame> {
  final EnemyKind kind;
  final EnemySpec spec;
  late double hp;
  double travelled;
  double revealTimer = 0;
  bool _sighted = false;
  double _t = 0; // animation clock
  Vector2 _dir = Vector2(1, 0);

  Enemy(this.kind, {this.travelled = 0})
    : spec = enemySpecs[kind]!,
      super(anchor: Anchor.center, priority: 5) {
    hp = spec.hp;
  }

  bool get revealed => revealTimer > 0;
  bool get dead => hp <= 0;

  /// 0 = invisible, 1 = fully lit by sonar.
  double get visibility => (revealTimer / 0.6).clamp(0.0, 1.0);

  /// Sonar reveal, shortened by camouflage and lengthened by glow ink.
  void reveal(double seconds) {
    final s = seconds * spec.revealFactor * game.mods.reveal;
    revealTimer = max(revealTimer, s);
    _sight();
  }

  void _sight() {
    if (_sighted) return;
    _sighted = true;
    game.sighted(kind);
  }

  void hit(double dmg) {
    if (dead) return;
    hp -= dmg;
    _sight();
    revealTimer = max(
      revealTimer,
      0.5,
    ); // getting shot makes you flinch into view
    if (dead) {
      game.killed(this);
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
    position = game.path.positionAt(travelled);
  }

  @override
  void update(double dt) {
    _t += dt;
    if (revealTimer > 0) revealTimer -= dt;
    travelled += spec.speed * dt * (game.agitated ? agitatedSpeedBoost : 1);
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
    CreatureArt.paint(canvas, kind, _t, v);
    canvas.restore();
    if (v > 0 && hp < spec.hp) _healthBar(canvas, v);
  }

  Paint _p(Color c, double a) =>
      Paint()..color = c.withValues(alpha: a.clamp(0, 1));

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
