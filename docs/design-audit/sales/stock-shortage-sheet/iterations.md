# sales/stock-shortage-sheet — iteration logs

## Variant A


Family A (day-book). Confirm sheet drawn over a dimmed **new-sale** (03). One state: `populated`.
Brand fixed, light only. Skills: frontend-design:frontend-design, design:ux-copy.

## Plan (tokens are fixed — layout/IA is the lever)

- **Palette:** code tokens only. Header mark + result = `danger` (red050/red200/red700). Primary
  «أضِف برضه» = `warning` solid (amber700/white). Inputs = white + outlineVariant. Body = grey500.
- **Type:** Cairo. Result value `bold22` (hero), input values `bold15`, labels `0.75rem`, body `regular13`.
- **Layout (ASCII):**
  ```
  ┌─ dimmed new-sale (host, scrim 54%) ─────────┐
  │  [scrim]                                     │
  │  ┌─ sheet ────────────────────────────────┐ │
  │  │  ◻ handle                               │ │
  │  │  (▲ danger)  المخزون مش كفاية           │ │
  │  │              Mobil Super 5W-30 — 4 لتر  │ │
  │  │  ┌ المطلوب ──┐  ┌ المتاح ──┐  (bordered)│ │
  │  │  │  6 لتر    │  │  4 لتر   │            │ │
  │  │  └──────────┘  └──────────┘            │ │
  │  │  ┌ بعد البيع — سالب 2 لتر (HERO danger)┐│ │
  │  │  └────────────────────────────────────┘│ │
  │  │  body copy (قرب يخلص / بالسالب / راجع…) │ │
  │  │  [ عدّل الكمية ]  [ أضِف برضه (amber) ] │ │
  │  └────────────────────────────────────────┘ │
  └──────────────────────────────────────────────┘
  ```
- **Principles:** result is the hero (owns the sheet) — fixes audit P1 (third-equal number). Two
  inputs demoted to bordered context (fixes P2/P3 filled-block inconsistency). Negative as the word
  «سالب» (no `-` glyph). All Latin grade runs in `<bdi>`.

## Fixes mapped to audit
- P1 hierarchy: «بعد البيع / سالب 2 لتر» → full-width danger hero, `bold22`, grows at 1.3× (no FittedBox).
- P2 text-scale: hero not clamped; inputs stack/keep min-height at scale.
- P3 consistency: المطلوب/المتاح = bordered (not filled grey); tint reserved for the hero.
- Primary tone = warning (amber), header stays danger — per products conflict #5 / tone table.

## Review against brief (anti-generic check)
- No cream/serif/acid palette — brand blue/greys/red/amber only, enforced. ✓
- No ALL-CAPS eyebrow, no 01/02 numbering, no gradient pills, no emoji. ✓
- Middle-dot chain: used only where ARB itself uses «·» (not as decoration). ✓
- Not the SaaS-card kit: single sheet surface, one shadow, tonal result block. ✓
- Risk: a full-width danger hero + amber primary + red header = two warm tones on one sheet. Kept
  disciplined — red is the diagnosis (header + result), amber is the one action. Reads as intentional.

## Notes
- Frame is **03c** (scope note said 03b — audit flags that as mislabelled; 03b is the add-item sheet).
- Host content corrected vs the stale Figma: `confirmShortage()` reads `state.pending`
  (`new_sale_cubit.dart:90-100`), so the attempted Castrol line is NOT in the list yet. The dimmed
  host shows only the prior Mobil line + dashed add-row; the Figma's red Castrol row in the list is
  the same stale mock that carries «سجّل البيع برضه».
- Data verified against `stockAfter` (1 sealed, 0 loose, لتر ×6000 → opened 1, looseMl −2000) =
  المتاح 4 لتر, سالب 2 لتر. Matches products-A's Castrol row.
- Scrim + status-bar dim use `--c-on-surface` + opacity (no raw rgba). Sheet radius `--r-card` (14px).
- FormFooter DOM order = primary then secondary ghost (both Expanded); in RTL primary «أضِف برضه»
  lands on the right (inline-start), matching the Figma and `form_footer.dart`.

## Widget mapping (for the decision stage)
- **Two input tiles (المطلوب / المتاح)** → `MetricTile(style: MetricTileStyle.bordered)` as-is:
  `bordered` = `surfaceContainer` fill + `outlineVariant` border + `AppRadii.card` (metric_tile.dart:66,71,74)
  — exactly the `.itile` styling. No kit change.
- **Hero result** → must be a **feature-local widget**, NOT `MetricTile(large:true)`. Verified
  `metric_tile.dart:101-107`: the value is wrapped in `FittedBox(scaleDown)` for every size, including
  `large`, so a MetricTile hero would re-introduce audit P2 (the one figure that can't grow). The hero
  is a danger-container block (`AppTone.danger.container` fill, `.border`, `AppRadii.card` — StockPill
  tokens at tile scale, `--r-card` not pill radius because it spans two lines) with a label
  «بعد البيع» (`shortageAfter`, `TS.semi13`/danger ink) over a `Wrap` of two `Text`s:
  «سالب 2 لتر» (`stockNegativeLitres`, `TS.bold22`) + «· راجع العدّ» (`stockRecount`, `TS.semi13`),
  both danger ink. No FittedBox → grows at 1.3×. (Alternative: add a `large`-without-FittedBox path to
  MetricTile; a feature-local widget is the lower-risk, no-kit-change option.)
- **Footer** → `FormFooter(decorated:false, primaryTone: AppTone.warning)` — the `primaryTone` param is
  the one kit change (products `_components.md §4`); header tone stays `AppTone.danger`.

## Rubric (1–5)
hierarchy & scannability **5** · brand consistency **5** · RTL correctness **5** · accessibility **5** ·
density fit **5** · Flutter impl. cost **4** (one kit param + one feature-local hero widget) ·
perf risk **5**. = 34/35.

## Iterations
- **iter 1:** Built host (dimmed new-sale, Mobil prior line) + danger-header confirm sheet: two
  bordered المطلوب/المتاح tiles over a full-width danger hero «سالب 2 لتر · راجع العدّ» (bold22),
  ARB body, warning primary. Render clean (no PROBLEMS) at 1× and 1.3×; hero grows freely at scale,
  no overflow, no clipped labels. Cropped the header to verify RTL — red mark sits at the logical
  start (right), المطلوب tile on the right, matching the Figma and the products stop-sheet-A sibling.
  One fix: dropped the inline warning glyph inside the result block (duplicated the header mark and is
  not part of the StockPill component — container+ink+number+word only). Re-rendered: good. Stopped at
  1 iteration — all audit P1/P2/P3 resolved, rubric strong.

## Variant B


Family B (conservative evolution). Confirm sheet over a dimmed **new-sale** (three-SectionCard form,
the B host). One state: `populated`. Brand fixed, light only.
Skills: frontend-design:frontend-design, design:ux-copy.

## Thesis (B)
Today's sheet, corrected — not rethought. **Keep the three-tile row** (المطلوب / المتاح / بعد البيع)
exactly where it is; fix the audit's P1/P2 by re-toning, not re-laying-out. The whole budget goes to
making «بعد البيع» dominate *inside the existing row* and cleaning the two inputs. This is the distinct
B move vs A (which broke the row into a full-width hero).

## Plan (tokens fixed — tone/weight is the lever)
- **Palette:** code tokens only. Result tile = `danger` (container red050 fill, red200 border, red700
  ink). Two inputs = white + `outlineVariant` border (bordered, not the filled grey050 today). Primary
  «أضِف برضه» = `warning` solid (amber700/white); ghost «عدّل الكمية» = outline. Header mark = danger.
- **Type:** Cairo. Result value `MetricTile(large:true)` = `TS.bold22` (1.375rem), start-aligned — the
  on-scale kit lever the audit names (not an off-scale +2px). Input values `bold15`, labels `0.75rem`
  (12px, up from today's 11px so they don't ellipsize at 1.3×), body `regular13`.
- **Dominance without moving the tile:** two levers, both native to the kit — (a) the result is the ONLY
  filled/coloured tile (danger container + red200 border + red700 ink) among two quiet white bordered
  ones; (b) it gets **extra width via unequal Expanded flex 1 : 1 : 1.5** so bold22 fits and the width
  itself reads as weight. No in-tile ▲ (the header mark carries the warning; a glyph costs ~20px the
  tile doesn't have). No FittedBox → value grows at 1.3× (fixes P2); value wraps (never clips) when
  text scales; labels + tiles min-height so bottoms stay aligned.
- **Layout (ASCII):**
  ```
  ┌─ dimmed new-sale (B: three SectionCards, scrim 50%) ─┐
  │  ┌─ sheet (AppBottomSheet, 14px) ─────────────────┐  │
  │  │  ◻ handle                                       │  │
  │  │  (▲ danger) المخزون مش كفاية                    │  │
  │  │            Castrol GTX 20W-50 — 4 لتر           │  │
  │  │  ┌ المطلوب ┐ ┌ المتاح ┐ ┌ بعد البيع (danger)┐  │  │
  │  │  │ 6 لتر   │ │ 4 لتر  │ │ ▲ سالب 2 لتر  BIG │  │  │
  │  │  └ bordered┘ └ bordered┘ └ FILLED (dominant)┘  │  │
  │  │  body: قرب يخلص / بالسالب / راجع العدّ          │  │
  │  │  [ عدّل الكمية ]        [ أضِف برضه (amber) ]   │  │
  │  └─────────────────────────────────────────────────┘ │
  └───────────────────────────────────────────────────────┘
  ```
- **Data (real, matches A for cross-variant comparison):** sheet product «Castrol GTX 20W-50 — 4 لتر»,
  sold by لتر; المطلوب 6 لتر, المتاح 4 لتر, بعد البيع «سالب 2 لتر» (= `shortageAmount` /
  `stockNegative`). **Host = B new-sale**: three SectionCards (العميل / الأصناف / الدفع), customer
  «أحمد سيد», one **committed** Mobil Super 5W-30 — 4 لتر line @ 1,900 (matches A's host). The pending
  Castrol line is NOT in the أصناف card — the sheet fires before `confirmShortage()` commits it
  (`new_sale_cubit.dart:90-100`); Figma's red Castrol row is stale, like its «سجّل البيع برضه». Back
  chevron on the **right** (RTL). Latin grade runs bidi-isolated in `<bdi>`.

## Fixes mapped to audit
- P1 hierarchy: «بعد البيع» → danger-container fill + red200 border + red700 ink + size bump → dominant
  within the kept row (not a full-width hero — that is A's move).
- P2 text-scale: no FittedBox (value grows); labels 0.75rem (not 11px) so they don't ellipsize;
  tiles min-height + bottom-aligned so a wrapped label can't ragged the row.
- P3 consistency: المطلوب/المتاح → `bordered` (outlineVariant), tint reserved for the result only.
- Tone: primary «أضِف برضه» = warning (amber); header stays danger (tone table / products conflict #5).

## Review against brief (anti-generic check)
- Palette: brand blue/grey/red/amber only — no cream/serif/acid, no gradient. ✓
- No ALL-CAPS eyebrow, no 01/02 numbering, no middle-dot decoration (the «·» in «سالب 2 لتر · راجع
  العدّ» copy lives only in the body, matching ARB; not used as chrome). ✓ — actually the result pill
  shows just «سالب 2 لتر» (the real `stockNegative` output); «راجع العدّ» stays in body copy.
- Not the SaaS-card kit: one sheet surface, one shadow, one filled tile for the diagnosis. ✓
- Risk: red header + red result + amber primary = warm-heavy. Disciplined: red = the diagnosis
  (header + result), amber = the single action. Reads intentional, same discipline as A.
- Did I arrive at the generic default? The generic fix would be a full-width red banner. B deliberately
  keeps the three-tile row (lowest behavioural surprise) — that is the family's whole point, and the
  differentiator from A.

## Deliberate deviations / kit notes (for the decision stage)
- **StockPill without «راجع العدّ»:** §1's negative anatomy is «سالب … · راجع العدّ»; the tile shows
  only «سالب 2 لتر» (the real `stockNegative` output) because the three-tile row has no room and the
  body's `shortageBody` already says «لحد ما تراجع العدّ». Deliberate, not a missed reuse. (A, full-width,
  kept the «· راجع العدّ» suffix.)
- **Copy source:** scope note's «تأكيد»/«تعديل» and its per-line wording are overridden by the real
  ARB + audit — footer stays «أضِف برضه» / «عدّل الكمية»; one `Shortage` per sheet (the model is one
  line), not a list.
- **Kit edits B implies (don't block):** `MetricTile` loses the result `FittedBox` (so bold22 grows at
  1.3×) and its label rises 11px→12px; both also touch the sales-tab metric row. `large:true` on the
  result tile + `bordered` style on the two inputs are existing `MetricTileStyle` paths. `FormFooter`
  needs the `primaryTone` param (shared products conflict #5 / new-product-B).

## Iterations
- **iter 1** — rendered 1× + 1.3×, both clean (no PROBLEMS). Saw: result tile dominates the kept row
  (danger fill + red200 border + bold22 + flex 1.5) while المطلوب/المتاح read as quiet bordered context —
  P1/P3 resolved without moving the tile (B's whole point vs A's full-width hero). At 1.3× the bold22
  value grows and wraps «سالب 2 / لتر» (no clip), 12px labels don't ellipsize — P2 resolved. Primary
  amber «أضِف برضه», ghost «عدّل الكمية»; header mark danger; «سالب» as the word not «-»; Latin grade
  bidi-isolated; back chevron right; 48px footer. "What works" all preserved. No defects to fix →
  stopped at 1 iteration.
- **iter 2** — polish pass (no design change). Saw at 1.3× the result split «سالب 2 / لتر»; fixed with
  NBSP so the number stays with its unit → now wraps «سالب» / «2 لتر». Host slips fixed: seg min-height
  44→48px (rule 5 / §3), off-scale gaps (3px/1px) → AppSpacing (s2/s4), qty string corrected to
  «1 جركن × 1,900» (`saleLineJerrycans`, not `stockJerrycans`). B new-sale host confirmed to exist;
  host already mirrors its lifted-add-in-header SectionCards. Re-rendered 1× + 1.3×, both exit 0.
  **ARB note:** the NBSP is a layout crutch here; the real fix is ` ` in `shortageLitres` /
  `stockBottles` / `stockJerrycans` so the unit never detaches at scale.

## Variant C


Family C = money-flow first. This surface's adaptation: **DecisionShortageCard** — one decision,
the StockPill-negative is the full hero; the two inputs collapse to ONE context line
«المطلوب 6 لتر · المتاح 4 لتر». «أضِف برضه» warning primary, «عدّل الكمية» default.

## Plan → review-against-brief (frontend-design)

**Token system** — all fixed by brand (no freedom to spend): Cairo, blue600 primary, light only,
AppTone, AppRadii, AppSpacing. Colours only via `--c-*`. Shortage = **danger** (per products
`_components.md §1`, overrides the task's "warning" aside for the *signal*); the footer primary
«أضِف برضه» stays **warning** (amber, non-destructive confirm, products conflict #5). Header mark
danger-container + warning glyph (matches audit "what works": onContainer red700 on red050).

**Layout concept** — differs from variant A by *information architecture*, not colour:
- A: two bordered input tiles (المطلوب/المتاح) stacked ABOVE a full-width StockPill result.
- C: the negative is the **hero first** — a large centred danger block (bold28 «سالب 2 لتر»),
  then ONE quiet context line explaining how we got there, then body copy. Decision-card framing:
  the number you must react to leads; the arithmetic is demoted to a single line.

```
┌ sheet (14px top radius) ───────────────┐
│            ▬ handle                      │
│  (!) المخزون مش كفاية                     │  ← danger mark + title (start/right)
│      Castrol GTX 20W-50 — 4 لتر          │  ← sizedTitle, bidi
│  ┌───────── danger container ─────────┐  │
│  │           بعد البيع                  │  │  ← cap (centred)
│  │          سالب 2 لتر                  │  │  ← HERO bold28 danger ink
│  │           راجع العدّ                 │  │  ← recount tag
│  └────────────────────────────────────┘  │
│   المطلوب 6 لتر  ·  المتاح 4 لتر          │  ← ONE collapsed context line (quiet)
│   الصنف هيتضاف عادي، وهيظهر في «قرب…»      │  ← body copy (shortageBody)
│  [ أضِف برضه (amber) ] [ عدّل الكمية ]    │  ← FormFooter, warning primary + ghost
└──────────────────────────────────────────┘
```
Centred hero is the one place boldness is spent (family thesis). Everything else quiet kit.

**Review vs brief / generic-tells check:** no cream/serif/terracotta; no ALL-CAPS eyebrow; the
middle dot in the context line separates two real data points (المطلوب/المتاح), not decoration —
and the task explicitly asks for that one line. Centred hero is justified: a single decisive figure
is the sheet's whole reason to exist. RTL logical props, Latin digits, «سالب» word not `-`, bidi on
the Latin grade. Host behind = dimmed family-C **stepped** new-sale (الأصناف step) for consistency.

## Data (consistent with variant A + before/figma for the decision merge)
Castrol GTX 20W-50 — 4 لتر · requested 6 لتر · available 4 لتر · after سالب 2 لتر.

## States: populated only (inventory).

## Scope / copy deviations (logged, not adopted)
- Task scope note says frame **03b** and buttons «تأكيد»/«تعديل» + "shortfall per line". All wrong for
  this code: frame is **03c** (03b = add-item sheet); `Shortage` is a **single** line; real labels are
  `shortageAddAnyway` «أضِف برضه» / `shortageEditQuantity` «عدّل الكمية». Audit confirms. Used the real ones.
- `shortageBody` kept verbatim (audit "what works"). Shortage signal = **danger**; footer primary = **warning**.

## Component → Flutter map
- Hero = **StockPill-negative at hero scale**: danger-container `Container` (AppRadii.card) with a Column
  of three Texts (shortageAfter semi12 / stockNegativeLitres bold28 / stockRecount semi12, all danger ink).
  **NOT** a `MetricTile` — its `FittedBox(scaleDown)` is the P2-2 bug; this plain Text grows at 1.3× (verified).
- Context line = new ARB key, a composition of `shortageRequested`+`shortageAvailable` (e.g.
  `shortageInline` «المطلوب {requested} · المتاح {available}»), onSurfaceVariant on white; each pair nowrap.
- P2-3 (faint filled input tiles) **resolved by removing them** — the two MetricTiles collapse into the line.
- Footer = `FormFooter(primaryTone: warning)`; secondary ghost (outline). Same DOM order as A/FormFooter.
- Host = dimmed family-C **SteppedSaleFlow** on الأصناف (step 2/3); footer «التالي». Castrol line is **not**
  in the list — the sheet fires at add-time before `confirmShortage()` commits it (audit "what works").

## Distinctness vs A/B (for the decision merge)
- A/B: two bordered input tiles ABOVE a start-aligned result. **C: the negative is the full hero, centred,
  first; the arithmetic demoted to ONE line below it.**
- **Shared semantics with sale-line-sheet C, not identical visual** (verified `sales/sale-line-sheet/variant-c.html`):
  both use the StockPill danger-container + danger-ink for over-sell, but the line sheet keeps it a **compact
  pill** (`.spill`, pill radius, ~1.06rem, «سالب جركنين»); the shortage sheet **scales it up to a hero block**
  (card radius, bold28) because the decision *is* the whole sheet. Same signal, two sizes — reads as "the
  warning you just saw, now the decision". The merge should keep the danger token + «سالب» word consistent,
  not force one radius.

## Host consistency (verified against new-sale C)
- Step tape markup/classes (`step done/current/todo` + `.conn`/`.conn.filled`, 28px dots) and the filled
  primary-container add button match `sales/new-sale/variant-c.html` exactly, so the merge sees one C flow.
- «إضافة صنف» is the real ARB (`newSaleAddLine` / `saleLineAddTitle`); dropped my invented «إضافة صنف تاني».
- «التالي» (stepped-flow next) is **new copy owned by new-sale C**, not this screen; logged, not coined here.

## Iterations
- **iter 1** — built host (stepped new-sale) + DecisionShortageCard; rendered populated + 1.3×. Saw: hero
  «سالب 2 لتر» dominates and **grows** at 1.3× (P2-2 fixed), context line stays one line, body wraps to 3
  and fits, footer buttons fit at 48px, RTL/steps/money-frame/bidi all correct, danger-ink on red050 AA.
  No PROBLEMS from the renderer. No P0/P1 left; «راجع العدّ» shadda is a small-size diacritic render, text
  is the exact ARB string.
- **iter 2** — advisor pass caught 3 things, all fixed: (1) host chead add-link was 32px (<48 hard rule) +
  duplicated the add-row → removed the link, kept one 48px add button; (2) host stepper/add didn't match
  new-sale C → aligned markup, classes and the filled primary-container add button; (3) «إضافة صنف تاني»
  invented → real «إضافة صنف». Also de-duplicated the triangle glyph (header mark already shows it) and
  corrected the StockHeroLineSheet reuse claim (shared token, different radius). Re-rendered: no PROBLEMS,
  hero still dominant and grows at 1.3×. **Stopped at 2 iterations.**

## Rubric (1–5)
hierarchy & scannability **5** (hero owns the decision) · brand consistency **5** · RTL correctness **5**
(start-aligned header, back chevron right, «سالب» word, bidi grade, Latin digits) · accessibility **5**
(48px targets, danger700-on-red050 + grey500-on-white AA, number grows at scale) · density fit **4** (one
focused decision — intentionally airy, not dense) · Flutter cost **5** (AppBottomSheet + Container/Text +
FormFooter; one new ARB key, StockPill hero-scale as a size variant) · perf risk **5** (one shadow, no blur).
