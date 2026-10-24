# Filters (sold by the piece) — /simplify

Target: `c13ceae..d1abd50` on `filters` · Four read-only reviewers (reuse, simplification, efficiency, altitude) ·
Date: 2026-10-24

## Applied

| file | change |
|---|---|
| `new_product_view.dart` | One `oil` local replaces four spellings of `state.kind == / != ProductKind.oil` |
| `edit_product_view.dart` | One `named` local for the name's required/optional pair; the threshold is gated by `shows(ProductField.minSealed)` like every other field |
| `new_product_cubit.dart`, `edit_product_cubit.dart` | The brand lists keep `brand.isNotEmpty` (the actual goal) instead of listing the brandless kinds |
| `invoice_text.dart` | A `when` guard replaces the nested ternary inside the `LineUnit.whole` arm |

## Skipped

- **Move `ProductKind` into the model and add `Product.kind`** (altitude). The simplification reviewer read it as moving
  the ternary rather than removing it. The exhaustiveness it buys matters only for a fourth kind, which no screen asks for.
- **`ProductDraft.piece`** (altitude). It saves four constant lines in two places, and used oil's draft is already
  written the same way in both cubits.
- **`invoiceLineSize` returning `String?`** (altitude). The spec's "empty cell" contract holds, and `pdfLineRow` is its
  one caller.
- **Shared noun→count helpers across `stockLine`/`shortageAmount` and `quantityText`/`invoiceLineQuantity`** (reuse).
  Spec D3 wants an exhaustive switch at each site, and the compiler flags a missed arm.
- **`addProduct` taking a draft in the sales data-source test** (reuse). That's three test lines, with one caller.
- **Efficiency.** Nothing found: the `buildWhen`s are complete, the sort term adds no I/O, and `_pieceNames` is built once
  from the list already loaded.

Full suite 1697 green, `flutter analyze` clean.
