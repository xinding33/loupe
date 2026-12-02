# Loupe

Scars and invariants only. Anything a grep or `--help` can tell you doesn't go here.

## Invariants

- `make check` (strict swift-format lint, then every test) and `make app` must pass. Logic that
  can be tested without the game lives in `LoupeCore`, with tests. AppKit, ScreenCaptureKit,
  Vision and event posting stay in `Loupe`.
- No third-party dependencies.
- Only Xin tags. Pushing a `v*` tag publishes a release, updates the Homebrew cask, and every
  installed copy installs it within a day.
- The bundle identifier `io.github.xinding33.loupe` never changes. The Accessibility grant,
  settings and the cask hang off it. `Migration` carries data over from the old
  `local.artifactlens` / `ArtifactLens` names; keep it until no Artifact Lens install is left.
- Only `scripts/release.sh` stamps `LoupeBuild` = `release`. Local builds are signed with the
  same Developer ID, so that key is what stops a release overwriting one.
- The repo is public. Keep account emails, tokens, machine names, personal config, game UIDs and
  screenshots out of commits, logs pasted into docs, and PR text.
- Every build reads and writes the one `inventory.json`, so `Inventory` keeps records and fields it
  can't read. 0.8.0 and earlier don't: they refuse a file with a record they reject and drop fields
  they don't know when they save, and don't stop a second copy opening. Add inventory fields only
  as optional extras.
- Character weights drafted from Genshin Optimizer or guides stay in the gitignored `local/`
  folder until a role is reviewed. `tools/weights/` only writes there.
- Grading is advice only. Nothing but auto-press, Scan Inventory and Select Strongbox Fodder
  sends input to the game, and only while the game is frontmost. The scan only selects tiles
  and scrolls. Strongbox selection only ticks tiles, unticks them with their red −, locks
  pieces it judges worth keeping, and scrolls; with **Unlock locked Fodder** on, it also unlocks
  locked +0 pieces it judges Fodder, only to tick them at once. It never offers or presses Auto
  Add. Both act only on the shared window where nothing covers it, check every click against the
  game, and stop for good on any input from the user; a click already pressed is still released.

## Departures from the macOS utility defaults

- A regular Dock app with a main window, not a menu bar accessory: the dashboard, inventory and
  report flow need a window, and the overlay is a separate panel. It has a menu bar icon as well,
  for the reader's controls, and the icon can't be hidden. Settings stay out of the icon's menu.
- No login item. It's a tool you open to play.
- One copy at a time, release or development: `SingleCopy` offers to quit the open one, since each
  saves its whole inventory over the shared file.
- Capture uses `SCContentSharingPicker`, so it needs no Screen Recording grant. Only the features
  that send input (auto-press, Scan Inventory, Select Strongbox Fodder) need a permission
  (Accessibility).
- `make` wraps SwiftPM with `--disable-sandbox` and in-repo cache paths so agents can run it
  inside a sandbox. `scripts/build.sh` takes the same flags through `SWIFT_BUILD_FLAGS`.

## Hazards

<!-- Add each one the first time it costs a session: what happened, and what to do instead. -->
- The `LoupeTests` Vision tests fail inside a restricted process sandbox. Run them with the
  sandbox disabled.
