import 'package:material_ui/material_ui.dart';
import 'package:package_info_plus/package_info_plus.dart';

import 'game.dart';
import 'hud.dart';

const _danger = Color(0xFFFF6B6B);

/// Ask before doing something that can't be undone.
Future<bool> confirm(
  BuildContext context, {
  required String title,
  required String body,
  required String action,
}) async {
  final yes = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      backgroundColor: const Color(0xFF071A2B),
      title: Text(title),
      content: Text(body),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: const Text('Cancel', style: TextStyle(color: Colors.white70)),
        ),
        TextButton(
          onPressed: () => Navigator.pop(context, true),
          child: Text(action, style: const TextStyle(color: _danger)),
        ),
      ],
    ),
  );
  return yes ?? false;
}

class PauseScreen extends StatelessWidget {
  final AbyssalGame game;
  const PauseScreen(this.game, {super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      color: const Color(0xF2000000),
      alignment: Alignment.center,
      child: SafeArea(
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'PAUSED',
                style: TextStyle(
                  color: teal,
                  fontSize: 28,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 4,
                ),
              ),
              const SizedBox(height: 20),
              bigButton(
                label: 'Resume',
                icon: Icons.play_arrow,
                color: teal,
                onTap: game.resumeDive,
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 12,
                runSpacing: 12,
                alignment: WrapAlignment.center,
                children: [
                  bigButton(
                    label: 'Restart dive',
                    icon: Icons.replay,
                    color: Colors.white70,
                    onTap: () async {
                      if (await confirm(
                        context,
                        title: 'Restart this dive?',
                        body:
                            'You start over from the first wave, in the '
                            'same trench.',
                        action: 'Restart',
                      )) {
                        game.restartDive();
                      }
                    },
                  ),
                  bigButton(
                    label: 'Settings',
                    icon: Icons.settings,
                    color: Colors.white70,
                    onTap: () => game.overlays.add('settings'),
                  ),
                  bigButton(
                    label: 'Main menu',
                    icon: Icons.home_outlined,
                    color: Colors.white70,
                    onTap: () async {
                      if (await confirm(
                        context,
                        title: 'End this dive?',
                        body:
                            'Dives are not saved yet, so this one ends '
                            'here. Your Bestiary and records are kept.',
                        action: 'End dive',
                      )) {
                        game.toMenu();
                      }
                    },
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Opens on top of the title screen or the pause menu; back uncovers it.
class SettingsScreen extends StatefulWidget {
  final AbyssalGame game;
  const SettingsScreen(this.game, {super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  late final Future<PackageInfo> _info = PackageInfo.fromPlatform();
  bool _wiped = false;

  @override
  Widget build(BuildContext context) {
    final game = widget.game;
    final settings = game.settings;
    return Material(
      color: const Color(0xFF02070D),
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: Column(
            children: [
              Row(
                children: [
                  IconButton(
                    tooltip: 'Back',
                    icon: const Icon(Icons.arrow_back, color: Colors.white70),
                    onPressed: () => game.overlays.remove('settings'),
                  ),
                  const SizedBox(width: 8),
                  const Text(
                    'SETTINGS',
                    style: TextStyle(
                      color: teal,
                      fontSize: 24,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 4,
                    ),
                  ),
                ],
              ),
              Expanded(
                child: ListenableBuilder(
                  listenable: settings,
                  builder: (context, _) => ListView(
                    children: [
                      SwitchListTile(
                        title: const Text('Vibration'),
                        subtitle: const Text('Building, pings and losing hull'),
                        activeThumbColor: teal,
                        value: settings.vibration,
                        onChanged: (on) => settings.vibration = on,
                      ),
                      SwitchListTile(
                        title: const Text('Start next wave automatically'),
                        subtitle: const Text(
                          'A new zone still waits for you to build',
                        ),
                        activeThumbColor: teal,
                        value: settings.autoWave,
                        onChanged: (on) => settings.autoWave = on,
                      ),
                      ListTile(
                        title: const Text(
                          'Reset progress',
                          style: TextStyle(color: _danger),
                        ),
                        subtitle: Text(
                          _wiped
                              ? 'Bestiary and records cleared'
                              : 'Clears the Bestiary and records',
                        ),
                        onTap: () async {
                          if (await confirm(
                            context,
                            title: 'Reset all progress?',
                            body:
                                'This clears your Bestiary and records '
                                'for good.',
                            action: 'Reset',
                          )) {
                            game.codex.reset();
                            if (mounted) setState(() => _wiped = true);
                          }
                        },
                      ),
                      FutureBuilder(
                        future: _info,
                        builder: (context, snap) => ListTile(
                          title: const Text('Version'),
                          subtitle: Text(
                            snap.hasData
                                ? '${snap.data!.version}, '
                                      'build ${snap.data!.buildNumber}'
                                : 'Unknown',
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
