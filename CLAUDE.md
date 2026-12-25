# Mini Crab (macOS)

Menu bar app that shows Claude plan limits (5h session, week, Fable) with Clawd the crab and a live sky.
A Swift port of [Enhed/clawd-usage-winwidget](https://github.com/Enhed/clawd-usage-winwidget) (PowerShell/WPF, MIT).
Reference clone of the original (read-only, may be gone): the session scratchpad `repo/src`; its `docs/PORTING.md` is the spec.

Status and backlog: `docs/STATUS.md`. Keep it current: move items when they are done or pushed back.
Original vs ours, feature by feature: `docs/PARITY.md`. Making skins, moves and sky sprites: `docs/CREATING-ART.md`.

## Layout
- `Sources/MiniCrabCore`: no UI, testable. `Usage.swift` (probe + parser), `Sessions.swift` (+ git/worktree), `Status.swift`, `Format.swift`, `Clawd.swift` (pixel map, sequences, skins), `Mascot.swift` (mood/walk state machine), `History.swift` (5h/week samples + project scan of the transcripts), `Sky.swift` (weather, sun, moon, sim), `ClaudeSettings.swift` (order-keeping JSON editor for `~/.claude/settings.json`).
- `Sources/MiniCrab`: SwiftUI. `App.swift` (MenuBarExtra + bar label), `PanelView.swift`, `Scene.swift` (sky/Clawd canvas), `Model.swift` (polling), `Location.swift`, `HistoryView.swift` (24h / week chart), `Prefs.swift` (every user choice + themes), `Strings.swift` / `StringsClaude.swift` (all text, en + pt), `SettingsView.swift` / `SettingsUI.swift` / `ClaudeSettingsView.swift` (settings window), `FloatingWidget.swift` (the floating card / bubble in its own NSPanel), `Snapshot.swift` (dev aid).
- `Sources/MiniCrab/skins/*.txt`: built-in skins (copied from the original, MIT). Own skins: `~/Library/Application Support/MiniCrab/skins`.
- Mascot/sky code keeps the original's units (Px 2.0, Py 2.2); the view scales by `SceneModel.scale`.

## Commands
```
S=$HOME/Library/Caches/minicrab-build
swift build --scratch-path $S
swift test  --scratch-path $S
./scripts/bundle.sh                     # builds and signs ~/Applications/MiniCrab.app
$S/debug/MiniCrab --snapshot DIR     # panel.png with live data, no screen-recording permission needed
$S/debug/MiniCrab --settings DIR     # settings-<tab>.png (env MINICRAB_LANG=pt for Portuguese)
$S/debug/MiniCrab --float-test DIR   # opens the REAL floating window and writes float-*.png of the screen around it (own windows only: no permission needed)
$S/debug/MiniCrab --scenes DIR       # sheet.png: Clawd + sky in 8 situations
                                        # env MINICRAB_SKIN=<id> and MINICRAB_SKINS_DIR=<folder> preview a skin
```
`--snapshot` accepts env `MINICRAB_LAT`, `MINICRAB_LON`, `MINICRAB_TICKS`, `MINICRAB_DETAILS`, `MINICRAB_MORE`, `MINICRAB_PERIOD=week`, `MINICRAB_FAKE_HISTORY` (a made-up week for the chart). Both modes quit by themselves; on a build error the old binary
may run instead, so check the build output first.

## Gotchas (each one cost time)
- `screencapture` shows no windows (no screen-recording permission), but the app can capture **its own** windows: `--float-test` calls `CGWindowListCreateImage` through `dlsym` (the symbol is marked unavailable in the SDK). Use it to check real windows, glass included. `ImageRenderer` cannot draw AppKit-backed views (Menu, DragHandle show as a yellow "prohibited" sign) nor a ScrollView.
- **Build outside `~/Documents`.** Its file provider adds xattrs and `codesign` fails with "detritus not allowed". Hence `--scratch-path` and the app in `~/Applications`.
- **`claude` needs `USER` in the environment.** From Finder the env is nearly empty and `claude -p /usage` then prints a cost summary, not the limits. `ClaudeCLI.exec` sets HOME/USER/LOGNAME/PATH.
- **`/usage` text differs from PORTING.md**: `resets Oct 17 at 6:59pm` (no comma). The Fable line can be missing. No `resets` means the window has not started (0%). Parser tolerates all of it; see tests.
- **Sessions `procStart` is UTC** (`Sat Oct 17 17:05:28 2026`), not local. Compared with `sysctl` start time, 5 s drift.
- Never run `/usage` through a shell that rewrites paths (Git Bash): it spends tokens. We spawn with an argv array.
- `MenuBarExtra` label drops custom shapes: the two mini bars are rendered with `ImageRenderer` to a bitmap.
- SwiftPM resources: `bundle.sh` must copy `MiniCrab_MiniCrab.bundle` into `Contents/Resources`, or `Bundle.module` crashes on launch.
- Failures of the usage probe go to `~/Library/Logs/MiniCrab.log`.

## Release
1. Put the new number in `VERSION`; move the `[Unreleased]` notes of `CHANGELOG.md` under a new `## [x.y.z] - date` heading.
2. `swift test`, `./scripts/bundle.sh`, look at the app.
3. `./scripts/package.sh` makes `dist/MiniCrab-X.Y.Z-macos.zip` (+ `.sha256`, universal). It signs with the Developer ID and notarizes (needs the `minicrab-notary` keychain login); check it does not print "NOT notarized".
4. Commit, `git tag -a vX.Y.Z`, push with the tag, and `gh release create vX.Y.Z --notes-file <the changelog entry> dist/*.zip dist/*.sha256`. End the notes with the line ``SHA-256: `<hash from dist/*.sha256>` ``.
   Then verify what was published: `gh release download vX.Y.Z -D <empty folder>` and, in it, `shasum -a 256 -c *.sha256` must say OK, with the same hash as in the notes. Only then go on to the cask.
5. Bump `version` and `sha256` (from `dist/*.sha256`) in `Casks/mini-crab.rb` of the tap repo `kaichn/homebrew-tap`, commit and push.
Screenshots and GIFs for the README come from the app itself: `--readme`, `--float-test`, `--float-gif`, `--gifs`, `--alerts`, `--banner` (see "Development" in `docs/GUIDE.md`). Use `MINICRAB_DEMO=1` for made-up data, or `MINICRAB_REDACT=1` with real use (names replaced). Never put real session names, e-mails or paths in a picture.

## Project routine
- The public plan is `ROADMAP.md`; each item links to an issue. Add or close issues as the work moves, and keep `docs/STATUS.md` (the working log) and `CHANGELOG.md` (*Unreleased*) current with every change.
- Commit with your own git identity. Never force-push.
- `docs/STATUS.md`, `ROADMAP.md`, `docs/PARITY.md` and `docs/OBSERVABILITY.md` are the history of Claudy Usage, the project this is forked from.

## Text
Never hard-code a user-facing string: add the key to `Strings.swift` in both languages (`L.t("key", args)`). The core returns keys and data, the UI words them.
Snapshots must not write to the real files (`AppModel.persist = false`); a fake week once leaked into the real history.

## Decisions
- No login in the app: it reuses the Claude Code login through `claude -p /usage`.
- Not ported on purpose: the original's self-update (downloads and runs code), IP geolocation (`ipwho.is`, replaced by CoreLocation), the Windows "advisor".
- Chat/tasks (phase 5) must stay read-only by default; actions run only after a click.
- Code style: match the existing files; comments say why, in English; one file per domain.
