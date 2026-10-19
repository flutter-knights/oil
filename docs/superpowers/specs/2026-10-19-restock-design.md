# Restock (توريد) — design

A توريد screen that adds stock to one product and records the new cost, reached from the product
list and Home's «قرب يخلص». First build issue of the inventory-maintenance phase.

Design source: `../oil-design-audit` branch, `docs/design-audit/products/restock/decision.md`
(winner B) and `_groups/inventory-maintenance/`. The mockups are the spec for **behaviour and
information architecture**, not pixels: the design-audit redesign (StockPill, the `_ProductRow`
rewrite, StockPreview-as-widget) is **not shipped** — global Q0 is open — so this builds on the
current app with the current kit.

## Decisions

- **D1 — No schema change.** Restock is an UPDATE of `products.cost`, `sealedQty` and `looseMl`.
  "No movement history / supplier / last-restocked record" is locked (no-over-engineering). Schema
  stays at version 1.
- **D2 — Latest-price cost.** The cost typed on توريد **replaces** `Product.cost` (آخر سعر), not a
  weighted average. Safe because sale lines snapshot cost at sale time. Restock **never** edits
  `wholePrice`/`literPrice` — prices belong to تعديل (edit-product).
- **D3 — Atomic increment.** `ProductsRepository.restock` runs **one transaction** that re-reads the
  row and writes `sealedQty += addedSealed`, `looseMl += addedLooseMl`, `cost = newCost` — the way
  sales' `_takeStock` does. It must **never** write values computed from the cubit's loaded
  `Product` (stale-write race).
- **D4 — Route.** `/restock`, product `id` as `int` in `extra`; `redirect` → products tab when
  `extra` is not an `int` (mirrors `/invoice`). A `MaterialPage` top-level flow beside the shell.
- **D5 — Cubit.** `RestockCubit.load(id)` → `loading`, then `notFound` or `editing(product)`.
  `notFound` when `getById` returns null **or** the product is used oil (used oil has no stock —
  never restocked). A write emits `inProgress` → `saved` | `failed`.
- **D6 — Form (current kit only).** `AppScaffold` (title «توريد», back on the right in RTL) +
  `FormFooter`:
  - read-only subject: `product.title(l10n)` (bidi) + current `ProductText.stockLine`;
  - «الكمية اللي جت» (`SectionHeader`): `CustomNumericInput` «الكمية المضافة» (sealed; suffix
    جركن/عبوة via `ProductText.countsBottles`) and `CustomNumericInput` «لتر سايب» (loose litres),
    **shown only when `saleMode != whole`**;
  - `CustomNumericInput` «سعر التوريد» (whole pounds, prefix «ج.م», helper «ده بيبقى آخر سعر
    للتكلفة»), **prefilled** with the current cost in whole pounds;
  - «بعد التوريد» after-line: `ProductText.stockLine` of `(sealedQty + added, looseMl + addedMl)`,
    recomputed live. Plain text — **no** StockPill/twin-pill.
- **D7 — Validation.** Total added (`addedSealed + addedLooseMl`) must be `> 0`, else
  `FieldError.addedRequired` («زوّد كمية أول») on the added-sealed field. Cost is required (it is
  prefilled, so only empty if cleared) and a non-negative whole number (`invalidNumber` otherwise).
  Added quantities are non-negative (`DigitsInputFormatter` rejects a typed `-`).
- **D8 — Entry A: product list long-press.** An **active** row's long-press opens
  `showProductActionsSheet` with **توريد · إيقاف** (an `AppBottomSheet`): توريد pushes `/restock`
  with the id; إيقاف opens the existing `showStopProductSheet`. This **replaces** today's direct
  long-press→stop (stop stays reachable, one hop further). Used-oil rows: **إيقاف only**. No visible
  ⋮ yet (that is the redesign). The sheet carries only these two rows now; تعديل and جرد rows are
  added when those features ship.
- **D9 — Entry B: Home «قرب يخلص».** Tapping a low-stock item pushes `/restock` by path with the
  product id. Home already pushes `/profits` by path; `architecture.md` allows it (no products
  sheet/ViewModel import).
- **D10 — Feedback.** `saved` → `context.pop()` + `CustomSnackBar.showSuccess` «المخزون اتزوّد»;
  `failed` → `showError` (`failure.localized` ?? `genericError`), form kept editable. The products
  list (04) and Home «قرب يخلص» refresh through their **existing streams** — no pop result.
- **D11 — Negative base.** On `sealedQty < 0`, restock just adds (no silent clear of «راجع العدّ»).
  The designed «روح اعمل جرد الأول» callout is deferred — see Out.

## New ARB (Egyptian register; reuse existing keys where noted)

`restock` «توريد» · `restockConfirm` «زوّد المخزون» (footer primary) · `restockSaved` «المخزون
اتزوّد» · `restockArrived` «الكمية اللي جت» · `addedSealed` «الكمية المضافة» · `restockCostField`
«سعر التوريد» · `restockCostHelper` «ده بيبقى آخر سعر للتكلفة» · `afterRestock` «بعد التوريد» ·
`fieldAddedRequired` «زوّد كمية أول» (new `FieldError.addedRequired`) · `restockNotFound` «المنتج ده
مش موجود» · `restockNotFoundHint` «يمكن يكون اتشال. ارجع للمنتجات وجرّب تاني.».
**Reuse:** `looseLitres` «لتر سايب», `cancel`, `genericError`, `viewProducts`/products-tab label,
`ProductText.stockLine`/`countsBottles`, the `stockJerrycans`/`stockBottles` plurals.

## Out (this issue)

- The design-audit **redesign** of the product list (StockPill, `_ProductRow`, StockPreview as a
  widget, the visible ⋮) — Q0 undecided; restock uses plain `stockLine` text.
- The **negative-base → جرد** callout (recount is not built yet).
- **تعديل (edit-product)** and **جرد (recount)** and the full four-row actions sheet — later issues;
  the actions sheet grows then.
- Editing `wholePrice`/`literPrice`, `minSealed`, name, barcode on توريد (that is تعديل).
- Movement history, supplier, a "restocked" log, undo.

## Entry reachability

Active list rows reach توريد (long-press menu); used-oil and stopped rows do not (used oil = إيقاف
only; stopped rows show تفعيل, not a long-press menu). Home low-stock items reach توريد. A stopped
product is only reachable if `/restock` is hit directly, which no shipped surface does — if hit, it
loads and restocks (stock is kept while stopped); flagged, not guarded.
