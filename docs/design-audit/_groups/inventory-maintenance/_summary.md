# Inventory-maintenance — group summary

Consistency pass over the four new maintenance surfaces, checked against the already-shipped
Products group (products-A row, new-product-B form, stop-sheet-B sheet). Skills:
`design:design-system`, `design:design-critique`. Scope = current main (#26–#29): `Product` carries
`usedOil` + `barcode`; models/ARB read read-only from `/Users/sameh/Documents/flutter_projects/oil/lib`.

All four winners are **family B** («نفس الشكل، مظبوط») — the conservative extension that reuses the
shipped kit literally. That is the coherence headline: nothing here invents a container pattern.
توريد and جرد are two separate full-screen routes (not C's one two-mode screen, not A's sheets), the
actions sheet is the literal audit spec, and تعديل is the shipped new-product-B body seeded from a
`Product`. Shortage `danger` lives only on the StockPill; إيقاف is the only amber; stock counts are
never edited in تعديل.

## Winners

| surface | winner | family | score | effort |
|---|---|---|---|---|
| products/product-actions-sheet | b | «نفس الشكل، مظبوط» | 34/35 | S |
| products/restock (توريد) | b | «نفس الشكل، مظبوط» | 32.5/35 | M |
| products/edit-product (تعديل) | b | «نفس الشكل، مظبوط» | 32/35 | S |
| products/recount (جرد) | b | «نفس الشكل، مظبوط» | 30/35 | M |

Shipped Products baseline they compose: products/products **a** (30), new-product **b** (31),
stop-product-sheet **b** (32).

## Coherence (checks against the shipped group)

- **List-row anatomy** — identical to products-A `_ProductRow` everywhere it appears (host under the
  sheet, shortcut source): 4px health rail, title, line-2 [outline mode chip · StockPill · money
  frame], trailing ⋮. No divergence.
- **⋮ → actions sheet** — the products-A row ⋮ now opens the four-row menu instead of Stop directly;
  row-**body** tap unchanged. Resolves products open-Q #7 and global conflict #6 (see below).
- **StockPill** — one shipped signal reused by all four (header of the sheet, current/after previews,
  edit's read-only context row). Shipped presets only (`low`/`negative`/`ok`=quiet); no new preset.
- **Form grammar** — restock/edit/recount are new-product-B: `SectionCard` stack + in-card
  `SectionHeader` + sticky `FormFooter`, back on the **right** in RTL. edit = the literal two-card body
  seeded from `Product`.
- **FormFooter busy look** — every form's `isLoading` is **spinner-replaces-child, no label** (matches
  the real `custom_elevated_button.dart`); no green/red result footer anywhere (edit explicitly drops
  C's). Result is always a `CustomSnackBar` (success pop / error, form kept).
- **current→after & جرد-delta previews** — unified into one shared `StockPreview` (see conflict C2).
- **Confirm sheets** — stop (إيقاف, amber) is stop-sheet-B verbatim; recount's large-delta caution is
  the same `AppBottomSheet + FormFooter(primaryTone: warning)` grammar, primary on the right.
- **empty/error/loading** — `loading` = kit `CircularProgressIndicator` (no skeleton, matching Products
  conflict #7); save error = `CustomSnackBar.showError`, form kept; not-found standardized (C3). No
  surface has an empty state (each always has a subject product; the menu has none).

## Conflicts + resolutions

| # | conflict | resolution |
|---|---|---|
| C1 | **StockPill source split.** recount's decision reads the pill as a `custom_badge.dart` tone **preset**; restock/edit read it as the planned feature-local `_ProductRow` rewrite. Products `_components §1` left it as *either*. | One shared **StockPill**: a `custom_badge.dart` preset (fill `--c-danger-container`, ink `--c-danger-ink`, number as hero) behind a thin feature-local `StockPill` wrapper carrying the stock copy. Shipped presets only — reject C's `large`/outlined-`ok`; `ok` stays plain text, no pill, on every surface. |
| C2 | **before→after preview drawn two ways.** restock = current StockPill → **horizontal chevron** → after pill; recount = current / **arrow-down** / after + a neutral signed-diff `CustomBadge`. | One shared **`StockPreview(before, after)`** (feature-local): stacked **arrow-down** (scale-safe at 1.3×, both pills full width), after-pill tone recomputes live (graft from C), neutral `CustomBadge` diff «زيادة {n}» / «أقل بـ {n}» — never «نقص»/«سالب». Used by restock («بعد التوريد») + recount («بعد الجرد»). تعديل does **not** use it (it never writes stock) — it shows a read-only `stockLine` row instead. |
| C3 | **not-found handling split.** restock/recount draw a `CustomErrorView` not-found; edit relies on a silent router `redirect → products tab`. | All three: router `redirect` for a **missing** `extra` (malformed nav) **and** `CustomErrorView` for a **deleted** id (`getById` → null). Generalize restock's `restockNotFound`/`…Hint` to shared `productNotFound` / `productNotFoundHint` so the three read identically. |
| C4 | **Trailing affordance / triggers** (global conflict #6 + products open-Q #7). Global #6's rule: when a row both navigates and has a ⋮, **⋮ takes the trailing slot, the chevron is suppressed, row-tap still navigates** (settled on `debts/debts`'s `DebtLedgerRow`). | products-A satisfies #6 trivially: the row carries ⋮ and **no** body-tap destination, so there is no chevron to suppress. ⋮ now opens `product-actions-sheet` (earns the kebab — closes open-Q #7); **long-press opens the same actions sheet** (products-A kept long-press→Stop; now one menu, two triggers, never two different results). Row-**body** tap unchanged (no navigation today). Targeted shortcuts bypass the menu: **negative StockPill → جرد direct**, **Home «قرب يخلص» → توريد**. `debts/debts` differs on purpose — its row navigates to the statement (#6: ⋮ wins the slot, tap still navigates) because a debtor has one destination, while a product needs a four-action menu. The actions-sheet winner's own render confirms it hosts on products-A (segmented control, plain ⋮, 4px rail, outline chips, anchored active-⋮), so Products conflict #1 does not recur here. |
| C5 | **Cost entry path.** restock labels the cost «سعر التوريد»; could instead reuse `cost` «التكلفة». edit must carry no cost field (locked latest-price decision #5). | Cost is entered **only** on توريد, labelled «سعر التوريد» with the latest-price helper «ده بيبقى آخر سعر للتكلفة»; it **replaces** `Product.cost`. تعديل shows no cost field. One cost-entry path, no second name, no weighted average. |
| C6 | **Double current-stock readout on توريد.** The read-only header card pill and the preview's «دلوقتي» show current stock twice. | Not a hard conflict — the header is the "which product am I restocking" anchor (same role as stop-sheet-B's subtitle) and the preview owns before→after. Carried as owner Q4; recommend keeping both for context, or dropping the header pill if the owner finds it redundant. |

## Open questions for the owner (≤5)

1. **`sizeMl` / `saleMode` in تعديل** — ship hard-locked (read-only + «مش بيتغير — مربوط بفواتير قديمة»,
   the B default), or owner-gated change-with-warning unlock (grafted from C)? They are referenced by
   old sale lines and the stock math; a reprint shows the live size, old-invoice prices stay snapshotted.
2. **Price bump on توريد** — keep cost-only on توريد with list prices edited only in تعديل (A/B
   default, matches locked latest-price decision #5), or let توريد optionally update list prices too
   (C)? Recommend **no** — single cost path, prices belong to تعديل.
3. **Negative StockPill shortcut** — tap جرد **directly** (fewest taps for the fix, shipped), or open
   the actions sheet with جرد pre-highlighted? Confirm the direct route.
4. **Double current-stock on توريد** — keep both the header pill and the preview «دلوقتي» (context +
   before→after), or drop the header pill? And confirm the preview stays its own card vs folding into
   `FormFooter.caption`.
5. **Stopped products in توريد / جرد** — allow while stopped (`stoppedAt` untouched), or only after
   تفعيل from تعديل? The addendum names only *active* + *used-oil* as in-scope; recount/restock both
   ask this. (Used oil stays excluded from both regardless.)
