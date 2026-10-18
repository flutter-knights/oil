# Audit — debts/collection-sheet (تسجيل دفعة)

`showModalBottomSheet` over the customer statement (07). Amount in whole pounds → live oldest-first
allocation preview → «تأكيد الدفعة». Audited **from code**: `before/` is empty, `figma_captured: false`,
Figma frame «—». Overflow/text-scale notes are from code, not rendered.

## P0 — blocker

| # | Finding | Evidence |
|---|---------|----------|
| 1 | **«كل المتبقي» can't actually settle a balance that carries piasters.** A remaining balance is not always whole pounds — per-ml pricing yields e.g. 333 ml → 5994 piasters (`line_unit.dart:14`, `sale_line.dart:33`). The payAll chip fills `amount.piasters ~/ 100` (truncates), and the field is whole-pounds only (`allowDecimal: false`). So a 59.94 balance fills «59», the after-row shows «0.94 ج.م» in red (`app_format.dart:21-23` renders the fraction), the chip never highlights (5900 ≠ 5994, `collection_sheet.dart:127`), and no entry can clear the 0.94 → the invoice never closes and «خالصة» is never reached. | `collection_sheet.dart:116,131`; `collection_state.dart:37-38` |

Owner decision: round `remaining` to whole pounds, or allow a decimal on this one field.

## P1

| # | Finding | Evidence | Fix |
|---|---------|----------|-----|
| 1 | Typing past the balance (or anything invalid) **silently wipes the preview** with no message — `value` goes null, so the allocation block + after-row (`if (state.value != null)`) disappear; the owner learns why only after tapping «تأكيد». `amountChanged` clears the error; only `submit()` validates. | `collection_sheet.dart:135`; `collection_cubit.dart:29,34-39`; `collection_state.dart:37-38` | Show `fieldAboveRemaining` «أكبر من المتبقي عليه» live; keep the preview visible. |
| 2 | **after == 0 renders «0 ج.م» in danger red.** «كل المتبقي» is the first chip, so full settlement is the common path — the success moment reads as an alarming red zero. | `collection_sheet.dart:141-145` | When `after.isZero`, use `success` tone and the app's own «خالصة» (`saleBadgePaidOff`). |
| 3 | **Money shown three ways in one sheet.** Chips carry no «ج.م» (`payAll` «كل المتبقي · {amount}», presets bare `AppFormat.money`); `allocationSubtitle` «متبقي {amount}» has none; the row amount + «يفضل {amount} ج.م» carry a **full-size** «ج.م» (`MoneyText(inlineStyle: TS.bold15)` takes the inline branch, `money_text.dart:44` — not the 22/11 frame); only `SummaryRow` uses the frame. | `collection_sheet.dart:122-126`; `payment_allocation_preview.dart:82,87`; `debt_text.dart:58-61` | One convention per screen — the money frame (tokens.md › money frame). |

## P2

- **Weak grouping.** Preview block is `surface` (grey050) on the **white** sheet (`bottomSheetTheme` white, `light_theme.dart:155`) with no border → it barely reads as a card. `SummaryRow`'s precedent is a *toned* container (widgets.md:44); match it, or add `1px outlineVariant` (tokens: cards = card + outline-variant). — `payment_allocation_preview.dart:33-38`
- **«يفضل {amount}» in danger red** for a partially-paid invoice frames a positive payment as alarm; `onSurfaceVariant`/neutral reads calmer. Keep the «هتتقفل» success badge. — `payment_allocation_preview.dart:86-90`
- **Chips stay visually active during save** — `onSelected` guards `isBusy` but has no disabled styling, while the field greys (`enabled: !isBusy`). Dim the chips too. — `collection_sheet.dart:116,129`
- **No header icon** — sibling `stock_shortage_sheet.dart:23` carries `icon: AppIcons.warning`. A coins/wallet glyph (info tone) would match the iconful-sheet pattern. Optional.
- **Dismissing mid-save** still commits the payment but pops `null` → no success snackbar. Consider blocking dismiss while `isBusy`. — `collection_sheet.dart:76-79`

## RTL / scaling (from code, not rendered)

- Amount field forced LTR (correct for digits); names/phones isolated via `AppFormat.isolate` (`debt_text.dart:31-34`). Latin digits in `ar` — correct.
- At 1.3× the allocation-row trailing column (green amount **+** «يفضل … ج.م») is unconstrained next to a 2-line title (`AppListTile`) — horizontal-squeeze risk; verify on render.
- `decorated: false` footer matches **every** sibling sheet — consistent, not a finding.

## What works

- Progressive disclosure — preview + after-balance appear only once a valid amount is typed.
- Inline field validation via `errorText`, not a snackbar; copy in the app's Egyptian register.
- Oldest-first allocation is transparent: per-invoice amount + «هتتقفل» success badge on a closing invoice.
- 48px targets throughout (`AppListTile` minHeight 48, padded `ChoiceChip`); `MergeSemantics` + `moneySemantics`.
- Clear number hierarchy — the after-balance in the 22/11 money frame is the largest figure on the sheet.

## Skills used

design:design-critique · design:accessibility-review · design:ux-copy
