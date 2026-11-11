# Release and sale polish — simplify

Target: PR #46, `main...fix/release-internet-and-sale-polish` after the code-review fixes · Reviewer: `/simplify`, run inline over the four angles (the change is about 550 lines, most of it strings and tests) · Date: 2026-11-11

The code review already fixed the duplicated name check (`nameTaken`), `Product.named` in edit, and the inferred type arguments. Nothing else needed a change.

| angle | finding | status |
|---|---|---|
| reuse | Every string the PR adds (`usedIdentity`, `usedPrice`, `newSaleEarlierPlates`, `invoiceDone`, `statementPlateTitle`, `statementAllPlates`, `whatsappStatementPlate`, `fieldPriceBelowCost`) has a caller; the strings the first used-product version added (`saleModeContainer`, `usedPieceIdentity`) were removed with it. | **clean** |
| reuse | 03's plate field is the kit's `AppAutocompleteField` and its pills the kit's `ChoiceChips`, as the customer field and the expense sheet already use them. 07's by-car pills reuse `ChoiceChips` too. | **clean** |
| simplification | The send modes (open, one car, full) are `bool full` plus `String? plate`, and the plate-first order is read in `send`, `statementPdfTitle` and `whatsappMessage`. | **skipped**: three modes and one caller; the code review kept it until a fourth mode (finding 13) |
| simplification | 03's plate field passes `onSelected: (_) {}`: the controller's listener already hands the text to `NewSaleCubit`, as typing does. | **kept**: `onSelected` is required by the kit, and a second write would fire `fieldChanged` twice |
| simplification | `refuseTakenName` stays a local closure in each cubit, a one-line call to `nameTaken` used twice per form. | **kept**: it writes into that call's `errors` map |
| efficiency | `getCustomers` runs the customers read and the plates read one after the other. | **skipped**: Drift runs one database connection, so `.wait` would not overlap them, and 03 reads it once per screen |
| efficiency | `Statement.openPlates` builds a set on each call (07's build and the send sheet). | **skipped**: a handful of open invoices per customer |
| altitude | The Arabic caret fix lives in the kit's `CustomTextInput`, not in each number field, and keys on a forced direction that differs from the page's, so every number, phone, grade and barcode field gets it and English is untouched. | **clean**: the root cause is the shared field's layout, and the fix is there |
| altitude | A litre line's whole-pound rounding is one method on `LineUnit` (`charge`), used by the sale line and the invoice; cost keeps `times`. | **clean**: one place decides what a litre line charges |
