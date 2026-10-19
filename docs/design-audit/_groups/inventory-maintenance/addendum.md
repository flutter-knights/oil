# Addendum — inventory-maintenance group (read right after `brief.md`, it SUPERSEDES the brief where they differ)

This group designs **new screens the app does not have yet** — the maintenance flows that keep stock and
product data correct. Every stage (brief, directions, build, both judges, decide, consistency) reads this
file after `brief.md` and obeys it.

## 1. Rule #10 is superseded for this group

`brief.md` rule 10 says "don't invent features the app lacks (no restock/edit flow)". That rule guarded the
*redesign* of the 20 existing screens. **This group's whole job is those flows.** So:

- **توريد (restock), تعديل منتج (edit), جرد (recount)** and the **row actions sheet** ARE in scope — building
  them is the task, not an invention.
- "Invented" now means anything **outside this group's spec below**, or anything needing **data the models do
  not hold**. Judges: do NOT penalize these four flows as "invented features". Penalize only out-of-spec
  additions (a supplier directory, a price-history chart, a multi-warehouse picker, a dark theme, …).

## 2. Scope = CURRENT main (post #26–#29), not the pre-audit baseline

The 20-screen audit is pinned to pre-#26–#29 main (see `_global-summary.md` Q0). **This group is not.** It
targets today's shipped app, where a `Product` has **`usedOil`** and **`barcode`**.

- **Read the models and ARB from the CURRENT main worktree**, at the absolute paths the inventory rows name
  under `/Users/sameh/Documents/flutter_projects/oil/lib/…` — NOT `$DA/../../lib` (that copy is the stale
  pre-#26–#29 baseline and has no `usedOil`/`barcode`). **That worktree is READ-ONLY — never write under it.**
- Everything else is unchanged: template, tokens, icons, the widget **kit** and `.claude/rules` come from `$DA`
  and `$DA/../../lib/core/widgets` as the brief says (the kit itself is stable across #26–#29).

## 3. Compose the shipped Products group — do not invent a new look

These surfaces must read as part of the already-decided Products group. Before building, read
`$DA/products/_components.md`, `$DA/products/_summary.md`, and the three `$DA/products/*/decision.md`.

- **Forms** (edit, and restock/recount if a variant makes them full screens): new-product **winner B** — a stack
  of `SectionCard`s with in-card `SectionHeader`s, `CustomTextInput` / `CustomNumericInput` / `CustomSegmentedControl`,
  a sticky `FormFooter`. Back button on the **right** in RTL.
- **Rows / list host** (the dimmed screen under a sheet): products **winner A** `_ProductRow` — 4px health rail,
  title, line-2 [outline mode chip · **StockPill** · money frame], trailing ⋮.
- **Confirm / menu sheets:** stop-sheet **winner B** `AppBottomSheet` (`SheetDragHandle` + `SheetHeader`, 14px) +
  `FormFooter`.
- **StockPill** (danger-container fill, danger **ink**, number is the hero; `low` / `negative` / `ok`=quiet) is the
  one strong-colour signal — reuse it, don't reinvent a stock chip.
- No new **structural** kit. Additive one-param/one-flag extensions only, each named in your decision like the
  existing `_components.md` entries.

## 4. Data model — ground truth (read the real files; don't guess)

`Product` (`…/products/model/product.dart`), `ProductDraft` (`…/product_draft.dart`), `SaleMode`
(`…/sale_mode.dart`):

- **Stock is two integers:** `sealedQty` (sealed containers) + `looseMl` (loose millilitres). `StockLevel =
  (sealedQty, looseMl)`. There is no single "quantity".
- **Money is piasters** (`Money`), entered as **whole pounds** (as 05 does): `cost`, `wholePrice`, `literPrice`.
- `minSealed` = the low-stock threshold («حد النقص»). `sizeMl` = container size. `saleMode` = whole|liter|both.
- `countsBottles` = `sizeMl ≤ 1000` → wording switches **عبوة↔جركن** (reuse the size-aware ARB from new-product
  B / conflict #4; never hardcode جركن).
- `isRunningLow` (not used-oil, not stopped, and negative or `sealedQty ≤ minSealed`); `isNegative`
  (`sealedQty < 0 || looseMl < 0`).

## 5. Locked product decisions (design to these; they are not open)

- **Restock cost = latest price (آخر سعر).** The cost typed on توريد **replaces** `Product.cost`. (Past profit is
  safe: sale lines snapshot cost at sale time.) No weighted average.
- **Minimal data — no over-engineering.** The schema stores only the product's *current* numbers. There is **no
  movement history, no supplier, no "last restocked" date/price, no change log.** Draw **no** history / ledger /
  timeline UI. A restock or recount simply updates the product's current fields. (`no-over-engineering-in-oil`.)
- **Used oil** (`usedOil == true`): no stock, no cost. **Excluded from توريد and جرد** — the row actions sheet
  shows only تعديل · إيقاف for it; restock/recount never target it. It **can** be edited (name, container size =
  `sizeMl`, سعر الجركن = `wholePrice`), like 05's used-oil form — no barcode, cost, or stock fields.
- **Edit limits:** `sizeMl` and `saleMode` are referenced by existing sale lines and the stock math — treat them
  as **locked (read-only) or change-with-warning**, a variant axis + an owner question, never a free edit.
  `barcode` IS editable: unique, ASCII digits, LTR, not grouped; a taken code → `FieldError.barcodeTaken`; blank
  saves null. **Stock counts are NOT edited on this screen** — that is توريد (add) / جرد (set). Edit changes
  identity, prices, threshold, barcode, and can **reactivate** a stopped product.

## 6. The entry point (new surface) + two shortcuts

Today a product row's ⋮ opens Stop directly. **Now ⋮ opens `products/product-actions-sheet`** —
**تعديل · توريد · جرد · إيقاف** — which resolves Products open-question #7 (the kebab grows). Design it so:

- An **active, stocked** product → all four actions. **Used oil** → only تعديل · إيقاف.
- **Shortcuts** to draw into the flows: a **negative** `StockPill` («سالب … · راجع العدّ») taps straight to
  **جرد (recount)**; Home's «قرب يخلص» item taps to **توريد (restock)**. Name these in the decisions so the
  consistency pass can settle the ⋮/row-tap rule against products-A and `debts/debts` (global conflict #6).

## 7. Carry these recorded owner questions as inputs (design around them; don't re-ask)

Products `_summary.md` + `_global-summary.md`: **#7** ⋮ affordance (now the 4-item sheet), **#3** negative
StockPill fill (container vs solid — match whatever ships), **#4** size-aware عبوة↔جركن copy, StockPill
semantics. List any *new* questions these screens raise in each `decision.md` (≤5), per the brief.

## 8. Autonomy still applies

Never call AskUserQuestion. Decide and build; propose new Egyptian-register ARB copy (توريد، سعر التوريد،
الكمية المضافة، العدد الفعلي، الفرق، …) in the decision's "New ARB copy" section, quoting existing keys from the
current-main `app_ar.arb` so terms stay consistent.
