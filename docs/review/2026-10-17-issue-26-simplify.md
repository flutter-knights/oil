# Simplify — issue #26 (used oil)

**Date:** 2026-10-17
**Scope:** `git diff main...HEAD` on `26-used-oil-one-product-no-stock-the-whole-price-is-profit-05-04-03`, after its
code review (`12f6415`), without generated files, ARB files and docs.
**Method:** one cleanup pass over the whole diff, from four angles: reuse of an existing helper, widget or pattern;
duplication inside the branch; dead code and needless indirection; code and tests that do not read like their
neighbours. Every change keeps behaviour. The diff was already small and reviewed, so most of what was looked at stays.
`flutter analyze` is clean before and after; `flutter test` passes 1351/1351 before and 1350/1350 after, one fewer
because a duplicate test went. The change is `bb3eb94`: 2 lines in, 15 out.

## Applied

| Finding (angle) | Change |
|---|---|
| 05's «an empty used-oil save marks the name, the size and the price» did what the Arabic run of «used oil holds at 320 wide and 1.3x text and meets the guidelines» does, switch then «حفظ المنتج», and asserted the same exact three «مطلوب», at the default size where the other runs at 320 wide and 1.3x text (duplication) | The standalone test is gone; the layout test keeps the assertion in both languages. The ordinary pair is not a duplicate: its 320-wide test types first and expects `findsWidgets` |
| `shortageFor` read `line.product.usedOil` one line before binding `final product = line.product` (reads like its neighbours) | The guard follows the binding and reads `product.usedOil`, still before any stock math; the spec's sales row says so |

## Skipped

- **`_takeStock` checking `line.product.usedOil` before its select**: spec D6 makes the row it reads the source of
  truth, not the line's snapshot.
- **Hoisting `sizeMl` and `wholePrice` above the used-oil branch in `_validate`**: it would move lines the branch did not
  write, and folding the two branches through `shows()` needs a ternary per field, which reads worse.
- **Dropping `name` and `size` from `shows()`'s used-oil arm, which nothing asks for**: the spec defines the arm as the
  fields used oil keeps, and #28's merge relies on that list to hide its barcode field.
- **One add-and-read-back helper for the sales and export data-source tests**: two callers; the export test's read-back
  is what the spec asks for, and generalising the sales test's `addProduct` touches code the branch did not change.
- **A helper for the 320-wide view setup**: 23 existing sites, all outside this diff.
- **`buildWhen`'s `offersUsedOil` clause**: it is redundant only because `start()` always builds a new `brands` list in
  the same emit, a coincidence the view should not lean on.
- **`sampleUsedOil` and `usedOilDraft` repeating each other's fields**: they mirror `sampleProduct` and `sampleDraft`.
- **`if (!state.usedOil)` around the sale-mode control instead of `shows()`**: there is no `ProductField` for the sale
  mode, and adding one for visibility alone is churn.
- **`isRequired: state.usedOil, isOptional: !state.usedOil` on the name**: the kit's `CustomTextInput` takes the two
  flags separately.

## Checks

| Check | Before (`12f6415`) | After (`bb3eb94`) |
|---|---|---|
| `dart format --set-exit-if-changed lib test` | 349 files, 0 changed | 349 files, 0 changed |
| `flutter analyze` | No issues found | No issues found |
| `flutter test` | 1351 passed, 0 failed | 1350 passed, 0 failed (−1: the duplicate view test) |
