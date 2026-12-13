import 'dart:math';

import 'package:flame/components.dart';
import 'package:flame/events.dart';
import 'package:flame/game.dart';
import 'package:material_ui/material_ui.dart';

import 'config.dart';
import 'enemy.dart';
import 'effects.dart';
import 'path.dart';
import 'tower.dart';

/// Everything the Flutter HUD needs to show. The HUD rebuilds on notify.
class GameState extends ChangeNotifier {
  int money = startMoney;
  int lives = startLives;
  int wave = 0; // waves started so far
  bool waveActive = false;
  TowerKind? selected = TowerKind.buoy;
  double pingCooldown = 0;
  String? toast;

  void changed() => notifyListeners();
}

class AbyssalGame extends FlameGame {
  AbyssalGame()
    : super(
        camera: CameraComponent.withFixedResolution(
          width: worldW,
          height: worldH,
        ),
      );

  final state = GameState();
  final path = TrenchPath(pathPoints);
  final rng = Random();

  // Spawning bookkeeping for the current wave.
  final List<_PendingSpawn> _pending = [];
  double _waveClock = 0;
  int _lastShownCooldown = 0;
  double _toastTimer = 0;

  @override
  Color backgroundColor() => const Color(0xFF01040A);

  @override
  Future<void> onLoad() async {
    camera.viewfinder.anchor = Anchor.topLeft;
    world.add(Abyss());
    world.add(MarineSnow());
  }

  Iterable<Enemy> get enemies => world.children.whereType<Enemy>();
  Iterable<Tower> get towers => world.children.whereType<Tower>();

  // ------------------------------------------------------------ actions

  void select(TowerKind kind) {
    state.selected = state.selected == kind ? null : kind;
    state.changed();
  }

  void tryPlace(Vector2 p) {
    final kind = state.selected;
    if (kind == null) return;
    final spec = towerSpecs[kind]!;
    if (p.y < 48 || p.y > worldH - 80 || p.x < 16 || p.x > worldW - 16) {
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
    state.changed();
  }

  void startWave() {
    if (state.waveActive || state.wave >= waves.length) return;
    final groups = waves[state.wave];
    state.wave++;
    state.waveActive = true;
    _waveClock = 0;
    for (final g in groups) {
      for (var i = 0; i < g.count; i++) {
        _pending.add(_PendingSpawn(g.kind, g.delay + i * g.gap));
      }
    }
    _pending.sort((a, b) => a.at.compareTo(b.at));
    if (state.wave == waves.length) _toast('Something enormous stirs below...');
    state.changed();
  }

  void globalPing() {
    if (state.pingCooldown > 0) return;
    state.pingCooldown = globalPingCooldown;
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

  void earn(int amount) {
    state.money += amount;
    state.changed();
  }

  void leak(Enemy e) {
    if (state.lives <= 0) return;
    state.lives = max(0, state.lives - e.spec.livesCost);
    state.changed();
    if (state.lives <= 0) {
      pauseEngine();
      overlays.add('lose');
    }
  }

  void restart() {
    for (final c in [...world.children]) {
      if (c is! Abyss && c is! MarineSnow) c.removeFromParent();
    }
    _pending.clear();
    state
      ..money = startMoney
      ..lives = startLives
      ..wave = 0
      ..waveActive = false
      ..selected = TowerKind.buoy
      ..pingCooldown = 0
      ..toast = null;
    overlays.remove('lose');
    overlays.remove('win');
    resumeEngine();
    state.changed();
  }

  void _toast(String msg) {
    state.toast = msg;
    _toastTimer = 1.8;
    state.changed();
  }

  // ------------------------------------------------------------ loop

  @override
  void update(double dt) {
    super.update(dt);

    if (state.waveActive) {
      _waveClock += dt;
      while (_pending.isNotEmpty && _pending.first.at <= _waveClock) {
        world.add(Enemy(_pending.removeAt(0).kind));
      }
      if (_pending.isEmpty && enemies.isEmpty) {
        state.waveActive = false;
        if (state.wave >= waves.length) {
          pauseEngine();
          overlays.add('win');
        } else {
          earn(20 + state.wave * 5); // end-of-wave bonus
          _toast('Wave cleared');
        }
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
      _toastTimer -= dt;
      if (_toastTimer <= 0) {
        state.toast = null;
        state.changed();
      }
    }
  }
}

class _PendingSpawn {
  final EnemyKind kind;
  final double at;
  _PendingSpawn(this.kind, this.at);
}

/// The sea floor: background, the trench, and the tap target for building.
class Abyss extends PositionComponent
    with TapCallbacks, HasGameReference<AbyssalGame> {
  Abyss() : super(size: Vector2(worldW, worldH), priority: -10);

  @override
  void render(Canvas canvas) {
    // Vertical fade from deep blue to black, drawn as bands (shader
    // gradients render inconsistently across some GPU drivers).
    const bands = 32;
    final bandH = size.y / bands;
    for (var i = 0; i < bands; i++) {
      final t = i / (bands - 1);
      canvas.drawRect(
        Rect.fromLTWH(0, i * bandH, size.x, bandH + 1),
        Paint()
          ..color = Color.lerp(
            const Color(0xFF0A2238),
            const Color(0xFF010306),
            t,
          )!,
      );
    }
    // Trench: a dark groove with a faint rim. Drawn as rounded capsules per
    // segment (thick stroked paths render oddly on some GPUs). Assumes the
    // path only has horizontal/vertical segments.
    _trench(canvas, pathWidth + 8, const Color(0xFF0E2A3F));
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
  void onTapDown(TapDownEvent event) => game.tryPlace(event.localPosition);
}
