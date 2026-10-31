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

## Third round: the late fixes

Target: `021023d..6939c61`, `lib/` and `test/` only (`edcbbca` a 0 selling price refused and the
nine-digit cap, `217f4b5` تعديل counts only active twins) · Reviewer: `/code-review` (high) · Fixes: `ff7bcad`, then
the simplify pass `3b8ec7f`

8 findings: 3 fixed, 4 rulings, 1 for the owner.

| # | kind | file | finding | status |
|---|---|---|---|---|
| 1 | bug | `new_product_cubit.dart:233` | The nine-digit cap covered whole numbers only. A 17-digit size or loose count went through `double.tryParse` and rounded to int max millilitres, so `costAbove` wrapped. | **fixed**: every litre field reads through `DigitsInputFormatter.millilitres`, capped like `wholeNumber` (`digits_input_formatter_test.dart`, `new_product_cubit_test.dart`) |
| 2 | bug | `edit_product_cubit.dart:44` | تعديل now lets an active product take a stopped product's identity, and no «تفعيل» path checks for an active twin. | **for the owner**: Q5. 05 already allows the same through «لا، منتج جديد», by design |
| 3 | bug | `edit_product_cubit.dart:276` | The identity check ran on every save, so a stopped product beside its active twin could not be edited at all, the mirror of the lock `217f4b5` fixed. | **fixed**: تعديل checks the identity only when the brand, grade or size changed, as `costAboveWith` checks only a changed price. This reverses round 2's ruling #4 (edit counting stopped twins): the device showed that rule locks a product 05 lets you create (`edit_product_cubit_test.dart`) |
| 4 | consistency | `edit_product_cubit.dart:180` | A 0 price is refused even when unchanged, so an older product stored at 0 can't be edited until it gets a price. | **ruling: stands**. It is a decision in the overnight report: a price of 0 can't be sold on 03b either |
| 5 | wording | `digits_input_formatter.dart:44` | Past nine digits, 07b and 03 now say «رقم مش صحيح» where they said "above the remaining" or "too large". | **ruling: stands**. Such a number is outside what any field takes, so one message covers it everywhere |
| 6 | altitude | `digits_input_formatter.dart:36` | The cap applies when a Cubit parses, not while typing. | **ruling: stands**. Typing is deliberately not blocked (overnight report, decisions) |
| 7 | simplification | `new_product_cubit.dart:212` | The validation closures are duplicated in 05's and تعديل's cubits and have drifted in shape. | **ruling: deferred**, as in round 1. The simplify pass did share the active-identity set (`activeOilIdentities`) |
| 8 | tests | `edit_product_cubit_test.dart:119` | Only "active product, stopped twin" was tested. | **fixed**: the stopped and the active twin each save a price change, and an active product may take a stopped product's identity |

Full suite 1861 green after the fixes (1863 after the simplify pass), `flutter analyze` clean.

## Fourth round: the whole PR

Target: PR #44, `main...21c8c00`, `lib/` and `test/`, plus the docs, rules and the Maestro helpers · Reviewer: four
area finders (product validation, backup and home, tests, docs and rules), then one sceptic per finding · Fixes:
`e662888`, and `d5113c1` for #4 and #5

8 findings: 6 confirmed, all fixed; 2 refuted.

| # | kind | file | finding | status |
|---|---|---|---|---|
| 1 | bug | `edit_product_cubit.dart:65` | تعديل's «فيه منتج بنفس…» sits on «اللزوجة», but changing the brand cleared only the brand's own error, so a now-unique product kept the message until the next save. Round 2 fixed this on 05 only. | **fixed**: `fieldChanged` drops `duplicateProduct` when the brand, grade or size changes; the three fields are one shared `identityFields` (`edit_product_cubit_test.dart`) |
| 2 | bug | `recount_state.dart:65` | Past nine digits, جرد's count parsed to null, which read as "nothing changed": save disabled, «العدد زي المسجّل» shown, «رقم مش صحيح» never reached. | **fixed**: `RecountState.isInvalid` keeps save enabled and hides "no change"; save says «رقم مش صحيح», and a blank count still says «مطلوب» (`recount_cubit_test.dart`, `recount_view_test.dart`) |
| 3 | tests | `app_format_test.dart:146` | The Latin-digits date test could not fail on CI's Flutter 3.44.6, whose Arabic symbols carry no Arabic-Indic digits. | **fixed**: the test registers Arabic symbols with `ZERODIGIT` «٠» itself; with `useNativeDigits = false` removed it fails (checked) |
| 4 | tests | `home_header.dart:40` | No test covered the pill with a copy and changes waiting after a good or offline run. | **fixed** in `d5113c1`, which gives those states their own label, «مستني النسخ» (`home_header_test.dart`) |
| 5 | tests | `home_view_test.dart:350` | The pill test never pushed a change of health alone that moves the label, so the `health` check in home's `buildWhen` was unpinned. | **fixed** in `d5113c1`: pending first, then health alone moves «مستني النسخ» to «النسخ واقف» |
| 6 | docs | `.maestro/README.md:7` | "An emulator or phone", but the WhatsApp flows need no WhatsApp installed and the backup flows need no Google account that already let this build use Drive. | **fixed**: both are in "Before a run" |
| 7 | design | `backup_cubit.dart:95` | After a restore on an install with no copy of its own, the pill read «فعّل النسخ». | **refuted** as the spec's D1 row then. `d5113c1` changes it anyway: the restore's changes wait, so it reads «مستني النسخ» |
| 8 | e2e | `.maestro/helpers/11-export-share/tap_statement_whatsapp.yaml:6` | Helpers tap fixed points instead of selectors. | **refuted**: the README states the 1080×2400 geometry, and 07's «اتصال» and «واتساب» are labelled only by tooltip, which Maestro cannot match |

Full suite 1888 green after both commits, `flutter analyze` clean.

## Fifth round: the backup feedback

Target: `21c8c00..d5113c1` (round 4's fixes, and the backup feedback the owner asked for after the PR opened) ·
Reviewer: a correctness finder and a simplify finder, then one sceptic per finding · Fixes: the commit after `d5113c1`

6 findings, all confirmed and fixed.

| # | kind | file | finding | status |
|---|---|---|---|---|
| 1 | bug | `backup_cubit.dart:37` | A restore on an install not yet linked showed «مستني النسخ» but armed no timer: the restore's changes arrive while `linked` is still false. | **fixed**: a restore that ends with changes waiting starts the timer itself (`backup_cubit_test.dart`) |
| 2 | tests | `backup_cubit_test.dart:358` | Nothing proved each change restarts the wait; dropping the timer's `cancel()` passed every test. | **fixed**: "each change restarts the wait" (400 ms, wide margins); with `cancel()` removed it fails (checked) |
| 3 | bug | `recount_view.dart:252` | While a count was invalid, «بعد الجرد» still showed the current stock. | **fixed**: the line hides while the count is invalid (`recount_view_test.dart`) |
| 4 | simplification | `recount_state.dart:57` | `isInvalid` and `submit` each worked out "typed but unreadable". | **fixed**: one `RecountState.fieldErrors`; `isInvalid` reads it, `submit` emits it |
| 5 | simplification | `recount_view.dart:131` | `hasChange \|\| isInvalid` was written three times. | **fixed**: `RecountState.canSubmit` |
| 6 | reuse | `edit_product_cubit.dart:70` | تعديل pasted 05's duplicate-clearing rule. | **fixed**: one `clearedBy` (`ProductFieldErrors`, beside `ProductField`) for both; 05 adds its cost rule on top |

Full suite 1890 green, `flutter analyze` clean. On the `d5113c1` APK, the new جرد flow and four product flows pass.
