import 'dart:math';

import 'package:material_ui/material_ui.dart';

import 'codex.dart';
import 'config.dart';
import 'creature_art.dart';
import 'effects.dart';
import 'game.dart';
import 'hud.dart';
import 'pause.dart';

/// Seconds of animation clock, ticking while the widget is on screen.
mixin _Clock<T extends StatefulWidget>
    on State<T>, SingleTickerProviderStateMixin<T> {
  late final AnimationController clock = AnimationController(
    vsync: this,
    duration: const Duration(hours: 1),
  )..forward();

  double get seconds => clock.value * 3600;

  @override
  void dispose() {
    clock.dispose();
    super.dispose();
  }
}

/// Seed shared by everyone diving on the same calendar day.
int dailySeed(DateTime d) => d.year * 10000 + d.month * 100 + d.day;

const _months = [
  'Jan',
  'Feb',
  'Mar',
  'Apr',
  'May',
  'Jun',
  'Jul',
  'Aug',
  'Sep',
  'Oct',
  'Nov',
  'Dec',
];

String _zoneOfWave(int wave) =>
    zones[min(zones.length - 1, max(0, wave - 1) ~/ wavesPerZone)].name;

/// Every screen that can cover the game, by overlay name.
final overlayBuilders = <String, Widget Function(BuildContext, AbyssalGame)>{
  'title': (_, g) => TitleScreen(g),
  'bestiary': (_, g) => BestiaryScreen(g),
  'hud': (_, g) => Hud(g),
  'salvage': (_, g) => SalvageScreen(g),
  'win': (_, g) => EndScreen(g, won: true),
  'lose': (_, g) => EndScreen(g, won: false),
  'pause': (_, g) => PauseScreen(g),
  'settings': (_, g) => SettingsScreen(g),
};

class TitleScreen extends StatefulWidget {
  final AbyssalGame game;
  const TitleScreen(this.game, {super.key});

  @override
  State<TitleScreen> createState() => _TitleScreenState();
}

class _TitleScreenState extends State<TitleScreen>
    with SingleTickerProviderStateMixin, _Clock {
  @override
  Widget build(BuildContext context) {
    final game = widget.game;
    final codex = game.codex;
    final today = DateTime.now();
    final record = codex.wins > 0
        ? 'Dives survived: ${codex.wins}'
        : codex.deepestWave > 0
        ? 'Deepest: ${_zoneOfWave(codex.deepestWave)}, wave ${codex.deepestWave}'
        : 'The trench is waiting.';
    return Stack(
      fit: StackFit.expand,
      children: [
        CustomPaint(painter: _Backdrop(clock, () => seconds)),
        SafeArea(
          child: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text(
                  'ABYSSAL PERIMETER',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: teal,
                    fontSize: 44,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 6,
                    shadows: [Shadow(color: teal, blurRadius: 18)],
                  ),
                ),
                const SizedBox(height: 6),
                const Text(
                  'Hold the line in the dark.',
                  style: TextStyle(color: Colors.white60, fontSize: 16),
                ),
                const SizedBox(height: 32),
                Wrap(
                  spacing: 12,
                  runSpacing: 12,
                  alignment: WrapAlignment.center,
                  children: [
                    bigButton(
                      label: 'Dive',
                      icon: Icons.south,
                      color: teal,
                      onTap: game.dive,
                    ),
                    bigButton(
                      label:
                          'Daily dive · ${_months[today.month - 1]} ${today.day}',
                      icon: Icons.today,
                      color: const Color(0xFFFFC857),
                      onTap: () => game.dive(seed: dailySeed(today)),
                    ),
                    bigButton(
                      label:
                          'Bestiary ${codex.discoveredCount}/${EnemyKind.values.length}',
                      icon: Icons.menu_book,
                      color: Colors.white70,
                      onTap: () {
                        game.overlays.remove('title');
                        game.overlays.add('bestiary');
                      },
                    ),
                    bigButton(
                      label: 'Settings',
                      icon: Icons.settings,
                      color: Colors.white70,
                      onTap: () => game.overlays.add('settings'),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                Text(record, style: const TextStyle(color: Colors.white38)),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

/// Dark water, a slow sonar sweep, and creatures that flash into view as the
/// ping passes them.
class _Backdrop extends CustomPainter {
  final double Function() time;
  _Backdrop(Listenable repaint, this.time) : super(repaint: repaint);

  static const _period = 3.2;
  static const _ringSpeed = 340.0;

  static const _swimmers = <(EnemyKind, double, double, double)>[
    // kind, y fraction, speed px/s, phase
    (EnemyKind.angler, 0.22, 26, 0.1),
    (EnemyKind.eel, 0.35, 60, 0.6),
    (EnemyKind.cuttlefish, 0.7, 34, 0.3),
    (EnemyKind.isopod, 0.84, 18, 0.8),
    (EnemyKind.shoal, 0.15, 30, 0.45),
    (EnemyKind.angler, 0.62, 22, 0.9),
    (EnemyKind.leviathan, 0.5, 9, 0.0),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final t = time();
    const bands = 32;
    for (var i = 0; i < bands; i++) {
      canvas.drawRect(
        Rect.fromLTWH(
          0,
          size.height * i / bands,
          size.width,
          size.height / bands + 1,
        ),
        Paint()
          ..color = Color.lerp(
            const Color(0xFF0B2740),
            const Color(0xFF000000),
            i / (bands - 1),
          )!,
      );
    }

    final centre = Offset(size.width / 2, size.height / 2);
    final cycle = t % _period;
    final ring = cycle * _ringSpeed;
    strokeRing(
      canvas,
      centre,
      ring,
      Paint()
        ..strokeWidth = 2
        ..color = teal.withValues(alpha: 0.35 * max(0, 1 - cycle / _period)),
    );

    for (final (kind, yf, speed, phase) in _swimmers) {
      final span = size.width + 300;
      final x = (phase * span + t * speed) % span - 150;
      final pos = Offset(x, size.height * yf + sin(t * 0.7 + phase * 9) * 8);
      final passedAt = (pos - centre).distance / _ringSpeed;
      final since = cycle - passedAt;
      final v = since >= 0 ? max(0.0, 1 - since / 1.8) : 0.0;
      canvas.save();
      canvas.translate(pos.dx, pos.dy);
      final scale = kind == EnemyKind.leviathan ? 3.0 : 2.2;
      canvas.scale(scale);
      CreatureArt.paint(canvas, kind, t + phase * 10, v);
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class BestiaryScreen extends StatefulWidget {
  final AbyssalGame game;
  const BestiaryScreen(this.game, {super.key});

  @override
  State<BestiaryScreen> createState() => _BestiaryScreenState();
}

class _BestiaryScreenState extends State<BestiaryScreen>
    with SingleTickerProviderStateMixin, _Clock {
  @override
  Widget build(BuildContext context) {
    final codex = widget.game.codex;
    return Container(
      color: const Color(0xFF02070D),
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  IconButton(
                    icon: const Icon(Icons.arrow_back, color: Colors.white70),
                    onPressed: () {
                      widget.game.overlays.remove('bestiary');
                      widget.game.overlays.add('title');
                    },
                  ),
                  const SizedBox(width: 8),
                  const Text(
                    'BESTIARY',
                    style: TextStyle(
                      color: teal,
                      fontSize: 24,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 4,
                    ),
                  ),
                  const Spacer(),
                  Text(
                    '${codex.discoveredCount} of ${EnemyKind.values.length} sighted',
                    style: const TextStyle(color: Colors.white54),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Expanded(
                child: GridView.extent(
                  maxCrossAxisExtent: 240,
                  childAspectRatio: 0.92,
                  mainAxisSpacing: 12,
                  crossAxisSpacing: 12,
                  children: [
                    for (final k in EnemyKind.values) _entry(codex, k),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _entry(Codex codex, EnemyKind kind) {
    final known = codex.discovered(kind);
    final e = bestiary[kind]!;
    final spec = enemySpecs[kind]!;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: panel,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: known ? teal.withValues(alpha: 0.6) : Colors.white10,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            height: 90,
            width: double.infinity,
            child: ClipRect(
              child: CustomPaint(
                painter: _Portrait(clock, () => seconds, kind, known),
              ),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            known ? e.name : '???',
            style: TextStyle(
              color: known ? teal : Colors.white30,
              fontWeight: FontWeight.bold,
              fontSize: 16,
            ),
          ),
          const SizedBox(height: 4),
          if (known) ...[
            Text(
              e.trait,
              style: const TextStyle(color: Color(0xFFFFC857), fontSize: 12),
            ),
            const SizedBox(height: 4),
            Expanded(
              child: Text(
                e.lore,
                style: const TextStyle(
                  color: Colors.white70,
                  fontSize: 12,
                  fontStyle: FontStyle.italic,
                ),
              ),
            ),
            Text(
              'Hull ${spec.hp.round()} · Speed ${spec.speed.round()}\n'
              'Sighted ${codex.sighted[kind] ?? 0} · Killed ${codex.killed[kind] ?? 0}',
              style: const TextStyle(color: Colors.white38, fontSize: 11),
            ),
          ] else
            const Expanded(
              child: Text(
                'Not yet seen. Ping it to learn more.',
                style: TextStyle(color: Colors.white24, fontSize: 12),
              ),
            ),
        ],
      ),
    );
  }
}

class _Portrait extends CustomPainter {
  final double Function() time;
  final EnemyKind kind;
  final bool known;
  _Portrait(Listenable repaint, this.time, this.kind, this.known)
    : super(repaint: repaint);

  @override
  void paint(Canvas canvas, Size size) {
    final r = enemySpecs[kind]!.radius;
    // Leviathan's body trails far behind its head, so shift it right.
    final extent = kind == EnemyKind.leviathan ? r * 6 : r * 3.4;
    final scale = min(size.height * 0.9 / (r * 2.6), size.width * 0.9 / extent);
    canvas.save();
    final dx = kind == EnemyKind.leviathan ? size.width * 0.72 : size.width / 2;
    canvas.translate(dx, size.height / 2);
    canvas.scale(scale);
    // Unknown creatures are drawn unlit: only what glows in the dark shows.
    CreatureArt.paint(canvas, kind, time(), known ? 1 : 0);
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _Portrait old) => old.known != known;
}
