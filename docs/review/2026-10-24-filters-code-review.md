# Filters (sold by the piece) — code review

Target: `c13ceae..745d420` on `filters` · Reviewer: `/code-review` (high effort) · Date: 2026-10-24

10 findings: 3 fixed, 4 rulings, 3 deferred minors.

| # | severity | file | finding | status |
|---|---|---|---|---|
| 1 | important | `pdf_parts.dart` | `pdfLineRow` always drew «—» before the size, so a piece line on the invoice and statement PDFs read «فلتر زيت —». | **fixed**: the dash and size draw only when the size is non-empty (`pdf_parts_test.dart`, RED→GREEN). A sample render was checked with `pdftoppm` |
| 2 | plausible | `stock.dart`, `sale_line.dart` | The piece is the sentinel `sizeMl == 0`; the litre paths divide by it and are kept away only because a piece is `SaleMode.whole`. | **ruling: stands**. Both writers (05, edit) force `SaleMode.whole`, `units` is `[whole]` (pinned), and edit never changes a sale mode. Cost if wrong: a crash on a hand-edited database |
| 3 | important | `product_text.dart` | `sizedTitle` is a piece's bare name, and nothing stopped two pieces sharing it, so 03b could not tell them apart. | **fixed**: `_pieceNames` in both cubits (folded, stopped included, self excluded) and `FieldError.duplicateName` «فيه صنف بنفس الاسم» (RED→GREEN in both cubit tests) |
| 4 | minor | `new_product_cubit.dart` | `_stopped` still took pieces under one key, against spec D5. | **fixed** with #3: pieces are left out |
| 5 | minor | `edit_product_cubit.dart` | `_identities` still took pieces, against spec D5. | **fixed** with #3: pieces are left out |
| 6 | minor | `edit_product_view.dart` | Sale mode hides by `shows(brand)`; the threshold and stock line still use `!usedOil`. | deferred |
| 7 | minor | `edit_product_state.dart` | Edit's `shows` nests booleans where 05 switches on `ProductKind`. | deferred |
| 8 | minor | both cubits | The piece `ProductDraft` is built in two places. | deferred |
| 9 | plausible | `restock_cubit.dart` | Restock replaces a piece's average cost with the typed price. | **ruling: stands**. Latest-price costing is the locked policy; for a piece the owner types the new average there (spec flag 7) |
| 10 | important | `architecture.md` | The rule still named `countsBottles`. | **fixed**: now `noun` |

The same pass found the space in «فلتر زيت» on the PDF looks narrow: «ر» does not join, and Cairo's space at 10 pt
is thin. It is present (the string with a space is wider than the one without), the same on `main` for used oil, and
not this branch's.

Full suite 1697 green, `flutter analyze` clean.
