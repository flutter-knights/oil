# Home — group summary

Consistency pass over the one home winner, reconciled against the anchor (products) and the
complete siblings (sales, debts). Skills: `design:design-system`, `design:design-critique`.
Home owns no data — it composes products/sales/debts streams — so the whole pass is reuse:
does the winner cohere with `../products/_components.md`, `../sales/_components.md`,
`../debts/_components.md`. All paths under
`/Users/sameh/Documents/flutter_projects/oil-design-audit/lib`.

## Winners

| surface | winner | family | score | effort |
|---|---|---|---|---|
| home/home | a | «لوحة اليوم» (dense board) | 32/35 | M |

Single surface, so no cross-surface mix to reconcile inside the group; the reconciliation is
entirely against the prior groups. Home's one deliberate deviation from the shared kit (day
metrics as full-width rows, not `MetricTile`) is the audit-proven exception the brief permits —
conflict #1.

## Conflicts + resolutions

| # | conflict | resolution |
|---|---|---|
| 1 | **Day metrics: the task's stated prior decision ("home reuses sales' `MetricTile`") is overridden.** Sales/debts lead with `MetricTile`; home-A renders the debt + customers figures as full-width ruled `DividedList` rows instead. | **Deliberate override, audit-proven — not a regression.** `MoneyText` is a non-wrapping `Row(mainAxisSize.min)`; a 6–7-digit receivables total overflows the ~150dp half-width tile at 1.3× (home-A's own 1.3× render shows «ج.م» dropping under «12,400»). Home puts the money figure in a full-width `DividedList` row where the «ج.م» frame has horizontal room — the same way debts §3 `TotalHeroHeader` ships its money. The brief permits an audit-proven deviation; home records it for the kit. |
| 1b | **The task also says "home reuses products' LowStock tile" — there is no such reusable tile.** The products low-stock row is the `_`-private `_ProductRow` (`product_tile.dart`), which carries the ⋮ stop action + sale-mode chip that home does not want. | Home builds a **new feature-local `_LowStockRow`** that *mirrors* `_ProductRow`'s anatomy (rail + `StockPill` + outline chip) but drops the ⋮ and routes nowhere (no product-detail screen — scope guard). Reuse is of the **shared kit pieces** (`AppListTile`, `StockPill`, `StatusRail`, `CustomBadge`), not the private row. |
| 2 | **`MetricTile` blast radius is now wrong.** Sales §9 says "flag, don't remove — Home + Debts also use `MetricTile`." | Post-redesign **neither home nor debts uses `MetricTile`**: home drops it (conflict #1); debts drops it too (`deferred_invoice_card.dart` → `invoice_ledger_row.dart`, debts §7; `TotalHeroHeader` = `SectionCard`+`MoneyText`, debts §3). Verified consumers today = `home_view`, `sales_view`, `stock_shortage_sheet`, `deferred_invoice_card`; after the three redesigns only **sales** keeps it (3 tiles + 2 bordered). **Keep the §9 FittedBox flag** (sales still needs it) but record the true blast radius = **sales only**. See open question 2. |
| 3 | **`StockPill` negative — fill *and* content.** products §1 / sales §1: negative = soft `danger.container` pill holding the number + state word *inside* («سالب … · راجع العدّ»). home-A render: **solid** red pill holding only «بالسالب», with the number + «سالب 2 لتر · راجع العدّ» as red text *outside* the pill. | Two divergences, one widget. **(a) Fill:** add a `solid` bool to the (now core) `StockPill`; home negative passes `solid:true`, products/sales negative stay `solid:false` (container). **(b) Content:** unify — number + state word live **inside** the pill in every state and fill, so one core widget ships one layout (home's negative pill carries «سالب 2 لتر · راجع العدّ», not a bare «بالسالب»). Ink is already identical: `danger.onContainer` = **red700** = products' `--c-danger-ink` (app_tone.dart:55); the solid fill is `danger.solid` red600 + `onSolid` white. Unifying the fill across groups is open question 1. |
| 4 | **The 4px leading rail — one mechanism, four tones/triggers.** products = danger/stock, sales §2 = warning/unpaid آجل, debts §2 = grey `QuietRail`/silent-debtor (separate widget, never danger), home = danger/negative-stock-only. | **Consistent, not a conflict.** The rule is identical everywhere: the rail flags the worst tier *present in that list*. Home's baseline is "every row is already low", so the rail escalates only true negatives (directions; debts C4 logic). Home matches **products' danger tone** for the stock domain. Promote `StatusRail` to core (sales §1/§2 already flagged it; home is the 4th consumer), implemented as a `BorderDirectional` start border — home's decision pins this over sales §2's `IntrinsicHeight` option. |
| 5 | **`SectionHeader` placement + a new trailing slot.** products puts it inside `SectionCard`; debts §8 over `DividedList`s; home puts it over the low-stock `SliverList` **with a trailing count-badge slot** («قرب يخلص» + 4) that no prior group needed. | Both placements already deemed valid (debts §8). The count-badge slot is an **additive, backward-compatible** change to core `section_header.dart` (optional `trailing`, nothing else passes it) — same pattern as FormFooter's additive `primaryTone`. See open question 4. |
| 6 | **Hero vs app bar.** products/sales/debts use `AppScaffold`'s app bar; home uses the blue `HomeHeader` hero (feature-local). | **Kept — the established root-tab pattern.** No back button (root tab), **no FAB** (consistent with products/sales no-FAB). Winner A re-flows the hero `Wrap`: the date moves up beside the shop name (first run), the white `BackupStatusChip` wraps to a second run at the start — swapping the current code's layout (name+chip on the first run, date below). A small layout change to `home_header.dart`, not strictly reuse-as-is. Recorded for completeness; no cross-group conflict. |
| 7 | **A second "all good" state.** Home needs both a fresh-shop empty and a healthy all-clear; siblings have only the one empty. | `CustomEmptyView` (fresh shop → `/new-product`) is same-as-all. The healthy all-clear «كله تمام» is a **plain white card + `--c-outline-variant` border, never a green tint** — matching the group discipline of never a red 0 / never a tinted success (debts §3 «خالص الحساب», sales خالصة ink = grey950). Loading = kit spinner, no skeleton (products conflict #7); error = `CustomErrorView` + retry via `ScrollableCenter`. Consistent. |

### Coverage checklist (winner vs anchor)

| element | home winner | verdict |
|---|---|---|
| list/tile anatomy | `AppListTile` + 4px rail (`StatusRail`) | same as products/sales/debts row anatomy ✓ |
| chips/badges | outline `CustomBadge` «الحد n»; `StockPill` (soft low / solid negative) | same as products §1/§2; pill fill reconciled (#3) |
| section headers | `SectionHeader` + new trailing count badge | same as debts §8 placement; additive slot (#5) |
| form fields + footer | — | N/A: home has no form or footer |
| sheets | — | N/A: home opens no sheet (rows route to tabs) |
| empty/error/loading | `CustomEmptyView` / `CustomErrorView`+`ScrollableCenter` / kit spinner | same as all; + healthy all-clear (#7) |
| app bar | `HomeHeader` hero (not `AppScaffold`) | root-tab pattern, kept (#6) |
| segmented control | — | N/A: home has none |
| FAB | — | none — consistent (products/sales no-FAB) |

## Open questions for the owner (≤5)

1. **Negative `StockPill` fill:** home ships **solid** red for negative stock; products/sales ship **container** (soft) for the same semantic. Unify to one fill across the three groups, or keep home's solid as a triage-surface escalation (pill contract and ink are otherwise identical)?
2. **Sales `MetricTile` at 1.3×:** home proved a non-wrapping `MoneyText` overflows a half-width tile at 1.3×. Sales' bordered «مصروفات» total tile is the same shape — audit it before the §9 FittedBox flag is called "fixed", or accept the risk?
3. **New ARB sign-off:** `homeBoughtThisMonth` «اشتروا الشهر ده», `homeEmptyBody` «ضيف أول منتج وابدأ تسجّل المخزون والبيع.», `homeAllClear` «كله تمام» / `homeAllClearSub` «مفيش حاجة قربت تخلص», and the debt label **«إجمالي الديون»** (unifies with debts §3 `TotalHeroHeader` and nav «المديونيات») over the task-quoted «الديون المستحقة».
4. **`SectionHeader` trailing count-badge slot:** add it to core `section_header.dart` (home is the only consumer today) or keep it feature-local to home?
5. **Backup chip warning gate:** confirm the staleness rule `linked && pending && lastBackupAt < today` (grafted from C so the chip is not amber after every sale all day).
