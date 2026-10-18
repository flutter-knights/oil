# debts/debts — decision

| variant | hierarchy | brand | RTL | a11y | density | flutter_cost | perf | total |
|---|---|---|---|---|---|---|---|---|
| **a** «دفتر التحصيل» | 5 | 5 | 5 | 4 | 5 | 3 | 5 | **32** |
| b «نفس الدفتر، مظبوط» | 3 | 4 | 5 | 5 | 3 | 5 | 5 | 30 |
| c «كشف واحد» | 4 | 5 | 5 | 4 | 4 | 2 | 5 | 29 |

(hierarchy/brand/RTL/a11y/density = UX judge; flutter_cost/perf = Flutter judge.)

**Winner:** variant-a

## Justification

A is the canonical realization of `debts/_directions.md` and the direct sibling of the
products-A winner: dense ruled `DividedList` rows, a loud per-row danger balance hero, a
`TotalHeroHeader` (total xxl, count demoted to bold22), a `SortToggle` on
`CustomSegmentedControl`, and a trailing ⋮ → `showAppBottomSheet` collect/call straight from the
row. Choosing it makes the two sibling list tabs (products, debts) read as one system — the tie
to the anchor is the dominant constraint here, and both judges called A on it. Adversarial checks
cleared A of its apparent rule hits: the row collect/call sheet is sanctioned by the scope guards
(existing actions only, sheet not route), the QuietRail is the exact grey-on-`payments.isEmpty`
rule (not red-on-every-row), and the dropped `invoiceCount` is the sanctioned family-A worklist
trade (last-activity beats open-count). A leads on hierarchy and density — the tab's real job is
a collections worklist, and A gives the fastest counter action (one tap to collect). B is cheapest
and safest but diverges from the decided kit (per-row money demoted to sm, static sort note, weakest
worklist hierarchy); C is the most expensive, needs an invented >30-day aging rule + ICU plural, and
still misses the no-results state.

**Graft from a runner-up:** none of C's aging logic (owner-dependency, higher cost). The one
decision-stage graft, flagged by both judges on A: keep `AppListTile(onTap:)` → customer-statement
so the drill-to-statement route is not hidden behind the suppressed chevron (or add an
«فتح الكشف» action to the row sheet), and carry `invoiceCount` onto the statement where A drops it
from the row.

## Flutter mapping (winner)

**Route:** debts branch (tab 4 «المديونيات»), `DebtsView` driven by `DebtsCubit`
(`watchDebtors()`), sort mode added to the cubit. Collection reuses the existing
`showCollectionSheet` + `CollectionCubit`.

**Widget tree**
```
AppScaffold(«المديونيات»)
└ SingleChildScrollView (.scroll)
  ├ SectionCard → TotalHeroHeader: Row[ MoneyText(size: xxl, tone: danger) ; Column(TS.bold22 count) ]
  ├ CustomSegmentedControl<SortMode>  (الأعلى مديونية / آخر دفعة)
  ├ AppSearchBar (debtsSearchHint)
  └ DividedList( children: DebtLedgerRow[] )
       DebtLedgerRow:
         Row[ QuietRail(4px, drawn only when statement.payments.isEmpty)
            ; Expanded(Column[ Row[ name maxLines:1 ; MoneyText(size: md, tone: danger) ]
                             , Row[ bdi grouped phone · «آخر دفعة {day}»/«لسه مفيش دفعات»
                                  ; CustomBadge(outline, «بدون تليفون») when phone==null ] ])
            ; CustomIconButton(ellipsis-vertical) → showAppBottomSheet ]
       row sheet: ListTile[ تسجيل دفعة → showCollectionSheet ; اتصال → url_launcher tel ]
       AppListTile(onTap:) → context.push(customer-statement)  // keep: chevron suppressed
```

**Kit to reuse** (paths under `/Users/sameh/Documents/flutter_projects/oil-design-audit/lib/core/widgets`):
`app_scaffold.dart`, `app_search_bar.dart`, `section_card.dart`, `divided_list.dart`,
`money_text.dart` (md per-row + xxl hero, danger tone), `custom_segmented_control.dart`,
`custom_icon_button.dart`, `app_bottom_sheet.dart`, `custom_empty_view.dart`, `custom_error_view.dart`;
plus `app/widgets/main_nav_scaffold.dart` shell and `features/debts/view/widgets/collection_sheet.dart`.

**New components**
- `CustomBadge` outline variant on `core/widgets/custom_badge.dart` — additive, same variant products introduced.
- `AppIcons.ellipsis-vertical` — carried from products.
- Feature-local `DebtLedgerRow` + `QuietRail` leading accent (needed because `app_list_tile.dart`
  hardcodes title `maxLines:2`; mirrors the products-A `_ProductRow` rewrite). `DebtsCubit` gains the sort mode.

**New ARB** (confirm at decision): 2 `SortToggle` labels «الأعلى مديونية» / «آخر دفعة»; composed row
meta «{phone} · آخر دفعة {day}» (replaces `debtorSubtitle`, drops `invoiceCount` from the row); warm
empty line «كله متحصّل، مفيش عميل عليه فلوس دلوقتي». Group-wide: resolve the header term
«إجمالي الديون» (06) vs «الديون المستحقة» (home) — touches home ARB.

**--p-\* proposals:** none.

**Estimated effort:** M
