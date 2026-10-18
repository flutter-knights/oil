# Sales — variant directions (a, b, c)

Three families for `sales/sales`, `sales/new-sale`, `sales/sale-line-sheet`,
`sales/stock-shortage-sheet`, `sales/expense-sheet`, `sales/invoice`.
Brand fixed and light-only, so families differ by **information architecture and interaction** —
density, grouping, where create/edit/delete live, sheet-vs-screen, how the day is summarised — never
by colour or font. All Flutter / Material-3 + oil-kit implementable; the 5 tabs, routes and sheets stay.

Skills: `frontend-design:frontend-design` (plan → review-against-brief), `design:ux-copy`.

## Anchor group = products (stay consistent)

Reuse the decided products components; don't reinvent (`$DA/products/_components.md`, `_summary.md`):
- **StockPill** (`_components.md §1`) — danger-container fill + danger ink; `low` = «قرب يخلص»,
  `negative` = «سالب … · راجع العدّ». The **only** danger surface. `قرب يخلص` is **danger, never amber**
  (follows `_components.md`, which overrides the task's "warning" aside). Used here by the sale-line and
  shortage sheets for the over-sell number.
- **CustomBadge outline** (`§2`) — the quiet chip. Here the payment badge keeps its own tone semantics
  (كاش=info, آجل / آجل جزئي=warning, خالصة=success) from the widgets.md tone table — reuse, don't restyle.
- **CustomSegmentedControl + counts** (`§3`) — the scoping pattern the products list won with. Counts
  track the live query. (C uses it to scope the day; new-sale's كاش/آجل already is one.)
- **FormFooter + `primaryTone`** (`§4`) — a non-destructive confirm primary is **`warning` (amber)**, not
  danger (products conflict #5). The shortage «أضِف برضه» is warning; **expense «حذف» is genuinely
  destructive → `danger`**.
- **AppBottomSheet + FormFooter confirm** (`§6`), **SectionHeader in-card groups** (`§7`),
  **SectionCard forms**, `AppScaffold`, `AppSearchBar`, `DividedList`, `AppListTile`, `MetricTile`,
  `MoneyText` («ج.م» frame), `CustomEmptyView` / `CustomErrorView`, kit `CircularProgressIndicator`
  loading (no skeleton — products conflict #7). Back chevron on the **right** (RTL, conflict #6).

Match products' radii (`AppRadii`), tones (`AppTone`), row anatomy, bidi isolation (`AppFormat.isolate`
for plates, Latin grades, money) and `AppSpacing`.

---

## Baseline — every family fixes these (family lines carry only the *distinct* treatment)

The six audits share one P1/P2 backlog; each family resolves all of it.

**sales/sales**
- Day arrows and both create actions → **≥48dp** (today 36dp); keep the app-bar-action pattern Products
  uses — no lone FAB (audit P1-1/2).
- The two create buttons get **distinct glyphs** — keep `+` for «بيع جديد», a wallet/receipt glyph for
  «مصروف» (today both `AppIcons.add`) (P1-3).
- **Gate expenses on search**: hide the expenses block (or show "no match") when the query has no hits —
  no unfiltered expenses under «مفيش نتايج» (P1-4).
- The **sale total is the scan anchor** — lift to `TS.bold15` / money frame, demote the lines-count line (P1-5).
- Metric row re-weighted: **«إجمالي اليوم» dominant** (large), «آجل» and «مصروفات» quiet; don't tint a
  **count** red/amber; drop the duplicate expenses total on the section header (P2-7/8/9). Keep the ARB
  terms «إجمالي اليوم» / «مصروفات» / «آجل» verbatim.
- Show **plate** in the subtitle when present, bidi-isolated (searchable but invisible today) (P2-10).
- Consistent chevron affordance across sale and expense rows (P2-6).

**sales/new-sale**
- **Discard guard**: confirm-discard sheet when `lines` is non-empty before «إلغاء» / back pops (P1-2).
- Empty-lines gets an **inline prompt / dashed add-row**; lift the add button; raise the add-a-line error
  to `regular12` and attach it to the button (P1-3).
- Remainder «الباقي آجل» → **neutral/info tint, not danger** nested in the amber callout; drop its
  `FittedBox` so it grows at 1.3× (P1-4).
- Debt field pairs drop to one-per-row at 1.3×; fields disabled during save.

**sales/sale-line-sheet**
- Move **«متاح» beside the stepper** (today buried as picker helper) and show a **live over-sell warning
  there** before the sheet closes, reusing `shortageNote` — stop the post-close surprise (P1-1/2).
- **Gate qty + price until a product is picked** (P1-3). Price field gets the required `*` (P2-2).

**sales/stock-shortage-sheet**
- The **result «سالب 2 لتر» must dominate** — draw it as the **StockPill negative** state (danger),
  not a third-equal 15px tile; the two inputs become **bordered** context, not faint filled blocks (P1/P2).
- Primary «أضِف برضه» = **warning** tone (header stays danger, per the tone table).

**sales/expense-sheet**
- **Autofocus** the amount; `textInputAction` chain amount→next→الوصف→done→submit (P1-2).
- Hint moves **into the field** («مثلاً: إيجار، كهرباء، نقل»); «ج.م» suffix SemiBold ~half (P1-3, P2-3).
- **Delete never fires instantly** — danger (not ghost) + a destructive-confirm or an undo (P1-1).
- Subtitle via `relativeDay` «هيتسجل على النهارده / امبارح» (P2-2).

**sales/invoice**
- **Cost/profit reassurance caption** «التكلفة والربح مش بيظهروا على الفاتورة» (muted, new ARB) (P1-1).
- **Labelled loading** «بنجهّز الفاتورة…» with the footer height **reserved** so it doesn't jump (P1-2).
- Subtitle → plain «معاينة قبل الطباعة» (drop «PDF · A5») (P2-3); framed A5 with `AppSpacing.s16` gutter
  + `outlineVariant` edge (P2-6); preview-specific error line (P2-5).

**Owner decisions (not a family — data-model changes):**
- **Blank/«نقدي» customer on a cash sale** (today `name.isRequired` fires regardless of `isDebt`) — a
  cubit/validation change; flag, don't build (new-sale audit P1-1).
- Undo-on-delete needs an action slot on `CustomSnackBar` (kit change, as in products-A's footnote).

---

## Family A — «يومية المبيعات» (the day-book · dense · fastest for a busy counter)

**Thesis.** The sales tab is the shop's day-book: a tight chronological ledger where the **amount is the
loudest thing** and one glance gives the day's shape. Tightest readable rows, a **leading accent rail
that fires only on an unpaid آجل** (mirroring the products health rail — quiet when there's nothing to
flag), the total as the trailing scan anchor, and a compact day strip + toolbar. new-sale is a card-less
ruled fast-entry flow (products-A form idiom); the sheets are dense and keypad-first. One tap to every
action — the expense row's ⋮ fuses edit and delete-confirm into a single surface.

**Component vocabulary**
- **LedgerRow** → `AppListTile` + a **4px leading rail, warning only for آجل / آجل جزئي** (none on
  كاش/خالصة); mirrors products StatusRailRow. The payment `CustomBadge` stays (don't double-encode on كاش).
- **AmountAnchor** → `MoneyText` trailing, `TS.bold15` money frame — the row's scan anchor.
- **DayStrip** → compact `DayNavigator`, 48dp arrows + inline relative date, in one toolbar line.
- **MetricLedgerBar** → `MetricTile` row, **«إجمالي اليوم» `large`**, «آجل» + «مصروفات» quiet (bordered).
- **ToolbarActions** → app-bar `[+ بيع جديد]` + `[wallet مصروف]`, distinct glyphs, ≥48dp.
- **RuledSaleForm** → card-less `SectionHeader` hairline groups (العميل / الأصناف / الدفع) — products-A idiom.
- **ExpenseRowSheet** → expense row trailing `⋮` → `showAppBottomSheet` **fusing edit + delete-confirm**
  (one tap fewer); danger «حذف المصروف». Sale rows carry **no ⋮** (only action is open-invoice → would
  invent features, brief rule 10).

| surface | distinct treatment |
|---|---|
| `sales/sales` | Dense ~56px LedgerRows, warning rail only on unpaid آجل, AmountAnchor trailing; MetricLedgerBar (one big إجمالي اليوم); compact DayStrip toolbar; expenses a tight tail section, each with a trailing ⋮ → fused edit/delete sheet. |
| `sales/new-sale` | One card-less ruled scroll (العميل / الأصناف / الدفع by hairline rules); sticky «حفظ وإصدار الفاتورة»; inline dashed add-row; top-to-bottom tab order + numeric keypads for counter speed. |
| `sales/sale-line-sheet` | Dense picker→unit→qty→price; «متاح» sits beside the stepper and turns into the **StockPill warning** live as qty drives it negative; qty/price gated to a picked product. |
| `sales/stock-shortage-sheet` | Two **bordered** input tiles (المطلوب / المتاح) above a **full-width StockPill-negative** result that owns the sheet; `FormFooter(primaryTone: warning)` «أضِف برضه». |
| `sales/expense-sheet` | Keypad-first: autofocus amount, action chain, hint in-field; reached from the «مصروف» toolbar action and the row ⋮; delete lives in the **fused ⋮ sheet**, not the footer. |
| `sales/invoice` | Minimal dense chrome, Print primary (A5 kept, thermal deferred); labelled loading with reserved footer; muted cost/profit caption; framed A5. |

---

## Family B — «نفس الشكل، مظبوط» (conservative evolution · lowest risk)

**Thesis.** Today's sales flow, corrected — not rethought. Keep the `AppScaffold`, the white-card sale
rows, the metric row, the day navigator, the three-`SectionCard` form and the three sheets exactly where
they are; spend the whole budget closing the audit's P1/P2s with the existing kit. Mirrors products-B,
the form and sheet winner: every change is additive to what's already on screen.

**Component vocabulary**
- **CountedMetricRow** → the existing `MetricTile` row, re-weighted: «إجمالي اليوم» `large`, «آجل» +
  «مصروفات» quiet; duplicate expense total dropped.
- **DistinctActionButtons** → the two app-bar buttons at `ButtonSize.regular`+ (≥48) with distinct glyphs.
- **SaleCardRow** → the existing `AppListTile` card + payment `CustomBadge`, total lifted to `TS.bold15`,
  plate shown (isolated) when present, chevrons made consistent.
- **GatedExpenses** → the current expenses section, hidden on a search miss.
- **SectionedSaleForm** → the three `SectionCard`s kept; empty-lines prompt + lifted add, neutral
  remainder tint, discard-confirm guard.
- **ConfirmSheetsAsIs** → shortage / line / expense sheets unchanged in shape; only the defects fixed.

| surface | distinct treatment |
|---|---|
| `sales/sales` | Keep card list + metric row + day nav; re-weight metrics, lift the total, distinct action glyphs, show plate, gate expenses on search, match chevrons. |
| `sales/new-sale` | Keep the three `SectionCard`s (العميل / الأصناف / الدفع); add the empty-lines prompt + lifted add button, neutral remainder tint, discard guard, 12px attached error. |
| `sales/sale-line-sheet` | Keep the picker→unit→qty→price flow; only move «متاح» beside the stepper with the live StockPill warning, gate qty/price, mark price required. |
| `sales/stock-shortage-sheet` | Keep the three-tile row but make «بعد البيع» the **StockPill negative** (dominant), the two inputs **bordered**; `primaryTone: warning`. |
| `sales/expense-sheet` | Keep the sheet; add autofocus + action chain + in-field hint, relativeDay subtitle, and turn **«حذف» into a danger text button + destructive-confirm** (row-tap opens edit, delete stays in the footer). |
| `sales/invoice` | Keep the chrome order (Print primary, Share ghost); add the caption, labelled loading + reserved footer, plain subtitle, framed paper. |

---

## Family C — «الشريط» (the running tape · bolder rethink · money-flow first)

**Thesis.** Reframe tab 2 as the day's running tape: the shop thinks in money **in** (مبيعات) and **out**
(مصروفات), and both carry a real `spentAt` time, so present them as **one interleaved chronological tape**
with a directional in(+)/out(−) accent per entry, **scoped by a counted segmented control**
(الكل / آجل / مصروفات) instead of a fixed metric grid plus a separate expenses block. The amount leads
each line. new-sale becomes a short **stepped flow** so the dense payment block never competes with the
أصناف list at full width (products-C idiom); the line sheet leads with the stock-health readout; the
shortage sheet becomes a decision card with the negative as its hero. **Boldness is spent only on the
money-flow framing** — everything else stays quiet kit, and the metric *labels* stay the ARB terms
«إجمالي اليوم» / «مصروفات» / «آجل» (no coined «الداخل/الخارج»).

**Component vocabulary**
- **DaySummaryHeader** → `MetricTile` trio, **«إجمالي اليوم» dominant**, «آجل» + «مصروفات» quiet — kept
  ARB labels; sits under the day navigator as the tape's header.
- **ScopeSegments** → `CustomSegmentedControl` with counts «الكل 12 / آجل 2 / مصروفات 3» (products' winning
  pattern, not ChoiceChips); counts follow search, which also gates the tape.
- **FlowTape** → one `DividedList` interleaving sales + expenses by `spentAt`, each row a directional
  **in(+ info) / out(− danger)** accent; **amount leads** the line, name/invoice meta secondary.
- **SteppedSaleFlow** → new-sale as `SectionCard` steps (العميل → الأصناف → الدفع) with `FormFooter` paging
  «التالي» → «حفظ وإصدار الفاتورة» (mirrors products-C SteppedForm).
- **StockHeroLineSheet** → the add-line sheet leads with the «متاح / بعد البيع» readout (StockPill) as the
  hero beside the stepper; live over-sell warning in place.
- **DecisionShortageCard** → the shortage sheet as one decision: the **StockPill negative is the hero**,
  inputs collapse to a single context line «المطلوب 6 · المتاح 4»; `primaryTone: warning`.
- **SwipeExpenseEntry** → an expense tape entry is `Dismissible` → delete-confirm; tap → edit sheet.
- **ShareFirstInvoice** → Share is the **primary** act (no counter printer; thermal deferred), Print secondary.

| surface | distinct treatment |
|---|---|
| `sales/sales` | DaySummaryHeader + ScopeSegments over **one interleaved FlowTape** (in/out accents, amount-led); «بيع جديد» / «مصروف» stay app-bar actions (≥48, distinct glyphs); search scopes the tape so nothing leaks. |
| `sales/new-sale` | SteppedSaleFlow — العميل → الأصناف → الدفع, `FormFooter` pages «التالي» then «حفظ وإصدار الفاتورة»; the payment block never shares width with the lines; discard guard on back. |
| `sales/sale-line-sheet` | StockHeroLineSheet — the stock readout is the **hero** beside the stepper; qty/price gated to a picked product; live StockPill warning replaces the post-close surprise. |
| `sales/stock-shortage-sheet` | DecisionShortageCard — the StockPill negative is the full hero, inputs collapse to one context line; «أضِف برضه» warning primary, «عدّل الكمية» default. |
| `sales/expense-sheet` | Same corrected sheet, but reached from a **swipe-to-delete** tape entry (confirm) and tap-to-edit; autofocus + chain + in-field hint. |
| `sales/invoice` | **Share primary**, Print secondary; reassurance caption, labelled loading + reserved footer, framed paper. |
