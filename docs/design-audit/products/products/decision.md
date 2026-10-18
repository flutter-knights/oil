# products/products — decision

Skills used: design:design-critique, design:design-handoff, design:design-system, flutter-build-responsive-layout.

## Rubric (UX judge: hierarchy/brand/rtl/a11y/density · Flutter judge: flutter_cost/perf)

| variant | hierarchy | brand | rtl | a11y | density | flutter_cost | perf | total |
|---|---|---|---|---|---|---|---|---|
| a «دفتر الجرد» | 4 | 4 | 4 | 4 | 5 | 4 | 5 | **30** |
| b «نفس الشكل، مظبوط» | 3 | 5 | 4 | 5 | 4 | 5 | 5 | **31** |
| c «الرف» | 5 | 4 | 5 | 3 | 3 | 3 | 5 | **28** |

**Winner:** variant-a

B has the highest raw total (31) by one point — but that point is purely `flutter_cost` (5 vs 4), a build-cost axis; the UX subtotals tie 21–21. Both judges independently recommend A. The brief's Operate mode ranks **density and scannability first**, and A leads both (+1 density, and it is the only variant that restores the Figma two-segment IA and proves P1#4 with a real stopped-search state). B stays timid: it leaves P2#8 unresolved — the filled blue mode pill on every line-1 still competes with stock state — so it reads competent-but-flat. C has the single best idea (stock number as hero, highest pure hierarchy) but is the least dense, most expensive, and regresses the audit's #2 finding (P1#2) by hiding the stop action behind a chevron to an unbuilt peek sheet. So A wins on the brief's own priority order despite not topping the total; scores are left as the judges set them.

**Graft from a runner-up:** take C's stock-number hero. On low/negative rows, render the stock figure in a danger-container pill with danger ink so the number — not line-2 text — is the first thing the eye lands on. This fixes A's one hierarchy weakness (stock currently lives on line 2).

## Flutter mapping — variant A «دفتر الجرد» (effort M)

Widget tree:
```
AppScaffold(
  appBar: AppBar(title «المنتجات», actions:[CustomElevatedButton «منتج جديد» ≥48]),
  body: Column[
    AppSearchBar(ابحث بالاسم أو الماركة أو اللزوجة),
    CustomSegmentedControl<ProductFilter>(النشطة {active} / الموقوفة {stopped}),  // counts track query
    Expanded(SingleChildScrollView(DividedList(children:[ _ProductRow … ]))),
  ],
)
_ProductRow = Row[
  Container(4px leading stock-health rail; tone danger | neutral),
  Expanded(Column[
    Text(title, bidi-isolated; identity subtitle only when custom-named),
    Row[ CustomBadge(outline, mode) , stock text (danger «قرب يخلص» / «سالب… · راجع العدّ») , MoneyText + «ج.م» ],
  ]),
  CustomIconButton(ellipsis-vertical, plain, size:48),  // visible stop; long-press kept
]
// stopped filter → same DividedList, rows carry «اتوقف {dayMonth}» + CustomElevatedButton «تفعيل» ≥48,
//   with the «مخفية من البيع والنقص · تاريخها محفوظ» reassurance kept on top
// loading → SkeletonList · empty → CustomEmptyView · error → CustomErrorView (genericError + retry)
```

Reused kit (`lib/core/widgets/`):
- `app_scaffold.dart`, `app_search_bar.dart`, `custom_segmented_control.dart` (drop-in: generic, min-48, label strings carry counts), `divided_list.dart`, `custom_icon_button.dart`, `custom_elevated_button.dart`, `money_text.dart`, `custom_empty_view.dart`, `custom_error_view.dart`, `section_card.dart`.

New shared components:
- `CustomBadge` **outline variant** in `custom_badge.dart` (today only `tone`/`solid`/`icon`) — the quiet mode chip.
- `AppIcons` entries: `ellipsis-vertical` (row ⋮) and `info` (stopped reassurance line).
- A skeleton/loading-placeholder widget (none in kit). **Handoff option:** swap it for the kit's `CircularProgressIndicator` (what B and C use) to stay consistent — if taken, drop this item from "new shared".

Feature-local (`lib/features/products/view/widgets/`):
- Rewrite `product_tile.dart` into the dense two-line `_ProductRow` (4px health rail + outline mode chip on line 2).
- `ProductsCubit` gains the active/stopped segment filter (counts track the live query), replacing `stopped_products_section.dart`'s collapse.

`--p-*` proposals relied on: **none** (builder reported `proposals_used: []`; brand tokens only).

New copy pending ARB: segment labels «النشطة» / «الموقوفة»; first-run empty body «ضيف أول منتج علشان تبدأ تتابع المخزون والأسعار.».

Responsive / text-scale (flutter-build-responsive-layout): rows grow via `min-height` + title wrap at 1.3×; `&nbsp;` binds the size unit («—&nbsp;4&nbsp;لتر») and a U+2011 non-breaking hyphen keeps Latin grades («10W‑40») from wrapping.

Handoff fixes (none change the winner):
- Search-clear target 32px → 48px (WCAG 2.5.5).
- U+2011 non-breaking hyphen in Latin grades; `&nbsp;` before «لتر».
- Loading skeleton → kit spinner for cross-screen consistency (see above).

## Estimated effort: M
