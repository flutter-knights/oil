# Overnight branch — code review

Target: `bf6bbeb..3636a4a` on `overnight/cost-validation-e2e-backup` (cost validation, Latin date digits, the backup
pill) · Reviewer: `/code-review` (high effort) · Fixes: `a920030` · Date: 2026-10-31

10 findings: 3 fixed, 3 rulings, 2 deferred minors, 1 flag for the owner. The tenth finding's text was lost when the
session's context was compacted before this report was written; no verdict was recorded for it.

| # | severity | file | finding | status |
|---|---|---|---|---|
| 1 | important | `home_header.dart` | The pill hid on a linked install with no copy and an ok health (a dismissed first upload, or a restore), so the never-backed-up case showed nothing; and a failed run with nothing unsaved read «النسخ واقف» although the last copy held everything. | **fixed**: the switch is exhaustive and the pill always shows: «فعّل النسخ» for unlinked or linked-with-no-copy-and-ok, «النسخ واقف» with no copy after a failure or while changes wait after one, else «آخر نسخة …» (`home_header_test.dart`) |
| 2 | important | `home_view.dart` | The header's `buildWhen` ignored `pending`, so once #1 made the pill depend on it, the pill would not redraw when changes started waiting. | **fixed**: `buildWhen` compares `pending` too (`home_view_test.dart`) |
| 3 | important | `backup_cubit.dart` | A good restore kept a hydrated `failed` health, so home kept «النسخ واقف» after the data was replaced by a good copy. | **fixed**: a restore that succeeds sets `health: ok` («a good restore clears an earlier failure», `backup_cubit_test.dart`) |
| 4 | plausible | `product.dart` | `costAbove`'s litre check compares `cost × 1000` with `literPrice × sizeMl` in piasters; a fractional piaster could tip it. | **ruling: stands**. Every price and cost is typed in whole pounds (`DigitsInputFormatter.wholeNumber`), so piasters are whole and the comparison is exact |
| 5 | plausible | `products_repository.dart` | The cost rule lives in three Cubits, not the repository, so another writer could skip it. | **ruling: stands**. Edit and restock deliberately exempt an unchanged price or cost, so an older product whose cost already sits above its price stays editable; a repository check would block those saves |
| 6 | minor | `backup_status_chip.dart` | The chip repeats `CustomSegmentedControl`'s `FocusableActionDetector` and focus-ring code. | deferred: promote a shared focus wrapper on a third caller |
| 7 | minor | edit / restock Cubits | The `money()` text-to-`Money` closure is written twice. | deferred |
| 8 | flag | `pubspec.lock` | The working tree's lock (intl 0.20.3) and the date fix come from Flutter 3.47.8, while CI pins 3.44.6. | **for the owner**: the lock is not committed. `useNativeDigits = false` is a no-op on 3.44.6, so the date fix is safe on both |
| 9 | minor | `app_format.dart` | Each date call builds a new `DateFormat`. | **ruling: stands**. It did before this branch; `_latin` changes no call count |

Full suite 1834 green, `flutter analyze` clean.
