# Recount (جرد) — design

A جرد screen that sets a product's counted stock, correcting drift and clearing a negative. Phase 2 of
inventory maintenance (restock #36, edit #37).

Design source: `../oil-design-audit` branch, `docs/design-audit/products/recount/decision.md` (winner B).
Built on current `main` with the current kit; the mockups are the spec for behaviour/IA, not pixels.

## Decisions

- **D1 — No schema change, cost untouched.** Recount writes only `sealedQty`/`looseMl` via
  `ProductsRepository.setStock(id, StockLevel)`. Cost is left as-is (sale lines snapshot cost at sale time).
- **D2 — Route.** `/recount`, product `id` as `int` in `extra`; `redirect` → products tab when missing.
  Reached from the product-row ⋮ menu («جرد المخزون»).
- **D3 — Cubit.** `RecountCubit.load(id)` → `loading`, then `notFound` (missing or used oil — used oil has
  no stock) or `editing`. Save path: `editing` → `confirmLargeDelta` (if a big drop) → `inProgress` →
  `saved` | `failed`.
- **D4 — Seed + no-change.** The count fields seed from the product's **current** stock (loose shown when
  `saleMode != whole` or `looseMl != 0`). Save is disabled while nothing changed (shows «العدد زي المسجّل —
  مفيش حاجة هتتغير»). **Negatives are clamped to 0 on seed** so a negative product opens with a clearable
  count and `countedSealed`/`countedLooseMl` never carry a `-` (recount's headline case is clearing a
  negative).
- **D5 — Large-delta guard.** A sealed **decrease > `max(minSealed, 1)`**, or a positive count down to
  **zero**, opens a warning `AppBottomSheet` **over** the form (`confirmLargeDelta`); cancel keeps the typed
  counts (the 03b→03c sheet-over-screen precedent). The guard is sealed-focused by design; a loose-only
  change is not guarded (see Out).
- **D6 — Preview.** A current→after card: current `stockLine` → after `stockLine`, recomputed live
  (extracted into a `BlocSelector` so only it rebuilds per keystroke). Plain text — no StockPill (the
  products-list redesign isn't shipped; Q0).
- **D7 — Feedback.** `saved` → `pop()` + `CustomSnackBar.showSuccess` «اتظبط المخزون». A **load** failure
  (status `failed`, product null) renders its specific `failure.localized` inline (not the not-found copy);
  not-found renders «المنتج ده مش موجود». The products list refreshes through its existing stream.
- **D8 — Validation.** Counted sealed is required (`fieldRequired`); loose required when shown.
  `DigitsInputFormatter` rejects a typed `-`, so a negative-count field error is unreachable (no defensive key).

## New ARB

`recountTitle`, `recountActual`, `recountHelp`, `recountCurrent`, `afterRecount`, `recountNoChange`,
`recountSave`, `recountSaved`, `recountConfirmTitle`, `recountConfirmBody` (`{from}`/`{to}`),
`recountConfirmReview`. **Reuse:** `sealedQty`, `looseLitres`, `restockNotFound`, `fieldRequired`,
`genericError`, `ProductText.stockLine`/`sizedTitle`.

## Out (this issue)

- The negative-StockPill row shortcut (StockPill is part of the unshipped products-list redesign); the
  standalone signed-diff badge (the before→after lines convey the change); a loose-only large-delta guard
  (sealed-focused by design — revisit with the owner if loose corrections should also confirm).
