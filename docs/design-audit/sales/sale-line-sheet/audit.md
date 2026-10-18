# Audit — sales/sale-line-sheet (إضافة صنف / تعديل الصنف)

`showModalBottomSheet` over a dimmed /new-sale: product autocomplete → unit (when `saleMode==both`) →
qty stepper → price → live line total + «متاح» stock, then «إضافة للفاتورة». Light only, RTL.

**Inputs:** no `before/` folder exists (inventory `figma_captured=false`, frame «—»). Audited from code —
`sale_line_sheet.dart`, `sale_line_cubit.dart`, `sale_line_state.dart`, the kit it composes, `tokens.md`, ARB.

**Scope-note correction:** the task says "validation = qty exceeds stock or empty." The code does not do that, and
shouldn't: `submit()` validates only product + price (`sale_line_cubit.dart:53`), matching the inventory row. Over-stock
is a deliberate second step — on save, /new-sale opens 03c offering «أضِف برضه»/«عدّل الكمية», and negative stock is a
supported state (`stockNegative`, `stockRecount`). No P0 here; the finding below is a feedback-timing improvement, not a defect.

## P1 — serious

| # | Issue | Evidence | Fix |
|---|---|---|---|
| P1-1 | **No in-sheet signal when qty passes available stock.** The user commits «إضافة للفاتورة», the sheet closes, *then* 03c surprises them with a shortage. The data to warn earlier (`state.available`) is already computed. | `sale_line_cubit.dart:53` (no stock check); `sale_line_state.dart:66` (`get available`) | Show a live warning-tone hint by the stepper once `count` drives `available` negative, reusing 03c's register — ARB `shortageNote` «المتاح {available} بس · بعد البيع هيبقى {after}». Keep the existing 03c confirm; just stop the surprise. |
| P1-2 | **«متاح» (the number that governs qty) is buried as picker helper text**, under the product field and far from the stepper where the qty decision happens. | `sale_line_sheet.dart:206` `helper: l10n.saleLineAvailable(...)` | Move the stock readout next to the stepper; let it carry the P1-1 warning. |
| P1-3 | **Qty stepper and price are live before any product is picked** — total reads «0 ج.م», no «متاح», price has no list value to anchor. | `build` renders `_quantity`/`_priceField` unconditionally; `state.product` nullable | Disable qty + price until a product is selected, or lead with an empty hint in that slot. |

## P2 — polish

| # | Issue | Evidence | Fix |
|---|---|---|---|
| P2-1 | Stepper ± glyphs are 28px (hit area is fine — theme sets `tapTargetSize: padded`, `light_theme.dart:62`). Small *visual* targets for a one-hand counter workflow. | `quantity_stepper.dart:59,71` `size: 28` | Grow the glyph/box toward the 48 track height for easier aiming; purely visual. |
| P2-2 | Price field is required (submit rejects empty) but shows no `*`, while product does — inconsistent signalling. `CustomNumericInput` already accepts `isRequired`. | `sale_line_sheet.dart:196` (product `isRequired: true`); `_priceField` passes none | Pass `isRequired: true` to the price input. |
| P2-3 | Price-hint row packs label + struck price + reset button + saving badge into nested `Wrap`s; fragments at 1.3×. | `_priceHint` (`sale_line_sheet.dart`) | Struck price + «رجوع للأساسي» on one line; keep «وفّر» on the total row (already there). |
| P2-4 | Edit mode leaves the sheet subtitle empty; the product name could anchor it. | `AppBottomSheet(title:…)`, no `subtitle` | `subtitle: product.sizedTitle(l10n)` in edit mode. |
| P2-5 | «حفظ التعديل» and «حذف» read as equal-weight footer buttons; delete is destructive. | `FormFooter` secondary = `l10n.delete` | Keep the filled primary dominant; give «حذف» the danger tone on a text/tonal button (kit: `tone` recolours filled/tonal/text, not ghost — widgets.md:25). |

## RTL / digits
- Correct: stepper row forced LTR (`quantity_stepper.dart` `textDirection: TextDirection.ltr`), brand isolated via
  `AppFormat.isolate`/bdi in `sizedTitle`, Latin digits, «ج.م» suffix after the amount. No mirroring faults.
- Watch: unit-segment + stepper two-`Expanded` Row at 1.3× — «عبوة/جركن/لتر» risk clipping; verify in a render.

## Accessibility (sheet sits on white `surfaceContainer`, not the grey page)
| Element | FG / BG | Ratio | Pass |
|---|---|---|---|
| struck price + «السعر الأساسي» (grey500 13px) | #6B7280 / #FFF | ~4.8:1 | ✅ |
| saving badge (green700 / green050) | success tones | AA | ✅ |
- Colour is clean; targets meet 48 via the padded theme. Good semantics already (stepper inc/dec values, struck-price «كان {price}»).

## Egyptian microcopy (ARB — all on-register, keep verbatim)
«إضافة صنف»، «تعديل الصنف»، «الصنف»، «نوع البيع»، «الكمية»، «متاح: {stock}»، «السعر الأساسي»، «رجوع للأساسي»،
«وفّر {amount}»، «إجمالي الصنف»، «إضافة للفاتورة»، «حفظ التعديل»، «حذف». For P1-1 reuse `shortageNote`/`shortageTitle`
(«المخزون مش كفاية») — don't coin new terms.

## What works
- Clean three-block flow (picker → unit+qty → price) with a live `SummaryRow` total and «وفّر» badge — fast, scannable.
- Unit control appears only when `saleMode==both`; labels adapt (عبوة/جركن vs لتر) — no dead choice.
- Edit mode correctly excludes the edited line from `earlierLines` (`new_sale_view.dart:357`), so «متاح» isn't understated.
- Tokens honoured throughout (Cairo, AppSpacing set, AppTone, «ج.م» suffix); no invented colours, no dark variant.

## Skills used
design:design-critique · design:accessibility-review · design:ux-copy
