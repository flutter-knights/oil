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

## Sixth round: an upload survives leaving the app (uncommitted)

Target: the working tree on `beaea6f` (the keep-alive the owner chose, not committed at the owner's request) ·
Reviewer: four finders (foreground-service rules, lifecycle races, the Dart side, tests and docs), then one sceptic per
finding; a second pass of two finders and sceptics over the fixes · Fixes: in the same working tree

| # | kind | file | finding | status |
|---|---|---|---|---|
| 1 | bug | `MainActivity.kt` | Android 16+: after a relaunch onto the kept engine, back on a pushed screen left the app. Dart sends `setFrameworkHandlesBack` only when navigation changes, and each activity keeps its own callback. | **fixed**: `MainActivity` remembers the last value and replays it in `onCreate`. Reproduced on the emulator before the fix (back from «بيع جديد» went to the launcher), gone after it (back returns home) |
| 2 | bug | `MainActivity.kt` | After the same relaunch the recents title fell back to the manifest's «El Ganzory»: `Title` sends it once. | **fixed**: the last labelled `TaskDescription` is kept and re-applied; `dumpsys` shows «محل الجنزوري للزيوت» after a relaunch |
| 3 | bug | `BackupKeepAlive.kt`, `backup_cubit.dart` | A sale saved during an upload, then leaving: the service stopped when that upload ended, and the follow-up waited up to 30 s and ran unprotected. | **fixed**: while away, a successful upload with changes pending starts the next at once (`backup_cubit_test.dart`), and Kotlin holds the service 10 s after an upload ends with changes waiting. Drill: one service across two uploads 200 ms apart |
| 4 | bug | `backup_keep_alive.dart` | `due` was sent while the copies sheet or a restore was open, so leaving started a service for an upload that could not begin. | **fixed**: `isDue` is linked, pending and not busy (`backup_cubit_test.dart`, `backup_keep_alive_test.dart`) |
| 5 | docs | `CLAUDE.md`, the spec | The service was said to run "while an upload is due", a swipe "never ends Dart", and the notice to show "if granted" though the app never declares the permission. | **fixed** |
| 6 | docs | `CLAUDE.md`, `state-management-patterns.md` | The follow-up was described for any ended upload; the code does it after a success only. | **fixed**; the code stays success-only, or a lasting failure would retry back to back |
| 7 | design | `BackupKeepAlive.kt` | After a failed upload while away the service lingers 10 s with nothing uploading. | **kept**: the same 10 s bridges the immediate retry after a timeout with the network still up; the spec says so |
| 8 | design | `backup_cubit.dart` | A restore is not kept alive. | **refuted** as out of scope; the spec lists it |
| 9 | design | `backup_cubit.dart` | A first tap on an unlinked install is unprotected while it lists Drive's copies. | **refuted**: a tap means the screen shows |

Emulator drills on API 37, with a temporary debug hook that reported fake uploads (removed):

- Without the service, Home froze the process about 72 s later, and a swipe from recents killed it.
- With it:
  - The heartbeat ran through a 120 s upload after Home and after a swipe (task gone, same pid).
  - The service type is `dataSync` (`types=0x00000001`).
  - A relaunch mid-upload attached to the same engine (`main` ran once) and stopped the service while the screen showed.
  - Three quick Home and relaunch toggles started and stopped it cleanly.
  - It stopped when the upload ended.
  - No FATAL and no "did not then call startForeground".
- On the final APK: back on the root screen, then a relaunch onto the same engine (same pid), then «العملاء» on the
  export card. The share chooser opened with the file, back closed it, and the five buttons came back, so
  activity-bound plugins attach to the new activity.

Full suite 1902 green, `flutter analyze` clean. Maestro on the final APK (no drill code): `00-smoke`, `01-shell-language`
and `12-backup-card`, 25 of 25 flows passed in 55 min. Each flow starts cold, so this shows no regression in a running
app's back handling; the relaunch onto the kept engine is covered by the drills above.

Android lint (`:app:lintDebug`, with Android Studio's JDK) finds no `NewApi` in the new Kotlin: every newer call is
gated (`O` for the channel and `startForegroundService`, `Q` for the typed `startForeground`; the two-argument
`onTimeout` is API 35's and never runs earlier). It flags `StaticFieldLeak` on `BackupKeepAlive`, a false positive since
only `applicationContext` is kept. Its one error, `CAMERA` without `uses-feature required="false"`, predated this work
and is fixed: the manifest now declares the camera feature not required, since a barcode can be typed; lint reports
0 errors.

`whatsapp_sending_test`'s "a share that throws shows the error" failed in two full runs and never alone. It waited a
fixed ~200 ms of real time (`drainAsync`) across the real file write before the share; under the suite's load that
write can take longer. Cut to 20 ms it failed the same way every time. It now waits for the share call to be recorded
(`settleShare`, as its siblings do) before draining, and passes even with the 20 ms drain.

`_online ??=` stays: a second network failure in one offline spell does not retry at once. Re-subscribing on every
failure would replay "online" and retry immediately each time while Drive keeps timing out, a loop; the next resume,
change or launch retries instead. `backup_cubit_test.dart` pins it.
Automatic uploads authorize through `authorizationForScopes`, which `google_sign_in_android` 7.2.17 runs on the
application context and never on the activity, so an upload after the screen is gone needs no activity.
