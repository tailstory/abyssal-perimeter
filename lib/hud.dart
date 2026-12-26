import 'package:material_ui/material_ui.dart';

import 'config.dart';
import 'game.dart';
import 'tower.dart';

const teal = Color(0xFF4DFFE1);
const panel = Color(0xCC04121F);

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
                    _chip(
                      Icons.waves,
                      '${s.zone.name} ${s.waveInZone}/$wavesPerZone',
                      teal,
                    ),
                    const SizedBox(width: 8),
                    _NoiseMeter(s.noise),
                  ],
                ),
              ),
              if (s.toast != null)
                Positioned(
                  top: 52,
                  left: 8,
                  right: 8,
                  child: IgnorePointer(
                    child: Center(
                      child: _chip(
                        Icons.info_outline,
                        s.toast!,
                        Colors.white70,
                      ),
                    ),
                  ),
                ),
              Positioned(
                top: 8,
                right: 60,
                child: Material(
                  color: panel,
                  shape: const StadiumBorder(),
                  child: IconButton(
                    tooltip: 'Speed',
                    icon: Text(
                      '${s.speed}x',
                      style: TextStyle(
                        color: s.speed > 1 ? teal : Colors.white70,
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    onPressed: game.toggleSpeed,
                  ),
                ),
              ),
              PauseButton(game),
              Positioned(
                bottom: 8,
                left: 8,
                right: 8,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    if (s.inspected case final tower?)
                      Expanded(child: _TowerPanel(game, tower))
                    else ...[
                      for (final k in TowerKind.values) ...[
                        _TowerButton(game, k),
                        const SizedBox(width: 8),
                      ],
                      const Spacer(),
                    ],
                    bigButton(
                      label: s.pingCooldown > 0
                          ? 'PING ${s.pingCooldown.ceil()}s'
                          : 'PING',
                      icon: Icons.radar,
                      color: Colors.white,
                      onTap: s.pingCooldown > 0 ? null : game.globalPing,
                    ),
                    const SizedBox(width: 8),
                    bigButton(
                      label: s.waveActive
                          ? 'Incoming...'
                          : s.autoWaveIn > 0
                          ? 'Next wave ${s.autoWaveIn.ceil()}s'
                          : 'Next wave',
                      icon: Icons.play_arrow,
                      color: teal,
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

/// Sits in the same corner on every in-dive screen. Goes inside a [Stack].
class PauseButton extends StatelessWidget {
  final AbyssalGame game;
  const PauseButton(this.game, {super.key});

  @override
  Widget build(BuildContext context) {
    return Positioned(
      top: 8,
      right: 8,
      child: Material(
        color: panel,
        shape: const CircleBorder(),
        child: IconButton(
          tooltip: 'Pause',
          icon: const Icon(Icons.pause, color: Colors.white70),
          onPressed: game.pauseDive,
        ),
      ),
    );
  }
}

Widget _chip(IconData icon, String text, Color color) => Container(
  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
  decoration: BoxDecoration(
    color: panel,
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

Widget bigButton({
  required String label,
  required IconData icon,
  required Color color,
  VoidCallback? onTap,
}) {
  final enabled = onTap != null;
  return Material(
    color: panel,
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
    return Material(
      color: selected ? spec.color.withValues(alpha: 0.25) : panel,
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
    );
  }
}

/// Takes the place of the build buttons while a built tower is tapped.
class _TowerPanel extends StatelessWidget {
  final AbyssalGame game;
  final Tower tower;
  const _TowerPanel(this.game, this.tower);

  @override
  Widget build(BuildContext context) {
    final spec = tower.spec;
    return Row(
      children: [
        Flexible(
          child: Container(
            height: 64,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            decoration: BoxDecoration(
              color: panel,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: spec.color, width: 2),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  spec.name,
                  style: TextStyle(
                    color: spec.color,
                    fontWeight: FontWeight.bold,
                    fontSize: 13,
                  ),
                ),
                Text(
                  spec.blurb,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: Colors.white70, fontSize: 12),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(width: 8),
        bigButton(
          label: 'Sell +${tower.resale}',
          icon: Icons.sell_outlined,
          color: const Color(0xFFFFC857),
          onTap: game.sellInspected,
        ),
        const SizedBox(width: 8),
      ],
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
              color: won ? teal : const Color(0xFFFF6B6B),
              fontSize: 32,
              fontWeight: FontWeight.w900,
              letterSpacing: 2,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            won
                ? 'The trench falls silent. For now.'
                : 'Lost in the ${game.state.zone.name}, wave ${game.state.wave} of $totalWaves.\nSeed ${game.run.seed}',
            textAlign: TextAlign.center,
            style: const TextStyle(color: Colors.white70, fontSize: 16),
          ),
          const SizedBox(height: 24),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              bigButton(
                label: 'Dive again',
                icon: Icons.replay,
                color: teal,
                onTap: game.diveAgain,
              ),
              const SizedBox(width: 12),
              bigButton(
                label: 'Main menu',
                icon: Icons.home_outlined,
                color: Colors.white70,
                onTap: game.toMenu,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _NoiseMeter extends StatelessWidget {
  final double noise;
  const _NoiseMeter(this.noise);

  @override
  Widget build(BuildContext context) {
    final color = noise >= noiseHeard
        ? const Color(0xFFFF4D4D)
        : noise >= noiseAgitated
        ? const Color(0xFFFFB347)
        : Colors.white54;
    return Tooltip(
      message: 'Noise: pings attract attention',
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: panel,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.graphic_eq, size: 16, color: color),
            const SizedBox(width: 6),
            SizedBox(
              width: 70,
              height: 6,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(3),
                child: LinearProgressIndicator(
                  value: noise / 100,
                  backgroundColor: Colors.white10,
                  valueColor: AlwaysStoppedAnimation(color),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Pick 1 of 3 salvage cards between waves.
class SalvageScreen extends StatelessWidget {
  final AbyssalGame game;
  const SalvageScreen(this.game, {super.key});

  @override
  Widget build(BuildContext context) {
    final offers = game.state.offers ?? const <Salvage>[];
    final descending = game.state.wave % wavesPerZone == 0;
    return Container(
      color: const Color(0xAA000000),
      child: Stack(
        fit: StackFit.expand,
        children: [
          Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text(
                  'SALVAGE',
                  style: TextStyle(
                    color: teal,
                    fontSize: 26,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 4,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  descending
                      ? 'Zone cleared. Your towers will be recalled for a full refund.'
                      : 'Pick one.',
                  style: const TextStyle(color: Colors.white70),
                ),
                const SizedBox(height: 16),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    for (final card in offers)
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 8),
                        child: Material(
                          color: panel,
                          borderRadius: BorderRadius.circular(16),
                          child: InkWell(
                            borderRadius: BorderRadius.circular(16),
                            onTap: () => game.pickSalvage(card),
                            child: Container(
                              width: 180,
                              height: 130,
                              padding: const EdgeInsets.all(14),
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(color: teal, width: 2),
                              ),
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Text(
                                    card.name,
                                    textAlign: TextAlign.center,
                                    style: const TextStyle(
                                      color: teal,
                                      fontSize: 17,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                  Text(
                                    card.blurb,
                                    textAlign: TextAlign.center,
                                    style: const TextStyle(
                                      color: Colors.white70,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
          SafeArea(child: Stack(children: [PauseButton(game)])),
        ],
      ),
    );
  }
}
