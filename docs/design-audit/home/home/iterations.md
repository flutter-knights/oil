# home/home — iterations

## Variant A

### home/home — variant A — «لوحة اليوم» (dense board)

## Plan → review-against-brief (frontend-design, before coding)

Brand/type/colour are **fixed** (blue600 hero, Cairo, Lucide, light-only). Distinctiveness is spent on
**IA + density**, not a new visual identity — the generic-design tells (cream+serif, dark+acid, cards-kit)
are all off-limits here by the brief, and that is correct for an Operate-mode shopkeeper tool. So the plan
is an IA plan, reviewed against the audit + directions.

**Thesis.** Home is a counter dashboard, not a page of cards. Slim the hero, turn the two metric tiles
into full-width ruled rows in a `DividedList`, render low stock as the products card-less `_ProductRow`
ledger. Everything the shopkeeper needs this morning fits one thumb-scroll. Density is the point.

### Tokens (all from the fixed system — no invention)
- Colour: `--c-primary` hero; danger ink for money/alarm; neutral grey meta; white card surfaces on grey page.
- Type: Cairo 400/500/600/700; money frame = amount bold + «ج.م» ~half-size SemiBold.
- Layout (ASCII):
  ```
  [ blue hero: شم الجنزوري …            [backup chip] ]   compact, slim padding
  [ date (muted on blue)                                ]
  -------------------------------------------------------- grey page
  ┌ card: MetricLedger (DividedList) ───────────────────┐
  │ 💳 إجمالي الديون        12,400 ج.م  على 5 عملاء  ‹  │ danger, whole row → debts
  │ ── divider ──                                       │
  │ 👥 العملاء                     143  اشتروا الشهر ده │ quiet, not tappable
  └─────────────────────────────────────────────────────┘
   قرب يخلص  [3]                                          SectionHeader + count, no عرض الكل
  ┌ card-less ledger ───────────────────────────────────┐
  │▌Castrol GTX 20W-50 — 4 لتر   [بالسالب]              │ rail danger (negative only)
  │  0 جركن · سالب 2 لتر · راجع العدّ                    │
  │ Valvoline … — 4 لتر   [قرب يخلص · جركنين] [الحد 3]  │ soft StockPill, no rail
  │ Mobil Super 1 0W-20 — 1 لتر  [قرب يخلص · عبوتين]…   │
  └─────────────────────────────────────────────────────┘
  [ nav: الرئيسية* المبيعات المنتجات المديونيات الإعدادات ]
  ```

### Kit reuse (don't reinvent)
- `HomeHeader` slimmed (CompactHero) + `BackupStatusChip` **white-fill** (P2-11).
- `MetricLedger` = `DividedList` of 2 full-width ruled rows (`MergeSemantics` each). Replaces the 2-up
  `MetricTile` grid → **fixes 1.3× structurally** (rows grow down, no FittedBox to shrink the number).
- `LowStockLedger` = products `_ProductRow` reused **card-less**: StockPill + StatusRail (negatives only),
  under a counted `SectionHeader`.
- `StockPill` (products §1 / sales §1): soft `danger.container` «قرب يخلص» for low; solid danger «بالسالب»
  for negative. Never amber (directions P2; shortage = danger).
- `StatusRail` (sales §2) only on `isNegative` rows (directions: a rail on every already-low row = no signal).
- `CustomEmptyView` (fresh shop → /new-product), kit spinner, `CustomErrorView` + retry.

### Review against brief — where my first instinct was the generic default, and the fix
- **Debt label noun.** Task scope quotes «الديون المستحقة»; directions P2-5 + debts `TotalHeroHeader` +
  nav «المديونيات» resolve the term-drift to **one noun per destination**. → use **«إجمالي الديون»**
  (matches the debts tab the row taps into). Logged as a deliberate deviation from the scope's quoted label.
- **Customers caption.** Scope quotes «الشهر ده»; audit P2-10 + ux-copy clarity → **«اشتروا الشهر ده»**
  (disambiguates new-vs-bought; code = `watchMonthCustomers`).
- **عرض الكل.** Dropped (P1-1): the ledger is uncapped, nothing more to show; no honest-link needed since
  the ledger already *is* every running-low item.
- **Empty split.** Required `empty` key = **fresh shop**: the two metric rows still render at zero
  («مفيش ديون» quiet, 143→0), and a `CustomEmptyView` replaces the ledger with a **ضيف منتج** action to
  `/new-product` (P1-2). Healthy all-clear (debts/customers exist, nothing low) = same layout with the
  ledger replaced by one quiet success row «كله تمام» — not a separate required state; noted, not a 5th section.
- **Footer legend** dropped (P2): it read like a dev note («·»/«=»); the StockPill copy now carries low-vs-
  negative inline, so the legend is redundant.
- No profit/today's-sales tile (scope guard #27). No FAB. No row→product-detail.

## Real ARB quoted (not invented)
`appTitle` «محل الجنزوري للزيوت» · `debtsTotal` «إجمالي الديون» (the debts-tab total label — unifies the
noun, P2-5) · `homeDebtors` plural «على 5 عملاء» / «على عميلين» / «مفيش ديون» · `homeCustomers` «العملاء» ·
`lowStockHeader` «قرب يخلص» · `lowStockNegative` «بالسالب» · `lowStockMin` «الحد {n}» · `stockJerrycans`/
`stockBottles` size-aware «جركنين»/«عبوتين»/«3 جراكن» · `stockNegative`+`stockNegativeLitres`+`stockRecount`
«سالب 2 لتر · راجع العدّ» · `productsEmpty` «لسه مفيش منتجات» · `newProduct` «منتج جديد» · `backupPill`
«آخر نسخة 2:14 م» · `retry` «حاول تاني».

## New copy — log as ARB proposals (design:ux-copy, app's Egyptian register)
| key (proposed) | copy | why |
|---|---|---|
| `homeBoughtThisMonth` | «اشتروا الشهر ده» | replaces ambiguous «الشهر ده» caption (audit P2-10; `watchMonthCustomers` = bought, not new) |
| `homeEmptyBody` | «ضيف أول منتج وابدأ تسجّل المخزون والبيع.» | CustomEmptyView message for a fresh shop (P1-2) |
| `homeAllClear` / `homeAllClearSub` | «كله تمام» / «مفيش حاجة قربت تخلص» | healthy all-clear row (P1-2 healthy half); single clause, no middle-dot chain, no over-claim about count accuracy |

Error state uses the **real** `CustomErrorView` verbatim — no new copy: red `error` icon, single `genericError`
message «حصلت مشكلة، حاول تاني», and a **text** retry button (restore icon + `retry` «حاول تاني»).
Pending/stale backup chip keeps `backupPill` with a stale value «آخر نسخة امبارح» in **warning ink** (no new
key, drops no data — directions P2-11).

## Iterations
- **iter 1** — Built all 5 states + 1.3× test. Render clean (no PROBLEMS). Sheet review: hero compact with
  white-fill chip (warning-ink «محتاجة نسخة» on healthy); metric DividedList reads as two ruled rows, debt
  row danger money + «على 5 عملاء» + forward chevron, whole row → debts; customers row quiet; low-stock is a
  card-less `_ProductRow` ledger, negatives first, danger rail on the negative only, soft StockPill «قرب
  يخلص · n» for low + quiet outline «الحد n» (one red per row), solid «بالسالب» on the negative; empty =
  fresh shop (zero metric rows + `CustomEmptyView`→منتج جديد, no backup chip since unlinked); healthy =
  all-clear «كله تمام». **1.3× passes structurally**: hero `Wrap` wraps, the debt value *grows* (no
  FittedBox shrink — the whole P1-3 point), rows grow downward, no clip/overflow. No fixes needed; stopped at
  iteration 1. All audit P1 (عرض الكل dropped, empty split, 1.3× tiles) + P2 (debt noun, tappable debt row,
  MergeSemantics via row grouping, grouped/disambiguated customers, StockPill vs inline red, size-aware
  units, white-fill + pending backup chip, legend dropped) resolved.
- **iter 2** — Copy-fidelity fixes (no layout change): (1) error state redrawn to the **real**
  `CustomErrorView` — red `error` icon, single `genericError` message, **text** retry button with the
  `restore` icon; dropped the invented title/body; (2) healthy backup chip keeps `backupPill` «آخر نسخة
  امبارح» in warning ink (drops no data, no new key) instead of «محتاجة نسخة»; (3) all-clear subline cut to
  the single clause «مفيش حاجة قربت تخلص» (no middle-dot chain, no count-accuracy over-claim). Re-rendered
  5-state sheet + `--full --scales 1.3`: all four low rows + the bottom rule render clear above the nav; the
  whole day fits one scroll even at 1.3×. No PROBLEMS. Done at iter 2.
- **Rubric self-score (1–5):** hierarchy & scannability 5 · brand consistency 5 · RTL correctness 5 ·
  accessibility 4 (two outline «الحد n» chips sit at the 11px floor; all targets ≥48px, contrast AA) ·
  density fit 5 · Flutter implementation cost 4 (all kit reuse, but metrics-as-rows + card-less ledger is a
  modest rework of `home_view`/`low_stock_card`) · perf risk 5 (one shadow level, no blur/gradient/animation).

## Variant B

### home/home — variant B «نفس الشكل، مظبوط» (conservative evolution)

Family B thesis: today's home corrected, not rethought. Keep the blue hero, the two-up MetricTile
grid and the white LowStockCard exactly where they are; spend the budget closing the audit P1/P2s
with the existing kit. Brand fixed, light-only — no new colour/font/theme.

## Plan (tokens are fixed by the codebase; "plan" = IA + kit application)

- **Palette / type:** fixed. Cairo 400–700, `--c-*` only. Primary blue600 hero, blue700 inks on grey,
  danger red700 ink for money/shortage. No dark.
- **Layout (unchanged skeleton):**
  ```
  ┌───────────────────────────────┐  blue hero
  │ محل الجنزوري للزيوت   [backup] │  name+date (start) · white-fill pill (end)
  │ الأحد 18 أكتوبر 2026           │
  ├───────────────┬───────────────┤  grey page
  │ إجمالي الديون │   العملاء      │  two-up MetricTile (debt tappable→debts)
  │ 12,400 ج.م    │   143          │
  │ على 5 عملاء   │ اشتروا الشهر ده│
  ├───────────────┴───────────────┤
  │ قرب يخلص                    [3]│  SectionCard, count badge, NO «عرض الكل»
  │ ▌Castrol… سالب 2 لتر  [بالسالب]│  negative: 4px StatusRail + solid StockPill
  │  Valvoline…           [الحد 3]│  low: soft StockPill
  │  Mobil 1…             [الحد 5]│
  │ الأرقام بالمقفول…             │  size-aware legend, بالسالب clause only w/ a negative
  └───────────────────────────────┘
  [nav: الرئيسية المبيعات المنتجات المديونيات الإعدادات]
  ```
- **Alignment:** RTL start-aligned throughout; money + Latin grades in `<bdi>`.

## Review against brief (what I changed vs the generic/default)

- Not a card-kit redo: the layout is deliberately the SAME as shipped (family B = lowest risk). The
  "design work" is corrective, so novelty would violate the family. Kept.
- No AI tells: no ALL-CAPS eyebrow, no 01/02 numbering, no gradient pills, no `·`/`=` dev-note in the
  legend (audit P2-4), no emoji.
- One bold element: the debt money figure stays the single loudest thing (danger ink, md money frame).

## P1 fixes (all three)
1. **«عرض الكل» removed** — list is uncapped; header keeps only the count badge (no dishonest link).
2. **Empty split** — `empty` section = fresh shop: two zero tiles + `CustomEmptyView` → «ضيف أول منتج»
   (/new-product). Healthy all-clear «كله تمام» documented as the lowStock-empty branch of a running
   shop (quiet success panel replacing the card); primary empty rendered is the fresh shop.
3. **1.3× / §9 flag** — MetricTile value uses the sales §9 grow-at-scale flag (value in `rem`, no
   scale-down), label 11→12px; full-width-safe. Verified in the 1.3× render.

## P2 fixes
- Debt tile tappable → debtsPath (affordance: whole tile, subtle chevron).
- Term unified to «إجمالي الديون» (was «الديون المستحقة»), matching debts §3.
- MergeSemantics per tile (one TalkBack stop) — noted in markup via `data-merge`.
- Customers grouped via AppFormat; caption «اشتروا الشهر ده» (disambiguates watchMonthCustomers).
- Inline red text → StockPill: low = soft danger.container «الحد {n}»; negative = solid danger
  «بالسالب». StatusRail (4px danger) only on negative rows.
- Backup pill: white fill + blue700 ink (contrast off the hero); pending → warning ink «لسه ما اتنسختش».
- Legend size-aware/neutral «الأرقام بالمقفول»; بالسالب clause only when a negative row exists.
- Stock tone stays danger (not warning) — anchor products §1.

## Iterations
- **iter 1** — Built all 5 sections (populated, empty, loading, error + a 6th `all-clear` to draw the
  healthy branch, rendered via `--states …,all-clear`). Render clean, no PROBLEMS. Sheet + 1.3×
  reviewed: §9 flag confirmed — at 1.3× both metric values (143, 12,400) **grow**, labels don't
  ellipsize, low-stock titles wrap to 2 lines, StockPills («سالب 2 لتر» solid / «جركنين»/«عبوتين»
  soft) and the 4px negative rail stay intact, no overflow. Fixed one raw hex (`#FFFFFF` → `--c-on-primary`
  on `.date`). All P1s + P2s resolved; "What works" (danger debt tone, always-on hero, loading/error)
  kept.
- **iter 2** — AA pass (render.mjs doesn't check contrast). Fixed three opacity-driven failures:
  `.date` and `.mtile.debt .cur` opacity removed (white/red700 drop under 4.5:1 when faded); the
  `allclear` success-tint panel → plain white card + `--c-outline-variant` border (green700 on
  green050 was ~4.47:1 and borderless; on white it's ~5:1). Scoped the all-clear to stock only:
  «مفيش حاجة قربت تخلص» (was also claiming debts collected) → trigger `lowStock.isEmpty &&
  products.isNotEmpty`; the debt tile above already covers money. Fixed «0 جركن مقفول» → «0 جركن»
  (ARB `stockJerrycans` =0 form). Re-rendered 5 states + 1.3×: clean. Done — audit + rubric satisfied.

## Decision note (for the merge stage)
- There are **5** `<section>`s: the 4 required (populated, empty, loading, error) + `all-clear`.

- Added `data-state="all-clear"` as a 5th section so the healthy-shop branch (P1-2) is visible, not
  just described. `render.mjs` only renders states passed via `--states`, so the 4 required keys are
  unaffected; render with `--states populated,empty,loading,error,all-clear`.
- `CustomEmptyView` already has `message` + `action` slots — drop-in, no kit change. (The empty mock's
  blue icon-chip is a light embellishment over the kit's plain 40px grey icon; optional.)
- In Flutter: `empty` (fresh, `watchAll().isEmpty`) → `CustomEmptyView` + «منتج جديد» → /new-product;
  `all-clear` (running shop, `lowStock.isEmpty` && `debtors==0`) → quiet success panel replacing
  `LowStockCard`; both keep the two MetricTiles rendering (scope note).
- New ARB needed: caption «اشتروا الشهر ده» (replaces homeThisMonth on home), all-clear «كله تمام» +
  body. `homeDebts` relabelled «إجمالي الديون» (align to debts §3). Pending-backup = `backupPill`
  copy with warning ink (no new string).

## Variant C

### home/home — variant C «محتاج منك» (prioritised attention feed)

Skills: frontend-design:frontend-design (plan→review), design:ux-copy.

## Plan (frontend-design pass)

Brand is fixed (royal blue, Cairo, light-only, Latin digits, «ج.م» frame) — no palette/type freedom.
The design move is **information architecture**, per family C: Home answers "what needs me today?"
as **one prioritised worklist**, not parallel metrics.

- **Hero (HomeHeader, blue --c-primary):** shop name «محل الجنزوري للزيوت» (bold) + date
  «الأحد 18 أكتوبر 2026» + **customers demoted to a subline** «6 عملاء اشتروا الشهر ده». Trailing
  **white-fill BackupStatusChip** «آخر نسخة امبارح» (blue700 ink on white → AA; fixes P2-11 merge).
- **Body = AttentionFeed only.** A `SectionHeader` «محتاج منك» + count badge over a white
  `SectionCard`/`DividedList` of uniform `_AttentionRow`s, ordered by urgency:
  1. **negatives** — StatusRail danger + package tone icon + solid-danger StockPill «بالسالب»; row→products.
  2. **debt** — wallet tone icon + `MoneyText` md danger «12,400 ج.م», meta «على 5 عملاء»; row→debts.
     On a **white row** so danger ink survives (never on the blue hero).
  3. **low** — package tone icon + soft-danger StockPill «الحد {n}»; stock line in meta; row→products.
  4. **backup-pending** — cloud-upload warning icon + soft warning badge «متأخرة», meta
     «آخر نسخة امبارح · فيه تغييرات»; row→settings backup.
- Every row is one `AppListTile` (leading tone icon · what · trailing signal), whole row tap → an
  existing tab. **No «عرض الكل»** (the feed IS the full worklist). No FittedBox tiles → rows grow
  down at 1.3×. **No MetricTile** here (family C demotes customers to the hero; debt becomes a row).

## States
- `populated` — feed with all four row kinds.
- `empty` — **fresh shop**: `CustomEmptyView` (store icon) «ابدأ محلك» → action «أضف أول منتج» (→/new-product).
- `all-clear` — **healthy shop** (extra section): hero intact, quiet success «كله تمام · مفيش حاجة
  محتاجة منك». Splits the barren empty (P1-2) into fresh vs healthy.
- `loading` — kit spinner under the hero.
- `error` — `CustomErrorView` + «حاول تاني» retry.

## Review against brief (anti-generic check)
- No cream/serif/terracotta, no dark variant, no ALL-CAPS eyebrow, no `01/02` numbering, no middle-dot
  decoration (dots used only as real meta separators), no gradient pills, no emoji. ✓
- Boldness spent in ONE place: the single worklist idea. Everything else = existing kit (rail, StockPill,
  money frame, DividedList, nav). ✓
- Not a generic dashboard-of-cards: this is a ranked queue, distinct from variants A/B. ✓
- Kit reuse proven, not reinvented: StatusRail (negatives only, debts C4), StockPill (products §1,
  soft low / solid negative), MoneyText frame, SectionHeader+badge, DividedList, AppListTile, nav. ✓

## Decisions locked (advisor pass)
- StockPill reconciled to the **home task's screen-specific wording** + products-A row anatomy: the stock
  count is the hero as inline **danger-ink** text in the row meta (`stockLine`, e.g. «سالب جركن · راجع
  العدّ» / «2 جركن مقفول · 1.5 لتر سايب»); the trailing badge flags state — **solid-danger «بالسالب»**
  for negatives, **soft-danger «الحد {n}»** for low (matches `lowStockNegative`/`lowStockMin` ARB).
- **StatusRail (danger) only on negative rows** (baseline P2); low/debt/backup rows: transparent rail,
  uniform left edge. Every row still carries a **leading tone icon**.
- Debt row title = **«إجمالي الديون»** (`debtsTotal`, directions P2-5), meta «على 5 عملاء» (`homeDebtors`).
- **Backup-pending row gate:** `linked && pending && lastBackupAt < today` — not bare `pending` (which is
  true after every sale all day). When it shows, the **hero pill stays neutral** (no double warning).
- Titles **wrap** (AppListTile maxLines:2) — no ellipsis — so they grow at 1.3×; trailing signal `flex:none`.
- **No forward chevron** on any row (no product-detail screen; honesty, same as dropping «عرض الكل»).
- Empty CTA reuses **`newProduct` «منتج جديد»** + **`productsEmpty` «لسه مفيش منتجات»** (existing ARB).
- Every Latin brand/grade run wrapped in `<bdi>` (before PNG showed the «لتر 4 — Castrol» reorder bug).

## Iterations
- **iter 1** — Built all 5 states (populated, empty, all-clear, loading, error) from the template,
  reusing debts-A/products-A kit CSS (rail, money frame, center states, spinner, nav). Rendered sheet +
  1.3×. Clean exit, no PROBLEMS. Sheet review: worklist reads top-to-bottom; negative rail shows only on
  Castrol; white backup pill legible on blue; empty→CTA, all-clear→«كله تمام» (2 lines, no dot).
  **1.3× passes**: titles wrap to 2 lines, stock lines wrap, pills/money stay intact and grow — no
  clipping, no overflow (the P1-3 fix, structurally). Fixed: stock meta copy to match the real
  `stockLine` ARB plurals («0 جركن · سالب 2 لتر · راجع العدّ», «جركنين · 1.5 لتر سايب», «عبوتين») —
  dropped the Figma-only «مقفول» wording. Re-rendered populated: accurate. Stopped at iter 1 (all
  P0/P1/P2 resolved, renders clean).

- **iter 2** — Advisor review. Fixed: (a) **contrast** — removed invented `opacity:.92/.95` on the hero
  date/subline; the real `HomeHeader` paints both in plain `scheme.onPrimary`, so white-on-blue600 holds
  at full opacity (the opacity was the one AA break). (b) **loading + error showed «6 عملاء…»** which only
  exists on `HomeLoaded` — removed the subline from both; `HomeHeader` gains a **nullable `customers`** and
  drops the line when null. (c) error now keeps the **backup pill** (BackupCubit is independent of
  HomeCubit, so it's available in error/loading alike). (d) backup row meta → «فيه تغييرات من آخر نسخة»
  (drops the «آخر نسخة امبارح» already shown by the hero pill). Re-rendered all 5 — clean.

## Rubric self-score (1–5)
hierarchy 5 · brand 5 · RTL 5 · accessibility 5 (after the opacity fix) · density 5 · Flutter cost 4 · perf 5
