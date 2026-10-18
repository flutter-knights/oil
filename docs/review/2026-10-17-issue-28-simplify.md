# Simplify — issue #28 (barcodes: 03b and 05)

**Date:** 2026-10-17
**Scope:** `git diff main...HEAD` on `28-barcode-scan-into-a-sale-line-and-onto-a-new-product-03b-05` at `86d2bc0`,
after its code review, without generated files, ARB files and docs.
**Method:** one pass over the whole diff for reuse, duplication, dead code, idiom and file layout, and for tests that
repeat what `test/support/` already provides. Each candidate was checked against the spec, the code review and main's
code, then applied or skipped. Every change keeps behaviour. `flutter analyze` is clean, and `flutter test` passes
1369/1369 before and 1370/1370 after: one test became two. The branch's code and tests lost 27 lines net.

## Applied

| Finding (angles) | Change |
|---|---|
| The scanner's torch wrote the same `CustomIconButton` twice, once for `on` and once for `off \|\| auto`, differing only in icon and tooltip (duplication) | One arm after `unavailable` binds the state and picks the icon and tooltip by `torch == TorchState.on`, as `stopped_products_section.dart` picks `collapse`/`expand`. `auto` still shows «شغّل الفلاش» |
| The scanner test wrote the two back ways twice: inline in the plain-back test, which reopened the scanner between them, and again in the late-read loop's list (duplication) | The plain-back test joins the loop: `$way closes the scanner, not the sheet`, one per way, with no reopen. It still checks the result, the scanner gone and the sheet there |
| On 03b, «Enter after a typed barcode» and «a barcode typed in Arabic-Indic digits» ran the same steps on two inputs (duplication) | One loop over Latin and Arabic-Indic digits: the list shows the item, Done picks it, and the list is closed. The Latin case now checks the list before Done, and the Arabic-Indic case checks it is closed after |
| `scanThroughCamera` and `focused` sat between tests in `sale_line_sheet_test.dart`, where every other helper is at the top (layout) | Moved up beside `field`, `textOf` and `pick` |
| `new_product_cubit_test.dart` wrote `DatabaseFailure('Database error.')` where the rest of the file writes `DatabaseFailure('x')` (idiom) | `'x'` |

## Skipped

- **A caret-at-end helper.** The branch adds two copies of the `TextEditingValue(text:, selection:
  TextSelection.collapsed(offset: text.length))` write: 03b's `_writeProduct` and 05's `_scanBarcode`. Main has three
  more: `_writePrice`, `_syncMinSealed` and `_syncPhone`. No repo helper exists, and one only pays off if it replaces
  main's three, which this pass does not touch. Setting `.text` instead would leave the caret unset, and 05's test pins it
  at the end.
- **One scan-button widget for 05 and 03b.** It would replace the same four-argument `CustomIconButton`, written twice.
  The spec draws it inline (D6, D7), and so is the ✕ beside it on 03b. A widget for one call reads no simpler.
- **One rule for the barcode match.** The picker's `option.barcode == query.trim()` and `SaleLineCubit._withBarcode`
  each compare in one line. A `Product` method would put input trimming in the model, and D8 keeps search in the view
  and the pick in the Cubit.
- **The padding on the scanner's `ScrollableCenter`.** No feature screen passes padding. This one keeps the denied body
  off the edges at 320 dp, so dropping it changes pixels.
- **`launcherApp` for the scanner test.** The spec opens the scanner from a sheet in a `GoRouter` app, so that Android's
  back goes through go_router.
- **A helper that reads `NewProductCubit` in `new_product_view_test.dart`.** One of its two call sites is main's.
- **The `_linear` formats written out again in the scanner test.** The repetition is the pin.
- **Merging the two duplicate-barcode loops in `new_product_cubit_test.dart`.** They pin different things. One loop
  checks that the other fields are still validated. The other checks that the barcode alone keeps a full form unsaved.
- **Unfocusing first in 05's `_scanBarcode`, as 03b's does.** That changes behaviour: it is the code review's deferred
  minor 1.
- **Kept on purpose:** `cubit.state.product` (the live state, not the captured one) and `const <Product>[]` in 03b's
  `optionsBuilder`, and `!mounted` before `ModalRoute.isCurrentOf(context)` in `_detected`. The code review explains
  each one, and analyze fails without the type argument.

## Checks

| Check | Result |
|---|---|
| `dart format --output=none --set-exit-if-changed lib test` | 350 files, 0 changed |
| `flutter analyze` | No issues found |
| `flutter test` | 1370 passed, 0 failed (1369 before: the plain-back test split in two) |
