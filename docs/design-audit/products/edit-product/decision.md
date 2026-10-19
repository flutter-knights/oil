# products/edit-product — decision (تعديل منتج)

New surface. Scope = current main (#26–#29): `Product` has `usedOil` + `barcode`. Composes the shipped Products
winners (products-A `_ProductRow`/StockPill, new-product-B form, stop-sheet-B sheet). Edit changes identity,
prices, threshold, barcode and can reactivate a stopped product; it never touches stock counts (that is توريد /
جرد). `sizeMl` and `saleMode` are referenced by old sale lines — treat as locked / change-with-warning, never a
free edit.

## Rubric (two judge panels — UX: hierarchy/brand/rtl/a11y/density · Flutter: cost/perf)

| Variant | Hierarchy | Brand | RTL | A11y | Density | Flutter cost | Perf | Total /35 |
|---|---|---|---|---|---|---|---|---|
| a «على البنك» (dense, one card) | 4 | 3 | 5 | 3 | **5** | 4 | 5 | 29 |
| **b «نفس الشكل، مظبوط» (two-card B)** | 4 | **5** | 5 | **4** | 4 | **5** | 5 | **32** |
| c «ضبط المخزون» (warn-unlock) | 4 | 2.5 | 4.5 | 3 | 3 | 2 | 4 | 23 |

Both panels recommend **b**. No hard-rule violation in B (hex only in `:root`/chrome, px on rem anchor/icons, no
dark theme, tonal `CustomSnackBar` matches the kit). A hand-rolls a dark raw-hex snackbar (`#7ee2a8`/`#ff9b9b`/
`#fff`) — the only hard-rule miss found; C drops the two required saved/error snackbar states and recolours the
`FormFooter` green/red instead.

**Winner:** variant-b

### Why b
This surface's entire job is to read as part of the already-decided Products group — "familiarity is the
deliverable" (addendum §3). B is the purest expression: a literal reuse of the shipped **new-product-B** body
(two `SectionCard`s, in-card `SectionHeader`s «الأساسيات» / «البيع والسعر», `CustomSegmentedControl`, sticky
`FormFooter`) seeded from a real `Product`, plus the products-A read-only `StockPill` context row routing stock
edits to توريد/جرد. It is the cheapest to ship (additive one-flag extensions only), has the cleanest eight
states, is correctly dirty-gated, disables the footer during reactivate so save and reactivate never compete,
and invents nothing out of spec. A is the densest and most scannable, but it repeats the SectionCard-abandonment
that lost **new-product A** its consistency case — fatal here — and pairs an amber (إيقاف-reserved) reactivate
button with an enabled blue save. C is the most ambitious but crosses two lines: an editable cost field (a second
cost-entry path against the locked latest-price decision #5) and dashed sub-3:1 locked-field borders, while
costing the most and reading least like the shipped form.

### Graft from a runner-up
From **C**, take the **change-with-warning** treatment of `sizeMl` / `saleMode` as the answer to the lock
question — but as an owner-gated option, not C's default. B hard-locks both with one `lockedByHistory` caption;
fold in C's honest `AppBottomSheet(tone: warning)` whose copy is **true** against `getInvoice`/`sale_lines` (old
invoices keep their snapshotted prices, but a reprint shows the live `sizeMl` and stock can mis-count) so that if
the owner wants the field editable, the unlock is informed rather than silent. Do **not** graft C's editable cost
field (breaks locked decision #5 — cost is set via توريد's latest price), its info-tone `«كان {old}»` price cue
(new pattern, unneeded on a seeded form), its dashed locked-field borders (<3:1 non-text contrast), or its
green/red `FormFooter` result tones (drops the kit `CustomSnackBar`). Also confirm the locked-field affordance:
B's caption-only lock vs A's padlock glyph (`AppIcons.lock`) — the owner picks one.

## Flutter mapping (winner)

**Route:** new `/edit-product` (int `id` or the `Product` in `extra`; `redirect` → products tab if missing),
reached from `products/product-actions-sheet` «تعديل» (active and used-oil both show it). **Cubit:** new
`EditProductCubit` (feature `view_model/`) seeded from the passed `Product` → `editing`, with `loading` while it
reads by id. Dirty-gated: `FormFooter` enabled only once a field changes (a pristine reactivate shows a disabled
footer). Effort **S**.

Widget tree:
```
AppScaffold(title «تعديل المنتج», back auto on the right in RTL, bottomBar: FormFooter)
  state=editing → ListView
    [if stopped] CalloutPanel(tone: warning, «المنتج ده موقوف», primary action «تفعيل المنتج»)  // reactivate-only
    SectionCard
      SectionHeader(«الأساسيات»)
      CustomTextInput(name, auto-name helper)
      CustomTextInput(barcode, dir=ltr, suffix: scan CustomIconButton)        // editable; not grouped
      Row[ AppAutocompleteField(brand), CustomTextInput(grade) ]
      Row[ CustomNumericInput(sizeMl, enabled:false, lockedByHistory note) ]  // locked / change-with-warning
      CustomSegmentedControl(saleMode, enabled:false)                          // locked
    SectionCard
      SectionHeader(«البيع والسعر»)
      Row[ CustomNumericInput(wholePrice, size-aware جركن/عبوة via countsBottles),
           CustomNumericInput(literPrice, shown per saleMode) ]
      CustomNumericInput(minSealed, «حد النقص»)
      read-only stock context row: ProductText.stockLine + «بيتعدّل من توريد أو جرد» (StockPill when low/negative)
  FormFooter(primary «حفظ التعديلات», dirty-gated, isLoading spinner-only)
    saved → CustomSnackBar.showSuccess + pop · error → CustomSnackBar.showError, form kept
    barcode taken on another product → inline FieldError.barcodeTaken
  used-oil (usedOil==true) → reduced form: name + container size (editable, no lock) + سعر الجركن;
    no barcode, no cost, no stock, no saleMode, no minSealed (05's used-oil shape)
```

**Reuse (under `oil-design-audit/lib/core/widgets/`):** `app_scaffold.dart`, `section_card.dart`,
`section_header.dart`, `custom_text_input.dart`, `custom_numeric_input.dart`, `app_autocomplete_field.dart`,
`custom_segmented_control.dart`, `field_label.dart`, `form_footer.dart`, `callout_panel.dart`, `money_text.dart`,
`custom_snackbar.dart`, `custom_icon_button.dart`; `ProductText.sizedTitle / stockLine / countsBottles`
(`oil/lib/features/products/view/widgets/product_text.dart`). This is the shipped new-product-B body reused with
seeded values.

**New shared components:** **StockPill** — the planned products-A rewrite of `product_tile.dart` → `_ProductRow`
(danger-container fill, danger ink, number is hero; `low`/`negative`/`ok`=quiet). Reuse its shipped presets; add
no new preset.

**Additive kit (one-param/one-flag, named like `_components.md` entries):**
- `CustomSegmentedControl(enabled: false)` — `onSegmentChanged` is currently required
  (`custom_segmented_control.dart:11`); add an `enabled` flag to lock the `saleMode` segment. `CustomTextInput` /
  `CustomNumericInput` already expose `enabled` + prefix/suffix, so every other lock affordance is free.
- `ProductsRepository.getById(int)` (no by-id read today) + the edit write. `ProductsRepository.reactivate(id)`
  **already exists** (`products_repository.dart:25`).
- Barcode uniqueness must **exclude the product's own code** when editing — seed `NewProductCubit`'s `_barcodes`
  set (`new_product_cubit.dart:49`) minus this id, or a sibling `EditProductCubit` check.
- `/edit-product` route + `EditProductCubit`.
- (graft, owner-gated) `AppIcons.lock` (Lucide `lock` 0xe10b) if the padlock affordance is chosen over the
  caption-only lock, and a warn-unlock `AppBottomSheet` flow if change-with-warning is approved for `sizeMl`.

**--p-* proposals relied on:** none — B uses only shipped `--c-*` tokens.

## New ARB copy (Egyptian register — quoting existing keys so terms stay consistent)
- `editProductTitle` «تعديل المنتج» (app bar) · `saveChanges` «حفظ التعديلات» (FormFooter primary) ·
  `changesSaved` «اتحفظت التعديلات» (success snackbar)
- `editStoppedTitle` «المنتج ده موقوف» · `editStoppedBody` «مخفي من البيع والنقص — فعّله تاني علشان يرجع.»
  (reactivate CalloutPanel)
- `lockedByHistory` «مش بيتغير — مربوط بفواتير قديمة» (locked `sizeMl`/`saleMode` note)
- `stockEditHint` «المخزون بيتعدّل من توريد أو جرد» (read-only stock context row)
- **reuse:** `reactivateProduct` «تفعيل المنتج», `fieldBarcodeTaken` «الباركود ده على منتج تاني», `barcode`,
  `wholePrice`/`wholePriceBottle` (size-aware عبوة↔جركن), `literPrice`, `minSealed` «حد النقص», `cost`,
  `fieldRequired` «مطلوب», `genericError` «حصلت مشكلة، حاول تاني», `productName`, `brand`, `grade`,
  `saleModeBothBadge`, `ProductText.stockLine`.

## Open questions for the owner (≤5)
1. **Lock vs change-with-warning.** `sizeMl` (and `saleMode`): keep hard-locked with the `lockedByHistory`
   caption (B), or allow the grafted change-with-warning unlock sheet when the owner insists? (A reprint shows
   the live size; old-invoice prices stay snapshotted.)
2. **Lock affordance.** Caption-only lock (B) or an `AppIcons.lock` padlock trail on the field (A/C)?
3. **Dirty-gating.** Confirm: save enabled only after a change, and a pristine stopped product shows a disabled
   footer with reactivate as the only live action.
4. **Cost on edit.** Confirm cost is **not** editable here (set via توريد's latest price). If the owner wants a
   typo fix without a fake restock, add a `cost` «التكلفة» field to card 2.
5. **Used-oil container.** Confirm used-oil `sizeMl` is freely editable (no old stock to break, addendum §5),
   while regular products keep it locked.

## Estimated effort: S
A 1:1 reuse of the shipped new-product-B form body seeded from `Product`, over the existing kit. Only additive
work: `EditProductCubit`, `/edit-product` route, `getById` + edit write (`reactivate` exists), the own-barcode
exclusion, and a `CustomSegmentedControl(enabled:)` flag. No new structural widget, no `--p-*`.
