import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'config.dart';

/// Bestiary text for each creature.
class BestiaryEntry {
  final String name;
  final String lore;
  final String trait;
  const BestiaryEntry(this.name, this.lore, this.trait);
}

const bestiary = <EnemyKind, BestiaryEntry>{
  EnemyKind.angler: BestiaryEntry(
    'Angler',
    'Its lure is the last light many things ever see.',
    'Lure glows even in the dark',
  ),
  EnemyKind.eel: BestiaryEntry(
    'Gulper Eel',
    "By the time the ping comes back, it's already somewhere else.",
    'Fast, fragile',
  ),
  EnemyKind.isopod: BestiaryEntry(
    'Giant Isopod',
    'Armoured scavenger. Slow, patient, and very hard to crack.',
    'Heavy armour, costs 2 lives',
  ),
  EnemyKind.cuttlefish: BestiaryEntry(
    'Cuttlefish',
    'Changes colour faster than sonar can describe it.',
    'Stays lit for half as long',
  ),
  EnemyKind.shoal: BestiaryEntry(
    'Lanternfish Shoal',
    'A hundred small fish pretending to be one big one.',
    'Bursts into fry when killed',
  ),
  EnemyKind.fry: BestiaryEntry(
    'Fry',
    'Small, quick, and very annoyed.',
    'Released by a dying shoal',
  ),
  EnemyKind.leviathan: BestiaryEntry(
    'Leviathan',
    'Some things in the deep are not meant to be seen. You will see this one.',
    'Boss. Eyes and silhouette always visible',
  ),
};

/// What the player has discovered, kept on the device between runs.
/// Without [prefs] (tests) everything lives in memory only.
class Codex extends ChangeNotifier {
  final SharedPreferences? prefs;
  final Map<EnemyKind, int> sighted = {};
  final Map<EnemyKind, int> killed = {};
  int deepestWave = 0;
  int wins = 0;

  Codex([this.prefs]) {
    final p = prefs;
    if (p == null) return;
    for (final k in EnemyKind.values) {
      sighted[k] = p.getInt('sighted.${k.name}') ?? 0;
      killed[k] = p.getInt('killed.${k.name}') ?? 0;
    }
    deepestWave = p.getInt('deepestWave') ?? 0;
    wins = p.getInt('wins') ?? 0;
  }

  static Future<Codex> load() async =>
      Codex(await SharedPreferences.getInstance());

  bool discovered(EnemyKind k) => (sighted[k] ?? 0) > 0;
  int get discoveredCount => EnemyKind.values.where(discovered).length;

  /// Records a sighting. Returns true the very first time.
  bool sight(EnemyKind k) {
    final first = !discovered(k);
    sighted[k] = (sighted[k] ?? 0) + 1;
    if (first) save();
    return first;
  }

  void kill(EnemyKind k) => killed[k] = (killed[k] ?? 0) + 1;

  void reachedWave(int wave) {
    if (wave > deepestWave) deepestWave = wave;
  }

  void won() => wins++;

  void reset() {
    sighted.clear();
    killed.clear();
    deepestWave = 0;
    wins = 0;
    save();
  }

  /// Counts change often, so callers flush at calm moments (wave end, death).
  void save() {
    final p = prefs;
    if (p != null) {
      for (final k in EnemyKind.values) {
        p.setInt('sighted.${k.name}', sighted[k] ?? 0);
        p.setInt('killed.${k.name}', killed[k] ?? 0);
      }
      p.setInt('deepestWave', deepestWave);
      p.setInt('wins', wins);
    }
    notifyListeners();
  }
}
