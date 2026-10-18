# Audit — home/home (الرئيسية, tab 1)

Source: code + `before/figma.png` only (no `_sheet.png`, no emulator capture in `before/`). Light only.
Scope guard: no profit/today's-sales tile (HomeState has no such field — #27), no row→product-detail, no dark mode.

## Verified-clean (not findings)
- **Contrast all passes** (theming.md:119-128, `color_contrast_test.dart`): danger money/caption = red700 ink (MoneyText uses `tone.colors.color`, 5.9:1), backup chip white-on-blue700 5.69:1 (test-pinned), grey500 on white 4.8:1.
- **Touch targets pass**: «عرض الكل» is visually 36dp (`ButtonSize.compact`) but `textButtonTheme.tapTargetSize = padded` (light_theme.dart:77-84) gives 48dp; `home_view_test.dart:406` runs `expectMeetsGuidelines`.
- Low-stock rows wrap in `MergeSemantics` + 48dp `minHeight` (low_stock_card.dart:43, app_list_tile.dart); Latin digits, `AppFormat.date`/`.time`, RTL start-alignment all correct.

## P0 — none.

## P1
| # | Issue | Evidence |
|---|---|---|
|1|**«عرض الكل» misleads/dead-ends.** It implies a filtered "all low-stock" view, but `context.go(productsPath)` lands on the full catalogue — products has only a search bar, no low filter — and home already lists *every* running-low item uncapped, so there is nothing more to see.|home_view.dart:152; products_view.dart:77,130|
|2|**Empty state is barren.** Fresh shop = two zero-tiles («0 ج.م / مفيش ديون», «0 / الشهر ده») alone on grey, card omitted, no welcome or next action. A shopkeeper's first screen gives no cue to add a product/sale.|home_view.dart:149; homeDebtors=0 «مفيش ديون»|
|3|**Text-scale (1.3×) breaks the tiles.** Label `maxLines:1` ellipsizes «الديون المستحقة» in the ~150dp half-width tile; worse, `FittedBox(scaleDown)` shrinks the amount back down, *undoing* the user's enlargement — the number is smallest exactly when they asked for bigger.|metric_tile.dart:90-97,101-107|

## P2
| # | Issue | Evidence |
|---|---|---|
|4|Footer legend «النقص بالجراكن المقفولة» names only jerrycans, but bottle products render «عبوة مقفولة» (figma row 3 Mobil 1); legend also always shows the «بالسالب» clause even with no negative row, and the `·`/`=` make it read like a dev note.|lowStockFooter app_ar.arb:578; stockBottles:85|
|5|Term drift for one destination: nav tab = «المديونيات» (navDebts) but the tile = «الديون المستحقة» (homeDebts). Pick one noun.|app_ar.arb:11, homeDebts|
|6|Debt tile isn't tappable though `debtsPath` exists; the low-stock card links out but the more-urgent money figure dead-ends. (Uses existing route — not a new feature.)|home_view.dart:128-136|
|7|`MetricTile` has no `MergeSemantics` → each tile is 3 TalkBack stops (label/value/caption) vs the merged rows below.|metric_tile.dart:59|
|8|All low-stock badges are danger: «الحد {n}» (low but positive) looks as alarming as solid «بالسالب». Consider `warning` tone for «الحد» so the true-negative solid badge stands out. (Spec'd danger — a "consider".)|low_stock_card.dart:54-63|
|9|Customers value bypasses `AppFormat` grouping (`'${state.customers}'`); fine at 143, ungrouped at 1,240.|home_view.dart:142|
|10|«العملاء / الشهر ده» is ambiguous — new customers, or customers who bought this month? (code = `watchMonthCustomers`). Caption could say «اشتروا الشهر ده».|home_view.dart:141-143|
|11|Backup pill (blue700) on the blue600 hero has a ~1.2:1 fill boundary — it nearly merges with the hero (text contrast still passes; visual only). Pill also never flags a stale/pending backup though `pending`/`today` are available.|backup_status_chip.dart:33-34|
|12|Scope-note says "reuse products' StockPill", but no `StockPill` exists; the card composes `AppListTile`+`CustomBadge`. Cross-check the products-tab row anatomy in the siblings pass for real consistency.|grep: no `StockPill` in lib/|

## What works
- Danger tone on debts is the correct, spec'd alarm and is AA-safe (red700 ink, not red600).
- Hero carries real shop name + date while the body spins/errors — loading and error (CustomErrorView + retry) are both handled.
- Dense, scannable two-tile + list layout fits Operate mode; tokens (AppSpacing/AppRadii/AppTone) used throughout, no raw hex.

## Skills used
design:design-critique · design:accessibility-review · design:ux-copy
