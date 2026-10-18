# Code review — issue #28 (barcodes: 03b and 05)

**Date:** 2026-10-17
**Scope:** `640df07..58c68eb` on `28-barcode-scan-into-a-sale-line-and-onto-a-new-product-03b-05`, which is
`git diff main...HEAD` at review time: 11 commits, the spec and the plan included. The review fixes are `1378f69..1a909c3`,
plus this report. The branch covers:
- `mobile_scanner` 7.4.2 and the manifest's `CAMERA` line;
- the barcode strings, the two `FieldError`s and the four icons;
- the nullable, unique `products.barcode` column;
- the full-screen scanner dialog in `core/presentation/utils/barcode_scanning.dart`;
- `AppAutocompleteField.onSubmitted`;
- `NewProductCubit`'s duplicate check, and 05's barcode field and scan button;
- `SaleLineCubit.barcodeScanned` and `searchSubmitted`;
- 03b's scan/✕ end control and its barcode search;
- the docs.

**Method:** three reviewers covered the whole branch, one per angle: correctness, conventions, and tests. Each read the
spec, the plan and the full diff. They ran probes from a scratchpad package that depends on this worktree by path, so no
repo file changed. The probes used the real `showSaleLineSheet`, the real `scanBarcode` with the plugin's method and
event channels mocked, GoRouter apps, and patched copies of the scanner and the sheet. A sceptic then challenged each
Important or Critical finding. The sceptic confirmed all three and downgraded the tests angle's Critical to Important.
The minors were not challenged. The fixes were made test first: every confirmed defect got a test that failed on
`58c68eb` before the fix. Every test gap was checked by breaking the code temporarily and seeing the new test fail.

**Checks after the fixes:** `dart format` changed nothing, `flutter analyze` is clean, and `flutter test` passes
1369/1369 (1361 at `58c68eb`).

**Verdict:** ready for the phone run and the PR. No Critical or Important issue is open. One minor is deferred: the
kit's `onTapOutside`, which is main's code.

## Whole-branch review — confirmed by the sceptic, fixed

| # | Finding (angle, severity → verdict) | Fix |
|---|---|---|
| 1 | **A code read while the scanner is closing pops the route under it.** (correctness, Important → Important) `_detected` checked only `_done` and `mounted`. Back and Android back pop the dialog without setting `_done`. The scanner then stays mounted and reading through the 150 ms exit animation, and `Navigator.pop` pops the route beneath it. From 05 (a page) that closes 05 and loses the form. From the 03b sheet (`showAppBottomSheet<SaleLineResult>`) a `String` result throws inside `Navigator.pop`. This is the double pop that D4 and Review focus 4 rule out. | `1378f69`: `_detected` also returns when `ModalRoute.isCurrentOf(context) != true`. There are two tests, one for the back tooltip and one for `handlePopRoute`: each presses back, pumps one frame, fires `onDetect`, then checks that the sheet is still there and the result is null. Both failed on `58c68eb` (the sheet was gone). D4's Detection paragraph and the testing table now describe the guard. |
| 2 + 3 | **After a real scanner pops, 03b's option list reopens over the pick.** (correctness, Important → Important; tests, Critical → Important) `FocusScope.of(context).unfocus()` unfocuses the sheet's scope node. That clears the history of the Navigator's scope and leaves the field in the sheet scope's history. When the dialog pops, `_routeSetState` → `setFirstFocus(sheetScope)` focuses the field again. `_writeProduct`'s title then reopens `RawAutocomplete`'s list with the pick as its one option, and the keyboard comes back. An unknown code relists the typed query under the error. The branch's test missed this because its fake `scan` pushed no route. Both findings describe the same defect, so one fix covers both. | `7dab779` makes two changes. `_scanBarcode` calls `FocusManager.instance.primaryFocus?.unfocus()`, which clears the field from the sheet scope's history. `optionsBuilder` lists nothing while the query is exactly the live pick's title (`cubit.state`, not the captured state). The sheet tests gain a `camera:` fake that pushes and pops a real `Dialog.fullscreen`, replacing the vacuous test with three. After typing «Cas», a known code and an unknown one each leave no list, the field unfocused and the keyboard down. After typing and a tap elsewhere in the sheet, a known code opens no list over the pick. All three failed on `58c68eb`. With only the unfocus change, the tap-elsewhere test still failed (probe 1c). With only the guard, the first two still failed: the field was focused, and «Cas» was relisted. The spec's D7, testing table, phone check and builder check are updated. |

## Minor findings

| # | Finding (angle) | Outcome |
|---|---|---|
| 1 | On 05, if the brand field is focused with its list open and the user taps the barcode scan button, the scanner's pop refocuses the brand field and its list and keyboard return. The root cause is main's `CustomTextInput.onTapOutside` (correctness) | Deferred, see below |
| 2 | CLAUDE.md's issue list lost the separator before «issue #24» (conventions) | Fixed in `1a909c3` |
| 3 | CLAUDE.md's folder tree left barcode scanning out of `core/presentation/utils/` (conventions) | Fixed in `1a909c3` |
| 4 | «امسح الباركود» shares its verb with `clear` («مسح»). On 03b the two alternate in the same end slot, so TalkBack reads opposite actions with one verb (conventions) | Copy kept, because «امسح الكود» is how a shop says scan, and copy belongs to the design owner. It is added to the spec's "Flagged to the design owner" list with «صوّر الباركود» as the alternative (`1a909c3`) |
| 5 | The unavailable-camera test never checked that the denied body is absent (tests) | Fixed in `fbe087b`. It is checked in both locales, and both fail when `message:` is set unconditionally |
| 6 | The duplicate tests' `verifyNever(repository.add)` held even without the duplicate check, because their forms were already invalid (tests) | Fixed in `9e4cf12`. A stopped product's barcode on an otherwise valid form gives exactly `{barcode: barcodeTaken}` and saves nothing. The test fails when stopped products are left out of `_barcodes`. The view test's `verifyNever` is left as it is: the cubit test now pins the check, and the view test pins the message |
| 7 | Untested: a padded duplicate on 05, exact and unfolded matching on 03b, and Arabic-Indic digits typed into 03b's picker (tests) | Fixed in `9e4cf12`. A padded active barcode gives `barcodeTaken`, and the test fails under an untrimmed lookup. A product with barcode «AB-12» is listed and picked only for «AB-12», never for «ab12», «ab-12» or «AB12». That test fails when the barcode is folded in the cubit, and separately when it is folded in the picker. «٦٢٢١٢٣٤٥٦٧٨٩٠» lists and picks mobil, and that test fails when the picker's `asciiDigits` is removed |

## Rejected

None. The sceptic refuted no finding.

## Rulings taken during the fixes

- **03b takes both halves of finding 2's fix**, because each half alone left a test failing (see above).
- **The sheet tests stand a plain dialog in for the camera.** They do not use the real `scanBarcode` with channel mocks,
  which was finding 3's suggestion. The spec's Testing section keeps `mobile_scanner` out of every feature test. The
  defect is focus coming back when a route pops, and the plain dialog reproduces that.
- **The guard returns `const <Product>[]`.** Inference cannot reach the conditional's element type: without it,
  `flutter analyze` reports `argument_type_not_assignable`.
- **A side effect of the guard.** Tapping the field again after a pick no longer lists the picked product as its own
  one option. Editing the text drops the pick and lists again, as before.
- **The spec is updated with each fix; the plan is left alone** as the record of what was built.

## Deferred (minor)

- **The kit's `onTapOutside` is main's code.** `custom_text_input.dart:105` and `app_search_bar.dart:65` both call
  `FocusScope.of(context).unfocus()`. A field the user taps away from therefore stays in its route scope's history, and
  the first route pushed and popped above it focuses that field again. This branch's scanner is the first such route on
  05 and 03b.
  - On 05, a focused brand field gets its list and keyboard back after a scan (minor 1).
  - On 03b, the user types, taps elsewhere in the sheet, then scans. The keyboard comes back. A known code opens no list
    because of the guard, but an unknown code relists the query under «مفيش منتج بالباركود ده». A throwaway test
    confirmed this: the field was focused, the keyboard was visible, and the Castrol option was listed.
  - The fix is `FocusManager.instance.primaryFocus?.unfocus()` in both kit widgets. It changes every field in the app,
    so it is left for its own change. The phone run checks it.

## Not run here

- No APK build: this run did not allow `flutter build`.
- The phone run (spec, "Before the PR"), after clearing the app's data:
  - Scan a real can on 05 and save it, then try the same can on a second product.
  - Scan the can on 03b and save the sale. Type a query, scan, and check that no list opens and the keyboard stays
    down. Then type, tap elsewhere and scan, and judge the deferred residue above.
  - Deny the camera, then choose "don't ask again", and type the barcode on both screens.
  - Check that a can's QR code is ignored and the torch works.
  - Background the app with the scanner open, then come back.
  - Press back while the camera still sees a code, which is finding 1 on a real camera.

## Checks

| Check | Result |
|---|---|
| `dart format --output=none --set-exit-if-changed lib test` | 350 files, 0 changed |
| `flutter analyze` | No issues found |
| `flutter test` | 1369 passed, 0 failed (1361 at `58c68eb`: +2 late-pop, +3 dialog-focus, −1 replaced, +2 cubit, +2 sheet matching) |
| `pubspec.yaml` / `pubspec.lock` diff against main (tests reviewer) | Adds only `mobile_scanner` (`^7.4.2`, locked at 7.4.2). No other locked version moves |
| Manifest (conventions reviewer) | Adds only `CAMERA`, before `<application>` |
| Camera never reached in a test (all three reviewers) | `mobile_scanner` appears only in `barcode_scanning.dart` and its test, which mocks the method channel and both event channels. Every feature test passes a fake `scan`. `app_router_test` and `new_sale_view_test` build the default scan but never tap it |
| Duplicates include stopped products (all three) | `_barcodes` is built from the unfiltered `getAll()`. The cubit and view tests fail if stopped products are left out |
| Arabic-Indic digits (conventions, tests) | `asciiDigits` is on 05's field and in `AppAutocompleteField`. Both screens are now pinned by a test |
| Global rules (conventions) | No comments and no inferred types written out. No hex, no `Icons.*`, and no raw Material button, field, snackbar or sheet in a feature |
| Strings (conventions) | Every icon-only button has a tooltip. Each new ARB key has an `@` description, and en carries only translations |
| Scanner layout probe (conventions) | 320×640 in ar and en, at 1.0× and 1.3× text, with the torch shown: no layout exception |
| Restore (correctness) | Restore empties every table before any `INSERT … SELECT *`, and the column check walks `db.allTables`. The restore seed carries a barcode |
