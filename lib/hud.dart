import 'package:material_ui/material_ui.dart';

import 'config.dart';
import 'game.dart';

const _teal = Color(0xFF4DFFE1);
const _panel = Color(0xCC04121F);

/// The always-on HUD: stats on top, build bar along the bottom.
class Hud extends StatelessWidget {
  final AbyssalGame game;
  const Hud(this.game, {super.key});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: game.state,
      builder: (context, _) {
        final s = game.state;
        return SafeArea(
          child: Stack(
            children: [
              Positioned(
                top: 8,
                left: 8,
                right: 8,
                child: Row(
                  children: [
                    _chip(Icons.toll, '${s.money}', const Color(0xFFFFC857)),
                    const SizedBox(width: 8),
                    _chip(
                      Icons.favorite,
                      '${s.lives}',
                      const Color(0xFFFF6B6B),
                    ),
                    const SizedBox(width: 8),
                    _chip(Icons.waves, 'Wave ${s.wave}/${waves.length}', _teal),
                    const Spacer(),
                    if (s.toast != null)
                      _chip(Icons.info_outline, s.toast!, Colors.white70),
                  ],
                ),
              ),
              Positioned(
                bottom: 8,
                left: 8,
                right: 8,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    for (final k in TowerKind.values) ...[
                      _TowerButton(game, k),
                      const SizedBox(width: 8),
                    ],
                    const Spacer(),
                    _bigButton(
                      label: s.pingCooldown > 0
                          ? 'PING ${s.pingCooldown.ceil()}s'
                          : 'PING',
                      icon: Icons.radar,
                      color: Colors.white,
                      onTap: s.pingCooldown > 0 ? null : game.globalPing,
                    ),
                    const SizedBox(width: 8),
                    _bigButton(
                      label: s.waveActive ? 'Incoming...' : 'Next wave',
                      icon: Icons.play_arrow,
                      color: _teal,
                      onTap: s.waveActive ? null : game.startWave,
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

Widget _chip(IconData icon, String text, Color color) => Container(
  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
  decoration: BoxDecoration(
    color: _panel,
    borderRadius: BorderRadius.circular(20),
  ),
  child: Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Icon(icon, size: 16, color: color),
      const SizedBox(width: 6),
      Text(
        text,
        style: TextStyle(color: color, fontWeight: FontWeight.bold),
      ),
    ],
  ),
);

Widget _bigButton({
  required String label,
  required IconData icon,
  required Color color,
  VoidCallback? onTap,
}) {
  final enabled = onTap != null;
  return Material(
    color: _panel,
    borderRadius: BorderRadius.circular(14),
    child: InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: onTap,
      child: Container(
        constraints: const BoxConstraints(minWidth: 96, minHeight: 56),
        padding: const EdgeInsets.symmetric(horizontal: 14),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: enabled ? color : Colors.white12, width: 2),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: enabled ? color : Colors.white24),
            const SizedBox(width: 6),
            Text(
              label,
              style: TextStyle(
                color: enabled ? color : Colors.white24,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

class _TowerButton extends StatelessWidget {
  final AbyssalGame game;
  final TowerKind kind;
  const _TowerButton(this.game, this.kind);

  @override
  Widget build(BuildContext context) {
    final spec = towerSpecs[kind]!;
    final selected = game.state.selected == kind;
    final affordable = game.state.money >= spec.cost;
    return Tooltip(
      message: spec.blurb,
      child: Material(
        color: selected ? spec.color.withValues(alpha: 0.25) : _panel,
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: () => game.select(kind),
          child: Container(
            width: 120,
            height: 64,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: selected ? spec.color : Colors.white12,
                width: 2,
              ),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  spec.name,
                  style: TextStyle(
                    color: affordable ? spec.color : Colors.white30,
                    fontWeight: FontWeight.bold,
                    fontSize: 12,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  '${spec.cost}',
                  style: TextStyle(
                    color: affordable ? Colors.white70 : Colors.white30,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Win / lose screen.
class EndScreen extends StatelessWidget {
  final AbyssalGame game;
  final bool won;
  const EndScreen(this.game, {super.key, required this.won});

  @override
  Widget build(BuildContext context) {
    return Container(
      color: const Color(0xCC000000),
      alignment: Alignment.center,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            won ? 'THE LEVIATHAN IS SLAIN' : 'THE ABYSS CLAIMS YOU',
            style: TextStyle(
              color: won ? _teal : const Color(0xFFFF6B6B),
              fontSize: 32,
              fontWeight: FontWeight.w900,
              letterSpacing: 2,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            won
                ? 'The trench falls silent. For now.'
                : 'You held out until wave ${game.state.wave}.',
            style: const TextStyle(color: Colors.white70, fontSize: 16),
          ),
          const SizedBox(height: 24),
          _bigButton(
            label: 'Dive again',
            icon: Icons.replay,
            color: _teal,
            onTap: game.restart,
          ),
        ],
      ),
    );
  }
}
