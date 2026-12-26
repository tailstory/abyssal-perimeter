# Design

## Pillars

1. **Seeing costs something.** The abyss is dark; sonar reveals, but sonar is loud.
2. **Every run is a different dive.** Seeded trenches, rosters and salvage picks.
3. **Short sessions.** A full run fits in a coffee break on a phone.

## Run structure (roguelite descent)

A run descends through four depth zones, three waves each:

| Zone | Roster adds | Feel |
| --- | --- | --- |
| Twilight | anglers, eels | learn the dark |
| Midnight | isopods, cuttlefish | armour and camouflage |
| Abyssal | shoals | swarms that split |
| Hadal | everything | ends with a leviathan |

- Each zone has a new trench generated from the run seed. Towers are recalled
  (full refund) when you descend, so every zone is a fresh layout puzzle.
- Waves are built from a zone roster and a growing threat budget, not hand-authored.
- After every cleared wave: pick **1 of 3 salvage cards** (credits, repairs, or
  stacking upgrades such as "Whale song: ping radius +25%").
- Win by clearing Hadal. Lose when the hull (lives) hits zero.

## Noise

Every ping adds noise; noise decays over time. Shown as a meter on the HUD.

- **Agitated** (40+): creatures swim faster.
- **Heard** (75+): an extra pack of hunters is drawn in (once per wave).

This makes "just spam buoys" a real trade-off.

## Creatures

| Creature | Trait |
| --- | --- |
| Angler | lure is always faintly visible |
| Eel | fast, fragile |
| Isopod | armoured, slow |
| Cuttlefish | camouflage: sonar reveals it for half as long |
| Shoal | splits into fry when killed |
| Leviathan | boss; silhouette and eyes always faintly visible |

## Menus

- The pause button stays in the same corner on every in-dive screen. Leaving
  the app mid-dive opens the pause menu.
- Nothing can be built or sold while paused.
- Tapping a built tower shows its reach and sells it for 75% of its cost, so
  placement still matters within a zone.
- Anything that can't be undone asks first.
- Dive again repeats a Daily dive with the same seed. Restart dive repeats the
  current trench.
- Automatic waves never start the first wave of a zone, since towers were just
  recalled.

## Later (not built yet)

- Saved dives with Continue on the main menu.
- How to play cards.
- More ways to see: flares (quiet, short, bright), hydrophones (silent, direction only), glow bait (pulls creatures off the path).
- Echo-eaters (invisible to sonar), mimics (fake lures).
- Leviathan variants with their own tricks (swallows a tower, needs two pings, blacks out lights).
- Two-path tower upgrades.
- Daily seed, and a Bestiary that fills in as you reveal creatures.
