# Code review — issue #22 (Excel export)

**Date:** 2026-10-09
**Scope:** `8c19568..0609a25` on `22-excel-export-profits-sales-stock-shortages-and-customers-12`: `excel_plus` and
`share_plus`, `AppFormat.fileMonth` and `fileDate`, `runningLow` on products' model, `getStatements()` on debts, the
tonal button's icon colour and `CustomElevatedButton.iconSize`, the export strings, `lib/features/export/` (models,
the month reads, `ExportCubit`, the xlsx writer, the five files, `ExportCard`), 09's `extraCard` slot filled by the
router, and the docs.
**Method:** before execution, the plan's 11 tasks were replayed in order in one clean worktree (every edit matched,
1133 tests green). Tasks 1–4 (small, independent, fully specified) went to one implementer and one reviewer; Tasks
5–11 each had a fresh implementer and a fresh reviewer, the card on the most capable model and the data, writer,
files and card reviews too. Then came a whole-branch review: four reviewers on the most capable model, one per angle
(correctness and data, UI/RTL/kit and the files themselves, tests, spec and conventions), with a sceptic challenging
each one's findings. `dart format` is clean, `flutter analyze` is clean, `flutter test` passes 1136/1136,
and the debug arm64 APK builds with share_plus (132.7 MB).
**Verdict:** ready to merge. Every task passed its first review; the whole-branch review found no Critical or
Important issue (the correctness angle found nothing), and its confirmed minors were fixed.

## Whole-branch review — fixed in `0609a25`

| # | Finding (angle or task review) | Fix |
|---|---|---|
| 1 | 09's export rows sat 20 dp apart against the frame's ~8: the `Wrap`'s 8 dp run spacing came on top of the theme's padded 48 dp tap targets (UI) | No run spacing: the targets touch and the fills are 12 dp apart, the least with 48 dp targets; recorded in spec D9 and pinned by a test |
| 2 | Nothing pinned that the file stays Arabic in an English app: swapping `lookupAppLocalizations(const Locale('ar'))` for `context.l10n` passed every test (tests, Task 9 review) | A share in the English UI asserts «الأرباح_سبتمبر_2026.xlsx» and the three Arabic sheet names |
| 3 | The file-level tests compared numbers only, so a money column handed to the writer as a bare double would pass (tests, Task 7 review) | Each file's money, count and litre cells assert their number format, the «الإجمالي» row's too |
| 4 | The grid's three-per-row cap was unpinned: without `clamp(1, 3)` a landscape phone shows four or five (Task 9 review) | A 700 dp case expects 3-2 |

## Rejected

- «The `mimeType:` argument on `XFile.fromData` never reaches the platform»: true of share_plus 7.2.0's channel, which
  derives the mime from the `.xlsx` name, as spec D8 records; the call is the one D8 prescribes and the tests pin the
  mime the platform receives.
- «architecture.md's one-join sentence omits `getStatements()`»: the sentence illustrates one query feeding several
  streams; `getStatements()` is a one-shot read, and CLAUDE.md's debts entry names it.

## Rulings taken during the run

- `excel_plus`, not `excel`, which cannot resolve beside `pdf` 3.13 (spec D2). The lock gains eight packages and
  changes none.
- The Cubit loads plain models and the View builds the bytes with the Arabic `AppLocalizations` and shares them, as
  the invoice does (D3); `ready` stays busy until the View calls `done()`.
- A share inside a widget test waits with `settleShare`, real time in `tester.runAsync` alternating with `pump`:
  `runAsync` alone never reaches the share channel.
- `ExportLocalDataSource` keeps private copies of sales' `_paid()` and `_inMonth` (spec "Export data"), so export's data
  layer does not reach into sales' data source.
- Tasks 1–4 went to one implementer and one reviewer as a batch.
- Commits name the model that wrote them in their `Co-Authored-By` line.

## Deferred (minor)

- `ExportCubit.done()` does not check `isClosed`; the card calls it only while its context is mounted, so the Cubit is
  alive. A throw inside `_load` would leave the buttons busy; every read goes through `guard`, so none throws today.
- `_writeRow` does not check a row's length against its columns; every row `exportFile` builds matches.
- The 28-wide name columns of «العملاء», «المبيعات» and «المصروفات» are not pinned by a test.
- `ProfitsExport`'s totals fold the month more than once (negligible at a shop's volume).
- The router's share test reads the clock before the export, so a run across midnight would fail.
- Still with the design owner (spec Risks): the four undrawn files and their columns, the invoice number and no
  profit column on «الأرباح بالفاتورة», the current month only (no period picker; on the 1st the closed month's
  profit is out of reach), 2-2-1 buttons at 09's 390 dp, `red700` where 12 draws `red600`, «الوقت» as text, centred
  cells, no total rows outside «ملخص يومي», and a 12 dp row gap where 09 draws about 8.
- Not run here: the phone check — export all five with a real month, open each in Excel, Google Sheets and WPS (right
  to left, Arabic sheet names, centred cells, number and date formats; whether the width-12 headers «سعر الجركن/العبوة»
  and «الفواتير المفتوحة» clip; a Latin-first product in «المخزون» with no visible mark), send one through WhatsApp
  and check the Arabic file name, and double-tap a button.
