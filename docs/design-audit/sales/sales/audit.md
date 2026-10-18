# Audit — sales/sales (المبيعات · day view, tab 2)

Audited from code. **`before/figma.png` is stale** — it shows an app-bar «منتج جديد» button and a
«الفواتير {n}» metric the shipped code lacks (code = «بيع جديد» + «مصروف» actions; metric = «مصروفات»).
The orchestrator scope note also diverges from code (FAB, «نقدي» cash label, «مفيش مبيعات النهارده»); the
code is authoritative — flagging so the decision stage doesn't build to the note. Only `before/figma.png` read.

## P0 — none
No contrast failure, no clipped/unreachable content, no broken RTL. All badge/metric inks pass AA (table below).

## P1
| # | Axis | Issue | Evidence | Fix |
|---|---|---|---|---|
| 1 | a11y targets | Prev/next day arrows are 36×36dp — below 48dp. Core counter action, used all day. | `custom_icon_button.dart:23` default `size=36`; `day_navigator.dart:37,64` | `size: 48`; also makes the disabled next-day state clearer. |
| 2 | a11y targets | Both top actions «مصروف»/«بيع جديد» are `ButtonSize.compact` = 36dp tall. | `custom_elevated_button.dart:10`; `sales_view.dart:69,79` | `ButtonSize.regular`+ (≥40, ideally 48). Keep the app-bar-action pattern Products uses — don't add a lone FAB. |
| 3 | hierarchy | Two app-bar buttons share the **same** `AppIcons.add` glyph for two different creates (expense vs sale); label+icon ×2 crowds the title and risks overflow at 1.3×. | `sales_view.dart:71,80` both `icon: AppIcons.add` | Give «مصروف» a distinct glyph (wallet/receipt exist in the set); keep + for «بيع جديد» only. |
| 4 | consistency | Search miss isn't isolated: the expenses section renders unconditionally, so «مفيش نتايج» appears **with** the day's unfiltered expenses listed under it. | `sales_view.dart:194` noResults, but `:208` expenses not gated on `matches`/query | Hide (or also "no match") the expenses block when the search query has no hits. |
| 5 | hierarchy | Weak emphasis ladder: the row total (`TS.bold14`) barely outranks the customer name (`TS.semi14`); the amount is the shopkeeper's scan anchor but doesn't read as dominant. | total `sale_tile.dart:58`; name `app_list_tile.dart:40` | Lift the total to `TS.bold15`/money frame, or make it the trailing anchor; demote `linesLabel`. |

## P2
| # | Axis | Issue | Evidence | Fix |
|---|---|---|---|---|
| 6 | consistency | Chevron is backwards: primary **sale** rows (open invoice) set `showChevron:false`; secondary **expense** rows keep the default chevron — so the main target looks less tappable. | `sale_tile.dart:65` vs `expense_tile.dart` (default `showChevron=true`) | Match them — either both show the affordance or neither. |
| 7 | text scaling | `MetricTile` wraps its value in `FittedBox(scaleDown)`, so at 1.3× «إجمالي اليوم» shrinks back down instead of the layout adapting — the named text-scale axis is defeated for the top metrics. | `metric_tile.dart:101` | Let the value wrap/grow; allow the tile row to reflow at large scales. |
| 8 | density/DRY | Expenses total shown twice: the «مصروفات» metric and the expenses `SectionHeader` trailing. | metric `sales_view.dart:177`; header `sales_view.dart:216-227` | Drop the header total; the metric carries it. |
| 9 | consistency | Metric row mixes two money tiles (neutral + danger-red) with a **count** tile («آجل»→«فاتورتين», amber). Equal weight + red+amber out-shouts the primary «إجمالي اليوم». | `sales_view.dart:165-191` | Make «إجمالي اليوم» dominant (large/primary); quiet «مصروفات»/«آجل»; don't tint a count red/amber. |
| 10 | density/RTL | `plate` is searchable but never shown on the tile, so a plate-match row gives no visible reason it matched; an Egyptian plate (Arabic letters + spaced digits) is exactly where `AppFormat.isolate` is needed. | hint `app_ar.arb:233`; tile omits plate (`sale_tile.dart`); `isolate` `app_format.dart:27` | Show plate in the subtitle when present, isolated. |
| 11 | ux-copy | `noSalesOnDay` «مفيش فواتير في اليوم ده» is correct and already Egyptian; keep the term «فواتير» (matches header `app_ar.arb:246`). Optional only: a today-branch «مفيش فواتير النهارده» for warmth. | `app_ar.arb:251` | Optional; **don't** swap «فواتير»→«مبيعات» (forbidden synonym). |

## Contrast spot-check (computed; on tint/white)
| Element | FG | BG | Ratio | Pass |
|---|---|---|---|---|
| Badge كاش (info) | blue700 | blue100 | ~4.96 | pass |
| Badge آجل / آجل جزئي (warning) | amber700 | amber050 | ~4.71 | pass |
| Badge خالصة (success) | **grey950** (`app_tone.dart:39`) | green050 | ~15 | pass |
| «مصروفات» metric value (danger) | red700 | white | ~6.5 | pass |
| Sale total | grey950 | white | ~17 | pass |

## What works
- Clean kit reuse: `AppListTile` (minHeight 48, `app_list_tile.dart:43`), `MetricTile`, `CustomBadge`, `DividedList`, `SectionHeader` — low Flutter cost, consistent with siblings.
- Badge semantics right: cash=info, debt/partial=warning, paidOff=success; all AA, all from `AppTone`.
- `DayNavigator` disables next-day at today (`day_navigator.dart:68`), `MergeSemantics` groups title+date.
- Money frame respected (amount + «ج.م»), Latin digits, danger reserved for expense outflow.
- Two distinct empties (no-sales vs no-results) with fitting icons; search covers name/invoice/plate.

## Skills used
design:design-critique · design:accessibility-review · design:ux-copy
