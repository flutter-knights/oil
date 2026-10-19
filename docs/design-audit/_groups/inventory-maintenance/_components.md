# Inventory-maintenance — components across the winners

Components that emerged across the four new winners (product-actions-sheet-B, restock-B, edit-product-B,
recount-B). This is the **second** group consolidated, so entries are marked **same as Products
`<name>`** wherever they reuse a shipped one. Two roots (addendum §2): the **kit** is under
`/Users/sameh/Documents/flutter_projects/oil-design-audit/lib/core/widgets`; only the **models, ARB and
`product_text.dart`** are read read-only from current-main `/Users/sameh/Documents/flutter_projects/oil/lib`.

Net kit cost of the whole group: **no new structural kit.** Two new feature-local compositions
(`ProductActionsSheet`, `StockPreview`), three additive extensions (`ProductsRepository` by-id read +
two writes, `CustomSegmentedControl(enabled:)`, `FieldError.addedRequired`), four `AppIcons` entries,
three new Cubits + three `MaterialPage` routes. `StockPill`, `FormFooter.primaryTone`, `SectionCard`/
`SectionHeader`, `CalloutPanel`, the confirm `AppBottomSheet` and `ProductText` are all reused from the
shipped Products group.

---

## 1. ProductActionsSheet — the four-row ⋮ menu  (NEW, feature-local)
- **Purpose:** replace the direct-to-Stop ⋮ with a menu — **تعديل · توريد · جرد · إيقاف** — that routes
  into the maintenance flows. Resolves products open-Q #7 (the kebab now earns itself).
- **Anatomy:** `AppBottomSheet` shell (SheetDragHandle, 14px) → `Column`: a header
  (`ProductText.sizedTitle`, bidi-isolated + line-2 [StockPill when negative, else quiet `stockLine`] ·
  `ProductText.priceLine`), then the rows as `AppListTile(leading: tile(icon), title, subtitle: hint,
  showChevron: false, onTap)`. Each row pops then `context.push`es its flow; the menu writes nothing.
- **States:** active-stocked = four rows; **used-oil = تعديل · إيقاف only** (توريد/جرد hidden);
  **negative** = header StockPill `negative` + the جرد row pulled with a **primary-blue** leading tile
  and the negative hint. Default leading tiles are **neutral grey** so only the جرد primary-pull and the
  amber إيقاف carry colour (returns strong colour to the StockPill).
- **Tokens:** neutral leading tiles; `--c-primary` (جرد pull), `AppTone.warning` (إيقاف leading only),
  danger confined to the header StockPill.
- **Reuses:** `core/widgets/app_bottom_sheet.dart`, `app_list_tile.dart` (`leading`/`subtitle`/
  `showChevron:false` all present), `app_tone.dart`; opens `stop_product_sheet.dart` from إيقاف.
  Header is a plain `Column` — **not** `SheetHeader` (its subtitle is String-only).
- **Triggers:** opened by the row's ⋮ **and** by long-press (products-A kept long-press→Stop; it now
  opens this same sheet — one menu, two triggers, never two different results). Row-body tap unchanged.
- **No cubit** — stateless; pass the `Product` in, each row routes.
- **Used by:** the entry point for all four surfaces. The winner's render hosts correctly on products-A
  (segmented control, plain ⋮, 4px rail, outline chips, anchored active-⋮) — Products conflict #1 does
  not recur.

## 2. StockPill — stock-health signal  (same as Products `StockPill`)
- **Purpose:** the one strong-colour signal; the number is the hero.
- **Resolution (C1):** promote the shipped pill to a shared **`custom_badge.dart` tone preset**
  (fill `--c-danger-container`, ink `--c-danger-ink`) behind a thin feature-local `StockPill` wrapper
  for the stock copy. **Shipped presets only** — `low` / `negative` / `ok` (plain text, no pill);
  reject C's `large`/outlined-`ok`. Never amber.
- **Extends:** `core/widgets/custom_badge.dart` (born in the products-A `product_tile.dart` rewrite).
- **Used by:** actions-sheet header, restock/recount `StockPreview`, edit's read-only context row —
  plus the shipped products-A rows (and Home when it consolidates).

## 3. StockPreview — current→after preview  (NEW, feature-local)
- **Purpose:** show the stock change a توريد/جرد will make, live.
- **Anatomy:** a `SectionCard` holding `StockPill(before)` → **`AppIcons.arrowDown`** (stacked, not a
  horizontal chevron — scale-safe at 1.3×, both pills full width) → `StockPill(after)` whose tone
  **recomputes live** as the owner types (danger→quiet the moment a negative clears; graft from C) +
  a **neutral** `CustomBadge` signed diff «زيادة {n}» / «أقل بـ {n}» (never «نقص»/«سالب»).
- **States:** `ok→ok`, `low/negative→ok` (tone flips), `→negative` (stays danger, pairs with restock's
  negative-base `CalloutPanel`). No-change on recount hides the diff and disables save.
- **Tokens:** StockPill tokens (§2) for the pills; `--c-outline-variant` / `--c-on-surface-variant` for
  the neutral diff badge.
- **Reuses:** `StockPill` (§2), `core/widgets/custom_badge.dart` (neutral diff),
  `ProductText.stockLine` / `countsBottles`.
- **Used by:** restock («بعد التوريد»), recount («بعد الجرد»). **Build once, share.** (Resolves restock
  open-Q5 and recount's shared-widget note together.) تعديل does not use it.

## 4. FormFooter — primaryTone + spinner-only busy  (same as Products `FormFooter`)
- **Purpose:** the sticky/sheet footer across every flow.
- **Anatomy / states:** full-width primary on the forms («زوّد المخزون» / «حفظ التعديلات» / «حفظ الجرد»);
  side-by-side `[إلغاء][…]` with **`primaryTone: AppTone.warning`** on the stop + large-delta confirm
  sheets (primary on the **right** in RTL). Busy = **`isLoading` spinner replaces the child, no label**
  (matches `custom_elevated_button.dart`); edit is dirty-gated (enabled only after a change).
- **Extends:** `core/widgets/form_footer.dart` — `primaryTone` already shipped by stop-sheet-B (reused,
  not new). No further kit change.
- **Used by:** restock, edit, recount (forms); stop + recount-large-delta confirm sheets.

## 5. SectionCard + in-card SectionHeader — seeded form body  (same as Products `SectionHeader` / new-product-B)
- **Purpose:** the shared form container; here seeded from a real `Product`.
- **Anatomy:** `SectionCard` stack with in-card `SectionHeader` labels. edit = two cards («الأساسيات» /
  «البيع والسعر»), literal new-product-B. restock = a read-only subject header card + one input card
  («الكمية اللي جت») + the `StockPreview` card. recount = count card («العدد الفعلي») + `StockPreview`.
- **Reused as-is:** `core/widgets/section_card.dart`, `section_header.dart`, with
  `custom_text_input.dart`, `custom_numeric_input.dart`, `app_autocomplete_field.dart`, `field_label.dart`,
  `money_text.dart` (the «ج.م» frame). Back button on the right (`AppScaffold` RTL).
- **Used by:** restock, edit, recount.

## 6. CustomSegmentedControl — locked (edit)  (extends Products `CustomSegmentedControl`)
- **Purpose:** show `saleMode` in تعديل as read-only (it is referenced by old sale lines).
- **Extends:** `core/widgets/custom_segmented_control.dart` — add an **`enabled` flag**
  (`onSegmentChanged` is currently required, `custom_segmented_control.dart:11`). One additive flag.
  `CustomTextInput` / `CustomNumericInput` already expose `enabled` + prefix/suffix, so `sizeMl`'s lock
  is free. Lock is captioned «مش بيتغير — مربوط بفواتير قديمة» (`lockedByHistory`); an `AppIcons.lock`
  padlock trail is the owner-gated alternative.
- **Used by:** edit-product (locked `saleMode`). Same widget carries products-A's filter and
  new-product-B's live `saleMode` — one segmented pattern across the group.

## 7. CalloutPanel — reactivate / negative-base  (same as kit `CalloutPanel`)
- **Purpose:** a top-of-form prompt. edit = `tone: warning` «المنتج ده موقوف» + «تفعيل المنتج»
  (reactivate-only; footer disabled so save and reactivate never compete). restock = negative-base
  «المخزون سالب — روح اعمل جرد الأول» offering جرد (never silently clears «راجع العدّ»; graft from C).
- **Reused as-is:** `core/widgets/callout_panel.dart` (products used it for the stopped-match callout).
- **Used by:** edit-product, restock.

## 8. Confirm AppBottomSheet + FormFooter(warning)  (same as Products §6 stop confirm)
- **Purpose:** single-action amber confirmation.
- **Anatomy:** `AppBottomSheet` (SheetHeader, 14px, `AppIcons.warning`, `AppTone.warning`) +
  `FormFooter(decorated:false, primaryTone: warning)`, primary on the right.
- **Variants:** stop (إيقاف, reused verbatim from stop-sheet-B); **recount large-delta caution**
  («الفرق كبير شوية» / «راجع تاني» · «احفظ الجرد») shown **over** the /recount form via
  `showAppBottomSheet` — cancel closes the sheet, typed counts survive (03b→03c precedent).
- **Used by:** actions-sheet إيقاف row, recount large-delta.

## 9. AppIcons entries  (extends `lib/app/theme/app_icons.dart`, Lucide only)
- **Add:** `packagePlus` (`package-plus`, توريد), `clipboardList` (`clipboard-list`, جرد),
  `ban` (إيقاف), `arrowDown` (StockPreview). Owner-gated: `lock` (padlock lock affordance).
  (`edit`/`pencil` already present; `ellipsis-vertical` shipped with Products.)

---

## Additive data / state layer (named like the entries above)
- **`ProductsRepository.getById(int)`** — new by-id read, **build once**, shared by restock + edit +
  recount. **`.restock(...)`** (bumps stock, replaces `cost` with the latest price) and
  **`.setStock(id, StockLevel)`** (recount) writes, via `guard()`. **`.reactivate(id)` already exists**
  (`products_repository.dart:25`), reused by edit.
- **`FieldError.addedRequired`** — توريد needs total added > 0 (enum has only
  `required`/`invalidNumber`/`barcodeTaken`). `recount` drops `negativeCount` as unreachable
  (`DigitsInputFormatter` `^\d*$` rejects a typed `-`); validation is `fieldRequired`.
- **Barcode uniqueness in edit** excludes the product's own code (seed the `_barcodes` set minus this id).

## New Cubits / routes
- `product-actions-sheet` — **no cubit, no route** (`showAppBottomSheet`, stateless; pass `Product`).
- `/restock` (int `id` in `extra`) + **`RestockCubit.load(id)`** → `loading | notFound | editing | negativeBase | saving`.
- `/edit-product` (int `id` or `Product` in `extra`) + **`EditProductCubit`** → `loading | editing` (dirty-gated; stopped→reactivate).
- `/recount` (int `id` in `extra`) + **`RecountCubit.load(id)`** → `loading | notFound | editing | confirmLargeDelta | saving`.
- All three are `MaterialPage` with `redirect → products tab` on a missing `extra` (like `/invoice`),
  `getById → null` drawing `CustomErrorView(productNotFound)` (C3). Entry: actions-sheet rows push all
  three; Home «قرب يخلص» pushes `/restock` by path (`getById`); negative StockPill pushes `/recount`.

## Reused unchanged (from Products + kit)
`app_scaffold.dart`, `app_bottom_sheet.dart`, `app_list_tile.dart`, `custom_error_view.dart`,
`custom_snackbar.dart` (solid `CustomSnackBar`, success/error), `custom_icon_button.dart` (barcode scan
in edit), `money_text.dart`, `app_tone.dart`; `features/products/view/widgets/product_text.dart`
(`sizedTitle` / `stockLine` / `priceLine` / `countsBottles`), `stop_product_sheet.dart`. No `--p-*`
proposals in any winner — brand `--c-*` tokens only.
