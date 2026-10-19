# products/restock — توريد (forward spec)

NEW surface, no before/code. Scope = current main (#26–#29). Reached from the new product-actions sheet
«توريد» and Home «قرب يخلص» (which taps a running-low row here) — entry points, not this spec. Compose the
shipped Products winners; invent no new look.

## Goal
Add newly-arrived stock to **one active, non-used-oil** product and record its latest purchase cost — a fast
one-shot entry updating the product's *current* numbers only. No history/supplier/last-restock UI (locked:
latest-price costing, no-over-engineering).

## Data — reads vs WRITES (real fields)
| field | read | write |
|---|---|---|
| `sealedQty` (int) | current, in header stock line | `+= الكمية المضافة` |
| `looseMl` (int) | current | `+= لتر سايب` (only when `saleMode != whole`) |
| `cost` (Money, piasters; typed whole pounds) | prefill current | **replaced** by سعر التوريد (آخر سعر — LOCKED) |
| `wholePrice` / `literPrice` (Money?) | current | optional bump — **variant axis** |
| `title`/`sizedTitle`, `stock`, `countsBottles`, `saleMode` | header + preview | — |

**Never touches:** `name, brand, grade, sizeMl, saleMode, minSealed, barcode, usedOil, stoppedAt` (identity/
threshold/barcode belong to تعديل; counts are *set* by جرد, *added* here). **Used oil excluded** — the actions
sheet hides توريد and `isRunningLow` is false for it, so no entry point reaches this screen.

## States (editing · validation · inProgress · saved · error)
- **editing** — header: `product.sizedTitle` (bidi-isolated) + current **StockPill**/stock line; inputs
  `الكمية المضافة` (sealed, whole), optional `لتر سايب`, `سعر التوريد` (prefills current cost, seeded-while-
  untouched like 05's minSealed); live **بعد التوريد** preview (after stock + flipped health).
- **validation** — added total > 0 (sealed or loose); سعر التوريد required/`invalidNumber`; red captions (`red700`).
- **inProgress** — `FormFooter(isLoading)`, disabled, single write. **saved** — snackbar «المخزون اتزوّد» +
  `context.pop()` to whoever pushed. **error** — `CustomSnackBar.showError(failure.localized)`, form kept.
- **(route variant only)** loading + not-found — see interaction choices.

## Composes the shipped Products winners
| piece | path | note |
|---|---|---|
| form kit: `SectionCard` + in-card `SectionHeader` | `oil-design-audit/lib/core/widgets/{section_card,section_header}.dart` | new-product-**B** |
| `CustomNumericInput` (whole, suffix جركن/عبوة · لتر · ج.م) | `…/custom_numeric_input.dart` | new-product-B |
| `FormFooter` (sticky primary «زوّد المخزون», isLoading) | `…/form_footer.dart` | new-product-B |
| `AppScaffold` (back on **right**, RTL) *or* `AppBottomSheet` | `…/{app_scaffold,app_bottom_sheet}.dart` | sheet/screen axis |
| **StockPill** (current + after) | planned products-A rewrite of `oil/lib/features/products/view/widgets/product_tile.dart` → `_ProductRow` | not shipped code |
| `ProductText.sizedTitle / stockLine / countsBottles` | `oil/lib/features/products/view/widgets/product_text.dart` | after-text = `stockLine(l10n, (sealedQty: s+add, looseMl: l+addMl))` — already appends «راجع العدّ» while still negative |
| `MoneyText` (ج.م frame) | `…/money_text.dart` | cost field |

Preview shows **stock counts, not Money** → `FormFooter.caption`/`leading` or a plain `SectionCard` row, **not** `SummaryRow` (`amount` is `Money`).

## Interaction choices a builder must settle
- **Sheet vs full screen (real variant axis).** Deciding cost: `architecture.md` forbids Home importing a
  products sheet/ViewModel, and Home pushes routes by path — so `showRestockSheet` can't serve the Home
  shortcut, but a **`/restock` route (int id in `extra`, redirect→products tab)** can. A route means
  `RestockCubit` must **load by id**: `ProductsRepository` has **no by-id read and no update** today → both
  additive (`getById` + `restock` write). A sheet receives the `Product` directly (no load state).
- **Added, not set** — delta «الكمية المضافة» (contrast جرد); preview = current→after. **Actions** in `FormFooter`.
- **After-StockPill tone** needs a small compute (`isRunningLow` is a getter, no `copyWith`) — name it additive.
- **New `FieldError.addedRequired`** (total > 0) — enum has only `required`/`invalidNumber`/`barcodeTaken`.

## New ARB copy (existing vs new — Egyptian register, from design:ux-copy)
- **new:** `restock` «توريد» · `addedSealed` «الكمية المضافة» (unit جركن/عبوة via `countsBottles`) ·
  سعر التوريد field (helper «ده بيبقى آخر سعر للتكلفة», ties to `cost`) · `restockConfirm` «زوّد المخزون» ·
  `afterRestock` «بعد التوريد» · `restockSaved` «المخزون اتزوّد».
- **reuse:** `looseLitres` «لتر سايب», `cost` «التكلفة», `stockRecount` «راجع العدّ».

## Open questions for the owner (≤5)
1. **Negative base.** Home sorts negatives first → restock often opens at `sealedQty < 0`; adding onto a wrong base silently clears «راجع العدّ». Warn + offer جرد, or just add?
2. **Price bump on توريد** — allow updating `wholePrice`/`literPrice` here, or keep price edits on تعديل only?
3. **Stopped products** — offer توريد while stopped (`stoppedAt` untouched), or only after تفعيل?
4. **Sheet or `/restock` route** — accept the extra cubit load state + route for the Home shortcut, or a sheet + a separate Home affordance?
5. **Cost label** — reuse `cost` «التكلفة», or keep «سعر التوريد» with the helper tie? (one field, two names)

Skills used: design:ux-copy
