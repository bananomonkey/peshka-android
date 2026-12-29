# Changelog

All notable changes to Peshka. Versions follow `versionName` in `pubspec.yaml`; each release's notes are taken
from its section here.

## Unreleased — 1.2.0

### Updates

- Added a **Settings → Updates** card with a manual **Check for updates** button. It calls the public GitHub
  Releases API for `bananamonkey/peshka-android`, compares the latest release tag with the installed version and
  shows either "up to date" or the available version with **Download APK** and **Open release on GitHub** buttons.
- The check runs only when the button is tapped: no automatic or background requests, no telemetry. Added the
  `INTERNET` permission for this check and tightened external links to `draughts.io` and this repository's GitHub
  paths through `UpdateLogic.isAllowedExternalUrl`.
- New Kotlin `UpdateLogic`/`UpdateChecker` and Flutter bridge method `checkForUpdate`; errors are reported honestly
  and fall back to the browser button. Updated `localNote` in all 8 languages to say the internet is used only for
  the update check.

### Translations

- Independent AI/self-review pass over es, pt, fr, de, tr and zh across `strings.dart`, `NativeStrings.kt` and
  the accessibility service descriptions: fixed grammar/agreement, French typography and `Trait`, German
  `Am Zug`/`Umwandlung zur Dame`/`Stein`, Portuguese `jogo automático`, Spanish draughts terms (`Mate`, `Ficha`),
  Chinese square/king terminology, Turkish `Pozisyon`/`sıra sizde`, overlay and capture wording, and aligned
  native panel strings with the Flutter UI.
- Added update-check strings in all 8 languages. As noted in `TRANSLATION_REVIEW.md`, AI/self review is not a
  native-speaker review: native-speaker confirmation is still wanted for es, pt, fr, de and tr (issues #3–#7).

### Tests and docs

- Added Kotlin `UpdateLogicTest` (version comparison, URL allowlist, release JSON parsing) and Flutter widget tests
  for up-to-date, update-available and failure/browser-fallback states. Totals: 73 Flutter/Dart and 68 Kotlin JVM
  tests (Go engine tests unchanged at 27).
- Updated README (English/Russian), privacy policy, security policy, website, issue template and changelog to
  disclose the optional `INTERNET` permission starting in 1.2.0 and to state that the published 1.1.1 APK still
  has no internet permission.

## 1.1.1 — 2026-12-29

### Translations

- Applied Chinese review suggestions (#2): 局面 for position, 轮到白方/轮到黑方 and 轮到你/轮到对手 for
  turn wording, 录制屏幕 for screen-capture wording, 电脑 for the bot, 强 for the Strong level, 导入 for
  loading a PDN, 暂无保存的对局, 你执哪方, plus matching native panel and accessibility strings.
- Applied Turkish review suggestions (#7): “Taş alma:”, “Sıra beyazda/siyahta”, “Rakibin sırası”,
  “Geçerli hamleler”, “Erişilebilirlik ayarlarını aç”, draw/15-move and fair-play wording, plus matching
  native panel and accessibility strings.

### Tests

- Added Kotlin and Flutter regression tests for multi-capture moves: auto-play sends only two taps
  (`path.first()` and `path.last()`) even for a four-capture path, and the offline game selects the final
  landing square and offers move chips when several capture routes share the same start and end.

### Packaging and tests

- Release APK `Peshka-1.1.1.apk` for Android 8.0+ (API 26), ABIs `arm64-v8a`, `armeabi-v7a`, `x86_64`, with no
  `INTERNET` permission, signed with the same debug key as 1.0.0 and 1.1.0 so it installs over them.
- Tests: 70 Flutter/Dart, 27 Go and 62 Kotlin JVM; CI also checks documentation links, images and anchors.

## 1.1.0 — 2026-12-20

### Offline game

- Draw detection: threefold repetition of the same position and turn, and 15 moves by each side (30 plies)
  with kings only and no captures; the draw reason is shown in the status card and saved with the game.
- Undo: rewinds to the last position where it was the human's turn, removing the bot reply and the human move
  together.
- Save and resume: the current offline game (board, side, level, log and draw counters) is stored in
  `SharedPreferences` on the phone under `offline_saved_game_v1`.
- PDN export (dialog with copy-to-clipboard) and PDN/FEN import with move replay and validation through the local
  engine.
- New `lib/pdn.dart` (PDN parser/builder, FEN helpers) and `lib/offline_rules.dart` (`DrawTracker`), plus
  `CheckersPosition.fromFen`; new unit tests in `test/pdn_and_rules_test.dart` and widget tests for undo,
  save/resume and PDN export/import.

### Interface and settings

- Fair-play card in Settings and a fair-play note on the first-launch onboarding screen, localized in all
  8 languages: hints and auto-play against other people without their consent are unfair.

### Banners and screenshots

- Changed the banner accents (`docs/tools/render_banner.py`) from amber to blue `#2563EB`, matching the release
  badge, and regenerated `docs/images/banner.png` and `docs/images/banner-ru.png`.
- Restored the original unmasked real-game screenshots (`01`, `03`–`07`) and regenerated `action.png`.

### CI

- Added a documentation check job to CI: verifies relative links, images and anchors in Markdown and the
  website, and checks that local images referenced by the READMEs and pages exist.

### Documentation

- Documented physical-device testing on a Tecno Spark 30 (README, website, CONTRIBUTING and phone report form).
- Added a "Help the project" / «Помочь проекту» block with badges for phone reports, translations, open tasks
  ([issue #1](https://github.com/bananomonkey/peshka-android/issues/1)) and bug reports.
- Removed the unsuccessful recognition screenshot `docs/images/game/02-dark-board.jpg` and regenerated
  `action.png`.
- Documented the new offline features (undo, save/resume, PDN export/import, draw detection) and the fair-play
  reminder in the READMEs, website and FAQ; updated the "known limits" text accordingly.
- Started a native-speaker translation review checklist with per-language tasks (`zh`, `es`, `pt`, `fr`, `de`,
  `tr`; `ru` and `en` are the reference) — see [TRANSLATION_REVIEW.md](TRANSLATION_REVIEW.md) and language
  issues #2–#7.

### Packaging and tests

- Release APK `Peshka-1.1.0.apk` for Android 8.0+ (API 26), ABIs `arm64-v8a`, `armeabi-v7a`, `x86_64`, with no
  `INTERNET` permission, signed with the same debug key as 1.0.0 so it installs over it.
- Tests: 69 Flutter/Dart (11 new), 27 Go and 62 Kotlin JVM; CI also checks documentation links, images and
  anchors.

## 1.0.0 — 2026-12-19

First public release of **Peshka**: on-device Russian draughts 8×8 analysis for draughts.io, a floating panel
and arrow, optional auto-play, and an offline game against the built-in Go engine.

### Analysis and recognition

- On-device Kotlin vision pipeline (no ML models, no OpenCV, no network): adaptive board detection with RGB
  gradient grid refinement, five piece classes (empty, white/black men and kings), warm and cool theme support,
  last-move / mandatory-capture / gold-ring highlights and own-arrow masking.
- Turn queue memory: the last accepted position, its signature and its turn survive uncertain stretches
  (overlay redraws, animations, HUD flashes). Legal transitions from the previous position decide the next turn,
  so warm wooden themes whose grey squares mark the current side's suggested move no longer lose the turn.
- Hints, arrows and alternative captures are hidden on the opponent's turn.
- Multi-capture arrows draw the whole capture path; the best move is bright, alternative captures are dimmer.
- Optional auto-play through an accessibility service: only on your turn, exactly two taps
  `[path.first(), path.last()]` for multi-captures, coordinates recomputed from the latest board rectangle, and
  never active while the Peshka app is in front.

### Floating panel

- Draggable, collapsible, translucent panel with status, side, turn, move, evaluation and search depth.
- Panel buttons: drag `⋮⋮`, collapse/expand `▾/▸`, switch turn `⇄`, open app `↗`, quick recognition restart `↻`,
  stop `■`.
- Fixed native string formatting (`{1}`, `{2}`, … placeholders were rendered with an off-by-one bug).
- Added a button legend with the same icons in Settings → Floating panel buttons.
- Quick restart `↻` drops pending/uncertain history and starts looking for a stable board again while keeping
  MediaProjection and the foreground service alive.

### Offline game

- Complete offline game against the built-in Go engine on its own board: side choice, three bot levels
  (Fast, Standard, Strong), tap-to-move with selection and target highlights, move chips for multi-capture
  variants, and a game log.
- When auto-play is enabled, the bot applies both your recommended move and the opponent's reply locally on the
  offline board, without using AccessibilityService.

### Interface and languages

- Three tabs — Analysis, Game, Settings — with swipe navigation; removed calibration, Diagnostics, the manual
  position editor and the "game variant" card.
- New **Simplified Chinese (zh)** localization across the Flutter UI, onboarding, native panel/notification
  strings and the accessibility service description.
- Eight interface languages in total: Русский, English, Español, Português, Français, Deutsch, Türkçe, 简体中文.
- Performance presets for a ~5-minute game: 5 minutes per player, Fast move, Max accuracy.

### Engine

- Vendored Go engine (fork of KapaSique/checkers-solver, MIT): PVS with iterative deepening, aspiration windows,
  transposition table, LMR, futility pruning, killer/history heuristics, quiescence with mandatory captures and
  a positional evaluation. Always returns a legal move.

### Packaging and docs

- Release APK `Peshka-1.0.0.apk` for Android 8.0+ (API 26), ABIs `arm64-v8a`, `armeabi-v7a`, `x86_64`, with no
  `INTERNET` permission.
- Bilingual README (English / Russian), website with GitHub Pages, privacy policy, contributing guide,
  third-party notices, issue templates.
- Tests: 27 Go, 62 Kotlin JVM, 58 Flutter/Dart, including 15 real-screen fixtures and the `real_134845`
  warm-theme turn-queue regression.
