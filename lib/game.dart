import 'dart:math';

import 'package:flame/components.dart';
import 'package:flame/events.dart';
import 'package:flame/game.dart';
import 'package:material_ui/material_ui.dart';

import 'codex.dart';
import 'config.dart';
import 'effects.dart';
import 'enemy.dart';
import 'path.dart';
import 'run.dart';
import 'settings.dart';
import 'tower.dart';

/// Everything the Flutter HUD needs to show. The HUD rebuilds on notify.
class GameState extends ChangeNotifier {
  int money = startMoney;
  int lives = startLives;
  int wave = 0; // waves started so far, across the whole run
  bool waveActive = false;
  TowerKind? selected = TowerKind.buoy;
  Tower? inspected; // a built tower the player tapped
  int speed = 1; // 1 or 2
  double pingCooldown = 0;
  double noise = 0;
  double autoWaveIn = 0; // counts down while a wave is set to start itself
  List<Salvage>? offers; // non-null while a salvage pick is pending
  String? toast;

  /// Zone of the current wave, or of the next one between waves.
  int get zoneIndex =>
      min(zones.length - 1, (waveActive ? wave - 1 : wave) ~/ wavesPerZone);
  Zone get zone => zones[zoneIndex];
  int get waveInZone =>
      (waveActive ? wave - 1 : wave) % wavesPerZone + (waveActive ? 1 : 0);

  void changed() => notifyListeners();
}

class AbyssalGame extends FlameGame {
  AbyssalGame({this.fixedSeed, Codex? codex, Settings? settings})
    : codex = codex ?? Codex(),
      settings = settings ?? Settings(),
      super(
        camera: CameraComponent.withFixedResolution(
          width: worldW,
          height: worldH,
        ),
      );

  /// Set to replay a specific run (tests, daily seeds). Null = random.
  final int? fixedSeed;

  /// Bestiary and records, persisted across runs.
  final Codex codex;

  final Settings settings;

  final state = GameState();
  final rng = Random(); // cosmetic randomness only
  late Run run;
  late TrenchPath path;
  int? _chosenSeed; // set when the dive asked for a seed (daily dive)

  final List<(EnemyKind, double)> _pending = [];
  double _waveClock = 0;
  int _alive = 0; // spawned and not yet dead or leaked
  bool _heard = false; // the "heard you" pack already came this wave
  int _lastShownCooldown = 0;
  int _lastShownNoise = 0;
  int _lastShownAutoWave = 0;
  double _toastTimer = 0;

  @override
  Color backgroundColor() => const Color(0xFF01040A);

  @override
  Future<void> onLoad() async {
    camera.viewfinder.anchor = Anchor.topLeft;
    _newRun();
    world.add(Abyss());
    world.add(MarineSnow());
  }

  Iterable<Enemy> get enemies => world.children.whereType<Enemy>();
  Iterable<Tower> get towers => world.children.whereType<Tower>();
  Mods get mods => run.mods;

  void _newRun([int? seed]) {
    run = Run(seed ?? fixedSeed ?? Random().nextInt(1 << 31));
    path = TrenchPath(run.trench());
  }

  // ------------------------------------------------------------ actions

  void select(TowerKind kind) {
    state.selected = state.selected == kind ? null : kind;
    state.changed();
    if (state.selected != null) _toast(towerSpecs[kind]!.blurb);
  }

  void toggleSpeed() {
    state.speed = state.speed == 1 ? 2 : 1;
    state.changed();
  }

  /// A tap on the sea floor: look at the tower there, or build one.
  void tapAt(Vector2 p) {
    if (state.offers != null) return;
    Tower? nearest;
    for (final t in towers) {
      final d = t.position.distanceTo(p);
      if (d > 24) continue;
      if (nearest == null || d < nearest.position.distanceTo(p)) nearest = t;
    }
    if (nearest != null) return inspect(nearest);
    // The first tap elsewhere only closes the tower panel.
    if (state.inspected != null) return inspect(null);
    tryPlace(p);
  }

  void inspect(Tower? tower) {
    state.inspected = state.inspected == tower ? null : tower;
    state.changed();
  }

  void sellInspected() {
    final tower = state.inspected;
    if (tower == null) return;
    state.inspected = null;
    tower.removeFromParent();
    world.add(Splash(tower.position.clone(), tower.spec.color));
    settings.buzzBuild();
    earn(tower.resale);
  }

  void tryPlace(Vector2 p) {
    final kind = state.selected;
    if (kind == null || state.offers != null) return;
    final spec = towerSpecs[kind]!;
    if (p.y < buildTop || p.y > buildBottom || p.x < 16 || p.x > worldW - 16) {
      return _toast("Can't build there");
    }
    if (path.distanceTo(p) < pathWidth / 2 + 18) {
      return _toast("That's the trench, they swim there");
    }
    for (final t in towers) {
      if (t.position.distanceTo(p) < 34) return _toast('Too close to another');
    }
    if (state.money < spec.cost) return _toast('Not enough credits');
    state.money -= spec.cost;
    world.add(Tower(kind, p));
    world.add(Splash(p, spec.color));
    settings.buzzBuild();
    state.changed();
  }

  void startWave() {
    if (state.waveActive || state.offers != null) return;
    if (state.wave >= totalWaves) return;
    state.wave++;
    state.waveActive = true;
    state.autoWaveIn = 0;
    _waveClock = 0;
    _heard = false;
    _pending
      ..clear()
      ..addAll(run.wave(state.wave));
    if (state.wave == totalWaves) _toast('Something enormous stirs below...');
    state.changed();
  }

  void globalPing() {
    if (state.pingCooldown > 0) return;
    state.pingCooldown = globalPingCooldown;
    makeNoise(noisePerGlobalPing);
    settings.buzzPing();
    world.add(
      SonarRing(
        Vector2(worldW / 2, worldH / 2),
        620,
        speed: 900,
        reveal: globalPingReveal,
        color: Colors.white,
      ),
    );
    state.changed();
  }

  void makeNoise(double amount) {
    state.noise = min(100, state.noise + amount * mods.noise);
  }

  bool get agitated => state.noise >= noiseAgitated;

  void spawn(EnemyKind kind, {double travelled = 0}) {
    _alive++;
    world.add(Enemy(kind, travelled: travelled));
  }

  /// An enemy became visible for the first time this life.
  void sighted(EnemyKind kind) {
    if (codex.sight(kind)) {
      _toast('New Bestiary entry: ${bestiary[kind]!.name}');
    }
  }

  void killed(Enemy e) {
    _alive--;
    codex.kill(e.kind);
    earn(e.spec.reward);
    if (e.kind == EnemyKind.shoal) {
      for (var i = 0; i < shoalFry; i++) {
        spawn(EnemyKind.fry, travelled: max(0, e.travelled - i * 9));
      }
    }
  }

  void earn(int amount) {
    state.money += amount;
    state.changed();
  }

  void leak(Enemy e) {
    _alive--;
    if (state.lives <= 0) return;
    state.lives = max(0, state.lives - e.spec.livesCost);
    settings.buzzHullLost();
    state.changed();
    if (state.lives <= 0) {
      codex
        ..reachedWave(state.wave - 1)
        ..save();
      pauseEngine();
      overlays.add('lose');
    }
  }

  void pickSalvage(Salvage card) {
    final pay = Payout();
    card.apply(mods, pay);
    run.taken.add(card.id);
    state.money += pay.credits;
    state.lives += pay.lives;
    state.offers = null;
    overlays.remove('salvage');
    if (state.wave % wavesPerZone == 0) {
      _descend(); // towers are gone, so never auto-start here
    } else if (settings.autoWave) {
      state.autoWaveIn = autoWaveDelay;
    }
    state.changed();
  }

  /// New zone: recall towers for a full refund and carve a new trench.
  void _descend() {
    state.inspected = null;
    var refund = 0;
    for (final t in towers.toList()) {
      refund += t.spec.cost;
      t.removeFromParent();
    }
    for (final c in world.children.toList()) {
      if (c is SonarRing || c is Harpoon || c is DepthCharge) {
        c.removeFromParent();
      }
    }
    state.money += refund;
    state.noise = 0;
    path = TrenchPath(run.trench());
    _toast('Descending into the ${state.zone.name}');
  }

  /// Start a fresh run from the menu or an end screen.
  void dive({int? seed}) {
    _chosenSeed = seed;
    _startDive(seed);
  }

  /// From an end screen: the same daily again, or a new random dive.
  void diveAgain() => _startDive(_chosenSeed);

  /// From the pause menu: this same trench from the first wave.
  void restartDive() => _startDive(run.seed);

  void _startDive(int? seed) {
    restart(seed: seed);
    for (final o in ['title', 'bestiary']) {
      overlays.remove(o);
    }
    overlays.add('hud');
  }

  bool get _diving =>
      overlays.isActive('hud') &&
      !overlays.isActive('win') &&
      !overlays.isActive('lose');

  void pauseDive() {
    if (!_diving || overlays.isActive('pause')) return;
    codex.save();
    pauseEngine();
    overlays.add('pause');
  }

  void resumeDive() {
    overlays.remove('pause');
    resumeEngine();
  }

  /// Leaving the app mid-dive opens the pause menu, so coming back is calm.
  @override
  void lifecycleStateChange(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) pauseDive();
    super.lifecycleStateChange(state);
  }

  /// Abandon whatever is going on and show the title screen.
  void toMenu() {
    codex.save();
    restart();
    overlays.remove('hud');
    overlays.add('title');
  }

  void restart({int? seed}) {
    for (final c in [...world.children]) {
      if (c is! Abyss && c is! MarineSnow) c.removeFromParent();
    }
    _pending.clear();
    _alive = 0;
    _newRun(seed);
    state
      ..money = startMoney
      ..lives = startLives
      ..wave = 0
      ..waveActive = false
      ..selected = TowerKind.buoy
      ..inspected = null
      ..pingCooldown = 0
      ..noise = 0
      ..autoWaveIn = 0
      ..offers = null
      ..toast = null;
    for (final o in ['lose', 'win', 'salvage', 'pause', 'settings']) {
      overlays.remove(o);
    }
    resumeEngine();
    state.changed();
  }

  void _toast(String msg) {
    state.toast = msg;
    _toastTimer = 2.2;
    state.changed();
  }

  void _waveCleared() {
    state.waveActive = false;
    codex.reachedWave(state.wave);
    if (state.wave >= totalWaves) {
      codex
        ..won()
        ..save();
      pauseEngine();
      overlays.add('win');
      state.changed();
      return;
    }
    codex.save();
    final interest = (state.money * mods.interest).floor();
    earn(20 + state.wave * 5 + interest);
    state.offers = run.offer();
    overlays.add('salvage');
    state.changed();
  }

  // ------------------------------------------------------------ loop

  @override
  void update(double dt) {
    final realDt = dt; // messages stay readable at double speed
    dt *= state.speed;
    super.update(dt);

    if (state.waveActive) {
      _waveClock += dt;
      while (_pending.isNotEmpty && _pending.first.$2 <= _waveClock) {
        spawn(_pending.removeAt(0).$1);
      }
      if (!_heard && state.noise >= noiseHeard) {
        _heard = true;
        _toast('Something heard you...');
        final roster = state.zone.roster;
        final kind = roster.contains(EnemyKind.eel)
            ? EnemyKind.eel
            : roster.first;
        for (var i = 0; i < 6; i++) {
          _pending.add((kind, _waveClock + 0.5 + i * 0.4));
        }
        _pending.sort((a, b) => a.$2.compareTo(b.$2));
      }
      if (_pending.isEmpty && _alive <= 0) _waveCleared();
    }

    if (state.autoWaveIn > 0) {
      state.autoWaveIn = settings.autoWave ? max(0, state.autoWaveIn - dt) : 0;
      final shown = state.autoWaveIn.ceil();
      if (settings.autoWave && shown == 0) {
        startWave();
      } else if (shown != _lastShownAutoWave) {
        state.changed();
      }
      _lastShownAutoWave = shown;
    }

    if (state.noise > 0) {
      state.noise = max(0, state.noise - noiseDecayPerSecond * dt);
      final shown = state.noise ~/ 5;
      if (shown != _lastShownNoise) {
        _lastShownNoise = shown;
        state.changed();
      }
    }

    if (state.pingCooldown > 0) {
      state.pingCooldown = max(0, state.pingCooldown - dt);
      final shown = state.pingCooldown.ceil();
      if (shown != _lastShownCooldown) {
        _lastShownCooldown = shown;
        state.changed();
      }
    }

    if (_toastTimer > 0) {
      _toastTimer -= realDt;
      if (_toastTimer <= 0) {
        state.toast = null;
        state.changed();
      }
    }
  }
}

/// The sea floor: background, the trench, and the tap target for building.
class Abyss extends PositionComponent
    with TapCallbacks, HasGameReference<AbyssalGame> {
  Abyss() : super(size: Vector2(worldW, worldH), priority: -10);

  @override
  void render(Canvas canvas) {
    // Vertical fade, drawn as bands (shader gradients render inconsistently
    // across some GPU drivers).
    final zone = game.state.zone;
    const bands = 32;
    final bandH = size.y / bands;
    for (var i = 0; i < bands; i++) {
      final t = i / (bands - 1);
      canvas.drawRect(
        Rect.fromLTWH(0, i * bandH, size.x, bandH + 1),
        Paint()..color = Color.lerp(zone.top, zone.bottom, t)!,
      );
    }
    // Trench: a dark groove with a faint rim. Drawn as rounded capsules per
    // segment (thick stroked paths render oddly on some GPUs). Assumes the
    // path only has horizontal/vertical segments.
    _trench(canvas, pathWidth + 8, Color.lerp(zone.top, Colors.white, 0.08)!);
    _trench(canvas, pathWidth, const Color(0xFF00060C));
  }

  void _trench(Canvas canvas, double width, Color color) {
    final paint = Paint()..color = color;
    final pts = game.path.points;
    for (var i = 1; i < pts.length; i++) {
      final a = pts[i - 1], b = pts[i];
      final r = Rect.fromLTRB(
        min(a.x, b.x) - width / 2,
        min(a.y, b.y) - width / 2,
        max(a.x, b.x) + width / 2,
        max(a.y, b.y) + width / 2,
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(r, Radius.circular(width / 2)),
        paint,
      );
    }
  }

  @override
  void onTapDown(TapDownEvent event) => game.tapAt(event.localPosition);
}
