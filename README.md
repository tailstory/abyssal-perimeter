# Abyssal Perimeter

A tiny deep sea tower defense in Flutter + [Flame](https://flame-engine.org).
The abyss is dark. Creatures crawl along the trench unseen until your **sonar
buoys** ping them. Guns can only aim at what sonar reveals. Survive 6 waves,
and kill the **leviathan** at the end.

## How to play

- Pick a tower in the bottom-left, then tap/click open water to build it.
  - **Sonar Buoy** (40): pings every couple of seconds, revealing anything nearby.
  - **Harpoon** (60): fast single-target shots. Only fires at revealed creatures.
  - **Depth Charge** (100): slow splash. The blast also hurts hidden creatures.
- **Next wave** starts the next wave. Clearing a wave pays a bonus.
- **PING** reveals the whole map for a moment (long cooldown).
- Little green lights are angler lures: something's there even if you can't see it.
- Red eyes in the dark mean the leviathan is here.

## Run it (Arch Linux)

One-time setup:

```sh
# Flutter SDK: the official tarball (AUR's flutter-bin lags behind; this
# project was built with Flutter 3.50.3)
mkdir -p ~/dev && cd ~/dev
curl -O https://storage.googleapis.com/flutter_infra_release/releases/stable/linux/flutter_linux_3.50.3-stable.tar.xz
tar xf flutter_linux_3.50.3-stable.tar.xz && rm flutter_linux_3.50.3-stable.tar.xz
echo 'export PATH="$HOME/dev/flutter/bin:$PATH"' >> ~/.bashrc   # or ~/.zshrc
export PATH="$HOME/dev/flutter/bin:$PATH"

# What Linux desktop builds need
sudo pacman -S --needed clang cmake ninja pkgconf gtk3
flutter doctor                # "Linux toolchain" should be a green tick
```

Then, from this folder:

```sh
flutter pub get
flutter run -d linux          # opens a desktop window
```

While it runs, press `r` in the terminal to hot reload after editing code
(try changing numbers in `lib/config.dart`), `R` to restart, `q` to quit.

### On your iPhone (no Mac needed)

iOS apps can only be built on macOS, so a GitHub-hosted Mac builds it and
uploads it to TestFlight (`.github/workflows/testflight.yaml`). One-time setup:

1. **Register the bundle ID.** [developer.apple.com](https://developer.apple.com/account/resources/identifiers/list)
   > Identifiers > + > App IDs > App. Bundle ID (explicit): `com.tailstory.abyssalPerimeter`.
2. **Create the app.** [App Store Connect](https://appstoreconnect.apple.com/apps) > + > New App.
   Platform iOS, name "Abyssal Perimeter", pick that bundle ID, any SKU (e.g. `abyssal-perimeter`).
3. **Make an API key.** App Store Connect > Users and Access > Integrations >
   App Store Connect API > Team Keys > +, access **App Manager**. Download the
   `.p8` (only downloadable once). Note the **Key ID** and the **Issuer ID** shown above the list.
4. **Make a signing key** on your machine:
   `ssh-keygen -t rsa -b 2048 -m PEM -f ios_cert_key -q -N ""`
   (keep `ios_cert_key` somewhere safe; don't commit it).
5. **Add repo secrets** (GitHub repo > Settings > Secrets and variables > Actions):
   - `APP_STORE_CONNECT_ISSUER_ID`
   - `APP_STORE_CONNECT_KEY_IDENTIFIER`
   - `APP_STORE_CONNECT_PRIVATE_KEY`: the whole contents of the `.p8` file
   - `CERTIFICATE_PRIVATE_KEY`: the whole contents of `ios_cert_key`
6. Install **TestFlight** from the App Store on your iPhone.

Then each time you want it on your phone: GitHub > Actions > TestFlight >
Run workflow. After ~10-15 min of build plus a few minutes of Apple
processing, the build shows up in TestFlight (as the account holder you're
an internal tester; if not, add yourself under the app's TestFlight > Internal Testing).

Note: on a private repo, macOS runner minutes count 10x against the free
Actions quota (2,000 min/month on the free plan, so roughly 10+ builds).

### Android

Install Android Studio for the SDK, then `flutter run` with a phone plugged in
(USB debugging on), or `flutter build apk --release`.

## Tests

`flutter test` runs two headless games: one fully defended (must win), one
undefended (must lose).

## Where things live

| File | What |
| --- | --- |
| `lib/config.dart` | All tuning: costs, damage, enemy stats, the path, the waves |
| `lib/game.dart` | Game loop, money/lives, placing towers, spawning waves |
| `lib/enemy.dart` | Creatures and how they're drawn |
| `lib/tower.dart` | Towers, targeting, firing |
| `lib/effects.dart` | Sonar rings, projectiles, explosions, marine snow |
| `lib/hud.dart` | Flutter UI on top: buttons, stats, win/lose screen |
| `.github/workflows/` | CI (analyze + test) and the TestFlight build |

Everything is drawn with code (circles, lines, paths), no image assets.
