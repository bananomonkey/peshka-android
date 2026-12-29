# Native-speaker translation review

Peshka is translated into 8 interface languages: `ru`, `en`, `es`, `pt`, `fr`, `de`, `tr`, `zh`.
`ru` and `en` are the reference languages; the other six (`zh`, `es`, `pt`, `fr`, `de`, `tr`) were written
without a native-speaker review yet. Native speakers are invited to check wording, grammar and draughts
terminology and send fixes as a pull request or a comment on the language issue.

This page is the checklist for that review. It is linked from [issue #1](https://github.com/bananomonkey/peshka-android/issues/1)
and from [CONTRIBUTING.md](CONTRIBUTING.md).

## Where the strings live

| Layer | File | Notes |
|---|---|---|
| Flutter UI, onboarding, offline game, settings, fair-play note | `lib/i18n/strings.dart` | Every `_t(...)` call takes all 8 translations in the fixed order `ru, en, es, pt, fr, de, tr, zh`. |
| Floating panel, notification, service errors | `android/app/src/main/kotlin/io/checkersai/checkers_ai/NativeStrings.kt` | `table` maps a key to all 8 languages; placeholders are one-based `{1}`, `{2}`, … |
| Accessibility service label and description | `android/app/src/main/res/values*/strings.xml` | `values/` is `ru`; `values-en`, `-es`, `-pt`, `-fr`, `-de`, `-tr`, `-zh` are the rest. |

All 8 languages must stay in sync: if you add or change a key, update all 8 entries in `_t(...)` and all 8
entries in `NativeStrings.kt` (plus the matching `strings.xml` when the accessibility text changes). The app
falls back to Russian when a language is missing, but tests and users expect every language to be present.

## What to check in each language

1. **Meaning and tone** — compare with the English and Russian reference; the UI is short, calm and direct.
2. **Draughts terminology** — men/kings, mandatory capture, multi-capture, flying king, promotion, draw by
   repetition, 15-move rule. Use the wording players of Russian draughts actually use in that language.
3. **Placeholders** — `{1}`, `{2}` must be preserved exactly (same count, no translation of the braces).
4. **Length and layout** — labels, chips and panel lines must fit a 360 dp phone without clipping or overflow.
5. **Consistency** — the same term should be used in the Flutter UI, the native panel/notification and the
   accessibility service description.
6. **New offline/fair-play strings** — pay special attention to the latest strings: undo, save/resume, PDN
   export/import, draw reasons (`drawRepetition`, `drawKingMoves`), `fairPlayTitle`, `fairPlayNote`.

## Reference glossary

| English | Russian | Meaning |
|---|---|---|
| man | простая (шашка) | ordinary piece before promotion |
| king | дамка | promoted piece; a flying king in Russian draughts |
| mandatory capture | обязательное взятие | a capture must be played when available |
| multi-capture / capture series | серийное взятие / мультизахват | one move taking several pieces |
| flying king | дальнобойная дамка | a king moves any distance along a diagonal |
| promotion | превращение в дамку | a man reaching the last rank becomes a king |
| draw by repetition | ничья по повтору | threefold repetition of position + side to move |
| draw, 15 moves with kings only | ничья, 15 ходов дамками | 15 moves by each side with kings only and no captures |
| PDN | PDN | Portable Draughts Notation; keep the abbreviation |
| fair play | честная игра | fair-play reminder about hints and auto-play |

## Status

| Language | Code | Native-speaker review | Tracking issue |
|---|---|---|---|
| Russian | `ru` | reference | — |
| English | `en` | reference | — |
| Simplified Chinese | `zh` | reviewed by @chinalaunchkit (2026-12-29) | [#2](https://github.com/bananomonkey/peshka-android/issues/2) |
| Spanish | `es` | needed | [#3](https://github.com/bananomonkey/peshka-android/issues/3) |
| Portuguese | `pt` | needed | [#4](https://github.com/bananomonkey/peshka-android/issues/4) |
| French | `fr` | needed | [#5](https://github.com/bananomonkey/peshka-android/issues/5) |
| German | `de` | needed | [#6](https://github.com/bananomonkey/peshka-android/issues/6) |
| Turkish | `tr` | source-text suggestions by @AKM-8byte (2026-12-25, AI-assisted); layout check pending | [#7](https://github.com/bananomonkey/peshka-android/issues/7) |

When a language has been reviewed by a native speaker, add the reviewer's name/handle and date here and close
the language issue.

## Review checklist (copy into a pull request or issue comment)

- [ ] Flutter UI strings in `lib/i18n/strings.dart` read naturally and use correct draughts terms.
- [ ] Native panel/notification strings in `NativeStrings.kt` match the Flutter wording and keep `{1}`, `{2}`.
- [ ] Accessibility service label and description in `res/values-<lang>/strings.xml` are correct.
- [ ] New strings (`undoMove`, `saveGame`, `resumeGame`, `exportPdn`, `importPdn`, `pdnExportTitle`,
      `pdnImportTitle`, `pdnCopied`, `pdnImportFailed`, `pdnImported`, `drawPill`, `drawRepetition`,
      `drawKingMoves`, `fairPlayTitle`, `fairPlayNote`) reviewed.
- [ ] Checked on a 360 dp wide screen (or with the Flutter widget tests) for clipping and overflow.
- [ ] `dart analyze lib test` and `flutter test` pass after the changes.
- [ ] All 8 translations were updated together for any new or renamed string.

## Adding a fix

1. Edit the language entry in all three places above.
2. Run `dart analyze lib test` and `flutter test`.
3. Open a pull request with the language code in the title (for example `i18n(es): review Spanish strings`)
   or comment on the language issue with the suggested wording.
