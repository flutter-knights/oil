# Audit — backup / backup-copies-sheet (اختار نسخة)

Modal bottom sheet over dimmed `/settings`. Picks one of up to 3 Drive copies (newest-first) to
restore; tapping a row pops that `BackupCopy` → opens the restore-confirm sheet. Built from
`AppBottomSheet` + `DividedList` + `AppListTile`.

**No `before/` images** (`figma_captured: false`) — audited from code: `backup_copies_sheet.dart`,
`backup_text.dart`, `backup_copy.dart`, `backup_card.dart`, and the composed kit.

Skills: `design:design-critique`, `design:accessibility-review`, `design:ux-copy`.

## Findings

| # | Pri | Axis | Finding |
|---|-----|------|---------|
| 1 | P1 | affordance/scope | Rows **never name the action**. Each is title-only + a generic forward chevron (`AppListTile` default `showChevron:true`, `backup_copies_sheet.dart:31`); the word «استرجاع» appears only in the later confirm sheet. Scope expects a «استرجاع» affordance per row. Tap→confirm flow is sound, but the picker gives no verb — add an `AppListTile.trailing` «استرجاع» text/icon per row. |
| 2 | P2 | density/scannability | Row shows **only** date-time (`backupWhen` → «النهارده 3:40 م»). `BackupCopy` holds `size:int`, never shown. When 2–3 copies share a day they differ by time alone. Put size on the `subtitle` line (not a middle-dot chain — brief rule 11). Cost: a new byte formatter in `AppFormat` + one ARB string. |
| 3 | P2 | a11y (SR) | Row `button` Semantics announces just «النهارده 3:40 م» — a time, no verb. The header «اختار نسخة» gives context (announced as header), so it's usable, but a label «استرجاع نسخة {day} {time}» is clearer. (`app_list_tile.dart:98`) |
| 4 | P2 | consistency/tone | Header icon `AppIcons.restore` left at default `tone: neutral` → grey500 glyph in a grey050 circle on the **white** sheet: the circle nearly vanishes. Siblings tone their header icon — `found_copies_sheet.dart:24` uses `AppTone.info`, `restore_confirm_sheet.dart` uses `warning`. Give this one `AppTone.info` for a visible, meaningful cue. |
| 5 | P2 | empty state | Empty never opens the sheet: `_chooseCopy` checks `copies.isEmpty` first and shows a **red** `showError` snackbar «مفيش نسخ على حساب جوجل ده» (`backup_card.dart:95-96`). "No copies yet" is an empty state, not an error — red mis-signals. Prefer a neutral/info snackbar (or `CustomEmptyView` in an opened sheet). |
| 6 | P2 | scope | Scope names a «نسخة جديدة» primary; code has none (backup runs from the card's «نسخ دلوقتي»). Keep the sheet restore-only and drop that primary — a second backup path here duplicates the card. Don't invent it. |

RTL/bidi note (passing): `backupDayTime` «{day} {time}» is concatenated raw (`backup_text.dart`), and
the time «3:40 م» carries no isolate — but the Unicode bidi algorithm keeps `3:40` as one numeric run,
and siblings (`restore_confirm_sheet`, `backupPill`) use the same `backupWhen` unwrapped. No reorder
expected; confirm on device. Latin digits via `latn` ✅.

## Contrast (sheet bg = white, `light_theme.dart:155`)

| Element | FG | BG | Ratio | Pass |
|---|---|---|---|---|
| Row title `TS.semi14` | grey950 | white | ~17.7:1 | ✅ |
| Chevron icon | grey500 | white | ~4.8:1 | ✅ (non-text 3:1) |
| Header glyph (neutral) | grey500 | grey050 circle | ~4.5:1 | ✅ glyph; the circle, not the icon, is the weak cue (#4) |

Targets: `AppListTile` enforces `minHeight:48` ✅. Text-scale 1.3×: title `maxLines:2` ellipsis, short
string, no overflow risk ✅.

## States for variant builders

- **populated:** the only state the sheet draws — 1–3 rows, newest-first, divided.
- **loading:** never reaches the sheet; the card's restore button shows `isLoading` for
  `BackupStatus.choosing` (`backup_card.dart:30-32, 220`). Draw it as the dimmed host's spinning button.
- **empty:** never opens the sheet (#5) — draw the host settings screen with the «مفيش نسخ…» snackbar.

## Copy (ARB, keep register)

- «اختار نسخة» (`backupChoose`) — good Egyptian imperative; keep.
- Row «النهارده 3:40 م» — warm, consistent with «امبارح»; keep. If size added, put «2.4 ميجا» on the subtitle line, not a middle-dot chain after the time.
- SR label proposal (new): «استرجاع نسخة {day} {time}» — states the verb.
- `backupNoCopies` «مفيش نسخ على حساب جوجل ده» — copy is fine; its red *error* presentation is the issue (#5).

## What works

- Correct two-step safety: pick (this sheet) → confirm (`restore_confirm_sheet`, warning tone + FormFooter).
- Pure kit reuse (`AppBottomSheet`/`DividedList`/`AppListTile`) — zero bespoke widgets, cheap to ship.
- Short by design (≤3 rows), dividers between, 48dp rows — scannable and dense-right for a counter.
- Relative-day copy («النهارده»/«امبارح») matches the app's established voice.

## Skills used

design:design-critique · design:accessibility-review · design:ux-copy
