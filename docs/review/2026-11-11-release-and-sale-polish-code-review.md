# Release and sale polish — code review

Target: PR #46, `main...fix/release-internet-and-sale-polish` (Drive in a release build, the release key, the price floor, quarter litres, earlier plates, 07 by car, 08's buttons, used products, the Arabic caret) · Reviewer: `/code-review` (max effort; a rate limit cut most verifiers, so the rest were checked by hand) · Date: 2026-11-11

14 findings: 7 fixed, 7 rulings.

| # | kind | file | finding | status |
|---|---|---|---|---|
| 1 | bug | `line_unit.dart` | A quarter litre made a total with piasters (¼ L at 205 = 51.25 ج.م). Collections and 03's down payment take whole pounds and can't exceed what is owed, so the 0.25 could never be collected and the invoice never closed. | **fixed**: `LineUnit.charge` rounds a litre line to the nearest pound (51.25 → 51, 51.5 → 52); `SaleLine.total`, `listTotal` and `Invoice.total` use it. The cost keeps `times`, so profit stays exact. A whole line is unchanged (`line_unit_test.dart`) |
| 2 | bug | `new_sale_view.dart` | `RawAutocomplete` rebuilds its options only when the text changes, so after a customer change the plate field still offered the previous customer's plates. | **fixed**: the plate field is keyed by the matched customer's id |
| 3 | data | `statement.dart` | 07's by-car grouping compares raw plates, so one car saved as «٢١٩٠» before this PR and «2190» after splits in two. | **ruling: stands**. No phone holds real 1.0.0 data that reaches this build (1.0.0 could not back up, and this build cannot install over it), and the field now converts digits as typed. Folding plates is a separate change if a split shows up |
| 4 | bug | `sales_local_data_source.dart` | `getCustomers`' plate query read voided sales, so a plate typed wrong and voided became the first suggestion. | **fixed**: the query filters `voidedAt` (`sales_local_data_source_test.dart`) |
| 5 | bug | `statement_view.dart` | The one-car PDF's file name embeds the plate, so a «/» in it pointed `sendOnWhatsapp` at a missing directory. | **fixed**: a «/» in the title becomes «-» in the file name |
| 6 | bug | `custom_text_input.dart` | The caret-to-end on focus collapsed the word a long-press on an unfocused number field had just selected. | **fixed**: it moves only a collapsed caret (`custom_numeric_input_test.dart`, «a long-press … keeps the word it selects») |
| 7 | bug | `edit_product_cubit.dart` | Edit refused a name another used product or piece held on every save, so a pair that shared a name before this PR could not be saved at all. | **fixed**: `nameTaken` (in `product.dart`, shared by 05 and edit) skips the name the product already has (`edit_product_cubit_test.dart`) |
| 8 | PDF | `statement_pdf.dart` | «فواتير عربية {plate}» reaches `pdf` as one mixed piece, so a Latin plate that starts with digits («123 ABC») prints reordered. | **ruling: stands**. Plates here are Arabic letters and digits, which print as typed; `_heading`'s «لوحة {plate}» has the same shape. Splitting the title into pieces is a PDF change of its own |
| 9 | validation | `new_product_cubit.dart` | A failed `getAll()` leaves the taken names empty, and the used switch now always shows. | **ruling: stands**. Oils' identities and pieces' names already fail open the same way; a failed read shows nothing else on 05 either |
| 10 | tests | `test/support/products.dart` | `usedOilDraft()` moved to size 0, so no data test writes a used product with a real size. | **ruling: stands**. Stock, shortage and void are keyed on `usedOil`, never on size; `product_text_test.dart` still covers the 20 L wording |
| 11 | convention | `new_sale_view.dart`, `statement_view.dart` | `AppAutocompleteField<String>`, `ChoiceChips<String>` and `ChoiceChips<String?>` spelled out inferred types. | **fixed**: dropped |
| 12 | reuse | `new_product_cubit.dart`, `edit_product_cubit.dart` | `refuseTakenName` was copied into both cubits. | **fixed** with #7: both call `nameTaken` |
| 13 | design | `statement_cubit.dart` | The three send modes travel as `bool full` plus `String? plate`. | **ruling: stands**. Three modes, one caller; a sealed type is worth it on a fourth |
| 14 | reuse | `edit_product_view.dart` | `state.usedOil \|\| state.byPiece` re-derived `Product.named`. | **fixed**: it reads `product.named` |

Checked by hand before the review: the user ran the Arabic caret fix on a device; the release APKs carry the release key's signer (`FC:6F:37…`), `INTERNET` and version 1.0.1 (`apksigner`, `aapt2`). The fixes above are covered by the tests named and by CI, not by a device run.
