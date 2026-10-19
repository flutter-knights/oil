# Brief — products/edit-product (NEW surface, forward spec)

New flow. No before image, no code. Opened from the row-actions sheet (⋮ → **تعديل**) with the product
id in `extra`; mirrors new-product **winner B**, seeded from the existing `Product`.

## Goal
Fix a product's identity, prices, threshold and barcode — and **reactivate** a stopped one — without
touching stock counts (those are توريد/جرد) and without breaking past-sale math.

## Data — reads & WRITES (real fields)
Seeds every field from `Product` (`…/products/model/product.dart`).

| Field | Edit? | Notes |
|---|---|---|
| `name`, `brand`, `grade` | write | identity; auto-name helper as in B |
| `barcode` | write | ASCII digits, LTR, ungrouped; unique among **other** products (stopped included), own code allowed → else `FieldError.barcodeTaken`; blank → null |
| `wholePrice` / `literPrice` | write | whole pounds → `Money`; shown per `saleMode`; whole-label size-aware (§below) |
| `cost` | write — pending Q2 | whole pounds; not in inventory `key_fields`, kept behind Q2 |
| `minSealed` («حد النقص») | write | threshold; seeded from product, **not** the settings default (no «افتراضي من الإعدادات» helper here) |
| `stoppedAt` | clear only | reactivate = set null |
| `sizeMl`, `saleMode` | **locked / change-with-warning** | referenced by sale lines + stock math — owner Q1 + variant axis |
| `sealedQty`, `looseMl` | **NEVER** | stock is توريد (add) / جرد (set); shown read-only for context only |
| `usedOil`, `id` | **NEVER** | identity-defining |

Used-oil (`usedOil == true`): only `name`, `sizeMl` (container), `wholePrice` («سعر الجركن») — no barcode/cost/stock/saleMode.

## Required states
| state | shows |
|---|---|
| editing | seeded two-SectionCard form; `FormFooter` «حفظ التعديلات»; dirty-gated (Q3) |
| validation | per-field `FieldError` under the field (`required`/`invalidNumber`) |
| inProgress | `FormFooter(isLoading:true)`, footer disabled |
| saved | success snackbar «اتحفظت التعديلات» → pop |
| error | `Failure.localized` snackbar; form stays |
| barcode-taken | inline `fieldBarcodeTaken` on barcode field |
| used-oil | reduced form (name + container + سعر الجركن); no barcode/cost/stock/saleMode |
| reactivate | stopped product → top `CalloutPanel(warning)` «المنتج ده موقوف» + «تفعيل المنتج»; success «اتفعّل المنتج» → pop |

## Composed winners (name + path)
Form = new-product **B**, under `oil-design-audit/lib/core/widgets/`: `app_scaffold.dart` (back on **right** in RTL),
two `section_card.dart` + in-card `section_header.dart` (card 1 الأساسيات; card 2 البيع والسعر over prices, then
`minSealed`), `custom_text_input.dart`, `custom_numeric_input.dart`, `app_autocomplete_field.dart`,
`custom_segmented_control.dart` (saleMode), `field_label.dart`, sticky `form_footer.dart`, `money_text.dart` (ج.م),
`callout_panel.dart` (reactivate banner). Current stock read-only via `ProductText.stockLine` / `StockPill`
(`…/features/products/view/widgets/`). The ⋮ actions-sheet + products-A rows + stop-sheet B are the sibling
surfaces, designed separately — not this screen.

## Key interaction choices a builder must settle
- **Full screen, not a sheet** — B is a full `AppScaffold`; route `/edit-product`, id in `extra`.
- **Primary** «حفظ التعديلات» in `FormFooter` (xl); **إيقاف** is NOT here (row sheet). Reactivate is the top callout, so save/reactivate don't compete.
- **Reactivate vs edits** — tapping «تفعيل المنتج» with pending edits: reactivate-only (`repository.reactivate(id)`, discard edits, like `reactivateMatch`) — **recommended**; or save+reactivate. Pick one.
- **Locked-field affordance** — `sizeMl`/`saleMode` read-only with `lockedByHistory` note, or editable behind a warning sheet (variant axis, Q1).
- **before→after** — no diff panel; the seeded current value *is* the "before". Optional cheap cue: a `CustomTextInput.helper` «كان {old}» on a changed price field.

## New ARB copy (Egyptian register; reuse where it exists)
New: `editProductTitle` «تعديل المنتج» · `saveChanges` «حفظ التعديلات» · `changesSaved` «اتحفظت التعديلات» ·
`editStoppedTitle` «المنتج ده موقوف» · `editStoppedBody` «مخفي من البيع والنقص — فعّله تاني علشان يرجع.» ·
`lockedByHistory` «مش بيتغير — مربوط بفواتير قديمة». Reuse: `reactivateProduct`, `productReactivated`,
`fieldBarcodeTaken`, `barcode`, `cost`, `literPrice`, `minSealed`, `saleModeLiter`, `cancel`, `genericError`; and the
size-aware set `wholePriceBottle`/`saleModeWholeBottle`/`saleModeBothBadgeBottle` switched on seeded `sizeMl` via `countsBottles` (never hardcode جركن).

## Open questions (≤5)
1. `sizeMl`/`saleMode`: **read-only + lock note**, or **editable behind a warning sheet**? (affects past-sale labels + stock math)
2. Editable `cost` here, or only via توريد (latest-price) to keep one cost-entry path?
3. Dirty-gate save (disabled till a field changes), or always-enabled like new-product?
4. Worth the «كان {old}» old-value helper on changed prices, or ship no before→after at all?
5. Used-oil: let `sizeMl` change freely (no stock to break), or warn like regular products?

## Skills used
design:ux-copy
