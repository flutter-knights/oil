# Shared components — oil (single source of truth)

Consolidated across **all seven feature groups** — **products, sales, debts, home, settings-hub**, plus the two
second-wave groups **inventory-maintenance** (products/product-actions-sheet · restock · edit-product · recount)
and **corrections** (sales/void-sale · debts/void-payment · debts/choose-invoice) — from `*/_components.md`,
`_groups/*/_components.md`, each `*/*/decision.md` Flutter mapping, and `tokens.md`. **27 surfaces.** Later
groups record reuse ("same as products §N") and amendments against earlier ones; this file keeps the **latest
ruling** and lists each component once. Skills applied: `design:design-system`, `design:design-handoff`.

Brand fixed, **light theme only** (no dark variant anywhere — the new groups' "overrides any dark mock fill"
notes mean the kit forces its own light fills). Every colour resolves to a code `--c-*` variable
(`_shared/template.html`, mirror of `lib/app/theme/`); **no `--p-*` proposal is used by any winner** — all **27**
decisions report `proposals_used: []` and **no** `variant-*.html` references a `--p-` var. Kit paths under
`/Users/sameh/Documents/flutter_projects/oil-design-audit/lib`; the new groups' **models/ARB/`product_text`**
read read-only from current main `/Users/sameh/Documents/flutter_projects/oil/lib` (the `$DA/../../lib` copy is
the stale pre-#26 baseline — `usedOil`/`barcode` live only in current main). "Used by" lists the real surface ids.

## Build-priority index

Order = build order: primitives → list/tile/form kits → shells & sheets → feedback states → feature-specific.
`replaces` = the real kit file touched (or `new:` / `reuse` / `compose`). The second-wave groups add **no new
structural kit** — two feature-local compositions (`ProductActionsSheet`, `StockPreview`), a danger/reverse re-use
of shipped sheets, and a handful of additive flags.

| # | component | kind | replaces | used-by | effort |
|---|---|---|---|---|---|
| P1 | MoneyText | primitive | `core/widgets/money_text.dart` (reuse) | 17 | S |
| P2 | CustomBadge | primitive | `core/widgets/custom_badge.dart` (extend) | 17 | S |
| P3 | StockPill | primitive | `core/widgets/custom_badge.dart` preset + `new: features/products/view/widgets/stock_pill.dart` wrapper | 9 | M |
| P4 | StatusRail | primitive | `new: core/widgets/status_rail.dart` (promote) | 4 | M |
| P5 | CustomSegmentedControl | primitive | `core/widgets/custom_segmented_control.dart` (extend: `enabled`) | 8 | S |
| P6 | QuantityStepper | primitive | `core/widgets/quantity_stepper.dart` (extend) | 2 | S |
| P7 | CustomElevatedButton | primitive | `core/widgets/custom_elevated_button.dart` (extend, app-wide) | 21 | M |
| P8 | CustomSnackBar | primitive | `core/widgets/custom_snackbar.dart` (extend: `showInfo` + `action`) | 8 | S |
| L1 | AppListTile | list/form | `core/widgets/app_list_tile.dart` (extend) | 10 | S |
| L2 | DividedList | list/form | `core/widgets/divided_list.dart` (extend) | 7 | S |
| L3 | SectionCard | list/form | `core/widgets/section_card.dart` (reuse) | 11 | S |
| L4 | SectionHeader | list/form | `core/widgets/section_header.dart` (extend) | 8 | S |
| L5 | CustomTextInput | list/form | `core/widgets/custom_text_input.dart` (extend) | 5 | S |
| L6 | CustomNumericInput | list/form | `core/widgets/custom_numeric_input.dart` (extend) | 7 | S |
| L7 | FormFooter | list/form | `core/widgets/form_footer.dart` (extend) | 18 | M |
| L8 | MetricTile | list/form | `core/widgets/metric_tile.dart` (extend; sales-only) | 2 | S |
| L9 | ChoiceChips | list/form | `core/widgets/choice_chips.dart` (extend) | 2 | S |
| L10 | SummaryRow | list/form | `core/widgets/summary_row.dart` (extend: danger after-balance) | 3 | S |
| L11 | AppSearchBar | list/form | `core/widgets/app_search_bar.dart` (extend) | 3 | S |
| L12 | AppAutocompleteField | list/form | `core/widgets/app_autocomplete_field.dart` (reuse) | 3 | S |
| L13 | CalloutPanel | list/form | `core/widgets/callout_panel.dart` (reuse) | 7 | S |
| L14 | FieldLabel | list/form | `core/widgets/field_label.dart` (reuse) | 4 | S |
| S1 | AppScaffold | shell | `core/widgets/app_scaffold.dart` (reuse) | 11 | S |
| S2 | AppBottomSheet (+SheetHeader) | shell | `core/widgets/app_bottom_sheet.dart` (extend) | 15 | S |
| S3 | CustomBottomNavBar | shell | `core/widgets/custom_bottom_nav_bar.dart` (reuse) | 5 | S |
| S4 | CustomIconButton | shell | `core/widgets/custom_icon_button.dart` (reuse) | 9 | S |
| F1 | CustomEmptyView | feedback | `core/widgets/custom_empty_view.dart` (reuse) | 5 | S |
| F2 | CustomErrorView | feedback | `core/widgets/custom_error_view.dart` (reuse) | 10 | S |
| F3 | ScrollableCenter | feedback | `core/widgets/scrollable_center.dart` (reuse) | 4 | S |
| F4 | Loading spinner (no skeleton) | feedback | kit `CircularProgressIndicator` (ruling) | 27 | S |
| X1 | _ProductRow | feature | rewrite `features/products/view/widgets/product_tile.dart` | 1 | M |
| X2 | _SaleLedgerRow | feature | rewrite `features/sales/view/widgets/sale_tile.dart` | 1 | M |
| X3 | SaleLineCard | feature | `features/sales/view/widgets/sale_line_card.dart` (retint) | 2 | S |
| X4 | _ShortageResultBand | feature | `new:` in `features/sales/view/widgets/stock_shortage_sheet.dart` | 1 | S |
| X5 | DebtLedgerRow | feature | replace `features/debts/view/widgets/debtor_tile.dart` | 1 | M |
| X6 | InvoiceLedgerRow | feature | `new: features/debts/view/widgets/invoice_ledger_row.dart` (replaces `deferred_invoice_card.dart`) | 2 | M |
| X7 | TotalHeroHeader | feature | compose (SectionCard + MoneyText) | 2 | S |
| X8 | CollectionSheet | feature | `features/debts/view/widgets/collection_sheet.dart` | 2 | S |
| X9 | PaymentAllocationPreview | feature | `features/debts/view/widgets/payment_allocation_preview.dart` (extend: reverse + directed) | 3 | S |
| X10 | MetricLedger | feature | compose; removes `MetricTile` from `features/home/view/home_view.dart` | 1 | S |
| X11 | _LowStockRow + AllClearRow | feature | replace `features/home/view/widgets/low_stock_card.dart` | 1 | M |
| X12 | HomeHeader + BackupStatusChip | feature | extend `features/home/view/widgets/{home_header,backup_status_chip}.dart` | 1 | S |
| X13 | PdfPreview chrome | feature | `features/sales/view/invoice/` (kit params only) | 1 | S |
| X14 | backup card | feature | rewrite `features/backup/view/widgets/backup_card.dart` | 1 | S |
| X15 | export card | feature | rewrite `features/export/view/widgets/export_card.dart` | 1 | S |
| X16 | ProductActionsSheet | feature | `new: features/products/view/widgets/product_actions_sheet.dart` | 4 | S |
| X17 | StockPreview | feature | `new: features/products/view/widgets/stock_preview.dart` | 3 | S |
| X18 | VoidConfirmSheet | feature | compose (AppBottomSheet + danger FormFooter) | 2 | M |
| X20 | ChooseInvoice (selectable row + directed split) | feature | extend `invoice_ledger_row.dart` + `CollectionCubit` | 1 | S |

Non-widget shared additions (not rows above): **AppIcons** entries `ellipsis-vertical`, `info` (shared),
`banknote`, `trash-2` (sales), `hand-coins` (debts); inventory-maintenance adds `package-plus` (توريد),
`clipboard-list` (جرد), `ban` (إيقاف), `arrow-down` (StockPreview), owner-gated `lock`; corrections adds
`rotate-ccw` (the unified void/undo glyph), `file-text` (افتح كشف الحساب), `circle` + `circle-check`
(choose-invoice selection) — `app/theme/app_icons.dart`, Lucide only; `backup`/`restore`/`warning`/`spreadsheet`
already exist. **`AppFormat.fileSize`** (bytes → «2.4 ميجا»). **Size-aware جركن↔عبوة** label switch on
`countsBottles` (`sizeMl ≤ 1000`) — `ProductText`/`SaleText` + ARB. New data/state layer (per group, details at
the foot): repository by-id read + `restock`/`setStock`/`voidSale`/`voidCollection`/directed `addCollection`
writes, five new Cubits + three `MaterialPage` routes, `VoidPreview` model, `Payment.source` field, `FieldError`
+ `Failure` additions.

## Token primer (names used below, all from `_shared/template.html`)

`--c-primary` `--c-primary-ink` `--c-primary-container` `--c-primary-050` `--c-on-primary` ·
`--c-surface` `--c-card` `--c-on-surface` `--c-on-surface-variant` `--c-outline` `--c-outline-variant` ·
`--c-danger-ink` `--c-danger-container` `--c-danger-border` `--c-danger-solid` ·
`--c-success-ink` `--c-success-container` · `--c-warning-ink` `--c-warning-container` `--c-warning-border` ·
`--c-info-ink`. On the grey page text uses the **700 inks**, never 600 fills. Dart `AppTone` maps:
`.color`→ink, `.container`+`.onContainer`→soft chip, `.solid`+`.onSolid`→solid fill. **`success.onContainer`
= grey950** (`app_tone.dart:39`), so a *filled* success badge inks grey950, not green700 (see P2).

---

# Primitives

## P1 — MoneyText (reuse)
- **Purpose:** every amount — number then «ج.م» at ~half size, SemiBold, Latin digits, thousands-grouped; a `-` stays left even in RTL. The one money contract across the app.
- **Anatomy:** non-wrapping `Row(mainAxisSize.min)`; size tiers `inline / sm / md / xxl` (one convention per screen). A 6–7-digit total needs a full-width row, not a half-width tile (X10, L8). Void deltas read «+{amount}» ltr-isolated.
- **Variants / tone:** neutral (default) · `tone: danger` (debt / over-balance / after-void balance) · the «خالصة» zero case is a success-text swap, not a red 0 (L10).
- **Tokens:** `--c-on-surface` (number) · `--c-on-surface-variant` («ج.م» suffix) · `--c-danger-ink` (danger tier) · `--c-success-ink` (zero → success text).
- **Replaces/extends:** `core/widgets/money_text.dart` — reuse as-is.
- **Used by:** products/products, products/new-product, products/product-actions-sheet, products/restock, products/edit-product, sales/sales, sales/new-sale, sales/sale-line-sheet, sales/stock-shortage-sheet, sales/invoice, sales/void-sale, debts/debts, debts/statement, debts/collection-sheet, debts/void-payment, debts/choose-invoice, home/home.

## P2 — CustomBadge (extend: outline variant + one-ink rule)
- **Purpose:** quiet state/mode chips that step back behind the row's loud signal.
- **Variants (two ship):** **(a) outline** — `1px --c-outline-variant`, no fill, `--c-on-surface-variant` text (mode chip «جركن بس»/«عبوة + لتر», threshold «الحد n», «بدون تليفون», StockPreview signed diff «زيادة {n}»/«أقل بـ {n}»); **(b) soft/container** — `tone.container` fill + **`tone.onContainer` ink** (payment كاش=info, آجل/آجل جزئي=warning, خالصة=success; «على الفاتورة»=info; «المختارة»=info; «هتتفتح تاني»=warning; «اختياري»=neutral; «وفّر»/«خصم»=success).
- **One ink rule (amendment, applies to debts):** every **filled** badge inks `tone.onContainer`. Because `success.onContainer` = **grey950**, the «خالصة»/«هتتقفل» filled badges ink **grey950, not green700** — debts §5/§13 corrected here. Green700 (`--c-success-ink`) stays only for *unfilled* success **text** (L10 «خالصة», statement «خالص الحساب»).
- **States:** single resting state; label is size-aware (جركن↔عبوة). The reverse-allocation «هتتفتح تاني» is the آجل **warning** fill (not success) — it re-opens, it doesn't close.
- **Tokens:** outline → `--c-outline-variant` + `--c-on-surface-variant`. Soft fill/ink per tone (info and neutral have no `*-container` of their own):

  | tone | fill | ink |
  |---|---|---|
  | info | `--c-primary-container` | `--c-info-ink` |
  | neutral | `--c-surface` | `--c-on-surface` (+ `--c-outline-variant` border) |
  | success | `--c-success-container` | `--c-on-surface` (grey950) |
  | warning | `--c-warning-container` | `--c-warning-ink` |
  | danger | `--c-danger-container` | `--c-danger-ink` |
- **Replaces/extends:** `core/widgets/custom_badge.dart` — add the **outline** variant; the soft variant ships. Also hosts the **StockPill preset** (P3) and the StockPreview outline diff badge.
- **Used by:** products/products (outline mode), products/product-actions-sheet (header mode chip), products/restock + products/recount (StockPreview diff), home/home (outline «الحد n»), debts/debts (outline «بدون تليفون»), debts/statement (soft «خالصة»), debts/collection-sheet (soft «هتتقفل»), debts/void-payment (warning «هتتفتح تاني»), debts/choose-invoice (info «المختارة»), sales/sales + sales/new-sale + sales/sale-line-sheet (soft payment / «وفّر»), sales/void-sale (soft sale-mode subject badge), settings/settings + settings/shop-sheet (soft), backup/backup-card (optional soft info).

## P3 — StockPill (custom_badge preset + feature-local wrapper)
- **Purpose:** the loudest stock signal on a row — the number is the hero; collapses the earlier drawings into one widget.
- **Resolution (inventory-maintenance C1, supersedes "new standalone widget"):** a shared **`custom_badge.dart` tone preset** (fill `--c-danger-container`, ink `--c-danger-ink`, number as hero) behind a thin **feature-local `StockPill` wrapper** (`features/products/view/widgets/stock_pill.dart`, born in the products-A `product_tile.dart` rewrite) that carries the stock copy and the size-aware unit. **Shipped presets only** — `low` / `negative` / `ok` (plain text, no pill); reject C's `large`/outlined-`ok`.
- **Variants / states:** `low` → soft `danger.container` fill + danger ink («قرب يخلص · جركنين»); `negative` → `solid` bool: **container** on products/sales, **solid** red on home («سالب 2 لتر · راجع العدّ»); `ok` → no pill. **Never amber — shortage = danger.** StockPill is **stock-only**: a void's *money* reversal never uses it (C7) — it drives only the per-line stock-restore list.
- **Tokens:** low → `--c-danger-container` + `--c-danger-ink` (red700) · negative-solid → `--c-danger-solid` (red600) + white (`danger.onSolid`).
- **Used by:** products/products, products/product-actions-sheet (header), products/restock + products/recount (StockPreview before/after pills), products/edit-product (read-only context row), sales/sale-line-sheet, sales/new-sale (`SaleLineCard`), sales/void-sale (per-line restore pills), home/home (`_LowStockRow`).

## P4 — StatusRail (new core; promote)
- **Purpose:** encode row health in colour before a word is read; quiet when nothing to flag.
- **Anatomy:** 4px full-height leading rail on `AppListTile`, built as a **`BorderDirectional` start border**.
- **States/tone:** flags the worst tier *present in that list* — products = `danger`, sales = `warning` (unpaid آجل), home = `danger` (negatives only), debts = a quiet grey rail (X5). Rail + badge may both carry the tone.
- **Tokens:** rail is a border/fill → 600 shade, not the 700 text ink: `--c-danger-solid` (red600, products/home) · `--c-warning-ink` (sales — amber700 is its ink and solid) · `--c-outline` (grey400, debts' quiet rail).
- **Replaces/extends:** **promote to `new: core/widgets/status_rail.dart`**. Debts' grey rail (X5) is this same widget with an explicit `--c-outline` override — **not** a second widget; never danger.
- **Used by:** products/products, sales/sales, home/home, debts/debts.

## P5 — CustomSegmentedControl (extend: `enabled` flag)
- **Purpose:** binary/n-ary scope, mode, sort or **read-only lock** toggle; the kit control is already min-48dp.
- **Anatomy:** inset-pill track, two+ segments, selected = `--c-primary` fill; labels may carry inline counts.
- **Delta (inventory-maintenance §6):** add an **`enabled` flag** (`onSegmentChanged` is required today, `custom_segmented_control.dart:11`) so edit-product can show `saleMode` **read-only** (locked, captioned «مش بيتغير — مربوط بفواتير قديمة»). One additive flag.
- **Binding differs per surface (same widget):** products/products = active/stopped **filter** (counts track the live query); debts/debts = **sort** (الأعلى مديونية / آخر دفعة); edit-product = **locked** saleMode; choose-invoice = «الأقدم الأول | اختار فاتورة» mode; others = plain mode/language toggles.
- **Tokens:** `--c-primary`, `--c-on-primary`, `--c-surface` (track), `--c-outline` (track boundary).
- **Replaces/extends:** `core/widgets/custom_segmented_control.dart`.
- **Used by:** products/products (filter), products/new-product (sale mode), products/edit-product (locked), sales/new-sale (كاش/آجل), sales/sale-line-sheet (جركن/لتر), debts/debts (sort), debts/choose-invoice (mode), settings/settings (language).

## P6 — QuantityStepper (extend: `size` + ≥48 hit area)
- **Purpose:** framed ± with the value between (threshold step; sale-line quantity).
- **Delta:** one additive **`size`** param (default 28) that **also drives a ≥48 hit area** regardless of visual size.
- **Tokens:** `--c-primary` (± glyphs), `--c-surface`.
- **Replaces/extends:** `core/widgets/quantity_stepper.dart`.
- **Used by:** sales/sale-line-sheet, settings/settings.

## P7 — CustomElevatedButton (extend, **app-wide**)
- **Purpose:** every action button (tonal, ghost, filled-danger, filled-primary).
- **Delta (additive, app-wide):** keep the text label in the **busy** state, move the spinner to the **leading/icon** slot, add **per-tone disabled** bg/fg and a **`tone.color` spinner** (a busy success stays green-tinted, a busy danger red-tinted). This re-skins the FormFooter save-busy look across every group — **re-confirm app-wide at handoff** (`_global-summary.md` conflict 1). **Note:** the 7 second-wave screens were drawn on the **pre-P7 kit** (their decisions ship "spinner-replaces-child", matching the current `custom_elevated_button.dart`); they inherit P7's busy look when it ships.
- **Tokens:** per-tone fills/inks; success spinner `--c-success-ink`; danger fill `--c-danger-solid` / white.
- **Replaces/extends:** `core/widgets/custom_elevated_button.dart`.
- **Used by:** every save/confirm footer — products (new-product, stop, product-actions-sheet→stop, restock, edit, recount), sales (new-sale, sale-line, shortage, expense, invoice, void-sale), debts (statement, collection, void-payment, choose-invoice), settings/shop-sheet, backup (backup-card, restore-confirm, found-copies), export/export-card.

## P8 — CustomSnackBar (extend: `showInfo` + **`action` slot**)
- **Purpose:** the result/feedback snackbar (solid success/error fills, kit-enforced).
- **Delta:** add `showInfo(tone: info, icon: AppIcons.info)`; **add an `action(label, onTap)` slot** + longer duration/offset. The action slot is **no longer deferred — void-sale requires it** (done → «اعمل فاتورة جديدة» → `/new-sale`); it also powers the optional stop/expense-delete undo (Q10) and void-payment's optional «سجّل دفعة تاني».
- **Tokens:** `--c-info-ink`, `--c-primary-container`; success/error fills from the kit.
- **Replaces/extends:** `core/widgets/custom_snackbar.dart`.
- **Used by:** products/restock + products/edit-product + products/recount (save result), settings/shop-sheet, backup/backup-copies-sheet (empty), sales/void-sale (done + action, error), debts/void-payment (done, error), debts/choose-invoice (saved, error).

---
# List / tile / form kits

## L1 — AppListTile (extend: `semanticLabel`)
- **Purpose:** the base ruled row — leading / title / subtitle / `meta` third line / badge / trailing / `onTap` / `showChevron` / `MergeSemantics` all exist.
- **Delta:** add **`semanticLabel`** applied with `ExcludeSemantics`. Title `maxLines:2` is hardcoded — dense feature rows (X1/X2/X5/X6) rewrite rather than reuse it. **No `selected:` param** — choose-invoice's selection is a `Semantics(selected:, inMutuallyExclusiveGroup:)` leading glyph, not a Material `Radio` (`groupValue` deprecated on 3.44.6).
- **Tokens:** `--c-on-surface` (title), `--c-on-surface-variant` (subtitle/meta), `--c-outline-variant` (rule).
- **Replaces/extends:** `core/widgets/app_list_tile.dart`.
- **Used by:** sales/sales, debts/debts, debts/statement, debts/collection-sheet, debts/void-payment (reverse rows), debts/choose-invoice (selectable rows), home/home, settings/settings, backup/backup-copies-sheet, products/product-actions-sheet (menu rows).

## L2 — DividedList (extend: borderless flag)
- **Purpose:** ruled group of rows.
- **Delta:** add a **borderless flag** so the list sits directly inside an `AppBottomSheet` (backup-copies); fallback `Column + Divider`.
- **Tokens:** `--c-outline-variant` (rules), `--c-card`.
- **Replaces/extends:** `core/widgets/divided_list.dart`.
- **Used by:** products/products, sales/sales, debts/debts, debts/statement, home/home, settings/settings, backup/backup-copies-sheet.

## L3 — SectionCard (reuse)
- **Purpose:** the card shape — `--c-card` fill + `1px --c-outline-variant`; wraps form groups, the metric ledger, the backup/export cards, and the new-product-B form bodies the maintenance screens compose (edit = «الأساسيات»/«البيع والسعر»; restock = subject header + input + StockPreview cards; recount = count + StockPreview cards).
- **Replaces/extends:** `core/widgets/section_card.dart` — reuse as-is.
- **Used by:** products/new-product, products/restock, products/edit-product, products/recount, sales/new-sale, debts/debts, debts/statement, home/home, settings/settings, backup/backup-card, export/export-card.

## L4 — SectionHeader (extend: trailing slot)
- **Purpose:** group label — valid **inside** a `SectionCard` (form groups) **or over** a list section.
- **Delta:** add an **optional trailing count-badge slot** (home's «قرب يخلص» + live count). Additive, backward-compatible (core vs feature-local = conflict 7; recommended core).
- **Tokens:** `--c-on-surface-variant`, `--c-outline-variant` (rule).
- **Replaces/extends:** `core/widgets/section_header.dart`.
- **Used by:** products/new-product, products/products, products/restock, products/edit-product, products/recount (in-card labels), debts/statement, home/home, export/export-card.

## L5 — CustomTextInput (extend: helper/error max-lines + autofocus)
- **Purpose:** text fields with a 2-line helper/error caption slot.
- **Delta:** `helperMaxLines: 2` / `errorMaxLines: 2` + **`autofocus`** (expense amount). `hint`/`minLines`/`maxLines`/`textInputAction`/`textDirection`/`enabled` already exist (phone/barcode field: `dir ltr`, ascii digits, `TextAlign.right` under RTL).
- **States:** default · focused · error (`--c-danger-ink` text, red600 border) · busy · **disabled** (locked `sizeMl` in edit, captioned «مش بيتغير — مربوط بفواتير قديمة»).
- **Tokens:** `--c-outline`, `--c-on-surface-variant`, `--c-danger-ink`.
- **Replaces/extends:** `core/widgets/custom_text_input.dart` (or `light_theme`'s `inputDecorationTheme`).
- **Used by:** products/new-product, products/edit-product, sales/new-sale, sales/expense-sheet, settings/shop-sheet.

## L6 — CustomNumericInput (extend: helper/autofocus)
- **Purpose:** piaster-safe number field (`allowDecimal`, suffix «ج.م»/«لتر», `errorText`).
- **Delta:** inherits L5's helper/autofocus; `enabled` already exists. **Cubit note:** `CollectionCubit.amountChanged` keeps the last-valid value/allocations and only sets `error` on over-balance (today it nulls them, hiding the preview); «كل المتبقي» fills the exact `remaining` (Q12b).
- **Tokens:** `--c-outline`, `--c-on-surface-variant`, `--c-danger-ink`.
- **Replaces/extends:** `core/widgets/custom_numeric_input.dart`.
- **Used by:** products/new-product, products/restock («الكمية اللي جت» + cost «سعر التوريد»), products/recount («العدد الفعلي»), sales/new-sale, sales/sale-line-sheet, sales/expense-sheet, debts/collection-sheet.

## L7 — FormFooter (extend: `primaryTone` + `secondaryTone` + optional `primaryLabel` + intrinsic-width secondary)
- **Purpose:** the sticky/sheet footer with an optional money anchor and toned/typed buttons.
- **Deltas (one file, additive):** **`primaryTone`** (`AppTone?`, default null) — stop/recount-large-delta `warning`, discard/delete/restore/**void** `danger`; **`secondaryTone` + intrinsic-width** danger-text secondary; **`primaryLabel` made optional** (or a disabled primary) for void-sale's **blocked lone-ghost** footer. `Row[Expanded(primary), Expanded(secondary)]` seats the primary at **start = right** in RTL.
- **Tone by action:** `warning` = reversible/caution confirm (stop, recount large-delta) + the «أضِف برضه» shortage; `danger` = irreversible (discard sale, delete expense, restore overwrite, **both voids** — primary «ألغِ الفاتورة» / «ألغِ التحصيل», ghost «سيبها»/«سيبه»); **default (no tone)** = pure-positive progress (payment «تأكيد الدفعة», saves «حفظ»/«زوّد المخزون»/«حفظ التعديلات»/«حفظ الجرد»).
- **States:** default · `isLoading` (busy via P7 — label kept, spinner in the leading slot once P7 ships; the second-wave footers were drawn spinner-replaces-child on the pre-P7 kit) · disabled (`onPrimary: null`; edit is dirty-gated).
- **Tokens:** primary/secondary via `CustomElevatedButton(tone:)`.
- **Replaces/extends:** `core/widgets/form_footer.dart`.
- **Used by:** products/new-product, products/stop-product-sheet, products/restock, products/edit-product, products/recount (+large-delta confirm), sales/new-sale, sales/sale-line-sheet, sales/stock-shortage-sheet, sales/expense-sheet, sales/invoice, sales/void-sale, debts/statement, debts/collection-sheet, debts/void-payment, debts/choose-invoice, settings/shop-sheet, backup/restore-confirm-sheet, backup/found-copies-sheet.

## L8 — MetricTile (extend: FittedBox flag + label size; **sales-only**)
- **Purpose:** dominant/quiet day metrics.
- **Delta:** param-guard the value `FittedBox(scaleDown)` behind a flag so the dominant value **grows** at 1.3×; raise the label 11px→12px.
- **Blast radius (amendment):** post-redesign **home and debts drop `MetricTile`** (home → X10; debts → X6/X7). Only **sales** keeps it. **Re-audit sales' bordered «مصروفات» total at 1.3×** (same non-wrapping-money shape home proved overflows).
- **States:** `large` (dominant, untinted) · `bordered` (quiet count/total, neutral).
- **Tokens:** `--c-on-surface` (value), `--c-on-surface-variant` (label), `--c-outline-variant` (border).
- **Replaces/extends:** `core/widgets/metric_tile.dart`.
- **Used by:** sales/sales (3), sales/stock-shortage-sheet (2 bordered).

## L9 — ChoiceChips (extend: widget label)
- **Purpose:** «كل المتبقي» · 500 · 1,000 money presets, each carrying the «ج.م» frame.
- **Delta:** accept a **widget** label (today `List<(T,String)>`) so a chip can hold `MoneyText`.
- **States:** resting · selected (`--c-primary`) · dimmed while busy.
- **Tokens:** `--c-primary` (selected), `--c-outline-variant`.
- **Replaces/extends:** `core/widgets/choice_chips.dart`.
- **Used by:** debts/collection-sheet, debts/choose-invoice (same collection-sheet host).

## L10 — SummaryRow (extend: trailing-override slot + danger after-balance)
- **Purpose:** label + trailing amount (e.g. «المتبقي عليه بعد الدفعة»).
- **Delta:** optional amount / trailing-override slot so a zero shows success **text** «خالصة»; **danger tone variant** for the after-void balance «المتبقي عليه بعد الإلغاء» (`owesAfterVoid`) — the loudest number in both void sheets (C7 promotes it; void-sale drops its own `voidSaleBalance*` keys and the StockPill-pair money flip).
- **States:** positive (danger `MoneyText`) · zero (success-text «خالصة», `--c-success-ink`, unfilled) · after-void (danger container, full-width).
- **Tokens:** `--c-danger-ink`, `--c-success-ink`.
- **Replaces/extends:** `core/widgets/summary_row.dart`.
- **Used by:** debts/collection-sheet, sales/void-sale, debts/void-payment.

## L11 — AppSearchBar (extend)
- **Purpose:** the dense-ledger search field; sits **above** the segmented control on both ledger tabs.
- **Delta:** handoff fix only — clear target 32px→48px (WCAG 2.5.5).
- **Replaces/extends:** `core/widgets/app_search_bar.dart`.
- **Used by:** products/products, sales/sales, debts/debts.

## L12 — AppAutocompleteField (reuse)
- **Purpose:** brand picker (new-product, edit-product), customer/product picker (new-sale). Enter picks an exact barcode match where barcodes apply.
- **Replaces/extends:** `core/widgets/app_autocomplete_field.dart` — reuse as-is.
- **Used by:** products/new-product, products/edit-product, sales/new-sale.

## L13 — CalloutPanel (reuse)
- **Purpose:** an escalated inline consequence line — glyph + SemiBold, **never colour-only** (WCAG 1.4.1).
- **Variants/tone:** `warning` (stopped-product match, new-sale آجل, **edit reactivate** «المنتج ده موقوف»→«تفعيل المنتج», **restock negative-base** «المخزون سالب — روح اعمل جرد الأول»→جرد, **void-sale blocked** «الفاتورة دي عليها تحصيل»→«افتح كشف الحساب»); `danger` (overwrite/data-loss above a footer).
- **Glyph (amendment, supersedes "triangle = data-loss only"):** the shipped `stop_product_sheet` uses `AppIcons.warning` (triangle) and both second-wave groups reuse it for **warning confirms and warning callouts**, so the triangle is the **caution** glyph (warning headers + both warning callouts above) and it still heads the danger data-loss callout. `info` stays the quiet consequence glyph (new-sale آجل, info pickers). The two warning callouts (restock negative-base, void-sale blocked) carry the **same** triangle.
- **Tokens:** warning → `--c-warning-container` + `--c-warning-ink`; danger → `--c-danger-container` + `--c-danger-ink`.
- **Replaces/extends:** `core/widgets/callout_panel.dart` — reuse as-is (caller passes icon + action).
- **Used by:** products/new-product, products/edit-product, products/restock, sales/new-sale, sales/void-sale (blocked), backup/found-copies-sheet, backup/restore-confirm-sheet.

## L14 — FieldLabel (reuse)
- **Purpose:** field label with required `*` (`--c-danger-ink`) / «اختياري» neutral soft badge.
- **Replaces/extends:** `core/widgets/field_label.dart` — reuse as-is.
- **Used by:** products/new-product, products/edit-product, products/restock, settings/shop-sheet.

---
# Shells & sheets

## S1 — AppScaffold (reuse)
- **Purpose:** the screen shell — grey app bar, optional single app-bar action, **back = `chevron-right` on the right** in RTL.
- **Usage differs:** products/sales carry an app-bar CTA; debts/settings carry **none**. **No FAB anywhere.** The maintenance forms (restock/edit/recount) are `AppScaffold` full screens, back on the right. **Invoice (08) gains an app-bar trailing ⋮** → destructive «إلغاء الفاتورة» (void entry), because the footer is full (WhatsApp + Share) — see X13/X18.
- **Replaces/extends:** `core/widgets/app_scaffold.dart` — reuse as-is.
- **Used by:** products/products, products/new-product, products/restock, products/edit-product, products/recount, sales/sales, sales/new-sale, sales/invoice, debts/debts, debts/statement, settings/settings.

## S2 — AppBottomSheet (+ SheetHeader + SheetDragHandle) (extend)
- **Purpose:** the form-in-a-sheet / picker / confirm / action-menu archetype — 14px radius, drag handle, SheetHeader.
- **Header tone names the verb and escalates:** neutral (shop, line, expense edit) · `info` picker (backup-copies, found-copies) · `warning` confirm (product **stop**, **recount large-delta** — `AppIcons.warning` triangle + `AppTone.warning`, primary on the right) · `danger` confirm (restore overwrite, expense delete, shortage, **both voids**). **Void headers = `rotate-ccw`** on **every** void state (corrections C5 unifies the mixed trash-2/alert-triangle); `trash-2` is retired to the expense **record delete** only. The debts row ⋮ action-menu **pops before** opening the collection sheet so the two never stack.
- **Kinds:** confirm (pop true/false) · input form · picker list · **action menu** (debts row ⋮; **product row ⋮ → `ProductActionsSheet`** X16; 02 row ⋮ → «فتح الفاتورة · إلغاء الفاتورة»; 07 collection row ⋮ → «إلغاء التحصيل»).
- **States:** resting · `isBusy` (footer spinner, no dismiss) · blocked (void-sale lone-ghost). Fix: empty/close-X padding → logical insets for RTL.
- **Tokens:** `--c-card`, scrim = `--c-on-surface` + opacity, per-tone header.
- **Replaces/extends:** `core/widgets/app_bottom_sheet.dart` (SheetHeader via that file) — logical-insets RTL fix.
- **Used by:** products/product-actions-sheet, products/stop-product-sheet, products/recount (large-delta over the form), sales/sale-line-sheet, sales/stock-shortage-sheet, sales/expense-sheet, sales/void-sale, debts/debts (row menu), debts/collection-sheet, debts/void-payment, debts/choose-invoice (host), settings/shop-sheet, backup/backup-copies-sheet, backup/restore-confirm-sheet, backup/found-copies-sheet.

## S3 — CustomBottomNavBar (reuse)
- **Purpose:** the 5-tab shell (home · sales · products · debts · settings).
- **Replaces/extends:** `core/widgets/custom_bottom_nav_bar.dart` + `app/widgets/main_nav_scaffold.dart` — reuse as-is.
- **Used by:** home/home, sales/sales, products/products, debts/debts, settings/settings.

## S4 — CustomIconButton (reuse)
- **Purpose:** app-bar and row icon actions (⋮ menu, call, back, search clear, barcode scan), min-48dp.
- **Trailing rule (global #6, settled):** **chevron = navigates**, **⋮ = opens an action sheet**. When a row both navigates and has row-actions, **⋮ takes the trailing slot, the chevron is suppressed, and the whole-row tap still navigates** (debts/debts → statement; 02 sales row → invoice). A product row has no body destination, so its ⋮ (→ `ProductActionsSheet`) and long-press are the only triggers (inventory-maintenance C4). A destructive action is **never** a bare chevron row.
- **Tokens:** `--c-primary` / `--c-on-surface-variant` (icon), tinted circle where used.
- **Replaces/extends:** `core/widgets/custom_icon_button.dart` — reuse as-is.
- **Used by:** products/products, products/product-actions-sheet (host ⋮ + long-press), sales/sales (row ⋮), sales/invoice (app-bar ⋮ → void), debts/debts, debts/statement (collection row ⋮ → void), settings/settings, backup/backup-copies-sheet, home/home.

---

# Feedback states

## F1 — CustomEmptyView (reuse)
- **Purpose:** warm, action-pointing empty («كله متحصّل…» / fresh shop → `/new-product`).
- **Replaces/extends:** `core/widgets/custom_empty_view.dart`.
- **Used by:** products/products, sales/sales, debts/debts, home/home, settings/settings. (The voids and the maintenance screens have **no** empty state — each always has a subject; backup-copies' empty is a snackbar.)

## F2 — CustomErrorView (reuse)
- **Purpose:** error + retry; also the **not-found** state for the maintenance routes — a deleted id (`getById → null`) draws `CustomErrorView(productNotFound)`; a malformed `extra` is a silent router `redirect → products tab` (inventory-maintenance C3). Drawn **outside** a `Loaded` switch where a sibling action must stay reachable (settings).
- **Replaces/extends:** `core/widgets/custom_error_view.dart`.
- **Used by:** products/products, products/restock, products/edit-product, products/recount, sales/sales, debts/debts, debts/statement, home/home, settings/settings, sales/invoice.

## F3 — ScrollableCenter (reuse)
- **Purpose:** centres empty/error for pull-to-retry on a scroll view.
- **Replaces/extends:** `core/widgets/scrollable_center.dart`.
- **Used by:** debts/statement, home/home, settings/settings, sales/invoice.

## F4 — Loading spinner, no skeleton (ruling)
- **Ruling:** loading is the kit `CircularProgressIndicator` everywhere; **no skeleton** (no-over-engineering, cross-screen consistency). The maintenance routes show it while the by-id read runs; a void sheet shows it over the preview read; op failure = `CustomSnackBar.showError`, the sheet/form kept, nothing written (atomic).
- **Used by:** all 27 surfaces.

---
# Feature-specific

Dense rows that can't reuse `AppListTile` directly (its title `maxLines:2`) mirror the one `_ProductRow`
anatomy (rail + loud figure + quiet meta + trailing). The second-wave compositions (X16–X20) add no structural
kit — they host on the shipped rows/sheets.

## X1 — _ProductRow (rewrite `product_tile.dart`)
- Dense two-line row: 4px `StatusRail` (danger) · title (bidi-isolated) + identity subtitle when custom-named · line 2 = outline mode `CustomBadge` + `StockPill` + `MoneyText` · trailing ⋮. **Amendment (inventory-maintenance):** the ⋮ (and **long-press**) now open **`ProductActionsSheet`** (X16), not Stop directly; a **negative `StockPill` taps straight to `/recount`** (bypasses the menu). `ProductsCubit` gains the active/stopped filter. **Used by:** products/products.

## X2 — _SaleLedgerRow (rewrite `sale_tile.dart`)
- `StatusRail` (warning on آجل) · soft payment `CustomBadge` · trailing `MoneyText` anchor · bidi-isolated plate · chevron (→ invoice). **Amendment (corrections C2):** an optional **trailing ⋮ → menu** «فتح الفاتورة · إلغاء الفاتورة» (chevron suppressed, row-tap still → invoice), mirroring the expense-row ⋮. **Used by:** sales/sales.

## X3 — SaleLineCard (retint `sale_line_card.dart`)
- Retint **white** + `--c-outline-variant`; over-sell shows compact `StockPill` + `shortageNote`. **Used by:** sales/new-sale, sales/sale-line-sheet.

## X4 — _ShortageResultBand (new, in `stock_shortage_sheet.dart`)
- Full-width `danger.container` hero: «بعد البيع» + `stockNegativeLitres` (TS.bold22, danger ink) + `stockRecount`. **No FittedBox** → grows at 1.3×. **Used by:** sales/stock-shortage-sheet.

## X5 — DebtLedgerRow (replace `debtor_tile.dart`)
- Dense debtor row: a quiet **grey** 4px rail (`StatusRail` + explicit `--c-outline` override, P4) drawn **only** when `payments.isEmpty` · name + `MoneyText` md danger · grouped phone + «آخر دفعة {day}» / «لسه مفيش دفعات» + outline «بدون تليفون» · trailing ⋮ (row menu). Whole-row tap → statement. **Used by:** debts/debts.

## X6 — InvoiceLedgerRow (new: `invoice_ledger_row.dart`, replaces `deferred_invoice_card.dart`)
- Collapses the 3-tile open-invoice card to one ruled line: «فاتورة {number}» · meta «{date} · {plate} · دفع {paid} من {total}» · trailing `MoneyText` remaining + thin `%` track · drill chevron. States: part-paid (% track) · 0%-paid (track greyed) · paid-off → success «خالصة» (grey950-ink, per P2) + no track. **Selectable mode (corrections §7, X20):** a selection **leading** (`circle`/`circle-check` + `Semantics(selected:, inMutuallyExclusiveGroup:)`), `showChevron:false`, selected in place — **not** a Material `Radio`. **Used by:** debts/statement (drill), debts/choose-invoice (selectable).

## X7 — TotalHeroHeader (compose SectionCard + MoneyText)
- Leads both debt lists with the owed amount: label + `MoneyText` **xxl** danger · subordinate count. Zero-owed on the **statement** → success-**text** «خالص الحساب». On the **tab**, `watchDebtors` is `remaining>0` only, so zero means empty → F1 renders. **Used by:** debts/debts, debts/statement.

## X8 — CollectionSheet (`collection_sheet.dart`)
- `AppBottomSheet` (title «تسجيل دفعة», `hand-coins`) → `CustomNumericInput` + `ChoiceChips` + `PaymentAllocationPreview` + `SummaryRow` + `FormFooter` (default primary «تأكيد الدفعة»). States: populated · busy · over-balance (live error, preview kept) · settled. **Amendment (corrections §10):** the **same sheet hosts choose-invoice** (X20) as an additive edit — a `CustomSegmentedControl` + selectable rows; `allocate()` unchanged. **Used by:** debts/collection-sheet, debts/choose-invoice.

## X9 — PaymentAllocationPreview (extend `payment_allocation_preview.dart`: reverse + directed modes)
- **Forward (collection):** oldest-first split, header «التوزيع · الأقدم أولاً», rows = trailing `MoneyText` sm + success «هتتقفل» (grey950-ink) / «يفضل {amount}». Delta: 1px border + money frame.
- **Directed (choose-invoice, X20):** reordered chosen-first before `allocate()`, header «التوزيع · من الفاتورة المختارة», a «المختارة» badge on the chosen row. **No** new flag — reordered input.
- **Reverse (void-payment):** a **mode flag** runs the rows backward, header «الفواتير اللي كان عليها التحصيل ده», trailing «+{amount}» `MoneyText` + `paidOff` → warning `CustomBadge` «هتتفتح تاني» / still-open → neutral «يبقى عليها {amount} ج.م». Tokens: `--c-warning-container`/`--c-warning-ink` (re-open), `--c-on-surface-variant` (grows-only).
- **Used by:** debts/collection-sheet (forward), debts/choose-invoice (directed), debts/void-payment (reverse).

## X10 — MetricLedger (compose; removes home's `MetricTile`)
- The day's two figures as full-width ruled `DividedList` rows. Debt row (leading `AppIcons.debts`, «إجمالي الديون», trailing `MoneyText` md danger, → debtsPath, chevron) + customers row (`AppIcons.customers`, «العملاء», grouped count, no tap). Zero-debt → «مفيش ديون» quiet. **Used by:** home/home.

## X11 — _LowStockRow + AllClearRow (replace `low_stock_card.dart`)
- `_LowStockRow`: `AppListTile` + `StockPill` (soft low / **solid** negative) + outline «الحد {n}» badge + danger `StatusRail` on negatives only. **Amendment (inventory-maintenance C4/§6):** the «قرب يخلص» item now **taps to `/restock`** (by path, `getById`) — the old "routes nowhere" is stale. Negatives first. `AllClearRow`: **composes `SectionCard` (L3)** — white card + `--c-outline-variant` border, never a green tint — «كله تمام» / «مفيش حاجة قربت تخلص». **Used by:** home/home.

## X12 — HomeHeader + BackupStatusChip (extend)
- `HomeHeader`: blue hero (`--c-primary`), re-flow the `Wrap`. `BackupStatusChip`: **white/surface fill**; pending-stale = `--c-warning-ink`, gated `linked && pending && lastBackupAt < today`. Home-only. **Used by:** home/home.

## X13 — PdfPreview chrome (invoice, kit params only)
- `AppScaffold` (back right) + `printing` `PdfPreview` (square frame, `--c-outline-variant` border, labelled loading, `onError`→`CustomErrorView`) + pinned caption «التكلفة والربح مش بيظهروا على الفاتورة» + `FormFooter` (**Share primary** — the shop has no printer; Q0). **Amendment (corrections C1):** the **void** entry is an **app-bar trailing ⋮ / destructive action**, not a footer button (the footer is WhatsApp + Share on current main). 08 is the canonical void entry. **Used by:** sales/invoice.

## X14 — backup card (rewrite `backup_card.dart`)
- Pending caveat «في تغييرات لسه ما اتنسختش» **first**; «آخر نسخة: …» demoted; caveat ink follows the staleness gate (info same-day → `--c-warning-ink` once stale); leading icon tinted with the status `lineColor`; linked vs unlinked differ (first «نسخ دلوقتي» relabels «اربط Google Drive», no account UI). **Used by:** backup/backup-card.

## X15 — export card (rewrite `export_card.dart`)
- Two scope groups under the caption: «النهارده» + «الشهر ده», each a `LayoutBuilder → Wrap`. No period picker. **Used by:** export/export-card.

## X16 — ProductActionsSheet (new feature-local: `product_actions_sheet.dart`)
- **Purpose:** replace the direct-to-Stop ⋮ with the four-row menu **تعديل · توريد · جرد · إيقاف** that routes into the maintenance flows (closes products open-Q #7 — the kebab earns itself).
- **Anatomy:** `AppBottomSheet` shell → `Column`: a plain-`Column` header (`ProductText.sizedTitle`, bidi-isolated + line-2 [StockPill when negative, else quiet `stockLine`] · `ProductText.priceLine`) — **not** `SheetHeader` (String-only subtitle) — then rows as `AppListTile(leading: tile(icon), title, subtitle: hint, showChevron:false, onTap)`. Each row pops then `context.push`es its flow; the menu **writes nothing** (no cubit, stateless — pass the `Product` in).
- **States:** active-stocked = four rows; **used-oil = تعديل · إيقاف only** (توريد/جرد hidden); **negative** = header StockPill `negative` + the جرد row pulled with a **primary-blue** leading tile + negative hint. Default leading tiles **neutral grey** so only the جرد primary-pull and the amber إيقاف (`AppTone.warning`, `ban`) carry colour.
- **Triggers:** the row's ⋮ **and** long-press (one menu, two triggers). Row-body tap unchanged.
- **Icons:** `edit`/`pencil`, `package-plus`, `clipboard-list`, `ban`.
- **Used by:** the entry for all four inventory-maintenance surfaces (products/product-actions-sheet, products/restock, products/edit-product, products/recount).

## X17 — StockPreview (new feature-local: `stock_preview.dart`)
- **Purpose:** show the stock change a توريد/جرد (and the void-sale per-line restore) will make, live.
- **Anatomy:** a `SectionCard` holding `StockPill(before)` → **`AppIcons.arrowDown`** (stacked, not a horizontal chevron — scale-safe at 1.3×, both pills full width) → `StockPill(after)` whose tone **recomputes live** as the owner types (danger→quiet the moment a negative clears) + an **outline** `CustomBadge` signed diff «زيادة {n}» / «أقل بـ {n}» (never «نقص»/«سالب»).
- **States:** `ok→ok`, `low/negative→ok` (tone flips), `→negative` (stays danger, pairs with restock's negative-base `CalloutPanel`). No-change on recount hides the diff and disables save.
- **Stock-only:** a void's *money* reversal is the danger `SummaryRow` (L10), never a StockPill (C7); in void-sale this widget covers only the per-line restore list.
- **Tokens:** StockPill tokens (P3); `--c-outline-variant` / `--c-on-surface-variant` (outline diff).
- **Used by:** products/restock («بعد التوريد»), products/recount («بعد الجرد»), sales/void-sale (gated per-line restore). **Build once, share.** (تعديل does **not** use it — it never writes stock; it shows a read-only `stockLine` row.)

## X18 — VoidConfirmSheet (compose: AppBottomSheet + danger FormFooter)
- **Purpose:** the single-action destructive confirmation for a ledger reversal — the shipped confirm shell (products §6 / inventory-maintenance §8) **run danger**, not amber.
- **Anatomy:** `AppBottomSheet` (SheetDragHandle, 14px) + `SheetHeader` (danger tile `--c-danger-container`/`--c-danger-ink`, glyph **rotate-ccw**, title + subject subtitle) + body + `FormFooter(primaryTone: AppTone.danger, [ghost][primary])` — primary on the **right** in RTL. void-sale body = the subject row + reversal detail (prose baseline `voidSaleBody*`, or the gated StockPreview per-line restore X17) + danger `SummaryRow`; void-payment body = the reverse-allocation list (X9 reverse mode) + danger `SummaryRow`.
- **States:** confirm / inProgress (`isLoading` spinner, both disabled, scrim, no dismiss) / **blocked** (void-sale only — warning `CalloutPanel` «الفاتورة دي عليها تحصيل»→«افتح كشف الحساب» + a **lone ghost** footer via optional `primaryLabel`) / done (pop to the caller + snackbar + optional «اعمل فاتورة جديدة» action) / error (sheet kept, snackbar, atomic — nothing written).
- **Tone note:** the sheet **header** stays danger; only the "go undo the collection first" **callout** is warning amber (corrections C10) — same shape/tone as restock's negative-base callout.
- **Reuses:** `app_bottom_sheet.dart`, `form_footer.dart` (danger via `primaryTone`), `summary_row.dart` (danger), `callout_panel.dart`, `custom_snackbar.dart` (action). **Done-nav:** **pop to the caller** (02 / 07 / post-save 03) — never a hard-jump to 02 (corrections C4).
- **Used by:** sales/void-sale, debts/void-payment.

## X20 — ChooseInvoice (extend `invoice_ledger_row.dart` + `CollectionCubit`)
- **Purpose:** direct a collection to a chosen open invoice instead of `allocate()`'s oldest-first.
- **Anatomy:** a **literal additive edit to collection-sheet-B (X8)** — a `CustomSegmentedControl` «الأقدم الأول | اختار فاتورة» (P5) over **selectable `InvoiceLedgerRow`s** (X6, `circle`/`circle-check` + `Semantics(selected:, inMutuallyExclusiveGroup:)` leading — never a Material `Radio`) in statement oldest-first order + the directed `PaymentAllocationPreview` (X9). `allocate()` and both tables **unchanged**; the «خالصة» after-row stays above the pinned footer at 1.3×.
- **States:** unselected / selected / **single-open** (`open.length == 1` → chooser hidden entirely) / stale-pick (a chosen invoice another collection closed → **amber `CalloutPanel`** «الفاتورة اللي اخترتها اتقفلت دلوقتي», `InvoiceClosedFailure`, not `genericError`).
- **Cubit:** `CollectionCubit` extended (no new Cubit) — a chosen `saleId?` (null = oldest-first) + `invoiceChosen(int id)` + the mode toggle; getter `allocate(value, saleId == null ? open : [chosen, ...rest])`.
- **Used by:** debts/choose-invoice.

---

## New data / state layer (named like the entries above)

**Repository / data-source (all via `guard()`):**
- `ProductsRepository.getById(int)` — new by-id read, **build once**, shared by restock + edit + recount. `.restock(...)` (bumps stock, **replaces `cost`** with the latest price — locked decision #5, no weighted average) and `.setStock(id, StockLevel)` (recount) writes. `.reactivate(id)` **already exists** (`products_repository.dart:25`), reused by edit.
- `SalesLocalDataSource.voidPreview(int saleId) → VoidPreview` — one join `payment_allocations → payments` over the shared tables (sales never imports debts): `{collectedAmount, atSaleAmount, customerId, takesStock}` + gated per-line `{productId, usedOil, qty, countsBottles, currentSealedQty, currentLooseMl}` + `customerRemaining`. `SalesRepository.voidPreview` wraps it.
- `SalesLocalDataSource.voidSale(int id)` — one `db.transaction`: re-check the collection block **inside** the txn, restore stock per non-usedOil line, delete the `source:'sale'` payment + allocation, delete `sale_lines`, delete (or flag) the `sales` row. `SalesRepository.voidSale(id)` wraps it.
- `DebtsLocalDataSource.voidCollection(int paymentId) → Future<List<int>>` (re-opened saleIds) — one `db.transaction`: delete `paymentAllocations where paymentId`, then `payments where id` (FK order); mirror of `addCollection`. `DebtsRepository.voidCollection` wraps it.
- `DebtsLocalDataSource.addCollection(int customerId, Money amount, {int? saleId})` — inside the existing txn, re-read open, reorder chosen-first, run `allocate()`; same two tables, schema untouched.

**Cubits / routes (`MaterialPage`, all with `redirect → products tab` on a missing `extra`):**
- `/restock` (int `id`) + `RestockCubit.load(id)` → `loading | notFound | editing | negativeBase | saving`.
- `/edit-product` (int `id` in `extra` — standardize on id, not a passed `Product`) + `EditProductCubit` → `loading | editing | notFound` (dirty-gated; stopped → reactivate).
- `/recount` (int `id`) + `RecountCubit.load(id)` → `loading | notFound | editing | confirmLargeDelta | saving`.
- `product-actions-sheet` — **no cubit, no route** (`showAppBottomSheet`, stateless).
- `VoidSaleCubit(SalesRepository)` (factory) → `loading(preview) | confirm | blocked | inProgress | done | error`; nav/snackbars in the view `BlocListener`.
- `VoidCollectionCubit(DebtsRepository)` (factory, mirrors `CollectionCubit`) → `confirm | inProgress | error`; host `StatementCubit.watchStatement` re-emits.
- `CollectionCubit` **extended** for choose-invoice (chosen `saleId?` + `invoiceChosen` + mode) — no new Cubit.

**Models / enums / failures:**
- `VoidPreview` (`features/sales/model/`), plain `Equatable`, no JSON.
- `Payment.source` (`'sale'|'collection'`) mapped from the existing `payments.source` column (`payments_table.dart:12`) in `_Ledger.statement()` — **void-payment owns the model addition** (column ships already); choose-invoice consumes it (hides void on `source:'sale'` rows).
- `FieldError.addedRequired` (توريد total > 0); `recount` drops `negativeCount` as unreachable (`DigitsInputFormatter ^\d*$`).
- `InvoiceClosedFailure` — the choose-invoice stale-pick case.
- Barcode uniqueness in edit **excludes the product's own code** (seed `_barcodes` minus this id).

---

# Reused unchanged (no delta, all groups)

`app_scaffold.dart` · `section_card.dart` · `custom_icon_button.dart` · `money_text.dart` ·
`custom_empty_view.dart` · `custom_error_view.dart` · `scrollable_center.dart` · `callout_panel.dart` ·
`app_autocomplete_field.dart` · `card_container.dart` · `field_label.dart` · `custom_bottom_nav_bar.dart` ·
`product_text.dart` (`sizedTitle`/`stockLine`/`priceLine`/`countsBottles`) · `sale_text.dart` ·
`stop_product_sheet.dart`. (Files that take a small delta are listed in their own section, not here:
`custom_segmented_control.dart` P5, `custom_snackbar.dart` P8, `app_search_bar.dart` L11,
`app_bottom_sheet.dart` S2, `divided_list.dart` L2, `custom_elevated_button.dart` P7,
`payment_allocation_preview.dart` X9, `form_footer.dart` L7.)

# Cross-group rulings carried (so nothing regresses)
- **Loading = kit spinner, no skeleton** (F4). **No FAB** anywhere; create actions stay app-bar.
- **Back = `chevron-right` on the right** in RTL; a forward drill uses `chevron-left`.
- **Shortage = `danger` (never amber); آجل = `warning`; backup-made = `success`; pending = info/warning by staleness; failed/void = `danger`.**
- **Confirm tone, two-tier:** `warning` = reversible-hide / caution (stop, recount large-delta); `danger` = destructive ledger reversal (both voids, restore overwrite, expense delete).
- **Void glyph = `rotate-ccw`** on every void header/state (the shopkeeper reads «إلغاء» as undo); `trash-2` is the expense record-delete only.
- **Caution glyph = `AppIcons.warning` (triangle)** on warning confirm headers **and** both warning callouts (restock negative-base, void-sale blocked); `info` is the quiet consequence glyph. (Supersedes the earlier "triangle = data-loss only".)
- **Trailing rule (global #6):** ⋮ takes the slot when a row both navigates and has actions; chevron suppressed, row-tap still navigates. A destructive action is never a bare chevron row.
- **One ink rule:** filled badges ink `tone.onContainer` → filled success = grey950; green700 only for unfilled success text (P2, L10).
- **Never a red 0, never a tinted success surface** — success reads through copy, not a green fill (X7, X11).
- **StockPill is stock-only; money is `MoneyText`/`SummaryRow`** — a void's balance reversal never uses a StockPill (C7).
- **`MetricTile` is sales-only** post-redesign (L8); home and debts put money in full-width rows.
- **Light theme only** — the kit forces its own light fills; no dark variant or token anywhere.
