import 'package:abyssal_perimeter/config.dart';
import 'package:abyssal_perimeter/game.dart';
import 'package:flame/components.dart';
import 'package:flame_test/flame_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

AbyssalGame _game() {
  final g = AbyssalGame();
  for (final name in ['hud', 'win', 'lose']) {
    g.overlays.addEntry(name, (_, _) => const SizedBox());
  }
  return g;
}

void main() {
  testWithGame<AbyssalGame>(
    'a well-defended trench survives every wave',
    _game,
    (game) async {
      game.state.money = 100000;
      // Line the trench with sonar and guns.
      for (var x = 60.0; x < worldW; x += 70) {
        for (final y in [60.0, 200.0, 290.0, 360.0, 450.0]) {
          for (final k in TowerKind.values) {
            game.state.selected = k;
            game.tryPlace(Vector2(x + k.index * 20, y));
          }
        }
      }
      await game.ready();
      for (var w = 0; w < waves.length; w++) {
        game.startWave();
        for (var i = 0; i < 60 * 240 && game.state.waveActive; i++) {
          game.update(1 / 60);
          await game.ready();
        }
      }
      expect(game.overlays.isActive('win'), isTrue);
      expect(game.state.lives, greaterThan(0));
    },
  );

  testWithGame<AbyssalGame>('an undefended trench is lost', _game, (
    game,
  ) async {
    for (var w = 0; w < waves.length && game.state.lives > 0; w++) {
      game.startWave();
      for (
        var i = 0;
        i < 60 * 240 && game.state.waveActive && game.state.lives > 0;
        i++
      ) {
        game.update(1 / 60);
        await game.ready();
      }
    }
    expect(game.state.lives, 0);
    expect(game.overlays.isActive('lose'), isTrue);
  });
}
