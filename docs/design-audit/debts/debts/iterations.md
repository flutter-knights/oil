# debts/debts — iterations

## Variant A


## Plan (frontend-design: plan → review-against-brief)

**Subject.** Tab 4 of oil — the counter's collections worklist. The owner opens this to
decide *who to chase today* and, in A's thesis, to collect without first opening a statement.
Density + one loud signal (balance owed) win; brand is fixed.

**Color.** Brand tokens only (`--c-*`). No new palette. The row's only strong colour is the
danger balance (`--c-danger-ink`, red700, AA on white + grey050). Everything else neutral ink.
QuietRail uses `--c-outline` (grey400) — neutral, not a tone (a silent debtor isn't an error).

**Type.** Cairo / `TS` scale. App-bar title bold22. Hero total = money frame 30/15
(`MoneySize.xxl`, amount 1.875rem bold, «ج.م» ~0.5× semibold on-surface-variant). Count demoted
to bold22. Row name semi15; row balance = money frame 22/11 (loud, danger). Meta regular12.

**Layout concept.** Single thumb-scroll, no cards around rows (density):
```
┌─────────────────────────────┐
│  المديونيات            (appbar)│
├─────────────────────────────┤
│ ┌ SectionCard ─────────────┐ │  TotalHeroHeader
│ │ إجمالي الديون   عدد العملاء │ │  label row
│ │ 12,400 ج.م            5   │ │  hero total | demoted count
│ └──────────────────────────┘ │
│ [ الأعلى مديونية | آخر دفعة ] │  SortToggle (segmented)
│ [🔍 ابحث بالاسم أو التليفون ] │  AppSearchBar
│ ─────────────────────────── │  DividedList of DebtLedgerRows
│  محمود عبد الله      4,850 ج.م ⋮│  name + balance(danger) + ⋮
│  010 1122 3455 · آخر دفعة امبارح│  phone(grouped) · meta
│ ─────────────────────────── │
│ ▏حسن علي            2,100 ج.م ⋮│  ▏= QuietRail (لسه مفيش دفعات)
│  لسه مفيش دفعات                │
│ ─────────────────────────── │
├─────────────────────────────┤
│ الإعدادات المديونيات● المنتجات …│  bottom nav (tab 4 active)
└─────────────────────────────┘
```
Rows right-aligned (RTL start). Balance is the loudest thing on the row; ⋮ is a 48px
`CustomIconButton` opening the collect/call sheet straight from the list (no statement trip).

**Principles.** (1) One loud signal — danger balance; strip colour from everything else.
(2) Every signal is data-backed: QuietRail only where `payments.isEmpty`, «آخر دفعة» only where
it exists. (3) Dense ruled rows, not stacked cards. (4) One tap to collect from the list.

## Review against brief (anti-generic pass)
- Default I'd reach for: white cards per debtor + a plain total. **Rejected** — audit P1#1 (total
  must win) and A's thesis (worklist density) → card-less ruled `DividedList`, total as hero.
- No ALL-CAPS eyebrow, no `01/02` numbering, no middle-dot decoration (the `·` is real meta:
  phone · last-payment, load-bearing), no gradient pills, no emoji. ✓ brief rule 11.
- SortToggle is allowed (scope guard: sort only, الأعلى مديونية / آخر دفعة — not a 2nd population).
- Rail restraint: not red-on-every-row (scope guard) — neutral rail only on silent debtors.
- Money frame one convention: amount danger-ink, «ج.م» 0.5× on-surface-variant, everywhere.
- Header term fixed to «إجمالي الديون» (P2#3 flag: home says «الديون المستحقة» — flagged, not changed).
- Phone grouped 3-4-4 at display, bdi-isolated (P2#4). Name maxLines:1 so money never clips (P1#7).

## Kit mapping + decisions (pre-build, from kit source + advisor)
- Rows sit on a **white `DividedList` card** (not the grey page) — keeps grey500 meta + outline
  «بدون تليفون» badge visible (advisor; audit P2#5/#6). Hero + segment + search + ledger all inside
  one `.scroll` (real `debts_view` is a single `SingleChildScrollView`).
- Row balance = **`MoneySize.md` (22/11)** — the loud row signal; `sm` (today) is 15/11, too quiet.
  Hero total = **`MoneySize.xxl` (30/15)**, count demoted to **`TS.bold22`**.
- **Chevron suppressed, ⋮ is the only trailing glyph** (`AppListTile(showChevron:false)`): balance +
  chevron + ⋮ won't fit at 1.3×. Row tap still opens the statement (07); ⋮ opens the collect/call
  sheet. Trade-off logged: no visual chevron, but tap-to-statement is kept + a louder collect path.
- Name `maxLines:1` so the danger balance never clips at 1.3× (audit P1#7).
- QuietRail = neutral `--c-outline` (grey400), 4px, **only** on `payments.isEmpty` rows (scope guard:
  not red, not every row).
- Loading = **kit spinner**, no skeleton (debts baseline / products conflict #7).
- Error copy = real ARB: `databaseError` «حصلت مشكلة في بيانات المحل، حاول تاني» + `retry` «حاول تاني»
  (debts is local DB — `networkError` would be wrong).

## New copy to flag (decision stage)
- **Segment labels** «الأعلى مديونية» / «آخر دفعة» — new keys (sort toggle; not in ARB yet).
- **Composed meta** «{phone} · آخر دفعة {day}» replaces `debtorSubtitle`'s «{phone} · {invoices}» —
  **drops invoiceCount** from the row (family A trade: last-activity > open-count for a worklist).
- Optional warm empty line under «مفيش ديون» (e.g. «كله متحصّل، مفيش عميل عليه فلوس») — new copy.
- Header term «إجمالي الديون» kept; home says «الديون المستحقة» — flagged, not changed (touches home ARB).
- Search hint kept full «ابحث بالاسم أو التليفون أو اللوحة» (verify at 1.3×; don't swap figma's shorter text).

## Dataset (whole pounds; sorted desc by balance = الأعلى مديونية selected)
| debtor | phone | last pay | balance |
|---|---|---|---|
| ورشة الحاج مجدي | 010 2233 4455 | امبارح | 4,850 |
| شركة النيل للنقل | 012 3456 7890 | 12 أكتوبر | 3,200 |
| كراج النور | 011 9988 7766 | لسه مفيش دفعات (rail) | 2,100 |
| أحمد سيد | 010 1234 5678 | 28 سبتمبر | 1,300 |
| محل البركة | بدون تليفون (null) | 15 سبتمبر | 950 |
| حسن علي | 015 5544 3322 | لسه مفيش دفعات (rail) | 600 |

Header total = **13,000 ج.م** (exact sum) · count = **6**.

## Iterations
- **iter 1** — Built 4 states + 1.3× test. Render clean (exit 0). Saw: hierarchy reads right (total
  hero wins, count demoted), SortToggle + search + dense ruled rows all land; 1.3× holds with no
  clip (name maxLines:1 + nowrap money works). Problem: QuietRail was inset 14px (sat after row
  start padding) and read as disconnected. Changed: moved row start padding onto the rail slot
  (`padding-inline: 0 …`) so the 4px rail is flush to the card's start edge — name inset unchanged
  (4px rail + 10px gap = 14px). Added the optional **row-menu** sheet state (collect/call over the
  dimmed host): «تسجيل دفعة» in default-primary blue (baseline: amber=آجل, not confirm), «اتصال»
  shown only on phone-bearing rows. Swapped the empty line's em-dash → comma (brief rule 11 tell).
- **iter 2** — Advisor pass. Fixed: (a) scrim raw `rgba()` → `--c-on-surface` + `.42` opacity via
  `::before` (brief rule 3 / products `_components.md`). (b) **Reverted the flush rail** to the
  products anchor anatomy — `padding-inline: 14/8`, inset 4px pill rail, name inset back to **30px**
  (my iter-1 note «14px unchanged» was wrong; it had dropped 28→14). One rail geometry across the
  app; flush was an aesthetic call, not an audit finding — dropped, not shipped. (c) Danger money
  suffix «ج.م» → `--c-danger-ink` to match what `MoneyText(tone:)` actually renders
  (`money_text.dart:55` tones the symbol; before-figma + audit "what works" show red «ج.م»). Chose
  **match-the-kit** over the neutral-suffix tokens.md note. (d) Added **no-results** search-miss
  state (title-only «مفيش نتايج», header+sort+search kept — the 2nd empty the inventory lists). Ran
  `--full` (all 6 rows) + 1.3× on populated+row-menu. All clean (exit 0), no overflow, token-grep clean.
- Confirmed «عليه» in the sheet is **existing** copy (`recordPaymentSubtitle` arb:513), not new.
- Final: 6 states render clean; 1.3× + --full no overflow. Rubric self-score below.

## Self-score (1–5)
hierarchy&scan **5** (total hero, one loud danger signal/row) · brand **5** (tokens only, no new var)
· RTL **5** (logical props, bdi phones, flush start rail, nav الرئيسية rightmost) · a11y **4** (700
inks on grey, 48px ⋮/segment/nav; QuietRail grey400 is quiet by design) · density **5** (6 rows +
hero + sort + search in one viewport) · Flutter cost **5** (pure kit: AppListTile, DividedList,
SectionCard, CustomSegmentedControl, MoneyText md/xxl, showAppBottomSheet) · perf **5** (one shadow-
less card, no blur/gradient/animation beyond the spinner).
</content>
</invoke>

## Variant B


## Plan (frontend-design: plan → review-against-brief)

Brand + kit are fixed (light-only, Cairo, blue600, oil kit). No aesthetic latitude — the "design"
here is applying the kit correctly and closing the audit's P1/P2s **additively**. Nothing structural
moves from today's screen (header SectionCard → AppSearchBar → sort note → white-card DebtorTile list).

**Tokens** — all from `$DA/tokens.md`, no `--p-*` needed.
- Color: danger-ink `#C42020` carries both the hero total and each row balance (every row is a debt →
  red is systemic, not colour-only loss; AA on the grey page / white card). Neutral grey for meta/phone.
- Type: Cairo only. Money frame via `MoneyText` sizes — total = **xxl** (bold30/semi15), row balance =
  **sm** (bold15/semi11), count demoted to **bold22**.
- Layout: unchanged IA. One white list card (DividedList), hairline-divided rows (AppListTile anatomy
  from products: title · badge · subtitle · **meta** · trailing money · mirrored chevron).

**Review against brief / generic-tells check.** The only "design" moves are: (1) make the EGP total the
hero and demote the count — this is a hierarchy fix the audit demands, not decoration; (2) fill the
already-modelled `meta` slot with last-activity. No ALL-CAPS, no 01/02, no middle-dot decoration (the
`·` in the subtitle is the existing ARB `debtorSubtitle` separator, data not ornament), no gradient, no
new colour. Conservative-family brief = least behavioural surprise, so there is deliberately nothing
novel; boldness budget is spent entirely on the total-first header. Confirmed consistent with the
products anchor (same AppListTile + money frame + SectionCard + centred empty/error states).

## Audit fixes applied
- **P1.1 hierarchy** — total → `MoneySize.xxl` hero (danger ink), count value → `TS.bold22`; total stays
  inline-start (right in RTL), matching figma + code.
- **P1.2 density** — `AppListTile.meta` = «آخر دفعة {day}» / fallback «لسه مفيش دفعات» (arb:462 / 485),
  the one signal for who's gone quiet while owing. Existing data (`Statement.lastPaymentAt`).
- **P2.3 term** — keep «إجمالي الديون» (arb:434). *Flag: home uses «الديون المستحقة» (arb:556) — pick one
  across both tabs (touches home ARB).*
- **P2.4 phone** — grouped 3-4-4 at display «010 1234 5678» (stored raw), `bdi`-isolated in the subtitle.
- **P2.5 boundary** — «بدون تليفون» neutral badge gets a 1px `--c-outline-variant` border (edge on white).
- **P2.7 scaling** — title `maxLines:1` so balance never clips at 1.3×; header `Wrap` stacks, total keeps
  scale-down.
- **Empty** — title «مفيش ديون» + one warm good-news line «كله متحصّل، مفيش عميل عليه فلوس».
- **Loading** — kit spinner, no skeleton (products conflict #7). **Error** — `CustomErrorView` + retry.

## Data (realistic, sums to the figma 12,400 ج.م / 5 عملاء)
ورشة الحاج مجدي 4,850 · شركة النيل للنقل 3,200 · كراج النور 2,100 · أحمد سيد 1,300 (بدون تليفون) ·
محل البركة 950. Sorted largest-first (= «مرتبين من الأعلى مديونية»).

## Iterations
- **iter 1** — rendered all 4 states + populated@1.3×. Clean (no PROBLEMS). Saw: total now dominates
  the header, count demoted; meta line reads «آخر دفعة …» / «لسه مفيش دفعات» neutral; grouped phone
  `<bdi dir="ltr">` renders LTR correctly; «بدون تليفون» edge visible on white; chevron points left
  (AppIcons.forward mirrored → `chevron-left` e06e); empty/loading/error carry app bar + centred
  content + nav only (no header, no red zero). 1.3×: no clipping, balance nowrap held, header scaled.
  Nothing to fix structurally.
- **iter 2** — three checks hardened. (a) `--full` @1×: list card bottom padding + border now visible
  after محل البركة (iter-1 sheet cropped it into the nav). (b) P2.7 actually exercised — renamed the
  no-phone debtor to «ورشة الأسطى حسن لميكانيكا العربيات»: at 1× the name wraps to 2 lines with the
  «بدون تليفون» badge inline and «1,300 ج.م» intact; at 1.3× it clamps at 2 lines + ellipsis, badge still
  inline, money never clips → closed (name degrades gracefully, money protected). (c) empty copy fixed to
  «مفيش عميل عليه فلوس دلوقتي.» — dropped the «كله متحصّل —» clause (presumed prior debt + spaced-em-dash tell).

## Flags for the decision stage
- **Home ARB term:** 06 «إجمالي الديون» (arb:434) vs home «الديون المستحقة» (arb:556) — pick one across tabs.
- **New ARB (empty message):** warm line «مفيش عميل عليه فلوس دلوقتي.» is a new key passed to
  `CustomEmptyView.message` (slot exists; today the view passes title only). True for both a collected-up
  shop and one that never sold آجل.
- **No kit change:** kept `AppListTile` 2-line title clamp (not `maxLines:1`); trailing `MoneyText` sits
  outside the body `Expanded`, so it can't clip — HTML gives `.rbal { flex:none; white-space:nowrap }`.
- **Money suffix colour:** `MoneyText` applies `tone` to the «ج.م» suffix too, so it is danger-ink red
  here (matches figma, not tokens.md's neutral-frame note). sm suffix weight = regular (per code).
- **Search hint** kept verbatim (`debtsSearchHint`); fits at 1× and 1.3× (ellipsis-capable if narrowed).

## Variant C


## Plan (frontend-design: plan → review-against-brief)

**Subject.** Tab 4 of oil — a one-shop Egyptian lubricant counter's آجل (credit) worklist. The owner
opens this tab to answer one question: *who do I chase, and who's gone quiet?* Family C's boldness is
spent on the statement (07, a separate task); on the TAB itself C's distinctive moves are (1) the header
reframed as an **aging** read — total owed hero + a quiet silent-debtor count — and (2) rows that are
**pure routers into the statement** (no inline ⋮; collection lives in the statement), with a sort/scope
toggle the data already supports.

**Color / type.** Brand fixed, light only — no palette or font invention. Danger ink (red700) carries the
total and per-row balance (every row is a debt, so red is systemic, AA-safe via 700 ink). The *only* extra
colour signal is a quiet neutral rail on **silent** rows (never-paid / long-quiet) — the one differentiator
that earns its place because it separates rows (guard: no red rail on every row). Cairo throughout; money
frame (amount bold / «ج.م» ~half SemiBold). Type scale from TS.

**Layout concept.**
```
┌──────────────────────────────┐
│ المديونيات            (appbar)│
│ ┌──────────────────────────┐ │  AgingHeader (SectionCard)
│ │ إجمالي الديون             │ │   total = hero MoneySize.xxl (30/15) danger
│ │ 12,400 ج.م                │ │   context line (quiet): 5 عملاء · 2 ساكتين
│ └──────────────────────────┘ │
│ [ ابحث بالاسم أو التليفون ]   │  AppSearchBar
│ [ الأعلى مديونية | آخر دفعة ] │  ScopeSort (CustomSegmentedControl, sort only)
│ ┌──────────────────────────┐ │  DividedList of TapToStatementRow
│ │▏اسم           4,850 ج.م  ›│ │   name / phone·invoices / آخر دفعة meta
│ │ phone · invoices          │ │   rail only on silent rows; chevron = forward (left)
│ │ آخر دفعة امبارح           │ │   NO inline ⋮ — tap opens statement
│ └──────────────────────────┘ │
│ [home][sales][prod][DEBTS][set]│ bottom nav
└──────────────────────────────┘
```
Content right-aligned (RTL). Money + chevron trail each row (matches before anatomy + products row).

**Principles.** Density for a busy counter; one strong colour (debt red) + one quiet separator (silent
rail); the header tells the aging story; the row is a doorway, not a workbench.

### Review against brief (generic-default check)
- Header: *not* the default "big number + gradient accent" — no gradient, danger is semantic not decoration,
  and the second metric is reframed from a bare customer count into an **aging** signal («ساكتين»), which is
  the C thesis, not a template stat. Kept.
- Rows: resisted the family-A urge to put a collect ⋮ on every row — C's guard says collection moves to the
  statement, so the row is deliberately quiet (tap + chevron). This is the distinct IA, not a default list.
- No ALL-CAPS eyebrows, no 01/02 numbering, no middle-dot decoration (dots here are real meta separators),
  no emoji, no second theme. Segmented control is sort-only (guard: no النشطة/الموقوفة two-set, no خالصين).

## Copy (ux-copy)
- Header term «إجمالي الديون» (arb:434) — agree with home; flag home «الديون المستحقة» drift (baseline).
- Silent context: «{n} ساكتين» / «عميل ساكت» — NEW copy (plural), flag. Register matches «قرب يخلص»/«خالصة».
- Meta: «آخر دفعة {day}» (arb:462) / «لسه مفيش دفعات» (arb:485 invoiceNoPayments, reused for the debtor).
- Sort: «الأعلى مديونية» (from arb:440 order note) / «آخر دفعة» (NEW short segment label), flag.
- Phone grouped 3-4-4 display only, bdi. Empty warm line «كله متحصّل — مفيش عميل عليه فلوس».

## «ساكت» rule + owner questions (new rules — flag)
- **Silent debtor** = last activity (`lastPaymentAt ?? oldest open.createdAt`) **> 30 days** before today
  (2026-10-18). So a *fresh* آجل with `payments.isEmpty` (e.g. invoice 8 أكتوبر) is **not** silent —
  «لسه مفيش دفعات» shows with no rail. Only long-quiet rows get the rail + join the header count.
  - **Owner Q:** 30-day threshold OK, or tie it to the settings نقص/aging window?
  - **Owner Q:** «آخر دفعة» sort direction = **oldest-first** (who-to-chase on top). Confirm label «آخر دفعة».
  - **Owner Q:** silent copy «عميلين ساكتين من شهر» (ICU plural + timeframe) — confirm register.
- Rail tone on silent rows = `--c-on-surface-variant` (grey500, ~4.6:1 on white) — a real step off the
  `--c-outline-variant` row dividers; meta text always carries the signal too (colour never sole cue).

## Error/empty copy (verified ARB)
- Error: «حصلت مشكلة، حاول تاني» (genericError) + retry «حاول تاني» — same as products.
- Empty: «مفيش ديون» (debtsEmpty) + warm new line «كله متحصّل — مفيش عميل عليه فلوس». No CTA (no create action).

## Iterations
- **iter 1** — rendered all 4 states + populated@1.3×. Saw: layout clean, aging header hero + «عميلين
  ساكتين من شهر» context reads, silent rail visible on شركة النيل/كراج النور, grouped phones bidi-correct,
  long name «ورشة الحاج مجدي…» ellipsizes, chevron points left (forward in RTL), empty/loading/error drop
  the header+search as the code does, search hint fits at 1.3×. **Caught:** row «ج.م» was 0.625rem (10px) —
  below the 11px floor (brief rule 5). **Changed:** row money → amt 1.25rem / cur 0.6875rem (11px), which
  also makes the balance the clear per-row hero. Re-rendered 1× + 1.3×: money nowrap never clips, name
  truncates first. No PROBLEMS from render.mjs on any pass.
- **iter 2** — rendered `--full` + re-checked 1.3×. Saw at full height: all 5 rows present; **both** silent
  rows (شركة النيل, كراج النور) carry the grey rail → matches header «عميلين ساكتين» (n=2); أحمد سيد (fresh
  آجل, no payments) correctly has **no** rail; bottom padding clears the nav. **Caught:** (a) context line
  broke mid-phrase at 1.3× («5 عملاء عليهم / فلوس»); (b) «5 عملاء عليهم فلوس» was invented; (c) empty line
  used a spaced em dash (a frontend-design tell). **Changed:** `.ctx` → `flex-wrap` + `white-space:nowrap`
  per fact, dropped the «·»; count reuses real ARB `homeDebtors` → «على 5 عملاء» (moves toward home wording);
  empty line → «كله متحصّل، مفيش عميل عليه فلوس» (comma, audit's wording). Re-rendered: context wraps as whole
  units, no PROBLEMS. Done.

## Audit closed
P1#1 total MoneySize.xxl (30/15) + count demoted into context line · P1#2 «آخر دفعة {day}» meta ·
P2#4 phone 3-4-4 bdi, hint fits @1.3× · P2#5 «بدون تليفون» outline CustomBadge (1px outline-variant edge) ·
P2#7 long name 1-line ellipsis + money flex:none nowrap. Guards: sort-only segment (no خالصين), no per-row
⋮ (collection in statement), rail only on silent rows (not every row), تحصيل untouched (not on this tab).
</content>
</invoke>
