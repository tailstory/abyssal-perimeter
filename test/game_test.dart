import 'package:abyssal_perimeter/codex.dart';
import 'package:abyssal_perimeter/config.dart';
import 'package:abyssal_perimeter/game.dart';
import 'package:abyssal_perimeter/menus.dart';
import 'package:abyssal_perimeter/run.dart';
import 'package:flame/components.dart';
import 'package:flame_test/flame_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

AbyssalGame _game() {
  final g = AbyssalGame(fixedSeed: 1234);
  for (final name in overlayBuilders.keys) {
    g.overlays.addEntry(name, (_, _) => const SizedBox());
  }
  return g;
}

/// Carpet the buildable area with towers wherever placement is legal.
void _fortify(AbyssalGame game) {
  game.state.money += 100000;
  for (var x = 30.0; x < worldW; x += 46) {
    for (var y = buildTop + 10; y < buildBottom; y += 46) {
      game.state.selected = TowerKind.values[(x + y).toInt() % 3];
      game.tryPlace(Vector2(x, y));
    }
  }
}

Future<void> _playWave(AbyssalGame game) async {
  game.startWave();
  for (var i = 0; i < 60 * 300 && game.state.waveActive; i++) {
    if (game.state.lives <= 0) return;
    game.update(1 / 60);
    await game.ready();
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('a seed always produces the same run', () {
    final a = Run(42), b = Run(42);
    expect(a.trench(), b.trench());
    expect(a.wave(5), b.wave(5));
    expect(Run(43).trench(), isNot(Run(42).trench()));
  });

  test('generated trenches are axis-aligned and move right', () {
    for (var seed = 0; seed < 200; seed++) {
      final pts = Run(seed).trench();
      for (var i = 1; i < pts.length; i++) {
        final a = pts[i - 1], b = pts[i];
        expect(a.x == b.x || a.y == b.y, isTrue, reason: 'seed $seed');
        expect(b.x >= a.x, isTrue, reason: 'seed $seed');
        expect(b.y, inInclusiveRange(buildTop, buildBottom));
      }
    }
  });

  test('the last wave brings the leviathan', () {
    final kinds = Run(7).wave(totalWaves).map((s) => s.$1);
    expect(kinds, contains(EnemyKind.leviathan));
  });

  testWithGame<AbyssalGame>('a fortified dive survives every zone', _game, (
    game,
  ) async {
    await game.ready();
    for (var w = 0; w < totalWaves; w++) {
      if (w % wavesPerZone == 0) {
        _fortify(game);
        await game.ready();
      }
      await _playWave(game);
      expect(game.state.lives, greaterThan(0), reason: 'wave ${w + 1}');
      if (game.state.offers != null) {
        game.pickSalvage(game.state.offers!.first);
        await game.ready();
      }
    }
    expect(game.overlays.isActive('win'), isTrue);
  });

  testWithGame<AbyssalGame>('an undefended dive is lost', _game, (game) async {
    await game.ready();
    for (var w = 0; w < totalWaves && game.state.lives > 0; w++) {
      await _playWave(game);
      if (game.state.offers != null) {
        game.pickSalvage(game.state.offers!.first);
      }
    }
    expect(game.state.lives, 0);
    expect(game.overlays.isActive('lose'), isTrue);
  });

  testWithGame<AbyssalGame>('a dead shoal releases fry', _game, (game) async {
    await game.ready();
    game.spawn(EnemyKind.shoal, travelled: 200);
    await game.ready();
    game.enemies.single.hit(1000);
    await game.ready();
    final kinds = game.enemies.map((e) => e.kind).toList();
    expect(kinds, List.filled(shoalFry, EnemyKind.fry));
  });

  testWithGame<AbyssalGame>('loud pings draw an extra pack', _game, (
    game,
  ) async {
    await game.ready();
    game.startWave();
    game.update(1 / 60);
    await game.ready();
    game.state.noise = 100;
    final before = game.state.toast;
    game.update(1 / 60);
    expect(game.state.toast, isNot(before));
    expect(game.state.toast, contains('heard'));
  });

  testWithGame<AbyssalGame>('revealing a creature fills the bestiary', _game, (
    game,
  ) async {
    await game.ready();
    expect(game.codex.discovered(EnemyKind.eel), isFalse);
    game.spawn(EnemyKind.eel, travelled: 100);
    await game.ready();
    final eel = game.enemies.single;
    eel.reveal(1);
    eel.reveal(1); // same eel twice counts once
    expect(game.codex.sighted[EnemyKind.eel], 1);
    expect(game.state.toast, contains('Bestiary'));
    eel.hit(1000);
    expect(game.codex.killed[EnemyKind.eel], 1);
  });

  test('the bestiary survives a restart of the app', () async {
    SharedPreferences.setMockInitialValues({});
    final first = await Codex.load();
    first
      ..sight(EnemyKind.leviathan)
      ..kill(EnemyKind.leviathan)
      ..reachedWave(9)
      ..save();
    final second = await Codex.load();
    expect(second.discovered(EnemyKind.leviathan), isTrue);
    expect(second.killed[EnemyKind.leviathan], 1);
    expect(second.deepestWave, 9);
    expect(second.discovered(EnemyKind.eel), isFalse);
  });

  test('every creature has a bestiary entry', () {
    expect(bestiary.keys.toSet(), EnemyKind.values.toSet());
  });
}
