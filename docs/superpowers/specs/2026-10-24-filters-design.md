# Filters (sold by the piece) — Design

**Date:** 2026-10-24
**Status:** Built 2026-10-24 on the user's go-ahead, without a design review. The user settled the two choices that
shape it, one general name per filter type and an **average price and an average cost**, then skipped the rest of the
questions («فكك»). Every other choice below is mine, is flagged at the end, and waits for the user.
**Branch:** `filters`, off `main` (`c13ceae`), in the sibling worktree `../oil-filters` · PR → `main`
**Source design:** none. No frame draws it; every screen change below goes to the design owner.
**Builds on:** `2026-10-17-used-oil-design.md` (the same shape: a product kind with a cut-down 05 form),
`2026-10-19-edit-product-design.md`, `2026-10-19-restock-design.md`, `2026-10-19-recount-design.md`

## Intent

The shop sells filters (oil, air, fuel, AC) beside the oil. Each car takes its own model, and entering every model as
its own product with a brand, a grade and a size is not worth it. Let the owner save **one product per type**, such as
«فلتر زيت», with an average price and an average cost, counted and sold **by the piece**. The seller still types the
real price of each sale on 03b, as for any product.

**Success:**

- 05 shows a «بيتباع بالقطعة» switch. Switched on, the form asks for a name, «متوسط التكلفة», «متوسط السعر», «العدد»
  and «حد النقص», and saves.
- 04 shows the filter as «فلتر زيت», badge «بالقطعة», «12 قطعة», «القطعة 150».
- 03b sells it by the piece at the typed price; the sale takes the pieces from stock, and 03c opens when they run out.
- Restock, recount, edit, home's «قرب يخلص», the export and the invoice read pieces, never «جركن», «عبوة» or «0 لتر».
- Profit uses the average cost, with no profit code.
- `flutter analyze` and `flutter test` are clean.

## Scope

**In:** `pieceSizeMl` and `Product.byPiece`; the 05 kind and its form; edit's piece branch; `UnitNoun` replacing
`countsBottles`; the wording on 04, 03, 03b, 03c, the invoice, restock, recount and the export; the sort order; strings;
docs; tests.

**Out:** a schema change; a barcode on a piece; piece-specific reports; selling part of a piece;
variants under one type (models per car); a computed average (the owner types it).

## Decisions

### D1 — A piece is a product with no size (my call)

`product.dart` gains `const pieceSizeMl = 0;` and `bool get byPiece => sizeMl == pieceSizeMl;`. A piece saves:

```dart
ProductDraft(name:, brand: '', grade: '', sizeMl: pieceSizeMl, saleMode: SaleMode.whole, cost:, wholePrice:,
  sealedQty:, looseMl: 0, minSealed:)
```

- **No schema change**, so no app-data clear and every existing Drive copy still restores. `InvoiceLine` already
  carries `sizeMl`, so the invoice reads pieces without a new field. An explicit column would still need *some*
  `size_ml` for a piece, so it would add a second source of truth.
- **The sentinel is safe because nothing else can reach 0.** 05 and edit refuse a size of 0 for oil and used oil
  (`positive: true`, `litres <= 0`), and only the piece branch writes `pieceSizeMl`.
- **`SaleMode.whole` keeps the litre paths unreachable.** `SaleLineState.units` gives `[LineUnit.whole]`, so
  `stockAfter`'s and `SaleLine.unitCost`'s litre branches, which divide by `sizeMl`, never run. Every
  `saleMode != SaleMode.whole` check (05, edit, restock, recount, `stockLine`) already hides the loose litres.
- A piece's stock is `sealedQty`; `looseMl` stays 0.

### D2 — 05: one kind, two switch rows (my call)

`NewProductState`'s `bool usedOil` becomes `final ProductKind kind` (`enum ProductKind { oil, usedOil, piece }`, in
`new_product_state.dart`), with `bool get usedOil` and `bool get byPiece` getters, so "both on" cannot exist.
`usedOilChanged(bool)` becomes `kindChanged(ProductKind)`, which emits through `_withMatch` with `errors: const {}`, as
before.

The view keeps the used-oil `AppListTile` + `Switch` row and adds a second one, «بيتباع بالقطعة», over «زي الفلاتر: اسم
عام بسعر وتكلفة متوسطين».

- The used-oil row shows while `offersUsedOil && !byPiece`, and the piece row while `!usedOil`. So turning one on
  hides the other, and turning it off returns to oil.
- A switch turned off calls `kindChanged(ProductKind.oil)`.

`shows` for a piece: `name`, `cost`, `wholePrice`, `sealed` and `minSealed`. `_validate`'s piece branch reads
`word(name)`, `whole(cost)`, `whole(wholePrice)`, `whole(sealed)`, and `whole(minSealed, needed: false) ?? 0`. It
writes the D1 draft. «حد النقص» stays seeded from the default threshold, which counts pieces now. Labels while
`byPiece`:

- name: required, no hint
- cost: «متوسط التكلفة»
- price: «متوسط السعر»
- sealed: «العدد»

`_withMatch` returns no match unless the kind is oil.

### D3 — `UnitNoun` replaces `countsBottles`

In `product_text.dart`:

```dart
enum UnitNoun { bottle, jerrycan, piece }

UnitNoun unitNoun(int sizeMl) => sizeMl == pieceSizeMl
    ? UnitNoun.piece
    : sizeMl <= 1000
    ? UnitNoun.bottle
    : UnitNoun.jerrycan;
```

`ProductText` gets `UnitNoun get noun => unitNoun(sizeMl)`, and `countsBottles` is removed. Each site becomes an
exhaustive `switch`, so a missed piece is a compile error, not a silent «عبوة»:

| Site | Piece reads |
|---|---|
| `ProductText.stockLine` | «12 قطعة» (`stockPieces`) |
| `ProductText.priceLine` | «القطعة 150» (`pricePiece`) |
| `SaleLineText.quantityText` (03) | «2 قطعة × 150» (`saleLinePieces`) |
| `shortageAmount` (03c) | `stockPieces` |
| 03b price label | «سعر القطعة» (`piecePrice`) |
| 03b discount | «خصم 10 على القطعة» (`saleLineDiscountPiece`) |
| 03b unit segment | «قطعة» (`saleLinePiece`); never shown, since a piece has one unit, but the switch is exhaustive |
| `invoiceLineQuantity` | `saleLinePieces`, through `unitNoun(line.sizeMl)` |

Titles branch on `byPiece` before reaching a size:

- `sizedTitle`: the name alone, so 03b, 03, 03c, home, restock, recount and the export never print «— 0 لتر».
- `identity`: «سعر وتكلفة متوسطين» (`pieceIdentity`), 04's subtitle.
- `saleModeBadge`: «بالقطعة» (`saleModePiece`).
- `invoiceLineSize`: an empty cell for a piece.

### D4 — Edit product: a piece branch

`EditProductState` gains `bool get byPiece => product?.byPiece ?? false`. `shows` for a piece: `name`, `wholePrice`
and `minSealed`, matching edit's oil rule that cost and stock belong to restock and recount. `_seed` and `_validate`
get a piece branch: name required, «متوسط السعر» required, threshold optional. The draft keeps the product's cost,
stock, `pieceSizeMl` and `SaleMode.whole`. The view hides barcode, brand, grade, size and sale mode and uses D2's
labels.

### D5 — Pieces are kept out of oil's identity, and their names are unique

Every piece keys as `''|''|0`, so they would collide. `NewProductCubit.start()` leaves pieces out of `brands` and
`_stopped`, and `EditProductCubit.load()` leaves them out of `brands` and `_identities`, as used oil is left out, so
there is no reactivate banner for a piece.

A piece is named by its name alone (`sizedTitle`), so two «فلتر زيت» could not be told apart on 03b. Both cubits hold
`_pieceNames`, every piece's `SearchText.fold`ed name, stopped ones included and the edited one excluded. A piece whose
name is in it is refused with `FieldError.duplicateName`, «فيه صنف بنفس الاسم» / "Another product has this name"
(added in review).

### D6 — Sort ties break on the name

`_ordered()` adds `OrderingTerm.asc(row.name)` last. Pieces share brand, grade and size, so their order was otherwise
undefined. Pieces and used oil sort first on 04 and 03b, because their brand is empty (flagged).

### D7 — Everything else works unchanged

- **Sales:** a piece line is `LineUnit.whole`, so `_takeStock`, `shortageFor`, `stockRestored` (corrections) and
  `cost_snapshot` = `product.cost` need nothing. Profit is the typed price minus the average cost.
- **Running low:** `isRunningLow` compares `sealedQty` to `minSealed`.
- **Restock:** «الكمية المضافة» and «سعر التوريد» are already unit-free. The cost typed replaces the average, as it
  replaces any product's latest cost.
- **Recount:** gains `byPiece ? l10n.pieceCount : l10n.sealedQty` for its one count field.
- **Export:** «المخزون» and «النواقص» read `sizedTitle` and `stockLine`.
- **Product actions sheet:** a piece is stocked, so it gets تعديل · توريد · جرد · إيقاف.

## Strings

| Key | Arabic | English |
|---|---|---|
| `byPiece` | بيتباع بالقطعة | Sold by the piece |
| `byPieceHint` | زي الفلاتر: اسم عام بسعر وتكلفة متوسطين | Like filters: one general name at an average price and cost |
| `pieceIdentity` | سعر وتكلفة متوسطين | Average price and cost |
| `saleModePiece` | بالقطعة | By the piece |
| `averageCost` | متوسط التكلفة | Average cost |
| `averagePrice` | متوسط السعر | Average price |
| `pieceCount` | العدد | Count |
| `piecePrice` | سعر القطعة | Piece price |
| `saleLinePiece` | قطعة | Piece |
| `pricePiece` | القطعة {price} | piece {price} |
| `saleLineDiscountPiece` | خصم {amount} على القطعة | {amount} off each piece |
| `stockPieces` | =0 «0 قطعة», =1 «قطعة واحدة», =2 «قطعتين», few «{count} قطع», many/other «{count} قطعة» | 1 piece / {count} pieces |
| `saleLinePieces` | =0 «0 قطعة», =1 «1 قطعة», =2 «2 قطعة», few «{count} قطع», many/other «{count} قطعة» | 1 piece / {count} pieces |

## Testing

`test/support/products.dart` gains `samplePiece({int id = 11, int sealedQty = 12, int minSealed = 3, DateTime?
stoppedAt})` and `pieceDraft()`: «فلتر زيت», cost 100, price 150.

| Test | Asserts |
|---|---|
| `product_test.dart` | `byPiece` true only at `pieceSizeMl`; a piece at 3 of 3 is running low |
| `products_local_data_source_test.dart` | `pieceDraft()` reads back as a piece; two pieces sort by name |
| `product_text_test.dart` | a piece's `noun`, `sizedTitle` (name), `identity`, `saleModeBadge`, `stockLine` («12 قطعة», negative), `priceLine`, ar and en; `unitNoun` for 0, 1000 and 4000 |
| `new_product_cubit_test.dart` | piece submit saves `pieceDraft()` with `pieceSizeMl` and `SaleMode.whole`, even after typed brand, size, «لتر بس» and loose; an empty piece submit flags exactly name, cost, price and count; `kindChanged` clears errors and the match; pieces are left out of brands and `_stopped` |
| `new_product_view_test.dart` | the piece row; on, only the piece fields with their labels; the used-oil row hides while it is on and the piece row while used oil is on; save calls `add` with the piece draft; 320 dp at 1.3× in ar and en |
| `edit_product_cubit_test.dart` / `edit_product_view_test.dart` | a piece seeds name, price and threshold, saves keeping cost and stock, and shows no brand, grade, size, sale mode or barcode; two pieces are not duplicates |
| `stock_test.dart` / `sale_line_state_test.dart` | a piece offers only `LineUnit.whole`; a piece line's `unitCost` is its cost and its shortage counts pieces |
| `sale_text_test.dart`, `sale_line_sheet_test.dart` | «2 قطعة × 150», «سعر القطعة», «متاح: 12 قطعة», the piece discount |
| `invoice_text_test.dart` | a piece line's size is empty and its quantity «2 قطعة» |
| `sales_local_data_source_test.dart` | a saved piece sale takes its pieces and snapshots the average cost |
| `recount_view_test.dart` | a piece's field reads «العدد» and shows no loose field |

## Docs

`CLAUDE.md` gains a Built entry and an Out line. `.claude/rules/widgets.md` says 05 now carries two switch rows, both
`AppListTile` + `Switch`.

## Sibling branch

**Corrections (#41, open):**

- It edits `sale_text.dart` (the voided badge) and the sales data source. Expect small conflicts in `sale_text.dart`;
  whichever merges second resolves them.
- Its `stockRestored` handles `LineUnit.whole` already, so voiding a piece sale returns the pieces.

## Flagged for the user and the design owner

1. **Undrawn:** the second switch row, the piece form, 04's piece row, and the piece wording on 03/03b/08.
2. **One kind, two switches** (D2). A segmented «زيت | قطعة» at the top of 05 was the alternative. Switches reuse
   used oil's row and leave the oil form untouched.
3. **No barcode on a piece**: one general type stands for many models, each with its own barcode.
4. **No reactivate banner** for a stopped piece: a taken name is refused instead (D5).
5. **Pieces sort first** with used oil on 04 and 03b (D6).
6. **«وفّرت» on 03** nets each line against its list price, and a piece's list price is an average. So a sale above
   it lowers the caption, and a sale below raises it.
7. **Restock's helper says «ده بيبقى آخر سعر للتكلفة»**; for a piece, the owner types the new average there.
8. **Home's «قرب يخلص» footer** («النقص بالجراكن المقفولة») and the export's «سعر الجركن/العبوة» header still speak
   of containers; they cover mixed lists, so they stay.
