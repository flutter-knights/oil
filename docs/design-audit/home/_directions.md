# Home — variant directions (a, b, c)

Three families for the one surface `home/home` (tab 1). Brand fixed and light-only, so families
differ by **information architecture and interaction** — density, the primary object, which figures
lead vs. demote, where a tap goes — never by colour or font. All Flutter / Material-3 + oil-kit
implementable; the 5 tabs, routes and the composed streams stay. Home owns no data: it reuses
products, sales and debts kit against the siblings already consolidated.

Anchor = products; sales and debts are complete. Reuse marked against `../products/_components.md`,
`../sales/_components.md`, `../debts/_components.md`.

Skills: `frontend-design:frontend-design` (plan → review-against-brief), `design:ux-copy`.

## Baseline — every family fixes these (family lines carry only what's distinct)

**The three P1s (every family must resolve all three):**
- **«عرض الكل» dead-ends** — home already lists *every* running-low item uncapped, and products has no
  low filter. **Drop the link** (nothing more to show); if a navigation affordance stays it reads
  «المنتجات» and goes honestly to the products tab, never implies a filtered view.
- **Barren empty state** — split the one empty into two, from a cheap `isEmpty` flag off `watchAll()`
  (not a new feature): **fresh shop** → `CustomEmptyView` + an action to `/new-product` (existing
  route); **healthy shop** (sold out of nothing, no debts) → a quiet all-clear «كله تمام» — never a
  welcome shown to a running shop.
- **1.3× breaks the tiles** — reuse **sales §9**: the `MetricTile` `FittedBox(scaleDown)` guard flag so
  the dominant value **grows** at scale instead of shrinking, and the label 11→12px. Home is named in
  §9's blast radius — don't re-derive it.

**Shared P2 backlog:**
- **Stock tone stays in `danger`** — do **not** adopt the audit's P2-8 «warning for الحد»; it fights the
  anchor (products §1: "never amber; shortage = danger", `widgets.md` shortage = danger). Separate low
  from negative *inside* danger: **low** = soft `danger.container` **StockPill** «قرب يخلص» + number;
  **negative** = solid danger pill + «سالب … · راجع العدّ» copy.
- **StatusRail only on `isNegative` rows** (debts C4 logic): every home low-stock row is *already* low,
  so a danger rail on every row carries no signal — reserve the 4px rail for true negatives.
- **Debt figure is tappable** → `context.go(debtsPath)` (existing route); the most urgent money figure
  must not dead-end while the low-stock card links out.
- **Term drift** — one noun for one destination. Nav tab = «المديونيات»; align the home figure's label to
  the debts group's `TotalHeroHeader` label «إجمالي الديون» (debts §3) rather than a third noun
  «الديون المستحقة».
- **MergeSemantics** on each metric so a tile is one TalkBack stop, matching the merged rows below.
- **Customers grouped** through `AppFormat` (not `'${state.customers}'`); caption disambiguated to
  «اشتروا الشهر ده» (they bought this month, per `watchMonthCustomers`).
- **Backup pill** (`BackupStatusChip`, P2-11) — the blue700-on-blue600 pill nearly merges with the hero:
  give it a **white/surface fill or a white 1px boundary**; and flag state — pending/stale uses
  **warning ink** (`amber700`, which passes only on white), reading `BackupCubit.pending`/`today`.
- **Footer legend** «النقص بالجراكن المقفولة…» — make it size-aware (جركن↔عبوة on `countsBottles`, reusing
  the products ARB set) or drop it; never show the «بالسالب» clause when no negative row is present, and
  drop the `·`/`=` dev-note punctuation.

**Kit reuse (name once):** `MetricTile` (sales §9 flag), **StockPill** + **StatusRail** (promoted to
core by sales §1/§2), `CustomBadge` (soft danger + solid danger), `SectionCard`, `DividedList`,
`AppListTile`, `MoneyText`, `HomeHeader` (the blue hero), `BackupStatusChip`, `CustomEmptyView`.
Keep **all** data in every family: shop name, date, backup pill, debt total + debtor count, customers
this month, low-stock rows with stock line + threshold/negative. Demote freely; drop nothing. **No FAB**
(products C's FAB lost; sales kept "no FAB"). **No** today's-sales/profit tile (scope guard #27), **no**
row→product-detail (no such screen).

---

## Family A — «لوحة اليوم» (dense board · everything above the fold)

**Thesis.** The home screen is a counter dashboard, not a page of cards. Compress the hero to one line,
turn the two metric tiles into **full-width ruled rows** in a `DividedList`, and render low stock as the
products dense `_ProductRow` ledger with no card chrome. Full-width rows survive 1.3× structurally (a
row grows down, it never has to shrink a number sideways), and the whole day — money owed, customers,
every low item — fits one thumb-scroll. Density is the point; whitespace is the cost.

**Component vocabulary**
- **CompactHero** → `HomeHeader` slimmed — shop name + `AppFormat.date` on one line, `BackupStatusChip`
  (white-fill) trailing; no second hero band.
- **MetricLedger** → `DividedList` of two full-width ruled rows: **debt row** (`MoneyText` md danger +
  «{n} عملاء» count, whole row → `debtsPath`), **customers row** (count neutral, «اشتروا الشهر ده»).
  Replaces the two-up `MetricTile` grid; one stop each via `MergeSemantics`.
- **LowStockLedger** → products `_ProductRow` reused card-less (`StockPill` + `StatusRail` on negatives),
  under a `SectionHeader` «قرب يخلص» + count badge; no «عرض الكل», no card.
- **AllClearRow / FreshEmpty** → quiet success row when nothing is low; `CustomEmptyView` for a fresh shop.

| surface | distinct treatment |
|---|---|
| `home/home` | Compact one-line hero; metrics become two full-width `DividedList` rows (debt row danger + tappable → debts, customers row quiet) which **fixes 1.3× structurally**; low stock is a card-less `_ProductRow` ledger under a counted `SectionHeader`. P1s: «عرض الكل» dropped (ledger is uncapped), empty split into fresh (`CustomEmptyView`→new-product) vs. healthy all-clear, tiles→full-width rows so scale grows them. |

---

## Family B — «نفس الشكل، مظبوط» (conservative evolution · lowest risk)

**Thesis.** Today's home, corrected — not rethought. Keep the blue hero, the two-up `MetricTile` grid
and the white `LowStockCard` exactly where they are; spend the whole budget closing the audit's P1/P2s
with the existing kit. The owner ships this fastest with the least behavioural surprise: every change is
additive to the structure already on screen.

**Component vocabulary**
- **TwoUpMetrics** → the existing `MetricTile` ×2, now with the §9 FittedBox flag (value grows at 1.3×),
  `MergeSemantics`, grouped customers, and a **tappable debt tile** → `debtsPath`; label «إجمالي الديون».
- **KeptLowStockCard** → `SectionCard` + `DividedList` unchanged in shape; rows gain `StockPill` (soft
  danger low / solid negative) and `StatusRail` on negatives; legend made size-aware or dropped.
- **HonestLink** → «عرض الكل» removed (uncapped list); header keeps only the count badge.
- **FreshEmpty / AllClear** → `CustomEmptyView` (fresh → new-product) vs. quiet «كله تمام» (healthy).
- **PillFix** → `BackupStatusChip` white-fill + warning-ink pending state.

| surface | distinct treatment |
|---|---|
| `home/home` | Keep hero + two-up tiles + low-stock card; apply the §9 flag + MergeSemantics + grouped customers (fixes 1.3×), make the debt tile tappable, unify to «إجمالي الديون», swap inline red text for `StockPill`, make the legend size-aware, white-fill the backup pill. P1s: «عرض الكل» removed, empty split fresh/healthy, §9 flag grows the tile value at scale. |

---

## Family C — «محتاج منك» (bolder rethink · one prioritised attention feed)

**Thesis.** Home is not a set of parallel metrics — it is the answer to "what needs me today?". Make the
primary object a single prioritised `DividedList`, ordered by urgency: negative stock first, then the
debt owed, then running-low items, then a backup-pending row. Each entry is one uniform `AppListTile`
(leading tone icon · what · the live figure · tap → the existing tab that acts on it), so the whole
screen reads top-to-bottom as a worklist. Customers — context, not an action — move to a hero subline.
Boldness is spent on one idea: the screen is a queue of things to do, nothing else changes.

**Component vocabulary**
- **HeroWithCustomers** → `HomeHeader` carries «{n} عميل اشتروا الشهر ده» as a subline (the customers
  figure demoted from a tile), plus the white-fill `BackupStatusChip`.
- **AttentionFeed** → `DividedList` of **_AttentionRow** (feature-local), ordered: negatives → debt →
  low → backup-pending.
- **_AttentionRow** → uniform `AppListTile`: leading tone icon, title, trailing signal (`MoneyText` /
  count / `StockPill`), whole row → an existing tab (`debtsPath`, `productsPath`, backup sheet). Debt row
  danger money; low rows `StockPill`; negatives carry the `StatusRail`; backup-pending row `warning`.
- **AllClearState** → quiet success «كله تمام · مفيش حاجة محتاجة منك» when the feed is empty (healthy).
- **FreshEmpty** → `CustomEmptyView` → `/new-product` for a brand-new shop.

| surface | distinct treatment |
|---|---|
| `home/home` | One prioritised `DividedList` of `_AttentionRow`s (negatives → debt → low → backup-pending) is the whole body; customers demote to a hero subline; every row routes only to an existing tab. P1s: no «عرض الكل» (the feed *is* the full worklist), empty = fresh (`CustomEmptyView`) vs. healthy all-clear, and uniform `AppListTile` rows grow down at 1.3× (no FittedBox tiles). Keeps the debt figure on a white row surface so its danger ink survives (never on the blue hero). |
