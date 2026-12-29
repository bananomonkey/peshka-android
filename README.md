<p align="center">
  <img src="docs/images/banner.png" alt="Peshka: Russian draughts analysis over draughts.io" width="100%">
</p>

<h1 align="center">Peshka: Russian draughts analysis for draughts.io</h1>

<p align="center">
  <a href="https://github.com/bananomonkey/peshka-android/releases/latest"><img alt="Latest release" src="https://img.shields.io/github/v/release/bananomonkey/peshka-android?style=flat-square&color=2563EB&label=release"></a>
  <a href="https://github.com/bananomonkey/peshka-android/releases"><img alt="Downloads" src="https://img.shields.io/github/downloads/bananomonkey/peshka-android/total?style=flat-square&color=46D778"></a>
  <a href="LICENSE"><img alt="License: GPL-3.0" src="https://img.shields.io/badge/license-GPL--3.0-blue?style=flat-square"></a>
  <img alt="Android 8.0+" src="https://img.shields.io/badge/Android-8.0%2B-3DDC84?style=flat-square&logo=android&logoColor=white">
</p>

<p align="center"><b>English</b>, <a href="README.ru.md">Русский</a>, <a href="https://bananomonkey.github.io/peshka-android/">Website</a></p>

**Peshka** (Russian *пешка*, "pawn") is a free, open-source Android app that watches a **Russian draughts 8×8**
game on **draughts.io** and helps you find the best move. It reads the board, the pieces and the turn from your
screen, searches with a built-in Go engine and shows the recommended move in a floating panel and a translucent
arrow over the game. Board recognition, the engine and the offline game run on the phone. The published 1.1.1
APK does not even request the `INTERNET` permission; 1.2.0 adds it only for a manual update check in Settings
(no background requests).

By default Peshka only suggests moves. If you turn on **auto-play** in Settings, an optional accessibility service
taps the move for your side on draughts.io. There is also a complete **offline game** against the built-in engine
on its own board, which works without any screen capture or accessibility service.

## Download

| File | Size | Android | ABIs |
|---|---|---|---|
| [Peshka-1.1.1.apk](https://github.com/bananomonkey/peshka-android/releases/download/v1.1.1/Peshka-1.1.1.apk) | 56.9 MiB (59,645,257 bytes) | 8.0+ (API 26) | `arm64-v8a`, `armeabi-v7a`, `x86_64` |

SHA-256 of `Peshka-1.1.1.apk`:
`185b25d7b364aef09e7e7d0f33723bbd2fed933c6b616b77756ba7c35a0902c5` (also attached as `SHA256SUMS.txt` to the
release). The APK is signed with the standard Android debug key for easy sideloading and is not on Google Play;
it uses the same signing key as 1.0.0 and 1.1.0, so it installs over them.
All releases: [github.com/bananomonkey/peshka-android/releases](https://github.com/bananomonkey/peshka-android/releases).
The manual update check described below is in the 1.2.0 source; the 1.1.1 APK above does not have it yet.

## What it does

- **Russian draughts 8×8 rules**: mandatory captures, men capture backwards, multi-capture series, flying kings,
  promotion to king during a series and continuing the capture, no capturing the same piece twice.
- **On-device board recognition** in Kotlin — no ML models, no OpenCV, no network. It finds the board, refines
  the 8×8 grid, classifies empty squares, white/black men and kings, and reads the last-move, mandatory-capture
  and gold-ring highlights, including warm wooden themes.
- **A real draughts engine** — a fork of [KapaSique/checkers-solver](https://github.com/KapaSique/checkers-solver)
  in Go (MIT): principal variation search, iterative deepening, aspiration windows, transposition table, late
  move reductions, futility pruning, killer/history heuristics, quiescence with mandatory captures and a
  positional evaluation. It always returns a legal move.
- **Floating panel and arrow** over draughts.io: status, your side, whose turn it is, recommendation, evaluation,
  depth, and an arrow for every mandatory capture (the best one bright, alternatives dimmer).
- **Correct turn tracking**: a legal move from the last accepted position decides the next turn even when a warm
  theme's grey squares point the other way, and the last accepted position survives recognition glitches, so
  the queue is not lost when a frame or two is unclear.
- **Hints only on your turn**: while the opponent is thinking, the recommendation, arrows and alternative
  captures are hidden.
- **Auto-play** (optional): taps only on your turn, taps strictly the first and last squares of the move path
  for multi-captures, recalculates tap coordinates from the latest detected board rectangle and never taps inside
  Peshka itself.
- **Offline game** against the engine on its own board: pick white or black, one of three strength levels
  (Fast, Standard, Strong), move by tapping a piece and its destination, choose between capture variants with
  move chips, and follow the game log. Undo a move, save and resume a game, export or import PDN, and play with
  draw detection (threefold repetition; 15 moves by each side with kings only and no captures). With auto-play
  enabled the bot also plays your moves locally, without the accessibility service.
- **Fair play**: Peshka is a training and analysis assistant. Settings and onboarding remind you that using
  hints or auto-play against other people without their consent is unfair.
- **Update check** (1.2.0): a **Check for updates** button in Settings asks the GitHub Releases API for the
  latest version, compares it with the installed one and offers **Download APK** / **Open release on GitHub**
  in the system browser. Nothing is checked in the background.
- **3 tabs** — Analysis, Game, Settings — with swipe navigation between them.
- **8 interface languages**: Русский, English, Español, Português, Français, Deutsch, Türkçe and 简体中文
  (Simplified Chinese). The choice is made on first launch and can be changed in Settings; it applies to the
  Flutter UI, the floating panel, the notification and native error messages.
- **No clutter**: no accounts, ads, analytics, calibration screen, diagnostics, manual position editor or
  "game variant" card.

<p align="center">
  <img src="docs/images/screens.png" alt="Peshka screens: Analysis, offline Game, Settings and the floating panel button legend" width="100%">
</p>

## The floating panel

The panel can be dragged by its header, collapsed, and stays on top of the game.

| Icon | Button | What it does |
|---|---|---|
| `⋮⋮` | Drag the panel | Moves the panel around the screen |
| `▾` / `▸` | Collapse or expand | Shrinks the panel to its header or opens it again |
| `⇄` | Switch whose turn it is | Manual turn override — the recommendation is recalculated immediately |
| `↗` | Open the Peshka app | Brings Peshka to the foreground |
| `↻` | Restart recognition | Forgets pending/uncertain frames and starts looking for a stable board again without stopping screen capture |
| `■` | Stop the analysis | Stops the foreground service, removes the panel and arrow |

The same legend with all six icons is shown inside the app in **Settings → Floating panel buttons**.

## How recognition works

1. **Board detection.** Row and column fill profiles (adaptive brightness percentiles) locate a dense strip;
   the detector verifies the 8×8 checker alternation and refines the grid by RGB gradients so cell borders
   match the real board.
2. **Cell background.** The background colour is estimated from the playable cell's corners, which tolerates
   highlights, overlays and dark corners.
3. **Pieces.** The share of pixels in the cell centre that differ from the background separates empty cells
   from pieces; median brightness separates light and dark pieces. A flat cell is empty; quarter consistency
   rejects glare and noise.
4. **Kings.** Gold crown pixels in the centre and a gold ring around the piece mark a king. Thresholds keep
   crowns apart from highlights and thin rims.
5. **Highlights.** Pink cells mean a mandatory capture; a gold ring marks the side that must capture; neutral
   grey squares mark the last move (on a warm wooden theme they can mark the move suggested for the side to
   move). Priority: pink → gold ring → grey.
6. **Own overlay protection.** `ArrowMask` covers the geometry of our own drawn arrows so a gold arrow never
   turns a man into a king or creates a phantom piece.
7. **Stability.** A position is accepted after two matching frames; short glitches (animations, selections) are
   bridged by a 1.1 s grace period. While the Peshka app itself is on screen, recognition pauses so it never
   analyses its own UI.

### Turn queue on hard frames

- **Warm grey squares.** On a warm wooden board, grey `[origin, destination]` squares can point at the side that
  is about to move, not the side that just moved. Peshka resolves the turn from a legal transition out of the
  previously accepted position; the legal mover wins over the grey highlight.
- **Uncertain stretches.** The last accepted position, its signature and its turn are kept separately from the
  short-lived "stable" snapshot and are cleared only when tracking really restarts (new session, resize, restart,
  side change). A long blink of the overlay or HUD therefore does not reset the turn queue.
- **Quick restart.** If recognition does drift, tap `↻` in the panel: pending history is dropped and the search
  for a stable board begins immediately, keeping MediaProjection and the foreground service alive.

## Auto-play (optional)

Auto-play is off by default and requires enabling the **Peshka — auto-play** accessibility service in Android
settings. When enabled and the analysis is active:

- the bot only taps when it is **your** turn and the position is stable;
- a multi-capture is sent as exactly **two taps** — the first square of the path and the last square
  `[path.first(), path.last()]` — never intermediate squares;
- tap coordinates are recomputed from the most recent detected board rectangle, so they follow a moved or
  resized game window;
- the bot never taps while the Peshka app is open, and never taps for the opponent.

## What is the offline game for?

The bot cannot see an external draughts.io board, so the **Game** tab gives you a full board of its own inside
Peshka. It is a complete game against the built-in Go engine: you move your pieces by tapping, the engine answers
for the opponent, and every capture variant is offered as a chip. It also keeps the game usable as a study tool:

- **Draw rules** — a draw is declared on threefold repetition of the same position and turn, or after 15 moves
  by each side (30 plies) with kings only and no captures.
- **Undo** — rewinds to the last position where it was your turn, removing the bot's reply and your move together.
- **Save and resume** — the current game (board, side, level, log and draw counters) is stored in the app's
  private storage on the phone; nothing leaves the device.
- **PDN export and import** — copy the game as PDN from a dialog, or paste a PDN/FEN to replay it. Imported moves
  are validated against the engine's legal moves.
- When several captures end on the same square, pick the variant with the move chip.

It is useful as:

- **training and analysis** of positions against the same engine that powers the suggestions;
- an **alternative** when you want to play a game without draughts.io or screen capture permissions;
- a **fallback** when screen capture or recognition is unavailable;
- a **demo of auto-play** without AccessibilityService: with auto-play enabled, the bot applies both your
  recommended move and the opponent's reply locally on the offline board.

## Privacy and permissions

Peshka has no Peshka servers, accounts, ads or analytics. The published 1.1.1 APK contains no internet
permission; 1.2.0 requests `INTERNET` only for the manual update check below. It requests:

- **Screen capture (`MediaProjection`)** — to read the game board while analysis is running; frames are processed
  in memory and never stored or sent anywhere.
- **Display over other apps** — to show the floating panel and arrow.
- **Notifications and a foreground service** — Android requires a visible notification while screen capture runs.
- **Accessibility service** (optional, off by default) — only to tap recommended moves on your turn; it never
  reads window content and ignores events while the Peshka app is in the foreground.
- **Internet** (`INTERNET`, 1.2.0+) — only when you tap **Check for updates** in Settings: reads the public
  GitHub Releases API for this repository to compare versions and lets you open the release or APK in the
  browser. No background checks, no telemetry, no uploaded settings or screen data.

See [PRIVACY.md](PRIVACY.md) for details (English and Russian).

## In action

Real games on draughts.io with Peshka running over them (user screenshots from a physical phone; panel builds
shown include earlier versions):

<p align="center">
  <img src="docs/images/action.png" alt="Peshka over draughts.io: multi-capture arrow on a dark theme, hint on a warm Chat Arena board, kings on warm board, hints hidden on the opponent's turn" width="100%">
</p>

| | |
|---|---|
| ![](docs/images/game/01-dark-multicapture.jpg) | ![](docs/images/game/03-dark-opponent-turn.jpg) |
| Multi-capture `g5 → e3 → c5` on the dark theme | Opponent's turn — hints hidden |
| ![](docs/images/game/04-chat-arena-warm.jpg) | ![](docs/images/game/05-chat-arena-hint.jpg) |
| Warm Chat Arena wooden theme, recognition in progress | Recommended `b2 → c3` with arrow on a warm board |
| ![](docs/images/game/06-chat-arena-capture.jpg) | ![](docs/images/game/07-warm-opponent-turn.jpg) |
| A king and an arrow on a warm board | Warm theme, opponent's turn — hints hidden |

The screenshots above were taken on a phone. The app UI screenshots in this README were captured on an Android 11
emulator; physical-device tests were done on a Tecno Spark 30 (see [Tested phones](#tested-phones)).

## Install and first run

1. Download `Peshka-1.1.1.apk` from [Releases](https://github.com/bananomonkey/peshka-android/releases/latest)
   and open it on the phone (allow installing from this source if Android asks).
2. On first launch choose the interface language. The **Analysis** tab opens.
3. Tap **Start analysis**. Android will ask for notifications, "display over other apps" and screen capture
   permission — allow them. The floating panel appears and the arrow is drawn on top of the game.
4. Switch to draughts.io (the `↗` button in the panel brings Peshka back). When the board is recognised, the
   panel shows the recommended move on your turn and hides hints on the opponent's turn.
5. Optional: in **Settings → Auto-play** enable the Peshka accessibility service, and set "Your side" to White,
   Black or Auto.

To stop, tap `■` in the panel or **Stop** in the app.

## Architecture

```
MediaProjection (ScreenCaptureManager.kt)
        │  ARGB frame
        ▼
Vision.kt: BoardDetector → refineGrid → PieceClassifier + highlights  (Kotlin, no ML/OpenCV)
        │  physical 8×8 board + highlighted / capture / pink / goldRing / warmTheme
        ▼
AnalysisController.kt: frame stabilisation, side & turn resolution, grace period,
        │  hiding opponent hints, FEN, stale-request cancellation, auto-play on lastBoardRect
        ├──► EngineBridge.kt ──► libgojni.so (Go, engine.aar) ──► move / score / depth
        ├──► FloatingPanelService.kt + OverlayViews.kt: panel and capture arrows
        ├──► PeshkaAccessibilityService.kt: optional auto-play taps [first, last]
        ├──► NativeStrings.kt: panel, notification and service error strings (8 languages)
        └──► MethodChannel / EventChannel ──► Flutter (Riverpod, Material 3)
                                                  ├── first-launch language onboarding
                                                  └── 3 tabs: Analysis · Game · Settings
```

### Flutter / Dart (`lib/`)

| File | Purpose |
|---|---|
| `main.dart`, `app.dart` | Entry point, `ProviderScope`, Material 3 theme, `HomeShell` with 3 tabs and swipe navigation |
| `screens/onboarding_screen.dart` | First-launch language picker (8 languages) |
| `screens/analysis_screen.dart` | Start/stop, permissions, status card, manual turn choice, recommendation or "opponent's turn" card |
| `screens/offline_screen.dart` | Offline game against the engine: side, level, board, move chips, history, local auto-play, undo, save/resume, PDN export/import, draw status |
| `offline_rules.dart`, `pdn.dart` | Offline draw tracker (threefold repetition, kings-only move limit), PDN reader/writer and FEN helpers |
| `screens/settings_screen.dart` | Language, side, panel and arrow options, auto-play + accessibility, performance presets, floating panel button legend |
| `widgets/board_view.dart`, `widgets/common.dart` | Board with selection/target highlights and shared cards/widgets |
| `i18n/strings.dart` | `AppLanguage`, `AppStrings` in 8 languages, localized statuses |
| `services/analysis_bridge.dart` | `MethodChannel` / `EventChannel` wrapper including `setLanguage` and offline engine calls |
| `state/analysis_providers.dart`, `state/language_providers.dart` | Riverpod state, settings, errors, language sync |
| `models.dart`, `checkers_position.dart` | JSON models, FEN, rotations, `applyMove`, coordinates, piece names |

### Android / Kotlin (`android/app/src/main/kotlin/io/checkersai/checkers_ai/`)

| File | Purpose |
|---|---|
| `MainActivity.kt` | Channels, permission flow (notifications → overlay → projection), service start, offline engine methods |
| `AnalysisController.kt` | Recognition stabilisation, accepted-position memory, turn queue, hints policy, engine requests, auto-play dispatch, restart |
| `AnalysisLogic.kt` | Pure JVM-testable heuristics: turn from highlights, `resolveTransitionTurn`, `hintHidden`, transitions, `AutoPlayLogic` |
| `Vision.kt` | `BoardDetector`, `refineGrid`, `PieceClassifier`, highlight detection, `ArrowMask`, `FrameData` |
| `PositionModel.kt` | FEN/PDN, physical/logical rotation, move application, FEN validation, piece counts |
| `EngineBridge.kt`, `OfflineEngine.kt` | JNI bridge to the Go engine and the serialized offline-game engine queue |
| `ScreenCaptureManager.kt` | `MediaProjection` + `ImageReader` frame source |
| `FloatingPanelService.kt`, `OverlayViews.kt` | Foreground service, panel, arrow overlay with capture alternatives |
| `PeshkaAccessibilityService.kt` | Optional auto-play gesture dispatch `[path.first(), path.last()]` |
| `NativeStrings.kt` | Localized native strings (8 languages) with `{1}`, `{2}` formatting |

### Engine (`native_engine/`)

- `upstream/` — the upstream KapaSique source snapshot (MIT, see `LICENSE-KapaSique-MIT.txt`).
- `engine/` — working engine copy: `eval.go` (positional evaluation), `search.go` (PVS, TT, LMR, time
  management), `moves.go`, `board.go` and tests.
- `mobileengine/` — gomobile facade (`Engine`).

## Tests

| Suite | Command | Result |
|---|---|---|
| Go engine: rules, perft, evaluation, search, alternative captures | `cd native_engine && go test ./...` | 27 tests passed |
| Kotlin JVM: `PositionModel` (17), `AnalysisLogic` (12), `Vision` (31), `NativeStrings` (2) | `cd android && ./gradlew :app:testDebugUnitTest` | 62 tests passed |
| Flutter/Dart: coordinates, FEN, models, localization, onboarding, widget flows, panel legend, Chinese UI, offline game, undo, save/resume, PDN export/import, draw rules and auto-play | `flutter test` | 69 tests passed |
| Static analysis | `dart analyze lib test` | No issues found |

**Real CV fixtures.** `android/app/src/test/resources/` contains 15 RGB frames decoded from real draughts.io
phone screenshots (1080×2460 and 1080×2280): start and midgame, different scales, HUD and highlights, the
diagnostics screen with no board (correctly rejected), warm wooden Chat Arena boards with kings, gold rings
and pink capture highlights, and frame `real_134845` from 19 December 2026 (8 white men, 5 black men, no
kings) which guards the warm-grey turn-queue fix. Synthetic tests add noise, glare, all five piece classes,
arrow masking and theme tolerance.

## Build from source

Requirements: Flutter 3.47 / Dart 3.13+, Android SDK 36, NDK 28.2, JDK 17+ (JDK 25 was used here), Go 1.26+ and
gomobile only if you change the Go engine. The prebuilt engine AAR is in `android/app/libs/engine.aar`.

```bash
# Go engine tests
cd native_engine && go test ./...

# Rebuild the engine AAR after changing Go code
cd native_engine && gomobile bind -target=android/arm64,android/arm,android/amd64 \
  -androidapi 26 -o ../android/app/libs/engine.aar ./mobileengine

# Kotlin unit tests
cd android && ./gradlew :app:testDebugUnitTest

# Flutter
flutter pub get
dart analyze lib test
flutter test
flutter build apk --release
```

`android/local.properties` must point to your Android SDK (`sdk.dir=...`) and Flutter SDK. On a headless Linux
machine pass `--offline` to Gradle if dependencies are cached.

Tools for the pictures in this repository:

```bash
python3 docs/tools/render_banner.py    # docs/images/banner.png, banner-ru.png
python3 docs/tools/render_screens.py   # docs/images/screens*.png
python3 docs/tools/render_action.py    # docs/images/action.png
python3 docs/tools/render_icon.py      # site icons
python3 tool/generate_icon.py          # launcher icon
```

## Limits

- **Tested on a Tecno Spark 30 and on an Android 11 emulator.** Peshka 1.0.0 was tested on a physical
  Tecno Spark 30 (see [Tested phones](#tested-phones)). The 1.0.0 release APK was also installed and smoke-tested
  on an Android 11 (API 30) x86_64 emulator: onboarding with 8 languages, 3 tabs, all screens and the floating
  panel in English, Russian and Chinese, start of screen capture, `↻` restart without crashing and stopping via
  `■`. The 1.1.x changes (offline undo/save/PDN/draw, fair play, multi-capture taps) and the 1.2.0 update check
  and translation pass are covered by Flutter widget and Kotlin JVM tests. Reports from other phones, themes
  and auto-play setups are welcome.
- **Recognition** is covered by 15 real screenshots and synthetic frames, but draughts.io themes keep changing;
  if a theme or scale is very different, Peshka honestly reports that the position could not be recognised
  instead of guessing. There is no manual calibration or position editor any more.
- **Offline game** implements local draw detection (threefold repetition; 15 moves by each side with kings only
  and no captures), undo, save/resume and PDN export/import, but has no manual board editor yet. PDN import
  replays and validates moves through the local engine; when several captures end on the same square, pick a
  variant with the move chip.
- **Signed with the debug key**, so the APK is suitable for sideloading and testing, not for Google Play.
- Only **Russian draughts 8×8** is supported; international 10×10 and English draughts are not implemented.
- **No network unless you ask for an update check**: there is no online leaderboard, cloud sync, telemetry or
  automatic background update check. Version 1.1.1 and older had no `INTERNET` permission at all; 1.2.0 uses it
  only for the manual button in Settings.

## Tested phones

| Phone | What was tested |
|---|---|
| Tecno Spark 30 | Peshka 1.0.0 on a physical phone |

The UI screenshots in this README and the release smoke test (onboarding, tabs, floating panel, `↻` restart and
`■` stop) were made on an Android 11 (API 30) x86_64 emulator; recognition is covered by real phone screenshots
and 15 fixtures.

Tried another phone? Send a [phone report](https://github.com/bananomonkey/peshka-android/issues/new?template=phone_report.yml); "everything works" helps too.

## Help the project

<p align="center">
  <a href="https://github.com/bananomonkey/peshka-android/issues/new?template=phone_report.yml"><img alt="Test on your phone" src="https://img.shields.io/badge/Test%20on%20your%20phone-46D778?style=for-the-badge" height="32"></a>
  &nbsp;
  <a href="https://github.com/bananomonkey/peshka-android/labels/translation"><img alt="Translate the app" src="https://img.shields.io/badge/Translate%20the%20app-FFB020?style=for-the-badge" height="32"></a>
  &nbsp;
  <a href="https://github.com/bananomonkey/peshka-android/issues/1"><img alt="Take a task" src="https://img.shields.io/badge/Take%20a%20task-9F7AEA?style=for-the-badge" height="32"></a>
  &nbsp;
  <a href="https://github.com/bananomonkey/peshka-android/issues/new?template=bug_report.yml"><img alt="Report a bug" src="https://img.shields.io/badge/Report%20a%20bug-FF5A5A?style=for-the-badge" height="32"></a>
</p>

Open tasks are in [issue #1](https://github.com/bananomonkey/peshka-android/issues/1); building, translating and
the code are in [CONTRIBUTING.md](CONTRIBUTING.md), and security reports go as in [SECURITY.md](SECURITY.md).
Peshka is free, with no paid version or ads. If it helps your game, a star on GitHub or a phone report helps
other draughts players find it.

## Contributing

Bug reports, phone reports, translations and pull requests are welcome — see [CONTRIBUTING.md](CONTRIBUTING.md)
and the issue templates. Open tasks are listed in [issue #1](https://github.com/bananomonkey/peshka-android/issues/1).

## License

Peshka is free software licensed under the **GNU General Public License v3.0** — see [LICENSE](LICENSE).
Third-party components and their licenses are listed in [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md).
