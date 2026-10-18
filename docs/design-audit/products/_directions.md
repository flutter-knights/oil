# Products — variant directions (a, b, c)

Three families for `products/products`, `products/new-product`, `products/stop-product-sheet`.
Brand fixed and light-only, so families differ by **information architecture and interaction** —
density, grouping, the primary object, where the stop/new actions live, and sheet-vs-screen — never
by colour or font. All Flutter / Material-3 + oil-kit implementable; the 5 tabs, routes and sheets stay.

Skills: `frontend-design:frontend-design` (plan → review-against-brief, below), `design:ux-copy`.

## Baseline — every family fixes these (so family lines only carry what's distinct)

The three audits share one P1/P2 backlog. Each family resolves all of it; the per-surface tables
below only describe the *distinct* treatment.

**products/products**
- Surface low stock, not just negative: read `Product.isRunningLow` and draw «قرب يخلص» + the stock
  number in **the kit's shortage tone** (match `lib/features/home/` — the tone table and Figma row 5 put
  shortage/negative on `danger`, not warning; don't invent a tone).
- A **visible** stop affordance on every active row (long-press stays as a shortcut, never the only path).
- «ج.م» on the price line (half-size SemiBold money frame), via `MoneyText`.
- Drop the `identity` subtitle when the title is auto-named (title already = brand·grade·litres); keep it
  only when a custom `name` hides those.
- CTA «منتج جديد» and «تفعيل» ≥ 48dp (today both are `ButtonSize.compact` 36dp).
- Search reaches stopped-only matches (today they hide behind the collapsed «الموقوفة» section).
- Surface the active count «النشطة 24» (today only stopped carries a badge).

**products/new-product**
- Size-aware wording: entry labels **and** `saleModeBadge` switch جركن↔عبوة on `countsBottles`
  (`sizeMl ≤ 1000`), reusing existing ARB; stop hardcoding «جركن».
- «افتراضي من الإعدادات» helper on حد النقص while untouched.
- Auto-name preview moves out of the placeholder into a persistent helper line «الاسم التلقائي: …».
- The 3-up numeric rows drop to 2-up at 1.3× / give the fields a shared min-height (no ragged bottoms).

**products/stop-product-sheet**
- Body styled `TS.regular13` / onSurfaceVariant (today unstyled → non-Cairo system font).
- Subtitle = `sizedTitle(l10n)` (brand·grade·litres, bidi-isolated), not bare `product.title`.
- A shortage-toned «إيقاف» to match the warning header.

**Kit gaps any family leans on** (name once, don't re-note per surface):
- `FormFooter` has no `tone` param — a shortage/warning-toned primary «إيقاف» needs one added.
- `CustomSnackBar` takes only `message, duration` — no action slot, so an undo-snackbar is a kit
  change, not a drop-in (relevant to A's footnote).

---

## Family A — «دفتر الجرد» (dense ledger · fastest for a busy counter)

**Thesis.** The list is a stock ledger, not a gallery of cards. Tightest readable rows, stock state
is the loudest signal, and the Figma two-segment toggle «النشطة · 24 / الموقوفة · 3» (never built)
replaces the collapsible so nothing is hidden. One tap to every action. Density beats whitespace: a
leading colour rail encodes stock health before the eye reads a word, the sale-mode badge is demoted
to a quiet outline chip, and the form is a card-less ruled scroll so the whole product fits one thumb-scroll.

**Component vocabulary**
- **SegmentHeaderCount** → `CustomSegmentedControl` — النشطة·24 / الموقوفة·3; counts track the live query.
- **StatusRailRow** → `AppListTile` + a leading 4px colour rail (shortage / negative / quiet).
- **StockMetaLine** → `MoneyText` inline — stock · price ج.م on one line, shortage tone when low.
- **QuietModeChip** → `CustomBadge` (outline, demoted) — sale-mode steps back behind stock.
- **RowActionSheet** → trailing `CustomIconButton` ⋮ (and `Dismissible` swipe) → `showAppBottomSheet`:
  one combined action-and-confirm sheet (menu + confirm fused = one tap fewer than menu→dialog).
- **RuledFieldGroup** → `SectionHeader` hairline rules instead of `SectionCard` — card-less dense form.
- **NumericGrid2up** → `CustomNumericInput` row that collapses 3→2 columns at scale.

| surface | distinct treatment |
|---|---|
| `products/products` | Segmented النشطة/الموقوفة (restores Figma, kills the collapsible); ~56px two-line ruled rows with a leading health rail; mode badge demoted to a QuietModeChip so stock owns the colour. Search: segment counts follow the query and the view auto-selects الموقوفة when the active result set is empty. |
| `products/new-product` | One card-less ruled scroll, groups split by labeled hairlines; 3-up numerics collapse to 2-up at scale; sticky «حفظ المنتج» footer; top-to-bottom tab order + numeric keypads for counter speed. |
| `products/stop-product-sheet` | A **combined action+confirm sheet**: ⋮ / swipe opens one sheet with the `sizedTitle` line and a full-width shortage-toned «إيقاف» — the menu and the confirm are a single surface. (Footnote: a one-tap «اتوقف · تراجع» undo would be faster still but needs an action slot on `CustomSnackBar`.) |

---

## Family B — «نفس الشكل، مظبوط» (conservative evolution · lowest risk)

**Thesis.** Today's app, corrected — not rethought. Keep the `AppScaffold`, the white-card list, the
collapsible «منتجات موقوفة» section and the confirm sheet exactly where they are; spend the whole
budget closing the audit's P1/P2s with the existing kit. The deliverable the owner ships fastest with
the least behavioural surprise: every change is additive to the structure already on screen.

**Component vocabulary**
- **CountedSectionHeader** → `SectionHeader` with a `badge` — «النشطة 24» over the active list.
- **ShortageAnnotation** → `CustomBadge` (shortage tone) «قرب يخلص» + stock text on low rows.
- **PricedMetaLine** → `MoneyText` — the existing price line, now with «ج.م».
- **RowStopButton** → a visible outlined `CustomIconButton` (48dp) ending each active row; long-press kept.
- **AutoExpandStopped** → the existing `StoppedProductsSection`, forced open while a query is active.
- **ConfirmStopSheet** → `AppBottomSheet` + `FormFooter`, unchanged in shape — body styled, subtitle
  `sizedTitle`, primary shortage-toned.
- **SizeAwareLabels** → `CustomTextInput` / `FieldLabel` — جركن/عبوة by size.
- **DefaultHelper** → `CustomTextInput.helper` — «افتراضي من الإعدادات».

| surface | distinct treatment |
|---|---|
| `products/products` | Keep card list + collapsible stopped section; add CountedSectionHeader, ShortageAnnotation, «ج.م», a visible RowStopButton, and drop the redundant identity line for auto-named rows. Search auto-expands the stopped section. |
| `products/new-product` | Keep the two `SectionCard`s (identity + stock); fix copy (SizeAwareLabels), add DefaultHelper, move the auto-name to a helper line, give the 3-up fields a shared min-height / 2-up at scale. |
| `products/stop-product-sheet` | Keep the confirm sheet as-is; only fix the three defects — style the body, use `sizedTitle`, shortage-tone the «إيقاف» primary. |

---

## Family C — «الرف» (bolder rethink · stock-health first)

**Thesis.** Treat the screen as inventory management, not a name list: the shop should see *stock
health* first and reach a product by tapping it. A sticky filter-chip strip sorts and scopes the list
by health (الكل / قرب يخلص / سالب), the stock number becomes the hero of each tile, «منتج جديد» moves
to a FAB, and the hidden long-press is replaced by a normal tap that opens a read-only **product peek**
sheet carrying «إيقاف». The form becomes a short stepped flow so the dense 3-up grid never appears at
full width. Boldness is spent on one thing — stock health as the organising principle — everything
else stays quiet.

**Component vocabulary**
- **StockHealthChips** → `ChoiceChips` — الكل / قرب يخلص / سالب (filter, not a dot-joined summary string).
- **HealthSortToggle** → `CustomSegmentedControl` — نواقص أولاً / أبجدي.
- **StockHeroTile** → `AppListTile` / `MetricTile` — the stock count leads, price + mode secondary.
- **NewProductFab** → `FloatingActionButton` — relocates the existing منتج جديد entry off the app bar (48dp+).
- **ProductPeekSheet** → `showAppBottomSheet` — tap a row → identity · stock · price (read-only, only
  the row's existing fields, **not** an edit screen) + a shortage-toned «إيقاف».
- **InlineStopConfirm** → `FormFooter` inside the peek — إيقاف confirms in place (one sheet, no second dialog).
- **SteppedForm** → a `SectionCard` sequence + `FormFooter` paging «التالي» → «حفظ»: أساسيات → طريقة البيع والأسعار → المخزون.

| surface | distinct treatment |
|---|---|
| `products/products` | Sticky StockHealthChips + HealthSortToggle over one list (no collapsible — موقوفة is a chip); StockHeroTile puts the number first; NewProductFab replaces the app-bar CTA. Search: one filtered/sorted list, so a stopped-only match surfaces under its chip, never hidden. |
| `products/new-product` | SteppedForm — three focused chunks, numerics never exceed 2-up; live auto-name header; size-aware جركن/عبوة; افتراضي chip; footer pages «التالي» then «حفظ المنتج». |
| `products/stop-product-sheet` | Reframed as the **ProductPeekSheet** opened by a normal row tap (consolidates the hidden long-press): read-only identity/stock/price with `sizedTitle`, and InlineStopConfirm folds the warning confirm into the same sheet. |
