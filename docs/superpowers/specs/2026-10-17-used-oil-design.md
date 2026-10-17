# Used oil — Design

**Date:** 2026-10-17
**Status:** Approved 2026-10-17 (every open question settled with its recommended answer, as the user authorized)
**Issue:** #26 · "Used oil: one product, no stock, the whole price is profit (05, 04, 03)" · branch
`26-used-oil-one-product-no-stock-the-whole-price-is-profit-05-04-03` · PR → `main`
**Source design:** none. No frame draws used oil; the issue is the brief, and every screen change below is invented and
goes to the design owner.
**Builds on:** `2026-10-04-data-layer-and-products-design.md` (D3, D6, 04, 05), `2026-10-08-sales-and-expenses-design.md`
(D4, D5, D11, 03b, 03c), `2026-10-09-home-design.md` (D3), `2026-10-09-settings-design.md` (05's seeded threshold),
`2026-10-09-excel-export-design.md` (D4, D6), `2026-10-10-google-drive-backup-design.md` (D5)

## Intent

The shop keeps the oil it drains from cars and sells it on. Let it sell that oil as one product with no stock and no
cost, so a sale of it never touches the stock screens and every pound it brings in counts as profit.

**Success:**

- On a shop with no used-oil product, new product (05) shows a «زيت مستعمل» switch. Switched on, the form asks for a
  name, the container size and its price, and saves.
- Once that product exists, stopped or not, the switch is gone.
- The add-item sheet (03b) sells it at whatever price is typed. Saving the sale leaves its stock at 0, the shortage
  sheet (03c) never opens for it, and home's «قرب يخلص» (01) and the «المخزون» and «النواقص» files (12) never list it.
- The Products tab (04) shows it with its price and no stock line.
- «الأرباح» counts each used-oil line's whole total as profit.
- `flutter analyze` and `flutter test` are clean, and the flow above works on an Android phone in both languages.

## Scope

**In:** the `used_oil` column and the regenerated `app_database.g.dart`; `Product.usedOil` and `ProductDraft.usedOil`;
the products data source's mapping; `NewProductState`, `NewProductCubit` and `NewProductView` (the switch and the
used-oil form); `ProductText.identity` and `ProductTile`; `Product.isRunningLow`; `shortageFor`;
`SalesLocalDataSource._takeStock`; 03b's «متاح» helper; `ExportCubit`'s stock branch; three strings in both
languages; `CLAUDE.md`; tests.

**Out:** more than one used-oil product; a cost for used oil; counting used oil in stock; changing its list price later
(no screen edits a product); selling it by the litre; a used-oil screen, report or home tile; a database rule that
allows only one used-oil product; a Drift migration (the schema stays at version 1).

## Decisions

### D1 — One `used_oil` column; a field that defaults to false

`products_table.dart` gains, after `stoppedAt`:

```dart
BoolColumn get usedOil => boolean().withDefault(const Constant(false))();
```

SQLite stores it as `used_oil INTEGER NOT NULL DEFAULT 0 CHECK ("used_oil" IN (0, 1))`. It is named for the domain,
not a generic `tracks_stock`: the shop has one kind of no-stock product, and every reader below asks "is this used
oil". `Product` and `ProductDraft` gain `final bool usedOil` as `this.usedOil = false`, added to `props`, so no
existing constructor call, fixture or `ProductsCompanion.insert` changes. The schema stays at version 1 (sales D11): a
phone that ran an older build needs its app data cleared once, or every products query fails on the missing column.

### D2 — Sold by the container, at a size the owner types (my call)

Used oil is always `SaleMode.whole`, and the form asks for its container size. The code decides this, not the brief's
guess of "a name and a price":

- `QuantityStepper` has only − and +. A count in litres means one tap per litre, so a 200 L barrel takes 199 taps. A
  count of containers stays small.
- 03b takes whole pounds (`DigitsInputFormatter.wholeNumber`). A litre of used oil sells for a few pounds, which a whole
  number rounds coarsely. A container's price loses nothing.
- Selling by the litre with a placeholder size would still print that size: through `sizedTitle` («— 1 لتر») and the
  invoice's size column (`invoiceLineSize`). A zero size would make `SaleLine.unitCost`'s litre branch compute
  `0 * 1000 / 0`, which is NaN, and its `round()` throws.
- A part-full container, or the whole lot at one price, is quantity 1 at the agreed price.

Letting the owner choose (05's «طريقة البيع» control) would add a control and a second price for a litre path the
stepper makes unusable. The nouns follow `countsBottles`: over 1 L the container is «جركن» on 03, 03b and the invoice,
even when it is a barrel (flagged).

### D3 — What the used-oil form saves

Switched on, 05 validates three fields:

- «اسم المنتج»: required.
- «الحجم»: required, decimal litres above 0, as today.
- «سعر الجركن»: required, whole pounds, 0 or more, as today.

It saves `ProductDraft(name:, brand: '', grade: '', sizeMl:, saleMode: SaleMode.whole, cost: Money.zero, wholePrice:,
sealedQty: 0, looseMl: 0, minSealed: 0, usedOil: true)`, with `literPrice` left null.

- **The name is required** because brand and grade are empty placeholders. `InvoiceLine` carries only `name`, `brand`
  and `grade`, and `invoiceLineName` falls back to `'${brand} ${grade}'` when the name is null, so an unnamed used oil
  would print a blank name on the PDF. With a required name, `title`, `sizedTitle` and `invoiceLineName` show it
  unchanged.
- **The placeholders are empty strings**, not a word like «زيت»: the Cubit cannot localize, and a stored Arabic word
  would show in English.
- **The threshold is hard-coded 0.** `start()` seeds `input[minSealed]` with the shop's default (3). If the draft read
  that input, `isRunningLow` would see `0 <= 3` and list used oil on home and in «النواقص». So the used-oil branch of
  `_validate` reads only its three fields and writes every other value itself. The same goes for any text typed into a
  hidden field before the switch was turned on: brand, cost or stock.

### D4 — The switch shows while no used-oil product exists

`start()` already loads `repository.getAll()` for the brands and the stopped match. The same result sets
`offersUsedOil: !products.any((product) => product.usedOil)`.

- A stopped used-oil product counts as existing: the owner brings it back from 04's «منتجات موقوفة» rather than adding
  a second one.
- A failed load leaves `offersUsedOil` false, so the switch stays hidden when the app cannot tell.

Only the UI keeps used oil to one product (my call). There is one phone and one 05 at a time, and every reader below
handles any number of used-oil products correctly. A partial unique index would add schema for a case no screen can
reach.

### D5 — How used oil reads on 04 (my call)

- **Title:** `title(l10n)`, the name.
- **Badge:** the sale-mode badge, unchanged («جركن بس», info).
- **Subtitle:** `identity(l10n)`, which for used oil becomes «20 لتر · من غير مخزون». That gives the container size and
  the reason the row has no stock line, and it does not repeat a name like «زيت مستعمل».
- **Meta:** the price line alone («جركن 300»).

A «زيت مستعمل» badge or subtitle was the alternative. With the name the owner is most likely to type, it would echo the
title. `identity` is branched rather than `ProductTile`, so no caller can show «· · 20 لتر». The match banner, the only
other caller of `identity`, never sees used oil (D7).

Used oil's empty brand sorts it first in `watchAll()`'s brand, grade and size order. So it heads 04 and 03b's
options, which is accepted: it is the one product of its kind.

### D6 — No stock: every stock reader decided

Each reader was found with a grep of `sealedQty`, `looseMl`, `.stock`, `isNegative`, `isRunningLow`, `runningLow`,
`stockAfter`, `shortageFor`, `minSealed`, `stockLine` and `available` under `lib/`.

| Reader | File | Decision |
|---|---|---|
| `_takeStock(line)` | `sales/data/sales_local_data_source.dart` | Returns right after it selects the product row when `product.usedOil`, so `add()`'s transaction never writes used oil's `sealed_qty` or `loose_ml`. The row it already reads is the source of truth, not the line's snapshot |
| `shortageFor(line, earlierLines)` | `sales/model/stock.dart` | First line `if (line.product.usedOil) return null;`, so `NewSaleState.shortageAt` and `pendingShortage` never find one, 03 never emits `confirmShortage` for it, and 03c and `SaleLineCard`'s red note never show |
| `stockAfter` | `sales/model/stock.dart` | Unchanged; never reached for used oil, since `_takeStock` returns and `shortageFor` returns before it, and `available` feeds only the hidden helper |
| `SaleLineState.available` | `sales/view_model/sale_line_state.dart` | Unchanged. Its only reader is 03b's helper, which `stockLine` would fill with the product's own stock if given null, so the guard goes in the sheet (next row) |
| 03b helper «متاح: …» | `sales/view/widgets/sale_line_sheet.dart` `_picker` | `helper: picked == null \|\| picked.usedOil ? null : …` |
| `Product.isRunningLow` | `products/model/product.dart` | `!usedOil && !isStopped && (…)`. Explicit, not left to the stored zeros: it is the rule D3 depends on |
| `runningLow()`, `HomeCubit._lowStock`, `LowStockCard`, `ShortagesExport` | product, home, export | Unchanged; they go through `isRunningLow`, so they never get used oil |
| `ExportKind.stock` | `export/view_model/export_cubit.dart` `_load` | `if (!product.isStopped && !product.usedOil) product`. The filter lives in the Cubit, not in `export_sheets.dart`, whose `_productRows` then never sees used oil |
| `ProductTile` | `products/view/widgets/product_tile.dart` | The stock `Text` only when `!product.usedOil` (D5) |
| `ProductText.stockLine` | `products/view/widgets/product_text.dart` | Unchanged; the two callers that can reach used oil skip it |
| `Product.stock`, `isNegative` | `product.dart` | Unchanged; used oil's stock stays (0, 0), so `isNegative` stays false |
| `NewProductCubit`'s seeded `minSealed` | `new_product_cubit.dart` | Still seeded; ignored for used oil (D3) |
| `SaleLine.unitCost` | `sales/model/sale_line.dart` | Unchanged; a container line's cost is `product.cost`, 0 (D8) |
| `ProductsCubit`'s and `NewSaleCubit`'s `isStopped` filters | products, sales | Unchanged (D7) |

### D7 — The stop flow applies unchanged

A long-press stops used oil like any product: «هيتخفى من البيع والنقص، وتاريخه محفوظ.» stays true, even though it is
never in shortages. A stopped used oil leaves 03b's list (`NewSaleCubit.start` drops stopped products), waits in
«منتجات موقوفة» and comes back with «تفعيل». Meanwhile 05 still hides the switch (D4). 05's match banner never offers
it: `start()` leaves used oil out of `_stopped` and the brand suggestions. Its empty brand would add '' to the
suggestions, and it has no brand, grade and size identity to match. `_withMatch` returns no match while the switch is
on.

### D8 — Profit needs no code

`add()` snapshots `line.unitCost` into `sale_lines.cost_snapshot`. For a container line that is `product.cost`, which
is `Money.zero` for used oil. The export's sale cost is Σ `LineUnit.times(Money(costSnapshot), qty)` (export D4) and
`ExportSale.profit` is `total − cost`. So a used-oil line adds its whole `unit_price × qty` to «ربح المبيعات» and
«الأرباح بالفاتورة», at whatever price was agreed on 03b. A test pins the chain from the real save (Testing).

### D9 — Backup needs no code

`BackupLocalDataSource._check` compares each table's columns in the copy and in `main` through `pragma_table_info` over
`db.allTables`. That comes from the generated schema, so the new column needs nothing. A Drive copy taken before this
change lacks `used_oil` and is refused before anything is replaced, which is expected before the first release. It is
refused as «الملف ده مش نسخة سليمة» (`InvalidBackupFailure`, "other columns"), not as «النسخة دي معمولة بإصدار تاني من
البرنامج», because both copies are schema version 1 (flagged).

### D10 — The switch is a Material `Switch` in a kit row (my call)

The kit has no switch, and the app has none so far. `widgets.md` admits a widget on its second feature and does not
list `Switch` among the raw controls a feature may not use. So 05 builds the row from `AppListTile`, whose `Expanded`
text column lets the hint wrap beside the control at 320 dp and 1.3× text:

```dart
MergeSemantics(
  child: AppListTile(
    title: l10n.usedOil,
    subtitle: l10n.usedOilHint,
    trailing: Switch(value: state.usedOil, onChanged: cubit.usedOilChanged),
  ),
)
```

`MergeSemantics` reads the label, the hint and the toggle as one stop. The switch keeps its own 48 dp target and
keyboard focus. Its colours are Material 3's defaults over `lightColorScheme` (`useMaterial3: true`), with no
`switchTheme`. A theme entry waits for a second switch or a drawn one (flagged).

## Database and products data

- **`core/database/tables/products_table.dart`**: the D1 column. Regenerate with `dart run build_runner build` and
  commit `app_database.g.dart`, which gains `ProductRow.usedOil` and `ProductsCompanion.usedOil`.
- **`products/model/product.dart`**: `final bool usedOil` (`this.usedOil = false`, in `props`); `isRunningLow` per D6.
- **`products/model/product_draft.dart`**: `final bool usedOil` (`this.usedOil = false`, in `props`).
- **`products/data/products_local_data_source.dart`**: `add()` writes `usedOil: Value(draft.usedOil)`; `_toProduct`
  reads `usedOil: row.usedOil`. `ProductsRepository` is unchanged.

## New product (05)

**`NewProductState`** gains `final bool usedOil` (the switch, default false) and `final bool offersUsedOil` (default
false), both in `copyWith` and `props`. `shows(ProductField)` stays the one visibility rule, with used oil checked first
so a sale mode picked earlier cannot hide the price:

```dart
bool shows(ProductField field) => usedOil
    ? switch (field) {
        ProductField.name || ProductField.size || ProductField.wholePrice => true,
        _ => false,
      }
    : switch (field) {
        ProductField.wholePrice => saleMode != SaleMode.liter,
        ProductField.literPrice || ProductField.loose => saleMode != SaleMode.whole,
        _ => true,
      };
```

**`NewProductCubit`:**

- `start()`, in the products fold: sets `offersUsedOil` (D4), and leaves `product.usedOil` out of `_stopped` and
  `brands` (D7).
- `usedOilChanged(bool usedOil)`: emits through `_withMatch` with the new value, and keeps only the errors of fields
  `shows` still returns, as `saleModeChanged` drops the errors of the fields it hides. Typed text stays in `input`, so
  turning the switch off brings the ordinary form back as it was.
- `_withMatch`: returns no match while `next.usedOil`.
- `_validate`: an early used-oil branch. `word(name)`, `millilitres(size, positive: true)` and `whole(wholePrice)`, then
  the D3 draft. The ordinary path is unchanged.

**`NewProductView`:**

- `buildWhen` adds `usedOil` and `offersUsedOil`.
- `_identity` puts the D10 row first while `state.offersUsedOil`.
- Switched on, the name field is `isRequired` rather than `isOptional`, with no hint (the automatic-name hints speak of
  brand, grade and size). It also gains `errorText`, since it can now be required.
- Brand and grade show by `state.shows`, so the row holds only «الحجم». «طريقة البيع» shows only while `!state.usedOil`.
- `_stock` builds each field by `state.shows`. The first row holds only «سعر الجركن»; the second row (sealed, loose,
  threshold) is skipped while used oil is on.
- The listener, footer, snackbars and pop are unchanged: a saved used oil says «اتحفظ المنتج» and closes.

Laid out, used oil is the first card (the switch, «اسم المنتج *», «الحجم *») and the second card («سعر الجركن *»).

## Strings

New keys, Arabic template with descriptions, then English:

| Key | Arabic | English |
|---|---|---|
| `usedOil` | زيت مستعمل | Used oil |
| `usedOilHint` | من غير مخزون ولا تكلفة، وسعره كله ربح | No stock, no cost: its whole price is profit |
| `usedOilIdentity` | {litres} لتر · من غير مخزون | {litres} L · no stock |

`usedOilIdentity` takes `litres` as a `String` (example «20»), formatted by `AppFormat.decimal` like `productIdentity`.
«ربح» is the word the export already uses («ربح المبيعات»). The description of `productName` becomes "Name field on the
new-product screen; optional, but required for used oil".

**Reused:** `productName`, `size`, `litreUnit`, `wholePrice`, `saveProduct`, `productSaved`, `saleModeWhole` (04's
badge), `priceJerrycan` and `priceBottle` (04's price line), `fieldRequired` and `fieldInvalidNumber` (through
`FieldError.localized`).

## Rules and docs

| File | Change |
|---|---|
| `CLAUDE.md` | Built, under Products: one used-oil product (`used_oil`), made on 05 while none exists, sold by the container at cost 0 and with no stock. Sales skips its stock and shortage; «قرب يخلص» and the «المخزون» and «النواقص» files leave it out, and its lines are all profit through `cost_snapshot`. The issue list gains "issue #26 used oil" |

No rule file changes: nothing crosses a new feature line, the kit is untouched, and the strings follow
`localization.md` as they stand.

## Testing

Test paths mirror `lib/`. `test/support/products.dart` gains `sampleUsedOil({int id = 9, int sealedQty = 0, int
minSealed = 0, DateTime? stoppedAt})` and `usedOilDraft()`: «زيت مستعمل», brand and grade '', 20 L, `SaleMode.whole`,
cost 0, list price 300, loose 0, `usedOil: true`, with stock and threshold 0 unless given. The `isRunningLow` cases pass
`minSealed: 3`, because at 0 they would pass without the `!usedOil` guard.

| Test | Asserts |
|---|---|
| `test/features/products/data/products_local_data_source_test.dart` | `usedOilDraft()` reads back as used oil with cost 0, stock 0, threshold 0, empty brand and grade and no litre price; an ordinary draft reads `usedOil` false |
| `test/features/products/model/product_test.dart` | `isRunningLow` is false for used oil at `minSealed: 3` with 0 stock, and with `sealedQty: -1`; `runningLow` drops it |
| `test/features/products/view_model/new_product_cubit_test.dart` | `offersUsedOil` is true for no products and for ordinary ones, false when a used oil exists, active or stopped, and false when `getAll()` fails. Switched on: an empty submit flags exactly name, size and price. A valid submit saves `usedOilDraft()`'s values with cost 0, stock 0 and threshold 0, although the default threshold 5 was seeded and brand, cost and sealed were typed first, and with `SaleMode.whole` after «لتر بس» was picked. The match banner clears when the switch goes on and returns when it goes off. Switching drops the errors of hidden fields and keeps the name's. Brands and the stopped match skip a used oil |
| `test/features/products/view/new_product_view_test.dart` | No switch when a used oil exists. Otherwise «زيت مستعمل» with its hint. On: only «اسم المنتج» (required), «الحجم» and «سعر الجركن», with brand, grade, sale mode, cost and stock fields gone; typing them and saving calls `add` with the used-oil draft and closes the screen. Off again restores the ordinary fields with their text. Holds at 320 wide and 1.3× text with the switch on, ar and en |
| `test/features/products/view/widgets/product_text_test.dart` | Used oil's `identity` is «20 لتر · من غير مخزون» (en «20 L · no stock»); `title` and `sizedTitle` are its name |
| `test/features/products/view/widgets/product_tile_test.dart` | Used oil shows its name, «جركن بس», «20 لتر · من غير مخزون» and «جركن 300», and no stock line |
| `test/features/sales/model/stock_test.dart` | `shortageFor` returns null for a used-oil line, alone or after earlier used-oil lines |
| `test/features/sales/data/sales_local_data_source_test.dart` | One sale with a used-oil line and an ordinary line: used oil's `sealed_qty` and `loose_ml` stay 0 and its `cost_snapshot` is 0; the ordinary line still takes its stock |
| `test/features/sales/view_model/new_sale_cubit_test.dart` | Adding a used-oil line goes straight to `lines`, with no `confirmShortage` |
| `test/features/sales/view/widgets/sale_line_sheet_test.dart` | Picking used oil shows no «متاح» helper and comes in at 300; an agreed 350 is added as the line's price |
| `test/features/export/view_model/export_cubit_test.dart` | Stock leaves out used oil; shortages leave out a used oil at `minSealed: 3` |
| `test/features/export/data/export_local_data_source_test.dart` | Profit through the real snapshot path. `usedOilDraft()` is added, and a sale is saved through `SalesLocalDataSource(db: db).add(SaleDraft(...))` with one used-oil line: 2 × agreed 350 over a list price of 300. `getSales` for the current month (`add` dates it now) gives that sale cost 0, total 700 and profit 700, and `ProfitsExport(month:, sales:, expenses: const [])` gives `salesProfit` 700 and its day 700 |

Before the PR: `flutter analyze`, `flutter test`, `dart format`, and the regenerated `app_database.g.dart` and
`flutter gen-l10n` output under `lib/l10n/gen/` committed.
Then, on an Android phone with its app data cleared: make used oil on 05 and see the switch go; sell 2 at an agreed
price; check 04's row, home, the invoice («زيت مستعمل — 20 لتر», «2 جركن»), and «المخزون», «النواقص» and «الأرباح». Do
this in both languages.

## Sibling branches

- **#28 barcode** also adds one products column, one `Product`/`ProductDraft` field and one 05 field. The merge keeps
  both columns, regenerates `app_database.g.dart` once and adds both fields. `shows` lists the fields used oil keeps, so
  #28's barcode field is hidden for used oil after the merge. That fits, since collected oil has no barcode, and the
  merge decides. 03b still finds used oil by name.
- **#27 profits** reads the same `cost_snapshot`, so used-oil lines are all profit on its screen and tile too, with no
  coordination.
- **#29 WhatsApp** words the invoice from the line's name, which used oil always has (D3).

## Flagged for the user and the design owner

1. **Undrawn:** the switch and its place at the top of 05's first card, its hint, the three-field used-oil form, and
   04's row: the badge kept, «20 لتر · من غير مخزون» as the subtitle, no stock line (D3, D5, D10).
2. **Sold by the container only** (D2). The nouns read «جركن» and «سعر الجركن» even for a barrel, and a part-full
   container is sold as 1 at an agreed price.
3. **A Material `Switch` with Material 3's default colours**, the app's first, with no `switchTheme` (D10).
4. **One used-oil product is held by the UI alone**, with no database constraint (D4). A stopped used oil hides the
   switch until it is reactivated from 04.
5. **Used oil sorts first** on 04 and in 03b's options, because its brand is empty (D5).
6. **Old Drive copies stop restoring** after this change, and say «الملف ده مش نسخة سليمة» rather than the version
   message (D9). Phones that ran an older build clear their app data once (D1).
7. **Where the code overrode the brief:** the form needs the size as well as a name and a price (D2); the name is
   required, because the invoice names a line only by its name or brand and grade (D3); 03b's helper is guarded in the
   sheet, and `SaleLineState.available` is left alone (D6); the «المخزون» filter is in `ExportCubit`, not the files
   (D6).
8. **03's «وفّرت» caption nets lines against each other.** A used-oil line sold above its list price cancels another
   line's discount in `NewSaleState.saving`. This is existing behaviour for any product, and likelier now that used
   oil's price moves.
9. **The list price is fixed once saved** (Out: no screen edits a product). Each sale's agreed price on 03b is the only
   way to follow the market.
