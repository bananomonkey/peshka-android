# Changelog

All notable changes to Peshka. Versions follow `versionName` in `pubspec.yaml`; each release's notes are taken
from its section here.

## Unreleased

### Documentation

- Documented physical-device testing on a Tecno Spark 30 (README, website, CONTRIBUTING and phone report form).
- Added a "Help the project" / «Помочь проекту» block with badges for phone reports, translations, open tasks
  ([issue #1](https://github.com/bananomonkey/peshka-android/issues/1)) and bug reports.
- Removed the unsuccessful recognition screenshot `docs/images/game/02-dark-board.jpg`, blurred the third-party
  ad banners in `01-dark-multicapture.jpg` and `03-dark-opponent-turn.jpg`, and regenerated `action.png`.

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
