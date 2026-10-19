# products/product-actions-sheet — brief (NEW surface, forward spec)

New menu sheet. The products-A row ⋮ (`ellipsis-vertical`) opens this instead of going straight to
the stop sheet (resolves Products open-Q #7; the kebab finally earns its glyph). Row-tap unchanged.

## Goal
One tap on ⋮ → a short list of what you can do to this product: **تعديل · توريد · جرد · إيقاف**.
The sheet itself only reads the product for its header and routes; each row launches a separate flow.

## Data — reads, and what each action WRITES (never the sheet itself)
Reads for the header: `title`/`sizedTitle` (bidi-isolated), `stock` (`sealedQty`,`looseMl`) via the
current StockPill, `priceLine`, `usedOil`, `isStopped`, `isNegative`. The sheet writes nothing.

| action | writes (real fields) | must NEVER touch |
|---|---|---|
| تعديل (edit) | `name`,`brand`,`grade`,`wholePrice`,`literPrice`,`minSealed`,`barcode`; `stoppedAt→null` (reactivate) | `sealedQty`,`looseMl` (counts live in توريد/جرد) |
| توريد (restock) | `sealedQty` (+= added), `looseMl`?, `cost` ← latest price (**replaces**, locked decision #5) | identity, `wholePrice`/`literPrice`, `minSealed`, `barcode`, `saleMode`, `sizeMl` |
| جرد (recount) | `sealedQty`,`looseMl` (**set** to the true count) | `cost`, prices, identity, `barcode` |
| إيقاف (stop) | `stoppedAt` | everything else |

`sizeMl` + `saleMode` are referenced by existing sale lines / stock math → **locked or
change-with-warning in تعديل, never a free edit** (owner Q). Money entered as whole pounds; stock
is two integers (`sealedQty` sealed + `looseMl` loose), never one quantity.

## Required states
| state | shows |
|---|---|
| populated (active, stocked) | header + **four** rows: تعديل · توريد · جرد · إيقاف (إيقاف warning-toned, last) |
| used-oil (`usedOil==true`) | header (no cost/stock) + **only** تعديل · إيقاف — توريد & جرد absent (decision #5) |
| negative (`isNegative`) | all four; header StockPill = negative «سالب … · راجع العدّ»; جرد is the fix-it row (primary pull). The negative StockPill on the row taps **straight to جرد**, bypassing this sheet |
| stopped (active variant, note below) | header; إيقاف row becomes **تفعيل** (reactivate via تعديل's `stoppedAt→null`); توريد/جرد hidden until reactivated — owner Q |

## Composed shipped components (name + lib path, all `…/oil-design-audit/lib/core/widgets`)
- **AppBottomSheet** + `SheetDragHandle` + `SheetHeader`, 14px radius — `app_bottom_sheet.dart` (stop-sheet-B shell).
- Rows: **AppListTile** `leading` icon + `title` + `subtitle` hint, `showChevron:false`, ≥48dp — `app_list_tile.dart`.
- Header stock signal: the products-A **StockPill** (feature-local `product_tile.dart`; danger-container + danger ink).
- Header title/price via **ProductText** `sizedTitle`/`priceLine` — `…/products/view/widgets/product_text.dart`.
- Icons from `app_icons.dart` (Lucide): `pencil` (تعديل), `package-plus`/`plus` (توريد), `clipboard-list` (جرد), `ban` (إيقاف — add to AppIcons). `AppTone.warning` on إيقاف only; no `danger` here except the header pill.
- NO FormFooter — a menu sheet has no primary/cancel pair (unlike stop-sheet-B); tapping a row pushes its flow.

## Key interaction choices a builder must settle
- **Sheet vs full screen** → bottom sheet (`showAppBottomSheet`, root navigator), matching stop-sheet-B; each row then `context.push`es a full-screen flow (تعديل/توريد/جرد) or opens the stop confirm sheet.
- **Where the actions live** → one tap list, not a split header; stop stays a *second* confirm sheet (don't collapse the existing «إيقاف المنتج؟» into a bare row tap).
- **before→after preview** belongs in the توريد/جرد flows (show current `sealedQty` → new), **not** this menu; this sheet only shows the current StockPill so «which product am I acting on?» is answered (stop-sheet-B's row-anchor idea).
- **Shortcuts in** (name them for the consistency pass vs products-A / `debts/debts`, global conflict #6): negative StockPill → جرد; Home «قرب يخلص» item → توريد. ⋮ → this sheet; row body tap → unchanged (today: nothing / identity).
- **New ARB** (Egyptian register, quoting existing keys): `productActionEdit` «تعديل», `productActionRestock` «توريد», `productActionRecount` «جرد» (reuse `stopProduct` «إيقاف», `reactivate` «تفعيل», `stockRecount` «راجع العدّ»); hints `productActionRestockHint` «زوّد المخزون واكتب آخر سعر», `productActionRecountHint` «صحّح العدد الفعلي في المخزن», `productActionEditHint` «الاسم والأسعار والباركود وحد النقص».

## Open questions for the owner (≤5)
1. Stopped product: does ⋮ show only تعديل(→تفعيل) · إيقاف→تفعيل, or keep توريد/جرد disabled-visible?
2. `sizeMl`/`saleMode` in تعديل — lock read-only, or allow with a change-with-warning callout?
3. توريد: separate flow screen, or a small sheet (add-count + latest-cost) like 03b's add-item sheet?
4. Does the negative StockPill shortcut skip this sheet entirely, or open it with جرد pre-highlighted?
5. Confirm the three new action labels/hints above in the shop's register.

## Skills used
design:design-critique (operate-mode review), design:ux-copy (Egyptian-register labels), design:accessibility-review (≥48dp rows, AA tones).
