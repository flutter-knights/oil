# sales/sales — decision

Skills used: design:design-critique, design:design-handoff, design:design-system, flutter-build-responsive-layout.

## Rubric (UX judge: hierarchy/brand/rtl/a11y/density · Flutter judge: flutter_cost/perf)

| variant | hierarchy | brand | rtl | a11y | density | flutter_cost | perf | total |
|---|---|---|---|---|---|---|---|---|
| a «يومية المبيعات» | 5 | 4 | 5 | 4 | 5 | 3 | 4 | **30** |
| b «نفس الشكل، مظبوط» | 4 | 3 | 4 | 3 | 3 | 5 | 5 | **27** |
| c «الشريط» | 4 | 3 | 4 | 2 | 3 | 2 | 4 | **22** |

**Winner:** variant-a

A is the highest total (30) and both judges independently recommend it. The deciding axis is the one this phase elevates — stay consistent with the anchor group. The products **list** winner is products-A (dense ledger rows, 4px leading status rail, outline badge, trailing money anchor, grey app bar + 700-ink nav), and sales-A is the faithful sales translation of that family: same app-bar chrome, same nav-active ink, same `e0b7` kebab on expense rows, same ruled `DividedList` + 4px leading rail re-tasked as the credit-health cue. On the two most-used list tabs (products + sales) this makes the app read as one surface. A also resolves every audit P1/P2, draws the most states (it is the only variant with a rendered search-miss), and lands the cleanest emphasis ladder (dominant untinted «إجمالي اليوم» over two quiet neutral tiles, exactly what P1-5/P2-9 asked for) at the best density for a busy counter. B is off-family (mirrors products-B, the list family that lost) and its blue600 active-nav label fails AA; C has the sharpest money-flow concept but fails AA on segment counts and the search boundary, invents a filter + merged IA against brief rule 10, omits the search-miss state, and is the most expensive to build.

**Graft from a runner-up:** take B's grey950 خالصة badge ink and its kit-exact empty/error views (no invented icon circle). A draws the خالصة badge green700; set it to `AppTone.success` onContainer = grey950 so the badge matches tokens and the other list screens.

## Flutter mapping — variant A «يومية المبيعات» (effort M)

Widget tree:
```
MainNavScaffold(
  AppScaffold(
    title «المبيعات»,
    actions:[
      CustomElevatedButton(ghost, «مصروف», AppIcons.banknote, size:xl),   // distinct glyph (P1-3)
      CustomElevatedButton(primary, «بيع جديد», AppIcons.add, size:xl),
    ],
    body: Column[
      AppSearchBar(ابحث بالاسم أو رقم الفاتورة أو اللوحة),
      DayNavigator(SectionCard; 48dp CustomIconButton arrows; next disabled on النهارده),
      Expanded(SingleChildScrollView(Column[
        MetricTile(large, «إجمالي اليوم», dominant, untinted),
        Row[ Expanded MetricTile(bordered, «آجل», count, untinted),
             Expanded MetricTile(bordered, «مصروفات», danger) ],              // P2-8/P2-9
        SectionHeader(«الفواتير · {n}»),
        DividedList(_SaleLedgerRow …),
        SectionHeader(«مصروفات اليوم · {n}»),   // gated on search miss (P1-4)
        DividedList(ExpenseTile + trailing ⋮),
      ])),
    ],
  ),
)
_SaleLedgerRow = AppListTile(
  leading: 4px full-height status rail (amber on unpaid آجل / آجل جزئي, else quiet),
  title: customerName (bidi-isolated) + CustomBadge(outline tone: كاش info / آجل warning / خالصة success),
  subtitle: فاتورة · time · <bdi>plate</bdi> (P2-10) + demoted «صنفين» linesLabel,  // keep, don't drop (rule 10)
  trailing: MoneyText(inlineStyle: TS.bold15) anchor,                                // P1-5
  showChevron: true,                                                                 // P2-6
)
// loading → kit CircularProgressIndicator (unlabelled) · empty/no-results → CustomEmptyView · error → CustomErrorView
```

Reused kit (`/Users/sameh/Documents/flutter_projects/oil-design-audit/lib/core/widgets/`):
- `app_scaffold.dart`, `app_search_bar.dart`, `metric_tile.dart`, `divided_list.dart`, `app_list_tile.dart`, `custom_badge.dart`, `money_text.dart`, `custom_elevated_button.dart`, `custom_icon_button.dart`, `section_header.dart`, `section_card.dart`, `custom_empty_view.dart`, `custom_error_view.dart`, `custom_bottom_nav_bar.dart`.
- `/Users/sameh/Documents/flutter_projects/oil-design-audit/lib/app/widgets/main_nav_scaffold.dart`.
- Feature-local (reused as-is): `features/sales/view/widgets/day_navigator.dart`, `expense_sheet.dart` (the ⋮ opens the existing edit + delete sheet — `ExpenseCubit.delete`/`repository.deleteExpense`/`updateExpense` already ship, so this is not a new feature).

New shared components:
- **Promote the 4px leading status rail to `core/widgets/`** (e.g. `StatusRailTile`, or an `AppListTile` leading-stretch via `BorderDirectional`/`IntrinsicHeight`). This decision is the first to promote it; products-A should adopt it so products + sales + debts + home share one row anatomy.
- `AppIcons.banknote` (`e052`) for the «مصروف» create action — **proposed, not in code** (`app_icons.dart` has no `banknote`).
- `AppIcons.ellipsis-vertical` (`e0b7`) for the expense row ⋮ — **shared proposal carried over from the products/products decision** (also absent from `app_icons.dart`; app code is never modified here).

Feature rewrites:
- Rewrite `sale_tile.dart` → `_SaleLedgerRow` (4px rail + outline badge + trailing money anchor + demoted linesLabel + isolated plate).
- Add trailing ⋮ `CustomIconButton` to `expense_tile.dart`.
- Param-guard `metric_tile.dart:101` to drop the `FittedBox(scaleDown)` on the value so the dominant «إجمالي اليوم» grows at 1.3× instead of shrinking (P2-7). **Blast radius: Home also uses `MetricTile`** — guard behind a flag rather than removing unconditionally.

`--p-*` proposals relied on: **none** (brand tokens only; builder reported `proposals_used: []`).

Responsive / text-scale (flutter-build-responsive-layout): the ledger survives 1.3× — rows grow via `min-height`, the plate stays on one line (`<bdi>`/non-break), and with the `FittedBox` guard removed the metric row reflows (large tile stacks over the two bordered tiles) instead of clipping. No width constraint needed (phone-only, single column).

Handoff fixes (none change the winner):
- خالصة badge ink green700 → grey950 (`AppTone.success` onContainer) — the graft above.
- Search-clear / no-results clear button 32×32 → 48dp (WCAG 2.5.5).
- Restore the «صنفين» linesLabel, demoted not dropped (rule 10).
- Keep the kit `CircularProgressIndicator`, unlabelled (products conflict #7).
- **Handoff decision — the amber rail + amber debt badge double-encode credit on one row.** UX judge flags it as double-encoding; Flutter judge says the rail tone correctly follows the row's own badge. Resolve by letting one own the credit colour (mute the rail to a neutral tick when the amber badge is present, or keep the rail as the only amber cue and leave the badge outline-neutral).
- **Owner question:** the «آجل» metric/count uses `debtCount = sales.where(isDebt)`, which includes paid-off خالصة, so it can exceed the number of unpaid (amber) rails. Confirm the count should keep including paid-off credit invoices.

## Estimated effort: M
