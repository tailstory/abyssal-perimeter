import 'dart:io';

import 'package:abyssal_perimeter/codex.dart';
import 'package:abyssal_perimeter/config.dart';
import 'package:abyssal_perimeter/game.dart';
import 'package:abyssal_perimeter/menus.dart';
import 'package:abyssal_perimeter/settings.dart';
import 'package:flame/game.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<AbyssalGame> _open(
  WidgetTester t, {
  Size size = const Size(852, 393),
}) async {
  t.view
    ..physicalSize = size
    ..devicePixelRatio = 1;
  addTearDown(t.view.reset);
  final game = AbyssalGame();
  await t.pumpWidget(
    MaterialApp(
      theme: ThemeData.dark(),
      home: Scaffold(
        body: GameWidget(
          game: game,
          initialActiveOverlays: const ['title'],
          overlayBuilderMap: overlayBuilders,
        ),
      ),
    ),
  );
  await _settle(t);
  return game;
}

// The title screen animates forever, so pumpAndSettle would never return.
Future<void> _settle(WidgetTester t) async {
  for (var i = 0; i < 5; i++) {
    await t.pump(const Duration(milliseconds: 100));
  }
}

Future<void> _tap(WidgetTester t, String text) async {
  await t.tap(find.text(text).hitTestable());
  await _settle(t);
}

Future<void> _pause(WidgetTester t) async {
  await t.tap(find.byTooltip('Pause').hitTestable());
  await _settle(t);
}

void _offerSalvage(AbyssalGame g, {int wave = 1}) {
  g.state
    ..wave = wave
    ..offers = g.run.offer();
  g.overlays.add('salvage');
  g.state.changed();
}

/// The default test font is far wider than the real one, which breaks layouts.
Future<void> _loadRoboto() async {
  final dir =
      '${Platform.environment['FLUTTER_ROOT']}/bin/cache/artifacts/material_fonts';
  final loader = FontLoader('Roboto');
  for (final weight in ['Regular', 'Bold', 'Black']) {
    final bytes = File('$dir/Roboto-$weight.ttf').readAsBytesSync();
    loader.addFont(Future.value(ByteData.sublistView(bytes)));
  }
  await loader.load();
}

void main() {
  setUpAll(_loadRoboto);
  setUp(
    () => PackageInfo.setMockInitialValues(
      appName: 'Abyssal Perimeter',
      packageName: 'test',
      version: '1.0.0',
      buildNumber: '4',
      buildSignature: '',
    ),
  );

  testWidgets('the pause menu leads back to the main menu, after asking', (
    t,
  ) async {
    final g = await _open(t);
    await _tap(t, 'Dive');
    await _pause(t);
    expect(g.paused, isTrue);
    await _tap(t, 'Main menu');
    await _tap(t, 'Cancel');
    expect(g.overlays.activeOverlays, containsAll(['hud', 'pause']));
    await _tap(t, 'Main menu');
    await _tap(t, 'End dive');
    expect(g.overlays.activeOverlays, ['title']);
    expect(g.paused, isFalse);
  });

  testWidgets('pausing works while choosing salvage', (t) async {
    final g = await _open(t);
    await _tap(t, 'Dive');
    _offerSalvage(g);
    await _settle(t);
    await _pause(t);
    expect(g.paused, isTrue);
    await _tap(t, 'Resume');
    expect(g.paused, isFalse);
    expect(g.overlays.activeOverlays, ['hud', 'salvage']);
  });

  testWidgets('long messages never move the pause button', (t) async {
    final g = await _open(t, size: const Size(667, 375));
    await _tap(t, 'Dive');
    final before = t.getRect(find.byTooltip('Pause'));
    g.state
      ..toast = 'New Bestiary entry: Lanternfish Shoal'
      ..changed();
    await t.pump();
    expect(t.getRect(find.byTooltip('Pause')), before);
  });

  testWidgets('leaving the app mid-dive pauses it', (t) async {
    final g = await _open(t);
    await _tap(t, 'Dive');
    for (final s in [
      AppLifecycleState.inactive,
      AppLifecycleState.hidden,
      AppLifecycleState.paused,
      AppLifecycleState.hidden,
      AppLifecycleState.inactive,
      AppLifecycleState.resumed,
    ]) {
      t.binding.handleAppLifecycleStateChanged(s);
    }
    await _settle(t);
    expect(g.paused, isTrue);
    expect(g.overlays.isActive('pause'), isTrue);
  });

  testWidgets('leaving the app on the main menu does not', (t) async {
    final g = await _open(t);
    t.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    t.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await _settle(t);
    expect(g.paused, isFalse);
    expect(g.overlays.activeOverlays, ['title']);
  });

  testWidgets('settings open over the pause menu and go back to it', (t) async {
    final g = await _open(t);
    await _tap(t, 'Dive');
    await _pause(t);
    await _tap(t, 'Settings');
    await _tap(t, 'Vibration');
    expect(g.settings.vibration, isFalse);
    expect(find.text('1.0.0, build 4'), findsOneWidget);
    await t.tap(find.byTooltip('Back'));
    await _settle(t);
    expect(g.overlays.activeOverlays, ['hud', 'pause']);
    expect(g.paused, isTrue);
  });

  testWidgets('reset progress asks, then clears the bestiary', (t) async {
    final g = await _open(t);
    g.codex
      ..sight(EnemyKind.eel)
      ..reachedWave(5);
    await _tap(t, 'Settings');
    await _tap(t, 'Reset progress');
    await _tap(t, 'Cancel');
    expect(g.codex.discoveredCount, 1);
    await _tap(t, 'Reset progress');
    await _tap(t, 'Reset');
    expect(g.codex.discoveredCount, 0);
    expect(g.codex.deepestWave, 0);
  });

  testWidgets('dive again repeats a daily but not a random dive', (t) async {
    final g = await _open(t);
    g.dive(seed: 20261226);
    g.diveAgain();
    expect(g.run.seed, 20261226);
    g.dive();
    final random = g.run.seed;
    g.restartDive();
    expect(g.run.seed, random);
    g.diveAgain();
    expect(g.run.seed, isNot(random));
  });

  testWidgets('auto wave starts within a zone but not in a new one', (t) async {
    final g = await _open(t);
    await _tap(t, 'Dive');
    g.settings.autoWave = true;
    _offerSalvage(g, wave: wavesPerZone);
    g.pickSalvage(g.state.offers!.first);
    g.update(autoWaveDelay + 1);
    expect(g.state.waveActive, isFalse);
    _offerSalvage(g, wave: wavesPerZone + 1);
    g.pickSalvage(g.state.offers!.first);
    g.update(autoWaveDelay - 1);
    expect(g.state.waveActive, isFalse);
    g.update(1.1);
    expect(g.state.waveActive, isTrue);
  });

  testWidgets('vibration can be turned off', (t) async {
    var buzzes = 0;
    t.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'HapticFeedback.vibrate') buzzes++;
        return null;
      },
    );
    final s = Settings()..buzzPing();
    expect(buzzes, 1);
    s
      ..vibration = false
      ..buzzPing();
    expect(buzzes, 1);
  });

  test('settings and a progress reset survive a restart of the app', () async {
    SharedPreferences.setMockInitialValues({});
    (await Settings.load())
      ..vibration = false
      ..autoWave = true;
    final s = await Settings.load();
    expect(s.vibration, isFalse);
    expect(s.autoWave, isTrue);
    (await Codex.load())
      ..sight(EnemyKind.eel)
      ..save()
      ..reset();
    expect((await Codex.load()).discoveredCount, 0);
  });
}
