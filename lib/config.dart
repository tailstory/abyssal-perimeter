// All the tuning knobs live here. Tweak numbers, hot-reload, have fun.
import 'dart:ui';

import 'package:flame/components.dart';

/// The playfield is always 960x540 "world units"; the camera scales it to fit.
const double worldW = 960;
const double worldH = 540;

const int startMoney = 200;
const int startLives = 20;

/// Width of the trench the creatures swim along.
const double pathWidth = 44;

/// The route through the abyss. Enemies enter off-screen left, exit right.
final List<Vector2> pathPoints = [
  Vector2(-40, 110),
  Vector2(200, 110),
  Vector2(200, 420),
  Vector2(470, 420),
  Vector2(470, 140),
  Vector2(750, 140),
  Vector2(750, 390),
  Vector2(1000, 390),
];

// ---------------------------------------------------------------- towers

enum TowerKind { buoy, harpoon, depthCharge }

class TowerSpec {
  final String name;
  final String blurb;
  final int cost;
  final double range;
  final double cooldown; // seconds between shots / pings
  final double damage;
  final double splash; // 0 = single target
  final Color color;

  const TowerSpec({
    required this.name,
    required this.blurb,
    required this.cost,
    required this.range,
    required this.cooldown,
    required this.damage,
    this.splash = 0,
    required this.color,
  });
}

const towerSpecs = <TowerKind, TowerSpec>{
  TowerKind.buoy: TowerSpec(
    name: 'Sonar Buoy',
    blurb: 'Pings reveal hidden creatures',
    cost: 40,
    range: 150, // ping radius
    cooldown: 2.2,
    damage: 0,
    color: Color(0xFF4DFFE1),
  ),
  TowerKind.harpoon: TowerSpec(
    name: 'Harpoon',
    blurb: 'Fast, single target. Needs sonar',
    cost: 60,
    range: 125,
    cooldown: 0.55,
    damage: 11,
    color: Color(0xFFFFC857),
  ),
  TowerKind.depthCharge: TowerSpec(
    name: 'Depth Charge',
    blurb: 'Slow splash. Blast hits hidden ones too',
    cost: 100,
    range: 110,
    cooldown: 1.9,
    damage: 28,
    splash: 60,
    color: Color(0xFFFF6B6B),
  ),
};

/// How long one sonar ping keeps a creature visible.
const double revealSeconds = 2.6;

/// The big manual "PING" button.
const double globalPingCooldown = 18;
const double globalPingReveal = 1.6;

// ---------------------------------------------------------------- enemies

enum EnemyKind { angler, eel, isopod, leviathan }

class EnemySpec {
  final double hp;
  final double speed; // world units per second
  final int reward;
  final int livesCost;
  final double radius;

  const EnemySpec(
    this.hp,
    this.speed,
    this.reward,
    this.livesCost,
    this.radius,
  );
}

const enemySpecs = <EnemyKind, EnemySpec>{
  EnemyKind.angler: EnemySpec(40, 55, 6, 1, 11),
  EnemyKind.eel: EnemySpec(24, 95, 5, 1, 9),
  EnemyKind.isopod: EnemySpec(130, 34, 12, 2, 13),
  EnemyKind.leviathan: EnemySpec(1600, 21, 200, 20, 34),
};

// ---------------------------------------------------------------- waves

/// One entry = spawn [count] of [kind], one every [gap] seconds,
/// starting [delay] seconds into the wave.
class SpawnGroup {
  final EnemyKind kind;
  final int count;
  final double gap;
  final double delay;
  const SpawnGroup(this.kind, this.count, {this.gap = 1.0, this.delay = 0});
}

const waves = <List<SpawnGroup>>[
  // 1: a few lights in the dark
  [SpawnGroup(EnemyKind.angler, 8, gap: 1.4)],
  // 2: something fast
  [
    SpawnGroup(EnemyKind.eel, 10, gap: 0.8),
    SpawnGroup(EnemyKind.angler, 5, gap: 1.2, delay: 6),
  ],
  // 3: armour
  [
    SpawnGroup(EnemyKind.isopod, 6, gap: 2.0),
    SpawnGroup(EnemyKind.angler, 10, gap: 0.9, delay: 3),
  ],
  // 4: swarm
  [
    SpawnGroup(EnemyKind.eel, 18, gap: 0.5),
    SpawnGroup(EnemyKind.isopod, 8, gap: 1.6, delay: 4),
  ],
  // 5: everything
  [
    SpawnGroup(EnemyKind.angler, 15, gap: 0.6),
    SpawnGroup(EnemyKind.eel, 15, gap: 0.5, delay: 5),
    SpawnGroup(EnemyKind.isopod, 10, gap: 1.2, delay: 8),
  ],
  // 6: THE LEVIATHAN
  [
    SpawnGroup(EnemyKind.eel, 10, gap: 0.6),
    SpawnGroup(EnemyKind.leviathan, 1, delay: 4),
    SpawnGroup(EnemyKind.isopod, 6, gap: 2.0, delay: 8),
  ],
];
