## Variant A

# sales/sales — variant A «يومية المبيعات» (day-book · dense)

## Plan → review-against-brief (frontend-design, before coding)

**Subject.** Tab 2 of oil: the counter's day-book. One owner scans the day fast — the amount is the
loudest thing, the one flag that matters is an unpaid آجل. Brand is fixed (blue600/700, Cairo, light,
Latin digits, «ج.م» money frame), so the family wins on IA + density, not colour.

**Token system** — all from `tokens.md`, no new vars.
- Colour: page `--c-surface` grey050; cards `--c-card` white + `--c-outline-variant` border; total ink
  grey950; رail/badge آجل = amber (`--c-warning-*`); كاش badge = info blue; خالصة = success green;
  مصروفات/expense amount = danger red ink. One strong colour per row (the flag), never a wall of tint.
- Type: Cairo only. Total = money frame bold15 (amount) + «ج.م» ~half SemiBold onSurfaceVariant.
  Day title bold15, names semi14, meta regular12, metric total bold22.
- Layout: app bar (title + two distinct-glyph actions) → search → compact DayStrip card →
  MetricLedgerBar (one dominant إجمالي اليوم on top, two quiet bordered tiles under) → ruled section
  headers → DividedList rows. Right-aligned RTL; total as the trailing (far-left) scan anchor.
- Principles: boldness spent on ONE thing — the trailing amount + the warning rail that fires only on
  unpaid آجل. Everything else quiet kit.

**Review vs brief / anti-tells.** No ALL-CAPS eyebrows, no 01/02 numbering, no gradient pills, no
emoji, no middle-dot decoration (the «·» in «فاتورة 1065 · 3:40 م» is real app copy, not decoration).
No FAB (app-bar actions, products pattern). Rail mirrors products StatusRailRow but in warning, quiet
when nothing to flag — a choice for this brief, not a default. Danger reserved for expense outflow +
(on other sheets) StockPill; not used here on counts (P2-9).

## Row anatomy (LedgerRow)
- 4px leading (inline-start / right) rail: amber `--c-warning-ink` only for آجل (debt) + آجل جزئي
  (partial); none for كاش / خالصة.
- Title row: customer name (semi14) + payment CustomBadge (tinted, tone semantics kept).
- Subtitle: «فاتورة {id} · {time}» + plate isolated when present (P2-10).
- Partial adds «مدفوع … · باقي …» warning line (salePaidLine).
- Trailing AmountAnchor: total money frame bold15. No forward chevron (row taps → invoice).
- Expense row: title + time subtitle + danger amount + trailing ⋮ (ellipsis-vertical) → fused
  edit/delete sheet (behavioural; sheet not a rendered state). No chevron on either row type (P2-6).

## Fixes carried (audit + baseline)
P1-1 48dp day arrows · P1-2 ≥48dp actions, no FAB · P1-3 distinct glyphs (+ for بيع جديد, wallet for
مصروف) · P1-4 gate expenses on search miss · P1-5 total is anchor (bold15, lines demoted) ·
P2-6 chevrons consistent · P2-7 no FittedBox scale-down on إجمالي · P2-8 drop duplicate expenses
total on header · P2-9 إجمالي dominant, counts untinted, آجل/مصروفات quiet · P2-10 plate shown.

## States: populated, empty (noSalesOnDay «مفيش فواتير في اليوم ده» — keep ARB, don't swap فواتير→مبيعات),
loading (kit spinner), error (CustomErrorView retry). Chrome (app bar/search/day strip) persists on all.

## Deliberate divergences from the task scope note (audit says code is authoritative)
- Empty copy = ARB `noSalesOnDay` «مفيش فواتير في اليوم ده», NOT the note's «مفيش مبيعات النهارده»
  (brief forbids swapping فواتير→مبيعات; audit P-11).
- No FAB and no «نقدي» cash label on rows: both are owner/data-model decisions flagged in the
  directions, not this screen's build. «بيع جديد» + «مصروف» stay app-bar actions (products pattern).

## Number reconciliation (matches the code getters in sales_state.dart)
- إجمالي اليوم 7,455 = Σ all 5 sale totals (incl. خالصة) — `total` getter.
- مصروفات 1,820 = 1,500 + 320 — `expensesTotal`.
- آجل «3 فواتير» = count of `isDebt` sales (أحمد debt + ورشة partial + كراج paidOff) — `debtCount`.
  The amber **rail** is a stricter "unpaid" cue (debt + partial = 2 rows); it is intentionally not
  the same as the متري count, which counts every credit-origin invoice like the shipped getter.

## Chevron affordance (P2-6)
Sale rows carry a forward chevron (chevron-left `e06e`, open→invoice); expense rows carry ⋮
(`ellipsis-vertical e0b7`, fused edit/delete). Both row types now show a trailing affordance —
resolves the inversion the audit flagged ("both show the affordance").

## New AppIcons entry needed
`banknote` (`e052`) for the «مصروف» create action — distinct from «بيع جديد»'s `add`. Wallet
(`e204`) and receipt (`e3d3`) were rejected: both are bottom-nav tab glyphs (debts / sales).

## Iterations
- **iter 1** — Built all 4 states from the products-A chrome (app bar, searchbar, ledger card, nav,
  centred empty/error). Render clean (no overflow, Cairo loaded). Saw: dominant إجمالي اليوم,
  amber rail only on آجل/جزئي, trailing money anchor, plate isolated, next-day arrow disabled, nav
  tab المبيعات selected. 1.3× populated survives (search label + plate wrap, no clip/overflow).
- **iter 2 (targeted)** — «ج.م» suffix was below the 11px floor (`.qtile .cur` 10px, `.amount .cur`
  9px). Raised both to 0.6875rem (11px) — also a clean half of the 22px big-tile amount. Re-rendered
  1× + 1.3×: money frame still reads as amount-dominant, all text ≥ 11px, exit clean.
- **iter 3** — Advisor done-check. (a) `--full` render read: confirmed «مصروفات اليوم · 2» header
  with no duplicate total (P2-8), danger expense amounts, ⋮ triggers. (b) Added a 5th state
  `no-results` (typed search «سامح» → metric bar kept, `CustomEmptyView` «مفيش نتايج», **expenses
  gated out** — P1-4). (c) `.sub bdi { white-space: nowrap }` so the plate never splits mid-identifier
  at 1.3×. (d) Verified chevron codepoints in lucide codepoints.json: chevron-left 57454=`e06e`,
  chevron-right 57455=`e06f` — markup correct (prev=right=e06f, next=left=e06e, sale-row forward=e06e).
  (e) Error copy already = ARB `genericError` / retry = ARB `retry`. Re-rendered 5 states + full +
  1.3×, all clean.

Note: the empty hint «سجّل أول بيعة…» is today-only true (a past day can't take a new sale); acceptable
since the empty most often shows for today.


## Variant B

# sales/sales — variant B («نفس الشكل، مظبوط») — build log

Family B = conservative evolution. Keep AppScaffold + white-card sale rows + metric row +
day navigator exactly where they are; spend the budget closing the audit's P1/P2s with the
existing kit. Mirrors products-B.

## Plan → review against brief (frontend-design)

Brand is fixed (brief §Product): Cairo, blue600/700, light-only, ج.م suffix, Latin digits.
So NO palette/type invention — the "distinctive choice" here is *information hierarchy*, not
colour. frontend-design's palette/type passes are pinned by the brief; the boldness budget is
spent on **one** thing: making the sale total the scan anchor and إجمالي اليوم the dominant metric.
Reviewed against generic-tells list: no eyebrows, no 01/02 numbering, no gradient pills, no
middle-dot decoration (the «·» in «فاتورة 1065 · 3:40 م» is real app data, from ARB `saleSubtitle`,
not decoration). One shadow level, tonal surfaces. Pass.

## Audit fixes mapped (anchor = products-B kit)

| audit | fix in B |
|---|---|
| P1-1 day arrows 36→48dp | DayNavigator arrows 48×48 (chevron-right=prev, chevron-left=next in RTL) |
| P1-2 both actions compact 36 | app-bar buttons ≥48 tall |
| P1-3 same glyph ×2 | «بيع جديد» = plus (filled primary); «مصروف» = wallet (ghost) |
| P1-4 expenses leak under «مفيش نتايج» | GatedExpenses — hide expenses block on a search miss |
| P1-5 weak total emphasis | SaleCardRow total → TS.bold15 money frame, trailing anchor; lineCount demoted |
| P2-6 chevron backwards | both sale + expense rows show chevron (consistent) |
| P2-7 FittedBox defeats scale | large إجمالي tile lets value grow/wrap, no FittedBox scaleDown |
| P2-8 expense total shown twice | drop the section-header trailing total; metric carries it |
| P2-9 equal metrics, red+amber shout | إجمالي اليوم large/dominant; آجل = neutral count; مصروفات = small, danger ink number only |
| P2-10 plate hidden | plate in subtitle when present, bidi-isolated «لوحة …» |
| P2-11 copy | keep «فواتير»; empty uses today-branch «مفيش فواتير النهارده» (audit-approved warmth) |

## Layout

AppBar: «المبيعات» (right) · actions (left): [wallet مصروف ghost] [+ بيع جديد filled].
Body scroll: AppSearchBar → DayNavigator (card, 48dp arrows) → metric block
(large إجمالي اليوم full-width + two-up quiet آجل/مصروفات) → الفواتير · {n} section (DividedList of
SaleCardRows) → مصروفات اليوم · {n} section (DividedList of expense rows, no header total).

SaleCardRow: name + payment CustomBadge · subtitle «فاتورة 1065 · 3:40 م [· لوحة …]» · meta =
lineCount quiet (+ «مدفوع … · باقي …» warning on partial) · trailing total bold15 money frame + chevron.
Expense row: title · time · trailing amount danger money + chevron.

States: populated · empty (no sales today) · loading (spinner, search+daynav kept) · error (retry).

## Verified from code (advisor pass)
- `total` = Σ sale.total (gross, all sales). `debtCount` = count of every `isDebt` sale (incl.
  خالصة + آجل جزئي). `expensesTotal` = Σ expense.amount. Data is built so rows sum to metrics.
- ButtonSize: compact 36 / regular 40 / xl 48. Brief's ≥48 target ⇒ app-bar actions = **xl**.
  Watch 1.3× overflow (title + 2 buttons); fallback = tighter padding, never ellipsize title.
- «مصروف» glyph = **banknote e052** (NOT wallet e204 = Debts tab, NOT receipt e3d3 = Sales tab —
  both would double on screen). New `AppIcons` entry — confirm not tofu in render 1.
- Nav bar (5-tab shell, المبيعات selected) drawn in every state. RTL ⇒ الرئيسية rightmost.
  Chevrons HTML: prev=e06f, next=e06e(disabled today), row forward=e06e.

## Scope-note divergences (deliberate, audit-backed — not misses)
- No FAB (keep app-bar actions, products pattern).
- «كاش» badge, never a «نقدي» customer label (code uses customerName + badge).
- Empty copy keeps «فواتير»: «مفيش فواتير النهارده» (audit P2-11; «مبيعات» is a forbidden synonym).

## Data (rows sum to metrics)
Sales desc by time: 1065 ورشة الحاج مجدي آجل 3,190 (لوحة) · 1064 أحمد سيد كاش 950 · 1063 كراج النور
آجل جزئي 1,600 (مدفوع 600 · باقي 1,000, لوحة) · 1062 شركة النيل للنقل خالصة 1,900 · 1061 محل البركة
كاش 215. Σ = 7,855 ج.م = إجمالي اليوم. isDebt rows = 3 ⇒ آجل «3 فواتير». Expenses: إيجار المحل 1,500 ·
كهرباء 320 ⇒ مصروفات 1,820 ج.م (2). All four badges shown.
5th state `search-miss` (query «بنزين» → «مفيش نتايج», metrics kept, expenses gated out).

## Iterations
- iter 1: rendered all 5 states + 1.3× + --full. Saw: clean exit, no PROBLEMS, every Lucide glyph
  renders (banknote e052 not tofu), nav bar correct (المبيعات active, الرئيسية rightmost in RTL).
  App bar survives 1.3× — «المبيعات» + «بيع جديد» + «مصروف» fit one row, no overflow (xl buttons,
  padding 0 12px). إجمالي اليوم hero grows at 1.3× (no FittedBox shrink → P2-7 fixed). All 4 badge
  tones + partial paid-line present; expenses section carries no header total (P2-8); chevrons match
  on sale + expense rows (P2-6); plates isolated (P2-10); search-miss gates expenses (P1-4).
  No changes needed — design closes every P1/P2 in one pass. Stopped at iter 1.

## New AppIcons entry required (for decision stage)
- `banknote` e052 — the «مصروف» app-bar action glyph (distinct from «بيع جديد» plus e13d, and from the
  wallet e204 = Debts tab / receipt e3d3 = Sales tab, which would double on screen). Lucide, renders.

- iter 2 (advisor pass): fixed hard-rule + fidelity defects, re-rendered all 5 + 1.3× + --full, clean.
  - Font floor: `.cur` was `0.5em` → 7.5px «ج.م» (below 0.6875rem floor + not rem). Read `money_text.dart`:
    the `inlineStyle` path renders «3,190 ج.م» all at ONE size (the half-size frame is only the
    non-inline `MoneySize` path). Set `.cur: 0.6875rem` → exact 22/11 frame on the hero, legible ~11px
    on small money. Nav labels 0.625rem(10px) → 0.6875rem; navbar items min-height 48.
  - خالصة badge ink: `app_tone.dart:39` success `onContainer` = grey950, NOT green700. `.badge--success`
    → `--c-on-surface` (was an unflagged restyle). info/warning already matched onContainer.
  - Badge placement: `.row__title { flex:1 }` pushes the payment badge to the title-line end, matching
    the kit's `Expanded` heading + the before-Figma.
  - Plate: `<bdi>` now wraps only the value «ر ن ق 2514», label «لوحة» outside (mirrors `plateLabel`
    + `AppFormat.isolate`). Disabled next-day arrow → `--c-outline` (visible, was near-invisible grey200).

## Rubric (1–5)
| axis | score | why |
|---|---|---|
| hierarchy & scannability | 5 | إجمالي اليوم hero + total as trailing bold anchor; one glance = day's shape |
| brand consistency | 5 | only --c tokens, Cairo, blue, ج.م frame; badge inks = AppTone onContainer exactly |
| RTL correctness | 5 | logical props, chevrons mirrored (prev=right), plate value bidi-isolated, nav home rightmost |
| accessibility | 4 | all targets ≥48 (arrows, buttons, nav, rows), text ≥11px, AA inks; danger money is small-but-red |
| density fit (busy shopkeeper) | 5 | dense ruled rows, 5 sales + metrics + day nav above the fold-ish; amount-first scan |
| Flutter impl cost | 5 | pure existing kit (AppListTile/MetricTile/CustomBadge/DividedList/MoneyText); additive only |
| perf risk | 5 | one shadowless tonal surface set, no blur/gradient/per-item anim |

## New copy — proposed ARB (register: Egyptian, app voice)
- `noSalesToday` «مفيش فواتير النهارده» — today-branch empty title (audit P2-11; keeps «فواتير»).
  Past days keep existing `noSalesOnDay` «مفيش فواتير في اليوم ده» with no message.
- `noSalesTodayMessage` «أول ما تعمل بيع هيظهر هنا. اضغط «بيع جديد» عشان تبدأ.» — empty body
  (**only fits the today branch**; needs `CustomEmptyView.message` slot, which already exists).
- `salesLoadingLabel` «بنحمّل فواتير اليوم…» — labelled loading (new; kit spinner has no label slot →
  render as caption under the spinner, or `Semantics` label).
- `noResultsMessage` «مفيش فاتورة باسم أو رقم أو لوحة فيها «{query}» النهارده.» — search-miss body
  (new; `CustomEmptyView.message` + the `{query}` placeholder).
Reused verbatim: navSales, newSale, expenseAction, salesSearchHint, dayTotal, deferredMetric,
expensesMetric, invoiceCount, invoicesHeader, dayExpensesHeader, saleBadge*, saleSubtitle,
salePaidLine, saleLines, plateLabel, genericError, retry, noResults.

## Kit + code edits the decision stage must carry
- `MetricTile`: drop/param-guard the `FittedBox(scaleDown)` on the value so the hero grows at 1.3× (P2-7).
- `DayNavigator`: `CustomIconButton(size: 48)` for both arrows (today 36) (P1-1).
- `sales_view.dart` app-bar actions: `ButtonSize.xl` (48), «مصروف» icon → new `banknote`; «بيع جديد»
  keeps `AppIcons.add` (P1-2/3).
- `SaleTile`: `showChevron: true`; total → `trailing` as `MoneyText(inlineStyle: TS.bold15)` anchor;
  demote `linesLabel` to meta; append plate via `plateLabel` isolated when `sale.plate != null` (P1-5/P2-6/10).
- `ExpenseTile`: unchanged (chevron already on) — now consistent with SaleTile.
- `_SalesDay` metric re-layout (CountedMetricRow, the core P2-9 change): the 3-tile `Row` becomes a
  full-width `MetricTile(dayTotal, large: true)` then a `Row` of two `Expanded` tiles [آجل · مصروفات].
  Set `inlineMoney: false` on the money tiles so the suffix renders half-size (hero = `MoneySize.md`
  bold22/semi11 = the 22/11 frame; مصروفات = `MoneySize.sm` bold15/regular11). **Remove `tone:
  AppTone.warning` from the آجل tile** (today amber) → plain neutral count. مصروفات keeps `danger` but
  is now small/secondary, not an equal-weight red tile.
- `_SalesDay` expenses gate (P1-4): `if (state.query.isEmpty || state.matches.isNotEmpty)` — **not**
  `matches.isNotEmpty` alone, which would also hide expenses on a no-sales/no-query day where the owner
  logged only an إيجار. Also drop the `SectionHeader.trailing` expense total (P2-8).
- Empty / error / loading stay the kit widgets, matched in CSS: `CustomEmptyView` (40px onSurfaceVariant
  icon, no circle, bold15 title, regular13 message) and `CustomErrorView` (40px `scheme.error` icon,
  regular13 message, `ButtonVariant.text` retry with `AppIcons.restore` e148). No restyle.
- `AppIcons`: add `banknote` (e052). Lucide, verified non-tofu in render.

## Divergences from kit/decisions to flag (decision stage picks)
- **Money suffix tone:** `MoneyText` colours «ج.م» with the amount's tone in BOTH paths (not always
  grey). The mockup follows tokens.md's grey-suffix (`--c-on-surface-variant`) convention for the frame;
  flag so the decision stage chooses grey-suffix vs tone-suffix.
- **Labelled loading** (`salesLoadingLabel`) departs from products conflict #7 (unlabelled kit spinner
  everywhere). Optional — the audit asked for it on invoice, not here; mark as a nice-to-have.
- Empty + search-miss messages end in «النهارده» → today-branch only (search runs on the selected day).
  Past-day empty falls back to `noSalesOnDay` with no message.

## Scope divergences / owner decisions still open (problems_left)
- Scope note vs code (all audit-backed, built to code): no FAB; «كاش» badge not a «نقدي» label;
  empty keeps «فواتير» not «مبيعات».
- Owner data-model decisions (flag, not built): blank/«نقدي» customer on a cash sale
  (`name.isRequired` fires even when `!isDebt`); undo-on-delete needs a `CustomSnackBar` action slot.

- iter 3 (advisor pass, final): fixed the expense-gate logic (query-aware, not `matches.isNotEmpty`
  alone); added the metric re-layout + `inlineMoney:false` + drop-آجل-tone to the handoff; matched the
  empty/error views to `CustomEmptyView`/`CustomErrorView` (dropped the invented icon circle + filled
  retry → text retry w/ restore icon); re-rendered --full first then the 5-state run so populated.png
  stays 390×844; re-read 1.3× (nav «المديونيات» fits). Clean.

## States delivered
populated · empty · loading · error · search-miss (5th, demonstrates the P1-4 expense gating).
</content>
</invoke>


## Variant C

# sales/sales — variant C «الشريط» (the running tape · money-flow first)

## Plan (frontend-design: plan → review-against-brief)

**Thesis.** Tab 2 is the day's running tape. The shop thinks in money **in** (مبيعات) and **out**
(مصروفات); both carry a real time, so draw them as ONE interleaved chronological tape, newest first,
with a directional in(+)/out(−) accent per entry and the **amount leading** each line. Scope the tape
with a counted segmented control (الكل / آجل / مصروفات) instead of a fixed metric grid + a separate
expenses block. Boldness is spent only on the money-flow framing; everything else is quiet kit.

**Colour** — code tokens only (no new vars). In-accent = info (blue100 / blue700). Out-accent =
danger (red050 / red700). Sale amount grey950; expense amount red700 (danger reserved for outflow,
per audit). Badges keep tone semantics: كاش=info, آجل/آجل جزئي=warning, خالصة=success.

**Type** — Cairo only. Amount hero = money frame bold (~1.125rem amount / ~0.6875rem «ج.م»). إجمالي
اليوم hero = money frame large (~1.75rem). Meta = regular12 grey500. rem for text, px for the rest.

**Layout (ASCII, RTL — start = right):**
```
┌ AppBar ─────────────────────────────────────────┐
│ المبيعات                 [wallet⌾48]  [+ بيع جديد] │
├─ search ────────────────────────────────────────┤
│ 🔍 ابحث باسم العميل أو رقم الفاتورة أو اللوحة       │
├─ DayNavigator (arrows ≥48) ─────────────────────┤
│  ‹        النهارده · 25 سبتمبر        ›          │
├─ DaySummaryHeader (card) ───────────────────────┤
│  إجمالي اليوم                                      │
│  8,025 ج.م            ← hero, large money frame   │
│  ───────────────────────────────                 │
│  آجل  فاتورتين        مصروفات  2,800 ج.م  ← quiet  │
├─ ScopeSegments ─────────────────────────────────┤
│ [ الكل 9 ] [ آجل 2 ] [ مصروفات 3 ]                │
├─ FlowTape (DividedList, interleaved by time) ───┤
│ [+] 3,190 ج.م            [آجل]   ›               │
│     أحمد سيد · فاتورة 1065 · 3:40 م               │
│ [−] 2,500 ج.م            [مصروف] ›               │ (red)
│     إيجار المحل · 3:05 م                          │
│ [+] 950 ج.م              [كاش]   ›               │
│     محمود عبد الله · فاتورة 1064 · 2:15 م          │
│ …                                                │
└─────────────────────────────────────────────────┘
```

**Row anatomy (FlowTape).** leading 28px tinted token (+ info / − danger) → amount hero (line 1) +
meta (line 2: name · فاتورة no · time, plate isolated when present) → trailing badge (sale) / «مصروف»
outline chip (expense) + chevron. Amount leads; name is secondary — the reframe vs A/B. Chevron on
both row kinds (P2-6). Expense = red token + red amount; swipe→delete + tap→edit (SwipeExpenseEntry).

**States.** populated (scope=الكل, interleaved, scrolled folds in). empty (day nav + zeroed summary +
CustomEmptyView «مفيش فواتير النهارده»). loading (day nav + kit spinner, no skeleton). error
(day nav + CustomErrorView «مش قادرين نجيب مبيعات اليوم · جرّب تاني»).

## Review against the brief (anti-generic pass)
- No ALL-CAPS eyebrows, no 01/02 numbering, no gradient pills, no emoji, no middle-dot decoration
  (the «·» here is real meta separators the app already uses in `saleSubtitle`, not ornament).
- Boldness in ONE place: money-flow framing (in/out tokens + amount-led rows). Everything else is
  the plain kit the products anchor won with.
- Reuses anchor components: CustomSegmentedControl+counts, MetricTile, CustomBadge tones, DividedList,
  AppListTile, MoneyText frame, CustomEmptyView/ErrorView, kit spinner, back chevron right. No new
  colour/font/theme. Danger stays the single loud surface (expense out), matching products' discipline.
- ARB terms verbatim: إجمالي اليوم / مصروفات / آجل, فاتورة, كاش/آجل/آجل جزئي/خالصة, النهارده.

## Code-verified facts (from cubit/state/tiles)
- `SalesLoaded.total` = Σ sale totals (gross, expenses NOT subtracted). My data → **8,025 ج.م**.
- `expensesTotal` = Σ expense.amount, shown red via `AppTone.danger`, **no «−» on the number**
  (AppFormat stores no negative) → **2,000 ج.م**.
- `debtCount` = `sales.where(isDebt).length` — **includes خالصة** (paidOff is still `isDebt`). So the
  «آجل» metric AND the «آجل» segment use the SAME predicate `isDebt`. My 6 sales: 3 isDebt
  (آجل + آجل جزئي + خالصة) → **آجل 3**, so metric «3 فواتير» and segment «آجل 3» agree.
- Badge predicates (`sale_text.dart`): cash=`!isDebt`; debt=`isDebt & paid==0`; partial=`isDebt &
  0<paid<total`; paidOff=`isDebt & remaining==0`. Tones: cash=info, debt/partial=warning, paidOff=success.
- Partial keeps `salePaidLine` «مدفوع {paid} · باقي {remaining}» (warning tone). `lineCount` kept as a
  quiet tail on the sub line via `saleLines` («صنفين» etc.), demoted under the amount.
- Row data (interleaved by time, newest first): الكل 9 = 6 sales + 3 expenses.
  | time | row | kind | amount |
  |---|---|---|---|
  | 3:40 م | أحمد سيد · فاتورة 1065 | آجل | 3,190 |
  | 3:05 م | إيجار المحل | مصروف | 1,500 |
  | 2:15 م | محمود عبد الله · فاتورة 1064 | كاش | 950 |
  | 1:40 م | ورشة الحاج مجدي · فاتورة 1063 · لوحة ٤٨٢١ ق ن ر | آجل جزئي (مدفوع 900·باقي 1,000) | 1,900 |
  | 1:05 م | حسن علي · فاتورة 1062 | كاش | 520 |
  | 12:30 م | كهرباء | مصروف | 350 |
  | 11:40 ص | كريم مصطفى · فاتورة 1061 | كاش | 215 |
  | 10:20 ص | (بدون وصف → «مصروف») | مصروف | 150 |
  | 9:45 ص | محل البركة · فاتورة 1060 | خالصة | 1,250 |

## Corrections from advisor (folded in)
- **Bottom NavigationBar** (5 tabs) in ALL states; RTL from right: الرئيسية · المبيعات(sel) · المنتجات ·
  المديونيات · الإعدادات.
- **Glyph collisions fixed:** «مصروف» app-bar action = **banknote `e052`** (wallet e204 = المديونيات tab,
  receipt e3d3 = المبيعات tab). «بيع جديد» = plus e13d. New `AppIcons` entry: banknote.
- **Chevrons (HTML, no auto-mirror):** prev-day (right) = `e06f`; next-day (left, disabled at today) =
  `e06e`; row open chevron (row end = left) = `e06e`.
- **DayNavigator two-line title** kept: «النهارده» over «الجمعة 25 سبتمبر 2026» (not a dot chain).
- **+/− only in the leading token**, never on the amount (a «+» on an unpaid آجل would read as cash in;
  avoids RTL minus placement). Expense amount red via colour, no sign.
- **No «مصروف» chip on expense rows** — red − token + red amount already encode it; untitled falls back
  to «مصروف» as the title, so a chip would say it twice.
- **Error** uses real `genericError` «حصلت مشكلة، حاول تاني» + `retry` «حاول تاني» (not invented copy).
- **Summary compressed** to hero + one quiet row (~96px) so ≥4 tape rows show at 1× under the 5-tab bar.

## Departures from the scope note (for the decision stage)
- FAB → app-bar actions (audit P1-2 / directions: no lone FAB).
- «نقدي» cash label → not used; blank-customer cash sale is an owner data-model decision (directions).
- «مفيش مبيعات النهارده» → **«مفيش فواتير النهارده»** (audit P2-11: keep «فواتير», don't swap to «مبيعات»;
  today-branch of `noSalesOnDay` for warmth — tiny new ARB variant).
- Search-miss (P1-4, no required state): the single tape gates BOTH kinds — counts go «الكل 0 / آجل 0 /
  مصروفات 0» and the tape body shows «مفيش نتايج», so no unfiltered expenses leak.

## New AppIcons entries this variant needs (Lucide, exist in font)
- `banknote` `e052` — «مصروف» app-bar action (avoids wallet/receipt tab collisions). The ONLY new entry.
- FlowTape in/out tokens use existing `add` (e13d) «+» and `remove` (e11c) «−» — no new icons.

## Component mapping note (for the decision stage)
- **DaySummaryHeader** is built as a `SectionCard` + `MoneyText` hero + one quiet row, NOT a literal
  `MetricTile` trio — this sidesteps P2-7 (`MetricTile` wraps its value in a `FittedBox(scaleDown)` that
  defeats the text-scale axis). Labels stay the ARB terms إجمالي اليوم / آجل / مصروفات.

## Iterations

- **iter 1** — Built all 4 states from the plan. Rendered + read sheet and 1.3×. Saw: layout holds,
  no overflow/clip, Cairo loaded, إجمالي اليوم hero dominant, interleaved tape reads amount-first,
  plate isolated, partial paid-line shows, bottom nav + day-nav targets ≥48. Segments «الكل 9 / آجل 3 /
  مصروفات 3» fit even at 1.3×. Three fixes: (a) the tape «+/−» tokens clashed in meaning with the
  app-bar «+ بيع جديد» (create) — switched to directional **arrows** (down=in blue, up=out red), which
  also strengthens the «شريط/tape» metaphor; (b) row chevron colour `outline`→`onSurfaceVariant`
  (grey400 ~2.8:1 was under the 3:1 boundary; grey500 ~4.6:1); (c) tightened empty subtitle copy.
- **iter 2** — Re-rendered with arrow tokens. Read the single populated render only — missed defects.
- **iter 3** — Full re-check (sheet + 1× full + 1.3× full, all 9 rows). Fixes: (a) **ScopeSegments
  42→48dp** (brief rule 5 / kit min-48); (b) the 1063 time wrapped «م» to its own line — split the row
  meta into a **name line** (+ bidi plate) and a **sub line** with the time in a `nowrap` span, and the
  plate now uses **Latin digits «ق ن ر 4821»** (was Arabic-Indic «٤٨٢١», a hard-rule break); (c) **built
  `lineCount`** («صنفين»/«صنف واحد»/«3 أصناف») quietly on the sub line (was claimed, not drawn);
  (d) empty «0 فواتير»→**«0 فاتورة»** (matches `invoiceCount` `=0`); (e) dropped the invented **error
  subtitle** (CustomErrorView is message+retry only) and tinted the error icon danger; (f) **reverted the
  in/out tokens to «+/−»** to follow the explicit spec (task + directions say «in(+)/out(−)»); the
  app-bar «+ بيع جديد» clash is mild — different context (filled labelled button vs 30px tinted row chip)
  — and arrows carried a false trend reading (red ↑ = "costs rising"); (g) snapped stray px
  (3/5/9/11/24/32) to the AppSpacing scale. Re-rendered: clean, no overflow at 1× or 1.3×, all four
  badges + plate + paid-line present. Stopped at 3 (max).

## Audit coverage (sales/sales)
P1-1/2 day arrows + both actions ≥48 ✓ · P1-3 distinct glyphs (banknote vs filled +) ✓ · P1-4 search
gates the single tape (counts→0, «مفيش نتايج»), nothing leaks ✓ · P1-5 amount is the scan anchor, leads
each row ✓ · P2-6 chevron on both row kinds ✓ · P2-7 no FittedBox shrink, summary wraps/grows ✓ ·
P2-8 no duplicate expense total ✓ · P2-9 إجمالي اليوم dominant, آجل/مصروفات quiet, count untinted ✓ ·
P2-10 plate shown, bidi-isolated ✓ · P2-11 kept «فواتير» ✓.
"What works" kept: badge tone semantics, next-day disabled at today, money frame + Latin digits,
two distinct empties, kit reuse.
</content>
</invoke>
