# Audit — sales/new-sale (03 «بيع جديد»)

Audited from code + ARB; `before/` holds only `figma.png` (no `_sheet.png`, no emulator capture), and that
frame is stale — audit leans on the widget code. Light only.

## Scope-note vs code (truth = code/ARB)
| Scope note said | Code actually |
|---|---|
| segments «نقدي» / «آجل» | «كاش» / «آجل» (`newSaleCash`/`newSaleDebt`); toggle is `state.isDebt`, not `SaleMode` |
| customer OR «نقدي» (no customer) | customer `isRequired: true`, **no cash/anonymous option** (cubit:165) |
| footer «حفظ البيع» | «حفظ وإصدار الفاتورة» (`newSaleSave`) |
| empty = add-item CTA | no CTA; just «الأصناف · 0» header + a compact text button |
| qty>stock = validation | separate shortage sheet 03c → `confirmShortage` |

## P1
| # | Area | Issue | Evidence | Fix |
|---|---|---|---|---|
|1|Friction / operate mode|Cash sale still forces a typed customer name — every walk-in needs one. `_validate` flags `name.isEmpty` regardless of `isDebt`.|new_sale_cubit.dart:165|Allow blank/«نقدي» on cash. **Owner decision** (data-model change), flag it.|
|2|Data loss|«إلغاء» and the back chevron pop immediately; a half-built sale (lines, customer) is lost with no guard.|new_sale_view.dart:118|Confirm-discard sheet when `lines` non-empty.|
|3|Hierarchy|The lines card is the screen's core task but opens as a weak `SectionHeader` + compact text link; no empty hint. The "add a line" error appears only *after* a failed save, at `regular11` (11px floor), detached from the button.|new_sale_view.dart:190-204|Give empty-lines an inline prompt/dashed add-row; lift the button; raise error to `regular12`.|
|4|Tone / scaling|Remainder «الباقي آجل» is a danger-red block nested inside the amber callout — two alarm tones stack for a value that is informational, not an error. `FittedBox(scaleDown)` also cancels text scaling here.|deferred_remainder_field.dart:37-50|Neutral/info tint, not danger; drop the FittedBox so it grows at 1.3×.|

## P2
- **Line-card target**: only the pencil taps; the card/row isn't tappable, so edit is one small control (kit pads to 48, so not a fail, but a bigger edit affordance helps the counter). sale_line_card.dart:81-88.
- **Debt field pair**: two `Expanded` fields (~140px each) hold «المدفوع دلوقتي»/«الباقي آجل» then «رقم اللوحة»/«رقم التليفون»; at 1.3× the labels crowd — verify no wrap/overflow. new_sale_view.dart:244-282.
- **Borderline contrast**: `quantityText` and `StruckPrice` use grey500 on grey050 (~4.5:1, pass but marginal); the struck list price is doubly low-salience. sale_line_card.dart:55 / struck_price.dart:22.
- **Fields live during save**: `isBusy` only drives the footer spinner; `_form` ignores status, so fields/pencils stay editable mid-save. new_sale_state.dart:87 / new_sale_view.dart:144-149.
- **Footer label fit**: «حفظ وإصدار الفاتورة» is long and the primary is capped at 65% beside the total summary — check at 1.3×. widgets.md:22.
- **Figma drift (stale frame)**: plate/phone are swapped vs code, «· إجبارية» dropped, helper copy changed, and paidNow/remaining are absent from the frame. figma.png — audit from code.

## RTL / digits / microcopy
- RTL correct: phone forced `TextDirection.ltr` + ascii digits (new_sale_view.dart:279-280), money Latin via `AppFormat`, Latin grades isolated through `ProductText`. No mirroring issues.
- Egyptian register is on-voice and should be kept verbatim: «المدفوع دلوقتي»، «الباقي آجل»، «من غير تليفون هيبقى صعب تتابع الدين» (`newSaleNoPhone`), «ضيف صنف واحد على الأقل» (`newSaleNoLines`), «حفظ وإصدار الفاتورة».
- Minor copy clash: footer `newSaleListTotal` «الأصناف {amount} قبل الخصم» reuses «الأصناف» (the lines-count word) for a money line — mild ambiguity.

## What works
- Three clean `SectionCard`s (customer / lines / payment) map 1:1 to the kit; good separation.
- Discount handling is strong: struck list price + green «خصم» badge on the line, and a footer «وفّر …» in success tone only when a discount exists.
- Shortage state recolors the whole line card to the danger container with a plain-Arabic note — scannable.
- Deferred block reveals only on «آجل»; required `*`, per-field errors and the busy spinner all use kit conventions.
- Money frame (amount + «ج.م» half-size) applied consistently via `MoneyText`/`AppFormat`.

## Skills used
design:design-critique · design:accessibility-review · design:ux-copy
