import 'package:flame/flame.dart';
import 'package:flame/game.dart';
import 'package:material_ui/material_ui.dart';

import 'game.dart';
import 'hud.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Flame.device.fullScreen();
  await Flame.device.setLandscape();

  final game = AbyssalGame();
  runApp(
    MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: ThemeData.dark(),
      home: Scaffold(
        body: GameWidget(
          game: game,
          initialActiveOverlays: const ['hud'],
          overlayBuilderMap: {
            'hud': (context, AbyssalGame g) => Hud(g),
            'salvage': (context, AbyssalGame g) => SalvageScreen(g),
            'win': (context, AbyssalGame g) => EndScreen(g, won: true),
            'lose': (context, AbyssalGame g) => EndScreen(g, won: false),
          },
        ),
      ),
    ),
  );
}
