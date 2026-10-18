# Shared components — oil (single source of truth)

Consolidated across all five feature groups (**products, sales, debts, home, settings-hub**) from
`*/_components.md`, `_groups/*/_components.md`, each `*/*/decision.md` Flutter mapping, and `tokens.md`.
Later groups record reuse ("same as products §N") and amendments against earlier ones; this file keeps
the **latest ruling** and lists it once. Skills applied: `design:design-system`, `design:design-handoff`.

Brand fixed, **light theme only**. Every colour resolves to a code `--c-*` variable
(`_shared/template.html`, mirror of `lib/app/theme/`); **no `--p-*` proposal is used by any winner**
(all 20 decisions report `proposals_used: []`). All paths under
`/Users/sameh/Documents/flutter_projects/oil-design-audit/lib`. "Used by" lists the real surface ids.

## Build-priority index

Order = build order: primitives → list/tile/form kits → shells & sheets → feedback states →
feature-specific. `replaces` = the real kit file touched (or `new:` / `reuse` / `compose`).

| # | component | kind | replaces | used-by | effort |
|---|---|---|---|---|---|
| P1 | MoneyText | primitive | `core/widgets/money_text.dart` (reuse) | 11 | S |
| P2 | CustomBadge | primitive | `core/widgets/custom_badge.dart` (extend) | 11 | S |
| P3 | StockPill | primitive | `new: core/widgets/stock_pill.dart` (promote) | 4 | M |
| P4 | StatusRail | primitive | `new: core/widgets/status_rail.dart` (promote) | 4 | M |
| P5 | CustomSegmentedControl | primitive | `core/widgets/custom_segmented_control.dart` (reuse) | 6 | S |
| P6 | QuantityStepper | primitive | `core/widgets/quantity_stepper.dart` (extend) | 2 | S |
| P7 | CustomElevatedButton | primitive | `core/widgets/custom_elevated_button.dart` (extend, app-wide) | 15 | M |
| P8 | CustomSnackBar | primitive | `core/widgets/custom_snackbar.dart` (extend) | 2 | S |
| L1 | AppListTile | list/form | `core/widgets/app_list_tile.dart` (extend) | 7 | S |
| L2 | DividedList | list/form | `core/widgets/divided_list.dart` (extend) | 7 | S |
| L3 | SectionCard | list/form | `core/widgets/section_card.dart` (reuse) | 8 | S |
| L4 | SectionHeader | list/form | `core/widgets/section_header.dart` (extend) | 5 | S |
| L5 | CustomTextInput | list/form | `core/widgets/custom_text_input.dart` (extend) | 4 | S |
| L6 | CustomNumericInput | list/form | `core/widgets/custom_numeric_input.dart` (extend) | 5 | S |
| L7 | FormFooter | list/form | `core/widgets/form_footer.dart` (extend) | 12 | M |
| L8 | MetricTile | list/form | `core/widgets/metric_tile.dart` (extend; sales-only) | 2 | S |
| L9 | ChoiceChips | list/form | `core/widgets/choice_chips.dart` (extend) | 1 | S |
| L10 | SummaryRow | list/form | `core/widgets/summary_row.dart` (extend) | 1 | S |
| L11 | AppSearchBar | list/form | `core/widgets/app_search_bar.dart` (extend) | 3 | S |
| L12 | AppAutocompleteField | list/form | `core/widgets/app_autocomplete_field.dart` (reuse) | 2 | S |
| L13 | CalloutPanel | list/form | `core/widgets/callout_panel.dart` (reuse) | 4 | S |
| L14 | FieldLabel | list/form | `core/widgets/field_label.dart` (reuse) | 2 | S |
| S1 | AppScaffold | shell | `core/widgets/app_scaffold.dart` (reuse) | 8 | S |
| S2 | AppBottomSheet (+SheetHeader) | shell | `core/widgets/app_bottom_sheet.dart` (extend) | 10 | S |
| S3 | CustomBottomNavBar | shell | `core/widgets/custom_bottom_nav_bar.dart` (reuse) | 5 | S |
| S4 | CustomIconButton | shell | `core/widgets/custom_icon_button.dart` (reuse) | 8 | S |
| F1 | CustomEmptyView | feedback | `core/widgets/custom_empty_view.dart` (reuse) | 5 | S |
| F2 | CustomErrorView | feedback | `core/widgets/custom_error_view.dart` (reuse) | 7 | S |
| F3 | ScrollableCenter | feedback | `core/widgets/scrollable_center.dart` (reuse) | 4 | S |
| F4 | Loading spinner (no skeleton) | feedback | kit `CircularProgressIndicator` (ruling) | 20 | S |
| X1 | _ProductRow | feature | rewrite `features/products/view/widgets/product_tile.dart` | 1 | M |
| X2 | _SaleLedgerRow | feature | rewrite `features/sales/view/widgets/sale_tile.dart` | 1 | M |
| X3 | SaleLineCard | feature | `features/sales/view/widgets/sale_line_card.dart` (retint) | 2 | S |
| X4 | _ShortageResultBand | feature | `new: features/sales/view/widgets/` (in `stock_shortage_sheet.dart`) | 1 | S |
| X5 | DebtLedgerRow | feature | replace `features/debts/view/widgets/debtor_tile.dart` | 1 | M |
| X6 | InvoiceLedgerRow | feature | replace `features/debts/view/widgets/deferred_invoice_card.dart` | 1 | M |
| X7 | TotalHeroHeader | feature | compose (SectionCard + MoneyText) | 2 | S |
| X8 | CollectionSheet | feature | `features/debts/view/widgets/collection_sheet.dart` | 1 | S |
| X9 | PaymentAllocationPreview | feature | `features/debts/view/widgets/payment_allocation_preview.dart` (extend) | 1 | S |
| X10 | MetricLedger | feature | compose; removes `MetricTile` from `features/home/view/home_view.dart` | 1 | S |
| X11 | _LowStockRow + AllClearRow | feature | replace `features/home/view/widgets/low_stock_card.dart` | 1 | M |
| X12 | HomeHeader + BackupStatusChip | feature | extend `features/home/view/widgets/{home_header,backup_status_chip}.dart` | 1 | S |
| X13 | PdfPreview chrome | feature | `features/sales/view/invoice/` (kit params only) | 1 | S |
| X14 | backup card | feature | rewrite `features/backup/view/widgets/backup_card.dart` | 1 | S |
| X15 | export card | feature | rewrite `features/export/view/widgets/export_card.dart` | 1 | S |

Non-widget shared additions (not rows above): **AppIcons** entries `ellipsis-vertical`, `info`
(shared), `banknote`, `trash-2` (sales), `hand-coins` (debts) — `app/theme/app_icons.dart`, Lucide
only; `backup`/`restore`/`warning`/`spreadsheet` already exist. **`AppFormat.fileSize`** (bytes →
«2.4 ميجا») — `core/utils/app_format.dart`. **Size-aware جركن↔عبوة** label switch on `countsBottles`
(`sizeMl ≤ 1000`) — `ProductText` + `SaleText` + ARB, read by 04/05/02/03/03b/03c.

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
- **Anatomy:** non-wrapping `Row(mainAxisSize.min)`; size tiers `inline / sm / md / xxl` (one convention per screen). A 6–7-digit total needs a full-width row, not a half-width tile (see X10, L8).
- **Variants / tone:** neutral (default) · `tone: danger` (debt/over-balance) · the «خالصة» zero case is a success-text swap, not a red 0 (see L10).
- **Tokens:** `--c-on-surface` (number) · `--c-on-surface-variant` («ج.م» suffix) · `--c-danger-ink` (danger tier) · `--c-success-ink` (zero → success text).
- **Replaces/extends:** `core/widgets/money_text.dart` — reuse as-is.
- **Used by:** products/products, products/new-product, sales/sales, sales/new-sale, sales/sale-line-sheet, sales/stock-shortage-sheet, sales/invoice, debts/debts, debts/statement, debts/collection-sheet, home/home.

## P2 — CustomBadge (extend: outline variant + one-ink rule)
- **Purpose:** quiet state/mode chips that step back behind the row's loud signal.
- **Variants (two ship):** **(a) outline** — `1px --c-outline-variant`, no fill, `--c-on-surface-variant` text (mode chip «جركن بس»/«عبوة + لتر», threshold «الحد n», «بدون تليفون»); **(b) soft/container** — `tone.container` fill + **`tone.onContainer` ink** (payment كاش=info, آجل/آجل جزئي=warning, خالصة=success; «على الفاتورة»=info; «اختياري»=neutral; «وفّر»/«خصم»=success).
- **One ink rule (amendment, applies to debts):** every **filled** badge inks `tone.onContainer`. Because `success.onContainer` = **grey950**, the «خالصة»/«هتتقفل» filled badges ink **grey950, not green700** — debts §5/§13 are corrected here. Green700 (`--c-success-ink`) stays only for *unfilled* success **text** (L10 «خالصة», statement «خالص الحساب»).
- **States:** single resting state; label is size-aware (جركن↔عبوة).
- **Tokens:** outline → `--c-outline-variant` + `--c-on-surface-variant`. Soft fill/ink per tone, using real template names (info and neutral have no `*-container` of their own):

  | tone | fill | ink |
  |---|---|---|
  | info | `--c-primary-container` | `--c-info-ink` |
  | neutral | `--c-surface` | `--c-on-surface` (+ `--c-outline-variant` border) |
  | success | `--c-success-container` | `--c-on-surface` (grey950) |
  | warning | `--c-warning-container` | `--c-warning-ink` |
  | danger | `--c-danger-container` | `--c-danger-ink` |
- **Replaces/extends:** `core/widgets/custom_badge.dart` — add the **outline** variant (today only `tone`/`solid`/`icon`); the soft variant already ships.
- **Used by:** products/products (outline mode), home/home (outline «الحد n»), debts/debts (outline «بدون تليفون»), debts/statement (soft success «خالصة»), debts/collection-sheet (soft success «هتتقفل»), sales/sales (soft payment), sales/new-sale (soft), sales/sale-line-sheet (soft «وفّر/خصم»), settings/settings (soft info), settings/shop-sheet (soft neutral), backup/backup-card (optional soft info).

## P3 — StockPill (new core; promote + `solid` bool)
- **Purpose:** the loudest stock signal on a row — the number is the hero; collapses the three earlier drawings (inline red text / separate badge / grafted pill) into one widget.
- **Anatomy:** compact pill; **number + state word live inside the pill in every state and fill** (unified — home's bare «بالسالب» is dropped). Unit size-aware (`countsBottles`).
- **Variants / states:** `low` → soft `danger.container` fill + danger ink («قرب يخلص · جركنين»); `negative` → `solid` bool: **container** on products/sales, **solid** red on home («سالب 2 لتر · راجع العدّ»); `ok` → no pill (quiet). **Never amber — shortage = danger.**
- **Tokens:** low → `--c-danger-container` + `--c-danger-ink` (red700) · negative-solid → `--c-danger-solid` (red600) + white (`danger.onSolid` — the template has no on-solid/on-danger token yet; use the Dart role, not `--c-on-primary`).
- **Replaces/extends:** **promote to `new: core/widgets/stock_pill.dart`** (born feature-local in `product_tile.dart`); add `solid` bool (default false). products-A adopts it.
- **Used by:** products/products, sales/sale-line-sheet, sales/new-sale (`SaleLineCard`), home/home (`_LowStockRow`).

## P4 — StatusRail (new core; promote)
- **Purpose:** encode row health in colour before a word is read; quiet when nothing to flag.
- **Anatomy:** 4px full-height leading rail on `AppListTile`, built as a **`BorderDirectional` start border** (home pins this over the `IntrinsicHeight` option).
- **States/tone:** flags the worst tier *present in that list* — products = `danger` (shortage/negative), sales = `warning` (unpaid آجل / آجل جزئي), home = `danger` (negatives only), debts = a quiet grey rail (see X5). Rail + badge may both carry the tone (not muted).
- **Tokens:** the rail is a border/fill, so it uses the 600 shade, not the 700 text ink (tokens.md): `--c-danger-solid` (red600, products/home) · `--c-warning-ink` (sales — amber700 is both its ink and solid; no `--c-warning-solid` exists) · `--c-outline` (grey400, debts' quiet rail).
- **Replaces/extends:** **promote to `new: core/widgets/status_rail.dart`** (a leading-rail `AppListTile` helper). Debts' grey rail (X5) is this same widget with an explicit `--c-outline` (grey400) override — **not a second widget** (no neutral `AppTone` field is grey400); never danger.
- **Used by:** products/products, sales/sales, home/home, debts/debts.

## P5 — CustomSegmentedControl (reuse)
- **Purpose:** binary/n-ary scope, mode or sort toggle; the kit control is already min-48dp (the audit's 44px slip is cosmetic).
- **Anatomy:** inset-pill track, two+ segments, selected = `--c-primary` fill; segment labels may carry inline counts.
- **Binding differs per surface (same widget):** products/products = active/stopped **population filter** (counts track the live query); debts/debts = **sort** of one population (الأعلى مديونية / آخر دفعة — `watchDebtors` is `remaining>0` only, no «خالصين» segment); others = plain mode/language toggles.
- **Tokens:** `--c-primary`, `--c-on-primary`, `--c-surface` (track), `--c-outline` (track boundary).
- **Replaces/extends:** `core/widgets/custom_segmented_control.dart` — reuse as-is.
- **Used by:** products/products (filter), products/new-product (sale mode), sales/new-sale (كاش/آجل), sales/sale-line-sheet (جركن/لتر), debts/debts (sort), settings/settings (language).

## P6 — QuantityStepper (extend: `size` + ≥48 hit area)
- **Purpose:** framed ± with the value between (threshold step; sale-line quantity).
- **Delta:** one additive **`size`** param (default 28) that **also drives a ≥48 hit area** regardless of visual size — reconciles settings (`size: 32`) with sales' 48dp-track goal in one change.
- **Tokens:** `--c-primary` (± glyphs), `--c-surface`.
- **Replaces/extends:** `core/widgets/quantity_stepper.dart`.
- **Used by:** sales/sale-line-sheet, settings/settings.

## P7 — CustomElevatedButton (extend, **app-wide**)
- **Purpose:** every action button (tonal, ghost, filled-danger, filled-primary).
- **Delta (additive but app-wide):** keep the text label in the **busy** state, move the spinner to the **leading/icon** slot, add **per-tone disabled** bg/fg and a **`tone.color` spinner** (a busy success button stays green-tinted). This re-skins the FormFooter save-busy look in every prior group — **re-confirm at handoff** (see `_global-summary.md` conflict 1).
- **Tokens:** per-tone fills/inks; success spinner `--c-success-ink` (green700); danger fill `--c-danger-solid` (red600) / white.
- **Replaces/extends:** `core/widgets/custom_elevated_button.dart`.
- **Used by:** products/products, products/new-product, products/stop-product-sheet, sales/new-sale, sales/sale-line-sheet, sales/stock-shortage-sheet, sales/expense-sheet, sales/invoice, debts/statement, debts/collection-sheet, settings/shop-sheet, backup/backup-card, backup/restore-confirm-sheet, backup/found-copies-sheet, export/export-card.

## P8 — CustomSnackBar (extend: `showInfo`)
- **Purpose:** the info-tone feedback snackbar.
- **Delta:** add a `showInfo(tone: info, icon: AppIcons.info)` static over the existing tone-parameterised `_show`. The **undo action slot** (stop undo, expense-delete undo) is a *separate* deferred kit change — see `_global-summary.md` open question 7.
- **Tokens:** `--c-info-ink`, `--c-primary-container`.
- **Replaces/extends:** `core/widgets/custom_snackbar.dart`.
- **Used by:** settings/shop-sheet (save result), backup/backup-copies-sheet (empty «مفيش نسخ…»).

---

# List / tile / form kits

## L1 — AppListTile (extend: `semanticLabel`)
- **Purpose:** the base ruled row — leading / title / subtitle / `meta` third line / badge / trailing / `onTap` / `showChevron` / `MergeSemantics` all exist.
- **Delta:** add **`semanticLabel`** applied with `ExcludeSemantics` so a composed SR label (e.g. «استرجاع نسخة {day} {time}») doesn't fold under `MergeSemantics`. Title `maxLines:2` is hardcoded — dense feature rows (X1/X2/X5/X6) rewrite rather than reuse it.
- **Tokens:** `--c-on-surface` (title), `--c-on-surface-variant` (subtitle/meta), `--c-outline-variant` (rule).
- **Replaces/extends:** `core/widgets/app_list_tile.dart`.
- **Used by:** sales/sales, debts/debts, debts/statement, debts/collection-sheet, home/home, settings/settings, backup/backup-copies-sheet.

## L2 — DividedList (extend: borderless flag)
- **Purpose:** ruled group of rows.
- **Delta:** add a **borderless flag** so the list can sit directly inside an `AppBottomSheet` (today it wraps a bordered `SectionCard`) — needed by backup-copies; fallback `Column + Divider`.
- **Tokens:** `--c-outline-variant` (rules), `--c-card`.
- **Replaces/extends:** `core/widgets/divided_list.dart`.
- **Used by:** products/products, sales/sales, debts/debts, debts/statement, home/home, settings/settings, backup/backup-copies-sheet.

## L3 — SectionCard (reuse)
- **Purpose:** the card shape — `--c-card` fill + `1px --c-outline-variant`; wraps form groups, the metric ledger, the backup/export cards.
- **Replaces/extends:** `core/widgets/section_card.dart` — reuse as-is.
- **Used by:** products/new-product, sales/new-sale, debts/debts, debts/statement, home/home, settings/settings, backup/backup-card, export/export-card.

## L4 — SectionHeader (extend: trailing slot)
- **Purpose:** group label — valid **inside** a `SectionCard` (form groups) **or over** a `DividedList`/`SliverList` (list sections); both placements sanctioned.
- **Delta:** add an **optional trailing count-badge slot** (home's «قرب يخلص» + live count). Additive, backward-compatible — nothing else passes it (open question 5: core vs feature-local; recommended core).
- **Tokens:** `--c-on-surface-variant`, `--c-outline-variant` (rule).
- **Replaces/extends:** `core/widgets/section_header.dart`.
- **Used by:** products/new-product (in-card), products/products (reassurance line), debts/statement (over lists), home/home (over list + trailing), export/export-card.

## L5 — CustomTextInput (extend: helper/error max-lines + autofocus)
- **Purpose:** text fields with a 2-line helper/error caption slot.
- **Delta:** `helperMaxLines: 2` / `errorMaxLines: 2` (keep «افتراضي من الإعدادات» from clipping in a ~103px column) + **`autofocus`** (expense amount). `hint` / `minLines`/`maxLines` / `textInputAction` / `textDirection` already exist (phone field: `dir ltr`, ascii digits, renders `TextAlign.right` under RTL).
- **States:** default · focused · error (`--c-danger-ink` text, red600 border) · busy (footer spinner).
- **Tokens:** `--c-outline`, `--c-on-surface-variant`, `--c-danger-ink`.
- **Replaces/extends:** `core/widgets/custom_text_input.dart` (or `light_theme`'s `inputDecorationTheme`).
- **Used by:** products/new-product, sales/new-sale, sales/expense-sheet, settings/shop-sheet.

## L6 — CustomNumericInput (extend: helper/autofocus)
- **Purpose:** piaster-safe number field (`allowDecimal`, suffix «ج.م»/«لتر», `errorText`).
- **Delta:** inherits L5's helper/autofocus. **Cubit note (not a widget change):** `CollectionCubit.amountChanged` must keep the last-valid value/allocations and only set `error` on over-balance (today it nulls them, so the preview vanishes); «كل المتبقي» fills the exact `remaining` (open question 10).
- **Tokens:** `--c-outline`, `--c-on-surface-variant`, `--c-danger-ink`.
- **Replaces/extends:** `core/widgets/custom_numeric_input.dart`.
- **Used by:** products/new-product, sales/new-sale, sales/sale-line-sheet, sales/expense-sheet, debts/collection-sheet.

## L7 — FormFooter (extend: `primaryTone` + `secondaryTone` + intrinsic-width secondary)
- **Purpose:** the sticky/sheet footer with an optional money anchor and toned/typed buttons; `leading` slot + nullable callbacks already exist.
- **Deltas (one file, additive):** **`primaryTone`** (`AppTone?`, default null) — stop sheet `warning`, discard/delete/restore `danger`; **`secondaryTone` + intrinsic-width** danger-text secondary (found-copies «نسخ الموبايل ده», expense delete) that shrinks to content so the safe/primary action keeps the wider share. **No `swapOrder`, no stacked mode** — `Row[Expanded(primary), Expanded(secondary)]` seats the primary at **start = right** in RTL.
- **Tone by action:** `warning` = reversible/semi-destructive confirm primary + the «أضِف برضه» shortage; `danger` = irreversible (discard unsaved sale, delete expense, overwrite on restore); **default primary (no tone)** = pure-positive progress (record payment «تأكيد الدفعة», save «حفظ»).
- **States:** default · `isLoading` (spinner, now via P7's label-kept busy look) · disabled (`onPrimary: null`).
- **Tokens:** primary/secondary via `CustomElevatedButton(tone:)`.
- **Replaces/extends:** `core/widgets/form_footer.dart`.
- **Used by:** products/new-product, products/stop-product-sheet, sales/new-sale, sales/sale-line-sheet, sales/stock-shortage-sheet, sales/expense-sheet, sales/invoice, debts/statement, debts/collection-sheet, settings/shop-sheet, backup/restore-confirm-sheet, backup/found-copies-sheet.

## L8 — MetricTile (extend: FittedBox flag + label size; **sales-only**)
- **Purpose:** dominant/quiet day metrics.
- **Delta:** param-guard the value `FittedBox(scaleDown)` behind a flag so the dominant value **grows** at 1.3× instead of shrinking; raise the tile label 11px→12px.
- **Blast radius amendment:** post-redesign **home and debts drop `MetricTile`** (home → X10 MetricLedger; debts → X6/X7). Only **sales** keeps it (3 tiles + 2 bordered). Keep the flag; see open question (sales' bordered «مصروفات» total is the same non-wrapping-money shape to re-audit at 1.3×).
- **States:** `large` (dominant, untinted) · `bordered` (quiet count/total, neutral — a summary is never tinted).
- **Tokens:** `--c-on-surface` (value), `--c-on-surface-variant` (label), `--c-outline-variant` (border).
- **Replaces/extends:** `core/widgets/metric_tile.dart`.
- **Used by:** sales/sales (3), sales/stock-shortage-sheet (2 bordered).

## L9 — ChoiceChips (extend: widget label)
- **Purpose:** «كل المتبقي» · 500 · 1,000 money presets, each carrying the «ج.م» frame.
- **Delta:** accept a **widget** label (today `List<(T,String)>`) so a chip can hold `MoneyText`.
- **States:** resting · selected (`--c-primary`) · dimmed while busy.
- **Tokens:** `--c-primary` (selected), `--c-outline-variant`.
- **Replaces/extends:** `core/widgets/choice_chips.dart` (sales/new-sale reuses the existing string form as-is).
- **Used by:** debts/collection-sheet.

## L10 — SummaryRow (extend: trailing-override slot)
- **Purpose:** label + trailing amount (e.g. «المتبقي عليه بعد الدفعة»).
- **Delta:** optional amount / trailing-override slot so a zero shows success **text** «خالصة» instead of a red «0 ج.م».
- **States:** positive (danger `MoneyText`) · zero (success-text «خالصة», `--c-success-ink` green700, unfilled — the one place success stays green per P2).
- **Tokens:** `--c-danger-ink`, `--c-success-ink`.
- **Replaces/extends:** `core/widgets/summary_row.dart` (sales reuses as-is).
- **Used by:** debts/collection-sheet.

## L11 — AppSearchBar (extend)
- **Purpose:** the dense-ledger search field; sits **above** the segmented control on both ledger tabs (align debts to the products order).
- **Delta:** handoff fix only — clear target 32px→48px (WCAG 2.5.5).
- **Replaces/extends:** `core/widgets/app_search_bar.dart` — small delta (the 48px clear target above).
- **Used by:** products/products, sales/sales, debts/debts.

## L12 — AppAutocompleteField (reuse)
- **Purpose:** brand picker (new-product), customer/product picker (new-sale). Enter picks an exact barcode match where barcodes apply (scope — see `_global-summary.md` Q0).
- **Replaces/extends:** `core/widgets/app_autocomplete_field.dart` — reuse as-is.
- **Used by:** products/new-product, sales/new-sale.

## L13 — CalloutPanel (reuse)
- **Purpose:** an escalated inline consequence line — glyph + SemiBold, **never colour-only** (WCAG 1.4.1).
- **Variants/tone:** `warning` (stopped-product match, new-sale آجل) · `danger` (overwrite/data-loss above the footer). `callout_panel.dart` has **no default icon** — the caller passes one; warning-tone callouts pass **`info`** (the planned shared glyph). `AppIcons.warning` (triangle) means "data loss" and nothing else, so it stays on the danger callouts only.
- **Tokens:** warning → `--c-warning-container` fill + `--c-warning-ink`; danger → `--c-danger-container` fill + `--c-danger-ink`.
- **Replaces/extends:** `core/widgets/callout_panel.dart` — reuse as-is.
- **Used by:** products/new-product, sales/new-sale, backup/found-copies-sheet, backup/restore-confirm-sheet.

## L14 — FieldLabel (reuse)
- **Purpose:** field label with required `*` (`--c-danger-ink`) / «اختياري» neutral soft badge.
- **Replaces/extends:** `core/widgets/field_label.dart` — reuse as-is.
- **Used by:** products/new-product, settings/shop-sheet.

---

# Shells & sheets

## S1 — AppScaffold (reuse)
- **Purpose:** the screen shell — grey app bar, optional single app-bar action, **back = `chevron-right` on the right** in RTL (first child of the title row).
- **Usage differs:** products/sales carry an app-bar CTA («منتج جديد» / new sale); debts/settings carry **none** (no create-debtor / create-settings domain action). **No FAB anywhere.**
- **Replaces/extends:** `core/widgets/app_scaffold.dart` — reuse as-is.
- **Used by:** products/products, products/new-product, sales/sales, sales/new-sale, sales/invoice, debts/debts, debts/statement, settings/settings.

## S2 — AppBottomSheet (+ SheetHeader + SheetDragHandle) (extend)
- **Purpose:** the form-in-a-sheet / picker / confirm / action-menu archetype — 14px radius, drag handle, SheetHeader.
- **Header tone names the verb and escalates:** neutral (shop, line, expense edit) · `info` picker (backup-copies, found-copies) · `warning` confirm (product stop) · `danger` confirm (restore overwrite, expense delete, shortage). Header **icon = the verb** (`restore`/`backup`/`hand-coins`); the product-stop warning-confirm uses **`info`** (the planned shared glyph), **not** the `warning` triangle — the triangle is reserved for data-loss only (see L13).
- **Kinds:** confirm (pop true/false) · input form · picker list · action menu (debts row ⋮ → تسجيل دفعة / اتصال; the **menu pops before** opening the collection sheet so the two never stack).
- **States:** resting · `isBusy` (footer spinner). Fix: empty-snackbar / close-X padding → logical insets for RTL.
- **Tokens:** `--c-card`, scrim = `--c-on-surface` + opacity, per-tone header.
- **Replaces/extends:** `core/widgets/app_bottom_sheet.dart` (SheetHeader via that file) — small delta (the logical-insets RTL fix above; empty = snackbar).
- **Used by:** products/stop-product-sheet, sales/sale-line-sheet, sales/stock-shortage-sheet, sales/expense-sheet, debts/debts (row menu), debts/collection-sheet, settings/shop-sheet, backup/backup-copies-sheet, backup/restore-confirm-sheet, backup/found-copies-sheet.

## S3 — CustomBottomNavBar (reuse)
- **Purpose:** the 5-tab shell (home · sales · products · debts · settings).
- **Replaces/extends:** `core/widgets/custom_bottom_nav_bar.dart` + `app/widgets/main_nav_scaffold.dart` — reuse as-is.
- **Used by:** home/home, sales/sales, products/products, debts/debts, settings/settings.

## S4 — CustomIconButton (reuse)
- **Purpose:** app-bar and row icon actions (⋮ stop/menu, call, back, search clear), min-48dp.
- **Trailing rule:** **chevron = navigates**, **⋮ = opens an action sheet**. When a row both navigates and has row-actions (debts row → statement **and** collect/call), **⋮ takes the trailing slot, the chevron is suppressed, and the whole-row tap still navigates** (settles debts vs sales #9).
- **Tokens:** `--c-primary` / `--c-on-surface-variant` (icon), tinted circle where used.
- **Replaces/extends:** `core/widgets/custom_icon_button.dart` — reuse as-is.
- **Used by:** products/products, sales/sales, sales/invoice, debts/debts, debts/statement, settings/settings, backup/backup-copies-sheet, home/home.

---

# Feedback states

## F1 — CustomEmptyView (reuse)
- **Purpose:** warm, action-pointing empty («كله متحصّل…» / fresh shop → `/new-product`).
- **Replaces/extends:** `core/widgets/custom_empty_view.dart`.
- **Used by:** products/products, sales/sales, debts/debts, home/home, settings/settings. (backup-copies-sheet's empty state is a snackbar, not an empty view — see P8/S2.)

## F2 — CustomErrorView (reuse)
- **Purpose:** error + retry (`genericError`). Drawn **outside** a `Loaded` switch where a sibling action must stay reachable (settings «استرجاع نسخة»).
- **Replaces/extends:** `core/widgets/custom_error_view.dart`.
- **Used by:** products/products, sales/sales, debts/debts, debts/statement, home/home, settings/settings, sales/invoice.

## F3 — ScrollableCenter (reuse)
- **Purpose:** centres empty/error for pull-to-retry on a scroll view.
- **Replaces/extends:** `core/widgets/scrollable_center.dart`.
- **Used by:** debts/statement, home/home, settings/settings, sales/invoice.

## F4 — Loading spinner, no skeleton (ruling)
- **Ruling:** loading is the kit `CircularProgressIndicator` everywhere; **no skeleton widget** is built (no-over-engineering, cross-screen consistency). The products-A skeleton option is dropped. backup-copies "loading" = the host card's «استرجاع نسخة» button spinning; the sheet stays closed.
- **Used by:** all 20 surfaces.

---

# Feature-specific

Dense rows that can't reuse `AppListTile` directly (its title `maxLines:2`) — all mirror the one
`_ProductRow` anatomy (rail + loud figure + quiet meta + trailing), different payload.

## X1 — _ProductRow (rewrite `product_tile.dart`)
- Dense two-line row: 4px `StatusRail` (danger) · title (bidi-isolated) + identity subtitle when custom-named · line 2 = outline mode `CustomBadge` + `StockPill` + `MoneyText` «ج.م» · trailing ⋮ (`CustomIconButton`, opens stop confirm). Deletes `stopped_products_section.dart`; `ProductsCubit` gains the active/stopped filter (counts track the live query). **Used by:** products/products.

## X2 — _SaleLedgerRow (rewrite `sale_tile.dart`)
- `StatusRail` (warning on آجل) · soft payment `CustomBadge` · trailing `MoneyText` anchor · bidi-isolated plate · demoted lines label · chevron (→ invoice). **Used by:** sales/sales.

## X3 — SaleLineCard (retint `sale_line_card.dart`)
- Retint **white** + `--c-outline-variant`; over-sell shows compact `StockPill` + `shortageNote` (not a red-filled card, not an inline sentence). **Used by:** sales/new-sale, sales/sale-line-sheet.

## X4 — _ShortageResultBand (new, in `stock_shortage_sheet.dart`)
- Full-width `danger.container` hero: «بعد البيع» + `stockNegativeLitres` (TS.bold22, danger ink) + `stockRecount`. **No FittedBox** → grows at 1.3× (why it is not a `MetricTile`). Same tone/copy as `StockPill`, hero size. **Used by:** sales/stock-shortage-sheet.

## X5 — DebtLedgerRow (replace `debtor_tile.dart`)
- Dense debtor row: a quiet **grey** 4px rail — `StatusRail` with an explicit `--c-outline` (grey400) override, **not** a separate widget (P4) — drawn **only** when `payments.isEmpty` (never danger; a red rail on every always-owed row carries no info) · name + `MoneyText` md danger · grouped phone (bdi) + «آخر دفعة {day}»/«لسه مفيش دفعات» + outline «بدون تليفون» when `phone==null` · trailing ⋮ (row menu). Whole-row tap → statement (chevron suppressed). **Used by:** debts/debts.

## X6 — InvoiceLedgerRow (replace `deferred_invoice_card.dart`)
- Collapses the 3-tile open-invoice card to one ruled line: «فاتورة {number}» · meta «{date} · {plate} · دفع {paid} من {total}» · trailing `MoneyText` remaining + thin `%` track · drill chevron. States: part-paid (% track) · 0%-paid (track greyed to `--c-outline`, not hidden) · paid-off → success «خالصة» (grey950-ink filled badge per P2) + no track. **Used by:** debts/statement.

## X7 — TotalHeroHeader (compose SectionCard + MoneyText in `debts_view.dart` + `statement_view.dart`)
- Leads both debt lists with the owed amount: label + `MoneyText` **xxl** danger · subordinate count (tab = bare «6» `TS.bold22`; statement = «٣ فواتير مفتوحة» `TS.medium12` one line). Zero-owed on the **statement** → success-**text** «خالص الحساب» (no red 0). On the **tab**, `watchDebtors` is `remaining>0` only, so zero means the list is empty and F1's «كله متحصّل…» empty view renders (not the hero). **Used by:** debts/debts, debts/statement.

## X8 — CollectionSheet (`collection_sheet.dart`)
- `AppBottomSheet` (title «تسجيل دفعة», icon `hand-coins`) → `CustomNumericInput` + `ChoiceChips` (money presets) + `PaymentAllocationPreview` + `SummaryRow` + `FormFooter` (default primary «تأكيد الدفعة»). States: populated · busy · over-balance (live error, preview kept) · settled. **Used by:** debts/collection-sheet.

## X9 — PaymentAllocationPreview (extend `payment_allocation_preview.dart`)
- Oldest-first split as a reference: toned/bordered container, header «التوزيع · الأقدم أولاً», rows = trailing `MoneyText` sm + success «هتتقفل» (grey950-ink badge) / «يفضل {amount}». Delta: add 1px border + money frame. **Used by:** debts/collection-sheet.

## X10 — MetricLedger (compose; removes home's `MetricTile`)
- The day's two figures as full-width ruled `DividedList` rows (the audit-proven fix: non-wrapping `MoneyText` overflows a half-width tile at 1.3×). Debt row (leading `AppIcons.debts`, «إجمالي الديون», trailing `MoneyText` md danger, → debtsPath, chevron) + customers row (`AppIcons.customers`, «العملاء», grouped count, no tap). Zero-debt → «مفيش ديون» quiet. **Used by:** home/home.

## X11 — _LowStockRow + AllClearRow (replace `low_stock_card.dart`)
- `_LowStockRow`: `AppListTile` + `StockPill` (soft low / **solid** negative) + outline «الحد {n}» badge + danger `StatusRail` on negatives only; no ⋮, routes nowhere (no product-detail screen). Negatives first. `AllClearRow`: **composes `SectionCard` (L3)** — its white card + `--c-outline-variant` border, never a green tint — «كله تمام» / «مفيش حاجة قربت تخلص». **Used by:** home/home.

## X12 — HomeHeader + BackupStatusChip (extend)
- `HomeHeader`: blue hero (`--c-primary`), re-flow the `Wrap` — date up beside the shop name, chip wraps to a second run. `BackupStatusChip`: **white/surface fill** so it doesn't merge with the blue hero; pending-stale = `--c-warning-ink` (amber, passes only on white), gated `linked && pending && lastBackupAt < today`. Home-only (no sibling has a hero). **Used by:** home/home.

## X13 — PdfPreview chrome (invoice, kit params only)
- `AppScaffold` (back right) + `printing` `PdfPreview` (square frame, s16 gutter, `--c-outline-variant` border, labelled loading «بنجهّز الفاتورة…», `onError`→`CustomErrorView`) + pinned muted caption «التكلفة والربح مش بيظهروا على الفاتورة» + `FormFooter` (**Share primary** — the shop has no printer; see Q0). No kit change. **Used by:** sales/invoice.

## X14 — backup card (rewrite `backup_card.dart`)
- Status block reordered: pending caveat «في تغييرات لسه ما اتنسختش» **first** (`TS.semi14`), «آخر نسخة: …» demoted; the caveat's ink follows the same staleness gate as X12's chip — **info** while same-day, **`--c-warning-ink`** once stale (`linked && pending && lastBackupAt < today`) — so the card and the chip never contradict; leading icon tinted with the status `lineColor`; linked vs unlinked look different (first «نسخ دلوقتي» relabels «اربط Google Drive», no account/email/switch UI). **Used by:** backup/backup-card.

## X15 — export card (rewrite `export_card.dart`)
- Two scope groups under the caption: «النهارده» (stock/shortages/customers) + «الشهر ده» (sales/profits), each a `LayoutBuilder → Wrap` (keep the `_leastButtonWidth × textScaler` reflow). No period picker. **Used by:** export/export-card.

---

# Reused unchanged (no delta, all groups)

`app_scaffold.dart` · `section_card.dart` · `custom_icon_button.dart` · `money_text.dart` ·
`custom_empty_view.dart` · `custom_error_view.dart` · `scrollable_center.dart` · `callout_panel.dart` ·
`app_autocomplete_field.dart` · `card_container.dart` · `field_label.dart` · `custom_bottom_nav_bar.dart` ·
`custom_segmented_control.dart`. (Files that take a small delta are listed in their own section, not here:
`app_search_bar.dart` L11, `app_bottom_sheet.dart` S2, `divided_list.dart` L2, `custom_elevated_button.dart` P7.)

# Cross-group rulings carried (so nothing regresses)
- **Loading = kit spinner, no skeleton** (F4). **No FAB** anywhere; create actions stay app-bar.
- **Back = `chevron-right` on the right** in RTL; a forward drill uses `chevron-left`.
- **Shortage = `danger` (never amber); آجل = `warning`; backup-made = `success`; pending = info/warning by staleness; failed = `danger`.**
- **One ink rule:** filled badges ink `tone.onContainer` → filled success = grey950; green700 only for unfilled success text (P2, L10).
- **Never a red 0, never a tinted success surface** — success reads through copy, not a green fill (X7 «خالص الحساب», X11 `AllClearRow`).
- **`MetricTile` is sales-only** post-redesign (L8); home and debts put money in full-width rows.
