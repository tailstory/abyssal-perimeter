import 'dart:math';
import 'dart:ui';

import 'package:flame/components.dart';

import 'config.dart';
import 'effects.dart';
import 'enemy.dart';
import 'game.dart';

class Tower extends PositionComponent with HasGameReference<AbyssalGame> {
  final TowerKind kind;
  final TowerSpec spec;
  double _cooldown = 0;
  double _aim = 0;
  double _t = 0;

  Tower(this.kind, Vector2 pos)
    : spec = towerSpecs[kind]!,
      super(position: pos, anchor: Anchor.center, priority: 3);

  /// How far it pings or shoots, salvage included.
  double get reach =>
      kind == TowerKind.buoy ? spec.range * game.mods.pingRadius : spec.range;

  int get resale => (spec.cost * sellRefund).floor();

  /// The revealed enemy in range that is furthest along the trench.
  Enemy? _target() {
    Enemy? best;
    for (final e in game.enemies) {
      if (!e.revealed || e.dead) continue;
      if (e.position.distanceTo(position) > reach) continue;
      if (best == null || e.travelled > best.travelled) best = e;
    }
    return best;
  }

  @override
  void update(double dt) {
    _t += dt;
    _cooldown -= dt;
    if (_cooldown > 0) return;

    if (kind == TowerKind.buoy) {
      game.world.add(
        SonarRing(
          position.clone(),
          reach,
          reveal: revealSeconds,
          color: spec.color,
        ),
      );
      game.makeNoise(noisePerBuoyPing);
      _cooldown = spec.cooldown * game.mods.pingCooldown;
      return;
    }

    final target = _target();
    if (target == null) return;
    final d = target.position - position;
    _aim = atan2(d.y, d.x);
    if (kind == TowerKind.harpoon) {
      game.world.add(
        Harpoon(
          position.clone(),
          target,
          spec.damage * game.mods.harpoonDamage,
        ),
      );
      _cooldown = spec.cooldown * game.mods.harpoonRate;
    } else {
      // Lead the target a little so the charge lands where it'll be.
      final lead = game.path.positionAt(
        target.travelled + target.spec.speed * 0.5,
      );
      game.world.add(
        DepthCharge(
          position.clone(),
          lead,
          spec.damage * game.mods.chargeDamage,
          spec.splash * game.mods.chargeSplash,
        ),
      );
      _cooldown = spec.cooldown;
    }
  }

  @override
  void render(Canvas canvas) {
    final c = spec.color;
    if (game.state.inspected == this) {
      canvas.drawCircle(
        Offset.zero,
        reach,
        Paint()..color = c.withValues(alpha: 0.07),
      );
      strokeRing(
        canvas,
        Offset.zero,
        reach,
        Paint()
          ..strokeWidth = 2
          ..color = c.withValues(alpha: 0.7),
      );
    }
    // Soft light pool so the player can see their own stuff.
    canvas.drawCircle(
      Offset.zero,
      22,
      Paint()
        ..color = c.withValues(alpha: 0.10)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 10),
    );
    final base = Paint()..color = const Color(0xFF1A2633);
    final rim = Paint()
      ..color = c
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;

    switch (kind) {
      case TowerKind.buoy:
        canvas.drawCircle(Offset.zero, 11, base);
        canvas.drawCircle(Offset.zero, 11, rim);
        final blink = (sin(_t * 6) > 0.7) ? 1.0 : 0.35;
        canvas.drawCircle(
          Offset.zero,
          3.5,
          Paint()..color = c.withValues(alpha: blink),
        );
      case TowerKind.harpoon:
        canvas.drawCircle(Offset.zero, 12, base);
        canvas.drawCircle(Offset.zero, 12, rim);
        canvas.save();
        canvas.rotate(_aim);
        canvas.drawRect(
          const Rect.fromLTWH(0, -2.5, 18, 5),
          Paint()..color = c,
        );
        canvas.restore();
      case TowerKind.depthCharge:
        final r = Rect.fromCenter(center: Offset.zero, width: 26, height: 26);
        canvas.drawRRect(
          RRect.fromRectAndRadius(r, const Radius.circular(5)),
          base,
        );
        canvas.drawRRect(
          RRect.fromRectAndRadius(r, const Radius.circular(5)),
          rim,
        );
        canvas.drawCircle(
          Offset.zero,
          6,
          Paint()..color = c.withValues(alpha: 0.8),
        );
    }
  }
}
