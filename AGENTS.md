# Agent notes

See CONTRIBUTING.md for running, testing and shipping.

## Code

- Flutter 3.47+ deprecates `package:flutter/material.dart`. Import
  `package:material_ui/material_ui.dart` instead.
- Game balance (costs, stats, path, waves) belongs in `lib/config.dart`, not
  scattered through components.
- Everything is drawn procedurally on the canvas. Don't add image assets
  unless asked.
- Avoid shader gradients, thick stroked paths and large stroked circles in
  `render`: they draw wrong under software GL (Xvfb, some drivers). Use banded
  rects / rrects, and `strokeRing` from `effects.dart` for circle outlines.
- Keep `flutter analyze` clean and `flutter test` passing. Add a headless
  `flame_test` case when changing game rules.

## GitHub Actions

- First-party `actions/*` only. No third-party actions; install tools with
  shell steps.
- Every `uses:` must be covered by `.github/workflows/actions.lock`. Run
  `gh actions-lock` after changing any `uses:`, and commit the lockfile.
- Workflow files use the `.yaml` extension.
