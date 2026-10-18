# Audit — debts/statement (كشف حساب, frame 07)

Customer statement: header (name + phone + total owed + dial + «تسجيل دفعة»), «الفواتير المفتوحة» (DeferredInvoiceCard), «فواتير خالصة» list, «سجل الدفعات» list. Light only, RTL. Code = source of truth.

## Scope-note vs code (so variants don't invent features)
| Scope/Figma says | Code actually has |
|---|---|
| «تحصيل» FAB | one full-width «تسجيل دفعة» button **inside the header card** (`statement_view.dart:137-144`) |
| Figma: a «تسجيل دفعة» on each invoice card | one button only; Figma `before/figma.png` is stale |
| allocation-split preview in body | only latest-payment footer (`deferred_invoice_card.dart:98`) + `allocationsLine` rows under «سجل الدفعات»; the split preview lives in 07b |
| Figma «فاتورة #1042» | ARB `invoiceTitle` = «فاتورة {number}», no `#` |

## P0 — none.

## P1
| # | Axis | Finding | Evidence | Fix |
|---|---|---|---|---|
|1|consistency / currency|Mixed money convention on one screen (brief rule 7). Header renders «1,300 ج.م» via `MoneyText`; the three invoice tiles render bare numbers «500/200/300» with no «ج.م» via `AppFormat.money`; footer string hardcodes «ج.م» again.|`deferred_invoice_card.dart:74,81,89` vs `statement_view.dart:114`; `money_text.dart:40-55`|Feed tiles `MetricTile(money:)` (kit already supports it) so «ج.م» shows once per amount.|
|2|empty state / hierarchy|No empty state class (states = loading/error/populated). Reachable case: owner pays the last invoice from 07b, sheet pops, stream re-emits while 07 is open → header shows «المتبقي عليه» over a **red «0 ج.م»** (`MoneyText` danger paints the zero red), open/button gone, «مفيش فواتير مفتوحة» caption. Reads like an error.|`statement_view.dart:112-137`; `money_text.dart:39`; inventory states|Zero-owed state: neutral/success «خالص الحساب», drop red zero, keep paid-off + payments.|
|3|hierarchy / density|«المتبقي» is the number the shopkeeper scans for, but it is one of three equal filled tiles (total/paid/remaining) on a white card where `filled` = grey050 — tiles barely separate from the card. Key figure not emphasised.|`deferred_invoice_card.dart:67-93`; `metric_tile.dart:64-67`|Make remaining dominant (larger / lead position); demote total+paid to a caption line, or use `tinted` danger for remaining only.|

## P2
| # | Axis | Finding | Evidence | Fix |
|---|---|---|---|---|
|4|a11y / non-text contrast|Unpaid invoice (0% paid) shows only a `grey200` track on a white card ≈1.17:1, below 3:1 (1.4.11). Info is redundant in the tiles, so minor.|`deferred_invoice_card.dart:95-120`; `light_theme.dart:165`|Darker track (outline/grey400) or hide the bar at 0%.|
|5|affordance|Paid-off rows are tappable (`onTap` → invoice) but `showChevron:false`, no visual cue it opens.|`statement_view.dart:168-176`|Show chevron, or keep but it's inconsistent with open cards.|
|6|copy|`paymentSingleAllocation` = «على {number}» renders as «على 1042» — bare id, no «فاتورة».|ARB `paymentSingleAllocation`; `debt_text.dart:72`|«على فاتورة {number}».|
|7|a11y / text scale|Three tiles ≈105px each; values sit in `FittedBox(scaleDown)`. At 1.3× labels (`regular11`) grow + ellipsis while amounts may shrink instead of scale. Verify at 1.3× render — risk, not confirmed.|`metric_tile.dart:88-108`|Stack label-over-value or allow 2 lines; re-test at 1.3×.|
|8|copy|Two "remaining" terms: header «المتبقي عليه» (person) vs tile «المتبقي» (invoice). Defensible but a scan ambiguity.|ARB `statementOwes`, `invoiceRemaining`|Keep, or header «إجمالي المتبقي».|

## RTL — clean
Phone, plate, invoice id all isolated via `AppFormat.isolate` (bdi). Latin digits (ar→latn). Dates via `dayMonthYear`/`relativeDay`. `EdgeInsetsDirectional` throughout. Back chevron handled by AppScaffold. No issues found.

## A11y notes (pass)
Call button: visual 36px but theme default `MaterialTapTargetSize.padded` → 48 hit area; `deferred_invoice_card_test.dart:136` asserts `expectMeetsGuidelines`. Money tones use 700 inks (`tone.colors.color`), not 600 fills — on-page contrast OK. Progress bar `ExcludeSemantics` with tiles carrying the numbers.

## What works
- Header hierarchy: «المتبقي عليه» + xxl danger money is the right anchor; openInvoiceCount + lastPayment stacked opposite is tidy.
- Egyptian register is consistent and warm: «الفواتير المفتوحة», «لسه مفيش دفعات», «خالصة», `allocationRule` «بتتوزع تلقائي... من الأقدم للأحدث».
- Button appears only when `remaining>0`; allocation hint only when `open.length>1` — good conditional restraint.
- Sections render only when non-empty — no empty scaffolding noise.
- Maps cleanly to the kit (SectionCard, MetricTile, CardContainer, DividedList, AppListTile, CustomBadge) — low Flutter cost.

## Skills used
design:design-critique · design:accessibility-review · design:ux-copy
