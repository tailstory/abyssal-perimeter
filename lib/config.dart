// All the tuning knobs live here. Tweak numbers, hot-reload, have fun.
import 'dart:ui';

/// The playfield is always 960x540 "world units"; the camera scales it to fit.
const double worldW = 960;
const double worldH = 540;

const int startMoney = 200;
const int startLives = 20;

/// Width of the trench the creatures swim along.
const double pathWidth = 44;

/// Buildable band of the playfield (the HUD covers the rest).
const double buildTop = 48;
const double buildBottom = worldH - 80;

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

/// Share of a tower's cost returned when it is sold.
const double sellRefund = 0.75;

/// How long one sonar ping keeps a creature visible.
const double revealSeconds = 2.6;

/// Breathing room before a wave that starts by itself.
const double autoWaveDelay = 5;

/// The big manual "PING" button.
const double globalPingCooldown = 18;
const double globalPingReveal = 1.6;

// ---------------------------------------------------------------- enemies

enum EnemyKind { angler, eel, isopod, cuttlefish, shoal, fry, leviathan }

class EnemySpec {
  final double hp;
  final double speed; // world units per second
  final int reward;
  final int livesCost;
  final double radius;

  /// Threat points this creature costs when building a wave.
  final double threat;

  /// Multiplier on how long sonar keeps it visible (cuttlefish < 1).
  final double revealFactor;

  const EnemySpec(
    this.hp,
    this.speed,
    this.reward,
    this.livesCost,
    this.radius, {
    this.threat = 1,
    this.revealFactor = 1,
  });
}

const enemySpecs = <EnemyKind, EnemySpec>{
  EnemyKind.angler: EnemySpec(40, 55, 6, 1, 11, threat: 1),
  EnemyKind.eel: EnemySpec(24, 95, 5, 1, 9, threat: 0.8),
  EnemyKind.isopod: EnemySpec(130, 34, 12, 2, 13, threat: 2.5),
  EnemyKind.cuttlefish: EnemySpec(
    60,
    62,
    9,
    1,
    11,
    threat: 1.8,
    revealFactor: 0.45,
  ),
  EnemyKind.shoal: EnemySpec(70, 45, 6, 1, 14, threat: 2.2),
  EnemyKind.fry: EnemySpec(10, 80, 1, 1, 5, threat: 0.3),
  EnemyKind.leviathan: EnemySpec(1600, 21, 200, 20, 34, threat: 40),
};

/// A shoal bursts into this many fry when killed.
const int shoalFry = 4;

// ---------------------------------------------------------------- zones

class Zone {
  final String name;
  final List<EnemyKind> roster;
  final Color top; // background tint at the surface side
  final Color bottom;
  const Zone(this.name, this.roster, this.top, this.bottom);
}

const zones = <Zone>[
  Zone(
    'Twilight Zone',
    [EnemyKind.angler, EnemyKind.eel],
    Color(0xFF0E2E48),
    Color(0xFF02070D),
  ),
  Zone(
    'Midnight Zone',
    [EnemyKind.angler, EnemyKind.eel, EnemyKind.isopod, EnemyKind.cuttlefish],
    Color(0xFF0A1C33),
    Color(0xFF010408),
  ),
  Zone(
    'Abyssal Zone',
    [EnemyKind.eel, EnemyKind.isopod, EnemyKind.cuttlefish, EnemyKind.shoal],
    Color(0xFF120F2A),
    Color(0xFF010205),
  ),
  Zone(
    'Hadal Zone',
    [
      EnemyKind.angler,
      EnemyKind.eel,
      EnemyKind.isopod,
      EnemyKind.cuttlefish,
      EnemyKind.shoal,
    ],
    Color(0xFF1E0A14),
    Color(0xFF000000),
  ),
];

const int wavesPerZone = 3;
int get totalWaves => zones.length * wavesPerZone;

/// Threat budget for wave number [n] (1-based across the whole run).
double waveBudget(int n) => 7 + n * 3.2 + n * n * 0.25;

// ---------------------------------------------------------------- noise

const double noisePerBuoyPing = 2.5;
const double noisePerGlobalPing = 25;
const double noiseDecayPerSecond = 3;
const double noiseAgitated = 40; // creatures speed up
const double noiseHeard = 75; // an extra pack is drawn in
const double agitatedSpeedBoost = 1.2;

// ---------------------------------------------------------------- salvage

/// Stacking upgrades collected from salvage during a run.
class Mods {
  double pingRadius = 1;
  double pingCooldown = 1;
  double harpoonDamage = 1;
  double harpoonRate = 1;
  double chargeSplash = 1;
  double chargeDamage = 1;
  double noise = 1;
  double reveal = 1;
  double interest = 0; // fraction of banked credits paid after each wave
}

/// One salvage card offered between waves.
class Salvage {
  final String id;
  final String name;
  final String blurb;
  final void Function(Mods mods, Payout pay) apply;
  final bool repeatable;

  const Salvage(
    this.id,
    this.name,
    this.blurb,
    this.apply, {
    this.repeatable = true,
  });
}

/// Immediate rewards a card can grant.
class Payout {
  int credits = 0;
  int lives = 0;
}

final salvagePool = <Salvage>[
  Salvage('credits', 'Wreck salvage', '+90 credits', (m, p) => p.credits += 90),
  Salvage('repair', 'Hull patch', '+5 lives', (m, p) => p.lives += 5),
  Salvage(
    'whale',
    'Whale song',
    'Buoy pings reach 25% further',
    (m, p) => m.pingRadius *= 1.25,
  ),
  Salvage(
    'rapid',
    'Rapid sonar',
    'Buoys ping 20% faster',
    (m, p) => m.pingCooldown *= 0.8,
  ),
  Salvage(
    'barbs',
    'Barbed harpoons',
    'Harpoons deal 30% more damage',
    (m, p) => m.harpoonDamage *= 1.3,
  ),
  Salvage(
    'winch',
    'Greased winch',
    'Harpoons fire 20% faster',
    (m, p) => m.harpoonRate *= 0.8,
  ),
  Salvage(
    'payload',
    'Heavier payload',
    'Depth charges: +25% blast radius',
    (m, p) => m.chargeSplash *= 1.25,
  ),
  Salvage(
    'shaped',
    'Shaped charges',
    'Depth charges deal 30% more damage',
    (m, p) => m.chargeDamage *= 1.3,
  ),
  Salvage(
    'quiet',
    'Quiet hull',
    'Pings make 30% less noise',
    (m, p) => m.noise *= 0.7,
  ),
  Salvage(
    'ink',
    'Glow ink',
    'Revealed creatures stay lit 30% longer',
    (m, p) => m.reveal *= 1.3,
  ),
  Salvage(
    'interest',
    'Deep-sea bank',
    'Earn 10% interest on credits each wave',
    (m, p) => m.interest += 0.10,
    repeatable: false,
  ),
];
