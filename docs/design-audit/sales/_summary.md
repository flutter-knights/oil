# Sales — group summary

Consistency pass over the six winners. Skills: `design:design-system`, `design:design-critique`.
Anchor group = **products** (`$DA/products/_summary.md`, `_components.md`, `_directions.md`); this group
reconciles against it and reuses its kit. Shared kit entries are marked "same as products §N" in
`_components.md`.

## Winners

| surface | winner | family | score | effort |
|---|---|---|---|---|
| sales/sales | a | «يومية المبيعات» (dense day-book) | 30/35 | M |
| sales/new-sale | b | «نفس الشكل، مظبوط» (conservative) | 32/35 | S |
| sales/sale-line-sheet | b | «نفس الشكل، مظبوط» (conservative) | 31/35 | S |
| sales/stock-shortage-sheet | a | «الشريط»-aligned hero band | 35/35 | S |
| sales/expense-sheet | b | «نفس الشكل، مظبوط» (conservative) | 31/35 | M |
| sales/invoice | c | chrome-only (Share-primary) | 30/35 | S |

The group mixes families (A for the list + shortage hero, B for the form and two sheets, C for the
chrome-only invoice) — coherent for the same reason products mixed A/B: the six surfaces share the
**kit**, not a family. The list is a `DividedList` of `AppListTile` rows; new-sale is a stack of
`SectionCard`s; the sheets are `AppBottomSheet + FormFooter`; the invoice is `AppScaffold + PdfPreview
+ FormFooter`. They meet only at shared kit pieces (StatusRail, StockPill, CustomBadge,
CustomSegmentedControl, FormFooter, SectionCard/Header, MetricTile, AppBottomSheet), all reconciled
below. Against the anchor, sales-A is the faithful translation of products-A (same ledger anatomy,
4px leading rail, trailing money anchor, grey app bar); new-sale-B / line-B / expense-B mirror the
products form + sheet winners (new-product-B, stop-sheet-B); so the two most-used list tabs and every
form/sheet read as one surface.

## Conflicts + resolutions

| # | conflict | resolution |
|---|---|---|
| 1 | **Sheets drawn over a losing-family host** (same pattern as products #1, twice). shortage-A renders over a *card-less ruled* new-sale with a dashed add-row (new-sale-A idiom, which **lost**); expense-B renders over a *B-family* sales list (boxed day arrows, «الجمعة 25 سبتمبر», search hint without «أو اللوحة»). | Sheets are host-agnostic; **re-host shortage on new-sale-B and expense on sales-A**. The renders are illustrative only — no variant file is edited. The shipping hosts are new-sale-B and sales-A. |
| 2 | **Over-sell drawn three ways.** sale-line-sheet-B = compact **StockPill** «سالب جركنين» + `shortageNote`; new-sale-B's render = a red-filled `SaleLineCard` with an inline sentence; shortage-A = a full-width `_ShortageResultBand` hero (bold22). | **One vocabulary, one copy set.** Compact **StockPill + `shortageNote`** on *both* the SaleLineCard (retint the card white per new-sale-B's own decision — the red-filled render is not the spec) and the line sheet. `_ShortageResultBand` is the **hero size of the same danger-container signal**, used only in the dedicated shortage sheet. Same ARB keys (`stockNegativeLitres`, `stockRecount`, `shortageNote`) everywhere. |
| 3 | **Size-aware units extend into sales** (products #4 / §8). The sales renders only show >1 L products so it never surfaced; the invoice's «Castrol … 1 لتر → 2 عبوة» proves it matters. | All sales unit copy switches on `countsBottles` (`sizeMl ≤ 1000`) via the products ARB set (`wholePriceBottle`, `saleModeWholeBottle`, …): the line-sheet segment «جركن\|لتر», «سعر الجركن», the SaleLineCard «2 جركن × 950», and the StockPill «سالب جركنين». Fixed once in `ProductText`/`SaleText`, read by 02/03/03b/03c. |
| 4 | **Credit double-encoding** on the sale row (sales-A deferred it as a handoff question): amber rail **and** amber آجل badge on one row. | **Keep both**, matching the anchor precedent: products `_ProductRow` draws the health rail and the StockPill both in `danger` on one row. One rule for both groups — the leading rail mirrors the row's own status tone; it is never muted while the badge is present. If ever muted, products must follow. |
| 5 | **Tone ladder** — products' "StockPill is the only `danger` surface" no longer holds (sales has five danger uses). State it once for the group: **danger** = negative/over-sell stock (StockPill, `_ShortageResultBand`) + irreversible confirms (discard an unsaved sale, delete an expense); **warning** = unpaid آجل / آجل جزئي (rail, badge, callout) + reversible confirm primaries («أضِف برضه», product stop); **info** = كاش + the retinted «الباقي آجل» remainder; **success** = خالصة + «وفّر» / «خصم». This settles new-sale's discard as **danger** (destructive), consistent with the directions' "warning for *non-destructive* confirms". |
| 6 | **مصروفات emphasis** disagrees across decision and render: sales-A decision tints the «مصروفات» metric tile `danger`, the render draws it neutral, and the expense **row** amounts are red. | **Metric tile neutral** (it is a count/total summary, P2-8/P2-9 said don't tint a summary); the **expense-row amount** keeps `danger` ink (it is money going out). One rule: tile = quiet, row amount = danger. |
| 7 | **Payment-badge variant vs mode-chip variant.** sales-A decision text says "outline tone", but the CSS and tokens use the **soft/container** `CustomBadge` (tone.container fill + tone.onContainer ink). Products §2 added an **outline** (no-fill) variant for the quiet mode chip. | Two *different* `CustomBadge` variants ship: products' **outline** mode chip vs sales' **soft/container** payment badge (كاش info, آجل/آجل جزئي warning, خالصة success). One ink rule for *all* payment badges: `tone.onContainer` — so خالصة ink is **grey950** (success.onContainer), not green700 (fixes the sales-A graft for every badge, not just خالصة). |
| 8 | **Homes for StatusRail + StockPill.** Products left both feature-local or either/or; sales is the **second** consumer. | Promote **both to `lib/core/widgets/`** now (StatusRail as a leading-rail `AppListTile` helper; StockPill as a `custom_badge` preset / small widget). products-A adopts them so products + sales + debts + home share one row anatomy and one stock signal. |
| 9 | **Trailing-affordance rule** (P2-6 wanted "consistent chevron"; the sales-A render shows chevron on sale rows, ⋮ on expense rows). | State the rule rather than force uniformity: **chevron = navigates** (sale row → invoice), **⋮ = opens an action sheet** (product stop; expense edit/delete). The expense row ⋮ opens the **expense-B sheet** (edit, with delete as a danger footer text button + a separate destructive confirm) — **not** a fused action+confirm; this mirrors products, where A's ⋮ opens B's confirm sheet. The directions' "fused ⋮" (family-A) is **dropped**, consistent with the expense winner being B. |

## Open questions for the owner (≤5)

1. **Invoice primary — Print vs Share:** invoice-C ships **Share** primary (no counter printer, thermal deferred); Figma 08 and shipping code use **Print**. Reversible by swapping two nullable `FormFooter` callbacks.
2. **«آجل» metric count:** `debtCount = sales.where(isDebt)` includes paid-off خالصة, so the count can exceed the number of amber rails. Keep counting paid-off credit invoices?
3. **Blank/«نقدي» customer on a cash sale:** `_validate` forces `customerName` required regardless of `isDebt` (`new_sale_cubit.dart:165`) — a cubit/validation (data-model) change, flagged not built.
4. **مصروفات metric label/figure:** confirm the tile shows today's expense **total** (quiet) while the owner reads per-expense danger amounts in the rows — i.e. the tile is a sum, not a count.
5. **Undo-on-delete:** the expense delete uses a destructive confirm; a faster «اتشال · تراجع» undo needs an action slot on `CustomSnackBar` (see products OQ3 — same kit gap, decide once for both groups).
