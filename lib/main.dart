import 'package:flame/flame.dart';
import 'package:flame/game.dart';
import 'package:material_ui/material_ui.dart';

import 'codex.dart';
import 'game.dart';
import 'menus.dart';
import 'settings.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Flame.device.fullScreen();
  await Flame.device.setLandscape();

  final game = AbyssalGame(
    codex: await Codex.load(),
    settings: await Settings.load(),
  );
  runApp(
    MaterialApp(
      debugShowCheckedModeBanner: false,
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
}
