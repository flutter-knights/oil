# Overnight branch — code review

Target: `bf6bbeb..3636a4a` on `overnight/cost-validation-e2e-backup` (cost validation, Latin date digits, the backup
pill) · Reviewer: `/code-review` (high effort) · Fixes: `a920030` · Date: 2026-10-31

10 findings: 3 fixed, 4 rulings, 2 deferred, 1 flag for the owner.

| # | kind | file | finding | status |
|---|---|---|---|---|
| 1 | bug | `backup_cubit.dart:118`, `home_header.dart` | `_upload` sets `linked` before it awaits. A first interactive upload that is cancelled or unauthorized leaves health ok, so the install is linked, healthy and has no copy, and the pill hid: the never-backed-up case Option A exists to show. | **fixed**: the pill always shows; linked with no copy and nothing failed reads «فعّل النسخ» (`home_header_test.dart`) |
| 2 | bug | `backup_cubit.dart:95` | A good restore never reset the hydrated `health`, so «النسخ واقف» outlived it, across relaunches. | **fixed**: a restore that succeeds sets `health: ok` (`backup_cubit_test.dart`) |
| 3 | bug | `backup_cubit.dart:32`, `home_header.dart` | A manual backup that fails with nothing pending is never retried, and `start()`'s `_readLatest` does not clear the hydrated `failed`, so home read «النسخ واقف» for good. | **fixed in the pill**: «النسخ واقف» shows only while changes wait or no copy exists; with nothing unsaved the last copy holds everything and the pill keeps «آخر نسخة …». Home's `buildWhen` now compares `pending` (`home_view_test.dart`). The Settings card still reports the failed run |
| 4 | bug | `restock_cubit.dart:30`, `edit_product_cubit.dart` | The seeds are `piasters ~/ 100`, so a stored fractional value never compares equal and the "unchanged" exemption would not apply. | **ruling: stands**. Every money field is typed in whole pounds (`whole()` → `Money.pounds`), and restore copies rows this app wrote, so no stored price or cost has piasters. Since `8681e1d` the comparison lives in `Product.costAboveWith` |
| 5 | altitude | `edit_product_cubit.dart:189` | The cost rule is enforced in three Cubits with different exemptions, not in the repository or the draft. | **ruling: stands**. A repository check would block the deliberate exemption: a product already priced below its cost must stay editable and restockable while the owner leaves that value alone. The simplify pass moved the exemption into one model method, `Product.costAboveWith` |
| 6 | reuse | `backup_status_chip.dart:30` | The chip copies `CustomSegmentedControl`'s `FocusableActionDetector`, activate action and focus ring. | deferred: promote a shared focus wrapper on a third caller |
| 7 | simplification | `new_product_cubit.dart:183` | The `money()` closure is written in both the new-product and edit Cubits, beside the already duplicated `whole`, `word` and `millilitres`. | deferred: the four closures move together or not at all |
| 8 | flag | `pubspec.lock:548` | The uncommitted lock bumps SDK-pinned packages (intl 0.20.3, matcher, meta, test_api) resolved by Flutter 3.47; CI and CLAUDE.md pin 3.44.6. Committing it would break CI's `pub get`. | **for the owner**: the lock is not committed. `useNativeDigits = false` is a no-op on 3.44.6, so the date fix is safe on both |
| 9 | efficiency | `app_format.dart:59` | `_latin` builds a `DateFormat` per call, in per-row paths. | **ruling: stands**. Every date call built one before this branch; `_latin` changes no count. A cache keyed by pattern and locale is a separate change |
| 10 | altitude | `home_header.dart:41` | Offline with no copy reads «النسخ واقف» while `watchOnline()` already has a retry queued; the branch exists only because `linked` turns true before the first upload succeeds. | **ruling: stands for now**. A first copy that never landed is the case the owner must see. Moving `linked` to "after the first success or a restore" is the root fix and is the spec's question Q4 for the owner |

Full suite 1834 green after the fixes (1840 after the simplify pass), `flutter analyze` clean.

## Second round: the e2e fixes

Target: `8681e1d..37f7ab1`, `lib/` and `test/` only (`8a98428` edit's grouped seed, `5bcb774` 05 refuses an active
twin, `37f7ab1` 05's banner offers no stopped twin of an active product) · Reviewer: `/code-review` (medium) · Fixes:
`deeacaf`

7 findings: 4 fixed, 2 rulings, 1 for the owner.

| # | kind | file | finding | status |
|---|---|---|---|---|
| 1 | bug | `products_cubit.dart`, `edit_product_cubit.dart` | Neither «تفعيل» path checks identity, so a stopped product can be reactivated next to an active twin made while it was stopped. | **for the owner**: Q5 in the overnight report. It predates the branch; refuse, warn or allow is a product call |
| 2 | altitude | `new_product_cubit.dart:67` | Uniqueness is checked against the list read once in `start()`; a failed read or a restore after it lets a twin through. No database constraint or repository check backs it. | **ruling: stands**. Edit has the same shape. The identity is folded in Dart (`SearchText.fold`), which a SQL unique index cannot express, and a repository check would need a typed failure and copy on two screens. A failed read already shows nothing else on 05 |
| 3 | bug | `new_product_cubit.dart:297` | The duplicate error sits on «اللزوجة», but changing the brand or size clears only that field's own error, so a now-unique product still shows it until the next save. | **fixed**: `clearedBy` drops `duplicateProduct` when the brand, grade or size changes, as a price or the size drops the cost error (`new_product_cubit_test.dart`) |
| 4 | consistency | `new_product_cubit.dart:174` | 05 counts only active products as twins; edit counts stopped ones too. | **ruling: stands**. The products spec makes a stopped match an offer to reactivate that "does not block saving"; edit has no such offer, so it refuses |
| 5 | simplification | `new_product_cubit.dart:62` | `_stopped` and `_active` each repeat the oil filter (`!usedOil && !byPiece`). | **fixed**: one `oils` filter feeds both |
| 6 | reuse | `new_product_cubit.dart:181` | 05's `_key` and edit's `_identityKey` are the same folded string in two places. | **fixed**: `identityKey` and `Product.foldedIdentity` in `product.dart`, beside `costAbove` |
| 7 | consistency | `new_product_cubit.dart:56` | 05 seeds the default threshold ungrouped while edit now seeds grouped, against `localization.md`. | **fixed**: `DigitsInputFormatter.grouped` (`new_product_cubit_test.dart`) |

Products tests 257 green after the fixes, `flutter analyze` clean; the full suite runs once the emulator batch ends.
