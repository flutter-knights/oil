# Sales — components across the winners

Components across the six sales winners (sales-A, new-sale-B, line-sheet-B, shortage-A, expense-B,
invoice-C). Anchor = products; entries reused from it are marked **"same as products §N"**. Verified
present: `lib/core/widgets/` and `lib/features/sales/view/widgets/` (listed below). All paths under
`/Users/sameh/Documents/flutter_projects/oil-design-audit/lib`.

Net kit delta this group implies: **promote 2 feature-local widgets to core** (StatusRail, StockPill),
**consolidate the FormFooter / MetricTile / CustomTextInput / QuantityStepper extensions** (each extends
a products §), **3 AppIcons** (one shared), **1 new feature-local band**, **2 feature-local rewrites**.

---

## 1. StockPill — over-sell / stock signal — **same as products §1**
- **Purpose:** the loudest danger signal for stock; the number is the hero.
- **Anatomy:** compact danger-container pill (`danger.container` fill + `danger.onContainer` ink), stock
  number + state word; here «سالب جركنين» / «سالب 2 لتر», unit size-aware (§8).
- **States:** `negative` (over-sell, danger + `shortageNote`), `low` (`قرب يخلص`), `ok` (no pill).
- **Tokens:** `--c-danger-container`, `--c-danger-ink`, `AppRadii` pill, `TS` numeric.
- **Home:** **promote to `lib/core/widgets/`** (born feature-local in products `product_tile.dart`); sales
  is the 2nd consumer, so core now. products-A adopts it (conflict #8).
- **Used by:** sale-line-sheet (beside the stepper), new-sale `SaleLineCard` (retinted white), products rows.

## 2. StatusRail — 4px leading health rail — **extends products row anatomy**
- **Purpose:** encode row health in colour before a word is read (mirrors products `_ProductRow`).
- **Anatomy:** 4px full-height leading rail on `AppListTile` (`BorderDirectional`/`IntrinsicHeight`), tone
  = the row's own status; **quiet when nothing to flag**.
- **States/tone:** products → `danger` (stock); **sales → `warning`** on unpaid آجل / آجل جزئي, quiet on
  كاش / خالصة. Rail + badge may both carry the credit colour (conflict #4 — keep both, matches anchor).
- **Tokens:** `--c-warning-ink` (sales), `--c-danger-ink` (products).
- **Home:** **promote to `lib/core/widgets/`** (e.g. `StatusRailTile`) — first promoted by this group;
  products + sales + debts + home share one row anatomy.
- **Used by:** sales/sales ledger rows, products rows.

## 3. CustomBadge — soft/container payment badge — *distinct from* products §2 outline chip
- **Purpose:** payment-state chip on a sale row.
- **Anatomy:** soft chip, `tone.container` fill + **`tone.onContainer` ink** (the existing `solid:false`
  variant — **not** products' outline/no-fill mode chip).
- **States/tone:** كاش = `info`, آجل / آجل جزئي = `warning`, خالصة = `success`; discount «خصم»/«وفّر» =
  `success`. One ink rule: **`tone.onContainer`**, so خالصة ink = **grey950** (success.onContainer), not
  green700 (fixes conflict #7 for every badge, not just خالصة).
- **Tokens:** per `app_tone.dart` `ToneColors` (`container`/`onContainer`).
- **Reuses as-is:** `lib/core/widgets/custom_badge.dart` (`tone` + `solid:false`). No new variant — the
  outline variant products added stays products-only; sales uses the soft variant already in the kit.
- **Used by:** sales rows (payment), sale-line-sheet + new-sale («وفّر»/«خصم»).

## 4. CustomSegmentedControl — inset-pill track — **same as products §3**
- **Purpose:** binary/n-ary scope or mode toggle; blue-fill selected, grey inset track, ≥48dp.
- **Reused as-is:** `lib/core/widgets/custom_segmented_control.dart`.
- **Used by:** new-sale كاش/آجل, sale-line-sheet نوع البيع (جركن/لتر, size-aware §8). (The list's
  scope-segment was family-C, which lost — sales/sales has no segmented control.)

## 5. FormFooter — tone + secondary extensions — **extends products §4**
- **Purpose:** shared sticky/sheet footer with a money anchor and toned/typed buttons.
- **Consolidated deltas (one file, additive):**
  - `primaryTone` (`AppTone?`) — **from products §4**; used here `warning` (shortage «أضِف برضه»),
    `danger` (new-sale discard confirm, expense delete confirm).
  - **`secondaryTone` + intrinsic-width secondary** (new, expense-B) — today the secondary is a 50/50
    `Expanded` ghost and `tone` never recolours ghost; add a **danger text** secondary that shrinks to
    content so «حفظ» keeps the wider share.
  - `leading` slot + nullable callbacks — **already exist** (`form_footer.dart:14,54-74`); used for the
    money anchor (new-sale total, line-sheet total graft) and the invoice's reserved/disabled loading
    footer (no kit change).
- **Tokens:** primary/secondary via `CustomElevatedButton(tone:)`.
- **Extends:** `lib/core/widgets/form_footer.dart`.
- **Used by:** new-sale, all three sheets, invoice.

## 6. AppBottomSheet + SheetHeader + FormFooter confirm — **same as products §6**
- **Purpose:** the form-in-a-sheet / confirm archetype (14px radius, `SheetDragHandle` + `SheetHeader`).
- **Header tone reflects the action:** shortage = `danger`, expense edit = neutral, expense **delete
  confirm** = `danger`, line sheet = neutral (products stop = `warning`).
- **Reuses as-is:** `lib/core/widgets/app_bottom_sheet.dart`, `sheet_header.dart` (via that file),
  `form_footer.dart` (§5). Back/dismiss unchanged.
- **Used by:** sale-line-sheet, stock-shortage-sheet, expense-sheet (+ its delete confirm).

## 7. SectionCard + in-card SectionHeader — **same as products §7**
- **Purpose:** grouped form sections (العميل / الأصناف / الدفع).
- **Reused as-is:** `lib/core/widgets/section_card.dart`, `section_header.dart`. new-sale uses **three**
  cards (vs products new-product's two) — same kit, different content, coherent.
- **Used by:** new-sale.

## 8. Size-aware sale-mode / unit labels — **same as products §8 (extended to sales)**
- **Purpose:** switch جركن↔عبوة on `countsBottles` (`sizeMl ≤ 1000`) in every sales surface, so units
  never disagree (conflict #3).
- **Anatomy:** reads `countsBottles`; reuses the products ARB set (`wholePriceBottle`,
  `saleModeWholeBottle`, `sealedQtyBottle`, …) — no new keys.
- **Edits:** `lib/features/sales/view/widgets/sale_text.dart` (+ shared `product_text.dart`).
- **Used by:** sale-line-sheet segment + «سعر الجركن», `SaleLineCard` «n جركن × price», StockPill unit.

## 9. MetricTile — FittedBox flag + label size — **new shared delta (blast radius: Home, Debts)**
- **Purpose:** dominant/quiet day metrics; bordered context tiles.
- **States:** `large` (dominant «إجمالي اليوم», untinted), `bordered` (quiet «آجل» count + «مصروفات»
  total — both neutral, conflict #6).
- **Deltas:** param-guard the value `FittedBox(scaleDown)` (`metric_tile.dart:101`) behind a flag so the
  dominant value grows at 1.3× instead of shrinking — **Home + Debts also use MetricTile**, so flag, don't
  remove; raise the tile label 11px→12px.
- **Extends:** `lib/core/widgets/metric_tile.dart`.
- **Used by:** sales/sales (3 tiles), stock-shortage-sheet (2 bordered).

## 10. _ShortageResultBand — full-width danger hero (feature-local)
- **Purpose:** the shortage sheet's decisive figure as the sheet's hero (the hero size of the §1
  danger-container signal — same tone/copy, bigger).
- **Anatomy:** full-width `danger.container` container + border, `AppRadii.card`, Row of «بعد البيع» +
  `stockNegativeLitres` (TS.bold22, danger ink) + `stockRecount`. **No FittedBox** → grows at 1.3× (this
  is why it is not a `MetricTile`).
- **Home:** feature-local `lib/features/sales/view/widgets/stock_shortage_sheet.dart`.
- **Used by:** stock-shortage-sheet only.

## 11. CustomTextInput / CustomNumericInput — helper + autofocus — **extends products §5**
- **Deltas:** `helperMaxLines`/`errorMaxLines` (products §5) + **`autofocus`** (new, expense amount,
  P1-2). In-field hint + 2-line helper are existing params.
- **Extends:** `lib/core/widgets/custom_text_input.dart`, `custom_numeric_input.dart`.
- **Used by:** expense-sheet, sale-line-sheet (price), new-sale.

## 12. QuantityStepper — 48dp targets
- **Delta:** ± grow toward a 48 track (`size:28` hardcoded `quantity_stepper.dart:60,71`, P2-1).
- **Extends:** `lib/core/widgets/quantity_stepper.dart`.
- **Used by:** sale-line-sheet.

## 13. PdfPreview chrome (invoice) — kit params only
- **Anatomy:** `AppScaffold` (back right in RTL) + `PdfPreview` (square frame, `AppSpacing.s16` gutter,
  `outlineVariant` border, labelled loading «بنجهّز الفاتورة…», `onError` → `CustomErrorView`) + pinned
  muted caption «التكلفة والربح مش بيظهروا على الفاتورة» + `FormFooter` (Share primary, Print ghost).
- **Reuses as-is:** `app_scaffold.dart`, `form_footer.dart`, `custom_error_view.dart`,
  `scrollable_center.dart`, `custom_icon_button.dart`; `printing` `PdfPreview`. No kit change.
- **Used by:** invoice.

## 14. AppIcons entries
- **Add:** `banknote` (`e052`, «مصروف» action), `trash-2` (`e18e`, expense delete); `ellipsis-vertical`
  (`e0b7`, expense row ⋮) is the **shared proposal carried from products §9**.
- **Extends:** `lib/app/theme/app_icons.dart`. Lucide only.

---

## Same as products (reused unchanged, no delta)
Spinner loading with **no skeleton** (products #7); **back button on the right** (products #6); **no
FAB** — create actions stay app-bar (products note). `app_scaffold.dart`, `app_search_bar.dart`,
`divided_list.dart`, `app_list_tile.dart`, `custom_icon_button.dart`, `custom_elevated_button.dart`,
`money_text.dart` (the «ج.م» frame), `custom_empty_view.dart`, `custom_error_view.dart`,
`callout_panel.dart` (new-sale آجل callout), `app_autocomplete_field.dart`, `summary_row.dart`,
`choice_chips.dart`, `card_container.dart`, `field_label.dart`.

## Feature-local rewrites
- `lib/features/sales/view/widgets/sale_tile.dart` → `_SaleLedgerRow` (StatusRail + soft payment badge +
  trailing MoneyText anchor + isolated plate + demoted linesLabel + chevron).
- `lib/features/sales/view/widgets/sale_line_card.dart` — retint **white** + outline-variant; StockPill +
  `shortageNote` for over-sell (not the red-filled render, not an inline sentence — conflict #2).
- `lib/features/sales/view/widgets/expense_tile.dart` — add trailing ⋮ → expense-B sheet (conflict #9).
- `lib/features/sales/view/widgets/deferred_remainder_field.dart` — retint danger→info, drop FittedBox.
