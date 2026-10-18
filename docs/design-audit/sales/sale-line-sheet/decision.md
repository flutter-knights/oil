# Decision — sales/sale-line-sheet

Skills: design:design-critique, design:design-handoff, design:design-system, flutter-build-responsive-layout.

## Rubric (UX judge: hierarchy/brand/rtl/a11y/density · Flutter judge: flutter_cost/perf)

| variant | hierarchy | brand | rtl | a11y | density | flutter_cost | perf | total |
|---|---|---|---|---|---|---|---|---|
| a | 5 | 3 | 4 | 2 | 5 | 4 | 5 | 28 |
| b | 4 | 4 | 4 | 5 | 4 | 5 | 5 | 31 |
| c | 3 | 3 | 4 | 2 | 2 | 3 | 5 | 22 |

**Winner:** variant-b

## Justification

B wins on the two axes the decision turns on. All three variants solve the audit core (P1-1/P1-2:
«متاح» moves beside the stepper and flips to a danger StockPill before the 03c surprise), so fidelity
and robustness break the tie. B is the only variant with a proper modal (`role=dialog`/`aria-modal`/
`aria-labelledby`) and 48×48 targets throughout (clear 48, reset 48) — A draws a 32px clear and gives
the sheet no dialog role; C draws a 40px clear and leaves the dimmed host exposed to screen readers.
B is also the most anchor-faithful (compact StockPill + shortageNote per products `_components.md §1`,
faithful tonal-track `CustomSegmentedControl`, `SummaryRow(badge:)` total) and the cheapest build —
fully additive to shipping code. It keeps the sales/products FORM-in-a-sheet archetype coherent with
the products group's own winners (new-product=B, stop-sheet=B).

**Graft from A (runner-up, 28):** pin the running total in the footer via `FormFooter(leading:/caption:)`
— those slots already exist (`form_footer.dart:14,54-74`), so it is free and keeps the money scan anchor
on screen at 1.3×. Also graft A's drawn P1-3 gating/empty state. C is rejected: its `StockFlowHero` is a
net-new widget outside the anchor vocabulary, it is the least dense, and its total scrolls off at 1.3×.

## Flutter mapping (winner B) — effort S

Host: `showAppBottomSheet` over a dimmed `/new-sale` (`SheetDragHandle` + `SheetHeader`, title
«إضافة صنف» / «تعديل الصنف»).

```
AppBottomSheet > Column
├ AppAutocompleteField (product picker over Product.sizedTitle, isRequired; + hint «دوّر على الصنف بالاسم أو الماركة»)
├ Row[ Expanded CustomSegmentedControl<LineUnit> (whole|liter, only when saleMode==both),
│      Expanded QuantityStepper(framed:true) ]           # current new_sale tree, unchanged
├ stock readout below the row:
│   · picked  → StockPill (compact «سالب جركنين», §1) + Text(l10n.shortageNote)
│   · unpicked→ muted gated hint «اختار الصنف الأول عشان نعرف المتاح», stepper+price disabled   (P1-3)
├ CustomNumericInput (price, isRequired:true, suffix «ج.م», forces ltr) + StruckPrice + ghost reset
├ SummaryRow(label: إجمالي الصنف, amount, badge: CustomBadge «وفّر {amount}»)   # body
└ FormFooter(primaryLabel: إضافة للفاتورة)   # GRAFT A: add leading: MoneyText total + caption, so total pins at 1.3×
```

Kit to reuse (`/Users/sameh/Documents/flutter_projects/oil-design-audit/lib/core/widgets/`):
`app_bottom_sheet.dart`, `app_autocomplete_field.dart`, `custom_segmented_control.dart`,
`quantity_stepper.dart`, `custom_numeric_input.dart`, `summary_row.dart`, `custom_badge.dart`,
`form_footer.dart`, `money_text.dart`. Shared: `StockPill`, `StruckPrice`
(`features/sales/view/widgets/struck_price.dart`). Over-sell is computable today —
`model/stock.dart` `stockAfter()`/`shortageFor()` already called in `view_model/sale_line_state.dart:72`.

New components: **none.**

Deltas (all additive): 2 proposed ARB hints (gated-stock hint, picker placeholder); one view guard —
suppress price `FieldError.required` while `state.product == null` (`errorText: picked == null ? null : …`);
shared `QuantityStepper` ± grow toward the 48 track (P2-1; `size:28` hardcoded at
`quantity_stepper.dart:60,71`). Still to draw in handoff: the required **editing** state
(`sizedTitle` subtitle + danger-toned «حذف» kept secondary to the filled primary, P2-4/P2-5).
Over-sell stays non-blocking — 03c confirms on save with `primaryTone: warning`; the StockPill is the
pre-close signal, not validation.

**--p-* proposals:** none (no new colour tokens; 2 ARB copy keys only).

Estimated effort: **S**
