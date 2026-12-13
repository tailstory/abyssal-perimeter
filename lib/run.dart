import 'dart:math';

import 'package:flame/components.dart';

import 'config.dart';

/// Everything that's random about a run comes from one seed.
class Run {
  final int seed;
  final Random rng;
  final mods = Mods();
  final Set<String> taken = {};

  Run(this.seed) : rng = Random(seed);

  /// Three distinct cards, skipping one-off cards already taken.
  List<Salvage> offer() {
    final pool =
        salvagePool.where((s) => s.repeatable || !taken.contains(s.id)).toList()
          ..shuffle(rng);
    return pool.take(3).toList();
  }

  /// A trench that only moves right, with horizontal and vertical legs.
  List<Vector2> trench() {
    const minY = 90.0, maxY = 430.0;
    final turns = 3 + rng.nextInt(3); // 3..5 vertical legs
    final span = (880 - 130) / turns;
    var y = minY + rng.nextDouble() * (maxY - minY);
    final pts = [Vector2(-40, y)];
    for (var i = 0; i < turns; i++) {
      final x = 130 + span * i + rng.nextDouble() * (span - 80);
      double ny;
      do {
        ny = minY + rng.nextDouble() * (maxY - minY);
      } while ((ny - y).abs() < 120);
      pts
        ..add(Vector2(x, y))
        ..add(Vector2(x, ny));
      y = ny;
    }
    pts.add(Vector2(worldW + 40, y));
    return pts;
  }

  /// Spawn list for wave [n] (1-based across the run): (kind, seconds in).
  List<(EnemyKind, double)> wave(int n) {
    final zone = zones[(n - 1) ~/ wavesPerZone];
    final out = <(EnemyKind, double)>[];
    var budget = waveBudget(n);
    var t = 0.0;
    final last = n == totalWaves;
    if (last) {
      out.add((EnemyKind.leviathan, 4));
      budget *= 0.6;
    }
    // Waves come in packs of one kind, which reads better than pure noise.
    while (budget > 0.5) {
      final kind = zone.roster[rng.nextInt(zone.roster.length)];
      final spec = enemySpecs[kind]!;
      final pack = 2 + rng.nextInt(5);
      final gap = 0.35 + 18 / spec.speed * (0.5 + rng.nextDouble() * 0.5);
      for (var i = 0; i < pack && budget > 0; i++) {
        out.add((kind, t));
        t += gap;
        budget -= spec.threat;
      }
      t += 1.5;
    }
    out.sort((a, b) => a.$2.compareTo(b.$2));
    return out;
  }
}
