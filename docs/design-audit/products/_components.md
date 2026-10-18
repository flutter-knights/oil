# Products — components across the winners

Components that emerged across the three winners (products-A, new-product-B, stop-sheet-B). Products
is the first group consolidated, so nothing is marked "same as <prior group>" yet; the next group's
pass should mark reuse against these entries. All paths are under
`/Users/sameh/Documents/flutter_projects/oil-design-audit/lib`.

Kit changes this group implies are **four additive extensions + two `AppIcons` entries + one
feature-local new widget + one deletion** — no structural new kit.

---

## 1. StockPill — shortage/stock signal
- **Purpose:** make stock health the loudest signal on a product row — the number is the hero.
- **Anatomy:** small pill, danger-container fill + danger **ink** (700), holding the stock number and
  the state word; e.g. «قرب يخلص» for `isRunningLow`, «سالب … · راجع العدّ» for negative.
- **States:** `low` (danger container), `negative` (danger container, review copy), `ok` (plain text,
  no pill — quiet). Never amber; shortage = `danger`.
- **Tokens:** `--c-danger-container` fill, `--c-danger-ink` text; `AppRadii` pill; `TS` numeric style.
- **Replaces/extends:** feature-local in `lib/features/products/view/widgets/` (born in the
  `product_tile.dart` rewrite), **or** a new tone preset on `lib/core/widgets/custom_badge.dart`.
  Collapses A's inline red text + B's separate badge + C's grafted stock pill into one.
- **Used by:** products/products rows. (Home will likely reuse it when it consolidates — not yet.)

## 2. CustomBadge — outline variant (mode chip)
- **Purpose:** quiet sale-mode chip («جركن بس» / «عبوة بس» / «جركن + لتر» / «عبوة + لتر») that steps
  back behind stock colour.
- **Anatomy:** outlined chip, `1px --c-outline-variant`, no fill, onSurfaceVariant text.
- **States:** single resting state; label is size-aware (see §7).
- **Tokens:** `--c-outline-variant`, `--c-on-surface-variant`.
- **Extends:** `lib/core/widgets/custom_badge.dart` — today only `tone` / `solid` / `icon`; add an
  **outline** variant.
- **Used by:** products/products rows.

## 3. CustomSegmentedControl — count segment
- **Purpose:** النشطة {active} / الموقوفة {stopped}, restoring the Figma two-segment IA and killing the
  collapsible stopped section; counts track the live query.
- **Anatomy:** two segments with inline counts; ≥48dp; selected = `--c-primary` fill.
- **States:** active-selected / stopped-selected; counts update with search.
- **Tokens:** `--c-primary`, `--c-on-primary`, `--c-surface`.
- **Reused as-is:** `lib/core/widgets/custom_segmented_control.dart` (generic, min-48). **Same
  component** also carries new-product B's `طريقة البيع` (SaleMode) selector — one segmented control
  pattern across both surfaces.
- **Used by:** products/products (filter), products/new-product (sale mode).

## 4. FormFooter — tone param
- **Purpose:** shared sticky/sheet footer; needs a toned primary for the stop confirm.
- **Anatomy:** side-by-side `[إلغاء] [إيقاف]` (sheet) / full-width `[حفظ المنتج]` (form, xl).
- **States:** default, `isLoading` (save spinner), toned primary.
- **Tokens:** primary via `CustomElevatedButton(tone:)`; stop uses **`AppTone.warning` (amber700/white)
  — NOT danger**, to match the amber sheet header.
- **Extends:** `lib/core/widgets/form_footer.dart` — add `AppTone? primaryTone` (default null), passed
  to `CustomElevatedButton(tone:)`. No change for the restore/shortage sibling sheets.
- **Used by:** products/new-product (save), products/stop-product-sheet (إيقاف).

## 5. CustomTextInput — caption max-lines
- **Purpose:** keep the persistent helper «افتراضي من الإعدادات» / auto-name line from clipping in a
  narrow (~103px) column.
- **Anatomy:** standard field + 2-line helper/error caption slot.
- **States:** default, focused, error (2-line), helper (2-line).
- **Tokens:** `--c-outline`, `--c-on-surface-variant`, `--c-danger-ink` (error).
- **Extends:** `lib/core/widgets/custom_text_input.dart` — add `helperMaxLines: 2` / `errorMaxLines: 2`
  (or set them on `light_theme`'s `inputDecorationTheme`).
- **Used by:** products/new-product.

## 6. AppBottomSheet + FormFooter — confirm sheet (stop)
- **Purpose:** single-action reversible stop confirmation.
- **Anatomy:** `AppBottomSheet` (SheetDragHandle + SheetHeader, 14px radius) — title «إيقاف المنتج؟»,
  subtitle = `product.sizedTitle(l10n)` (bidi-isolated), `AppIcons.warning`, `AppTone.warning`; body
  `TS.regular13` / onSurfaceVariant; `FormFooter(decorated:false, primaryTone: warning)`.
- **States:** resting, primary-pressed (pop true), cancel (pop false).
- **Tokens:** `AppTone.warning`; scrim via `--c-on-surface` + opacity.
- **Reuses:** `lib/core/widgets/app_bottom_sheet.dart`, `form_footer.dart` (§4),
  `custom_elevated_button.dart`, `app_tone.dart`; edit site
  `lib/features/products/view/widgets/stop_product_sheet.dart` (three edited lines + the §4 param).
- **Used by:** products/stop-product-sheet; opened by the products-A row ⋮.

## 7. SectionHeader — in-card group labels
- **Purpose:** wayfinding inside the form (الأساسيات / البيع والسعر / المخزون) and the stopped-list
  reassurance line.
- **Anatomy:** hairline-ruled label; used *inside* the two `SectionCard`s, not replacing them.
- **Tokens:** `--c-on-surface-variant`, `--c-outline-variant` rule.
- **Reused as-is:** `lib/core/widgets/section_header.dart`.
- **Used by:** products/new-product (3 headers over 2 cards — card 1 = الأساسيات; card 2 =
  البيع والسعر over prices, المخزون over stock), products/products (stopped reassurance).

## 8. Size-aware sale-mode labels (ARB + ProductText)
- **Purpose:** switch جركن↔عبوة on `countsBottles` (`sizeMl ≤ 1000`) in **both** the new-product badge
  and the list mode chip, so they never disagree (conflict #4).
- **Anatomy:** label selector in the view; `ProductText.saleModeBadge` reads `countsBottles`.
- **New ARB:** `saleModeWholeBottle` «عبوة بس», `wholePriceBottle` «سعر العبوة», `sealedQtyBottle`
  «عبوات مقفولة», `saleModeBothBadgeBottle` «عبوة + لتر», `minSealedDefaultHelper` «افتراضي من
  الإعدادات». Auto-name reuses `autoNameHint` / `autoNameEmpty` (moved hint → persistent helper).
- **Edits:** `lib/features/products/view/widgets/product_text.dart` (not a widget shape change).
- **Used by:** products/products chip, products/new-product badge + labels.

## 9. AppIcons entries
- **Add:** `ellipsis-vertical` (row ⋮ stop trigger), `info` (stopped-reassurance line).
- **Extends:** `lib/app/theme/app_icons.dart`. Lucide only.

---

## Feature-local rewrites / deletions
- **Rewrite** `lib/features/products/view/widgets/product_tile.dart` → dense two-line `_ProductRow`
  (4px leading health rail + StockPill + outline mode chip on line 2 + trailing ⋮).
- **Delete** `lib/features/products/view/widgets/stopped_products_section.dart` — the collapsible is
  replaced by the segmented filter; `ProductsCubit` gains the active/stopped filter whose counts track
  the live query (so a stopped-only search match surfaces instead of hiding).
- **No new skeleton widget** — loading uses the kit `CircularProgressIndicator` (conflict #7).

## Reused unchanged
`app_scaffold.dart`, `app_search_bar.dart`, `divided_list.dart`, `custom_icon_button.dart`,
`custom_elevated_button.dart`, `money_text.dart` (the «ج.م» frame), `custom_empty_view.dart`,
`custom_error_view.dart`, `section_card.dart`, `card_container.dart`, `custom_numeric_input.dart`,
`app_autocomplete_field.dart`, `callout_panel.dart` (stopped-match callout), `field_label.dart`.
