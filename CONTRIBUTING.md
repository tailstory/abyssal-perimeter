# Contributing

## Toolchain

Flutter **3.50.3** (stable), matching `FLUTTER_VERSION` in the workflows.
Use the official SDK; distro packages tend to lag behind.

## Run

```sh
flutter pub get
flutter run -d linux    # r = hot reload, R = restart, q = quit
```

## Check

```sh
flutter analyze
flutter test            # headless games: a defended run must win, an undefended one must lose
```

CI runs both on every push and PR.

## Ship to TestFlight

Actions > **TestFlight** > Run workflow. It builds on GitHub's `xcode-27` macOS
image, signs with the App Store Connect API, and uploads. The build number is
the workflow run number.

Secrets live in the `testflight` environment:

| Secret | What |
| --- | --- |
| `APP_STORE_CONNECT_ISSUER_ID` | API key issuer ID |
| `APP_STORE_CONNECT_KEY_IDENTIFIER` | API key ID |
| `APP_STORE_CONNECT_PRIVATE_KEY` | Contents of the `.p8` |
| `CERTIFICATE_PRIVATE_KEY` | RSA key (PEM) the distribution certificate is tied to |

App IDs: iOS `dev.tailstory.abyssalPerimeter`, Android
`dev.tailstory.abyssalperimeter`. Both are effectively permanent once published.
