# Edit product (تعديل المنتج) — design

A تعديل screen that edits one product's identity, prices, threshold and barcode, and reactivates a
stopped product. Phase 2 of inventory maintenance (restock shipped in #36).

Design source: `../oil-design-audit` branch, `docs/design-audit/products/edit-product/decision.md`
(winner B) — a 1:1 reuse of the shipped new-product-B form body, seeded from a real `Product`. Built on
current `main` with the current kit; the mockups are the spec for behaviour/IA, not pixels.

## Decisions (the design's recommended defaults, locked)

- **D1 — No stock, no cost here.** Edit never writes `sealedQty`/`looseMl` (that is توريد/جرد) or `cost`
  (set via توريد's latest price, locked decision). A read-only stock context row shows `stockLine` +
  «المخزون بيتعدّل من توريد أو جرد».
- **D2 — `sizeMl` and `saleMode` are hard-locked** (read-only), captioned «مش بيتغير — مربوط بفواتير
  قديمة» (`lockedByHistory`) — old sale lines reference them. Caption-only lock (no padlock glyph → no
  new `AppIcons`). The change-with-warning unlock is deferred (owner-gated, out of scope).
- **D3 — Editable fields:** name, brand, grade, `wholePrice`, `literPrice` (per `saleMode`), `minSealed`,
  `barcode`. Barcode: ASCII digits, LTR, not grouped, optional; a code taken by **another** product →
  `FieldError.barcodeTaken` (the product's own current code is excluded from the taken set); blank saves null.
- **D4 — Reactivate.** A stopped product (`stoppedAt != null`) shows a warning `CalloutPanel` «المنتج ده
  موقوف» with a «تفعيل المنتج» action (reuses the existing `ProductsRepository.reactivate`). While pristine
  the footer is disabled so save and reactivate never compete.
- **D5 — Dirty-gated save.** `FormFooter` «حفظ التعديلات» is enabled only once a field changes.
- **D6 — Used oil** (`usedOil == true`): reduced form — name + container size (`sizeMl`, **editable**, no
  lock, no old stock to break) + سعر الجركن (`wholePrice`). No barcode, cost, stock, `saleMode`, `minSealed`.
- **D7 — Route.** `/edit-product`, product `id` as `int` in `extra`; `redirect` → products tab when missing
  (mirrors `/restock`). Reached from `products/product-actions-sheet` «تعديل» (active and used-oil). The
  actions sheet is not built yet (only توريد·إيقاف ship today) — this issue adds the تعديل row to it.
- **D8 — Feedback.** `saved` → `pop()` + `CustomSnackBar.showSuccess` «اتحفظت التعديلات»; `failed` →
  `showError`, form kept. Reactivate success also pops with a snackbar (reuse `productReactivated`). The
  products list refreshes through its existing stream (no pop result).
- **D9 — Edit write.** `ProductsLocalDataSource.update(int id, ProductDraft draft)` writes only the editable
  columns (name, brand, grade, sizeMl, saleMode, wholePrice, literPrice, minSealed, barcode) in one
  statement — never `cost`, `sealedQty`, `looseMl`, `usedOil`, `stoppedAt`. Repo `update` wraps it in `guard`.

## New ARB (reuse where noted)

`editProductTitle` «تعديل المنتج» · `saveChanges` «حفظ التعديلات» · `changesSaved` «اتحفظت التعديلات» ·
`editStoppedTitle` «المنتج ده موقوف» · `editStoppedBody` «مخفي من البيع والنقص — فعّله تاني علشان يرجع.» ·
`lockedByHistory` «مش بيتغير — مربوط بفواتير قديمة» · `stockEditHint` «المخزون بيتعدّل من توريد أو جرد».
**Reuse:** `reactivateProduct`, `fieldBarcodeTaken`, `barcode`, `productName`, `brand`, `grade`,
`wholePrice`/`wholePriceBottle` (size-aware), `literPrice`, `minSealed`, `fieldRequired`, `genericError`,
`productReactivated`, `saleModeWhole/Liter/Both`, `ProductText.stockLine`/`countsBottles`/`sizedTitle`.

## Out (this issue)

- The change-with-warning unlock of `sizeMl`/`saleMode`; an editable `cost` field; the padlock lock glyph.
- The products-list redesign (StockPill/_ProductRow) — Q0 undecided; the read-only stock row uses plain
  `stockLine` text.
- recount and the corrections group (later issues).

## Kit change

`CustomSegmentedControl` gains an **`enabled`** flag (today `onSegmentChanged` is required) to render the
locked `saleMode` read-only. `CustomTextInput`/`CustomNumericInput` already expose `enabled`, so the other
locks are free. No new structural widget, no `--p-*`.

## Revision 2026-11-14

D2 holds for `sizeMl` only. `saleMode` is editable: a sale line stores its own `unit`, so changing how a
product sells going forward touches no old invoice. The shop owner hit the lock on a product with no sales
at all, where «مربوط بفواتير قديمة» was simply untrue. A loose remainder stays on the stock line after a
switch to «جركن بس», for جرد to clear. «لتر بس» is renamed «سايب بس».
