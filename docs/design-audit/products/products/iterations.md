# products/products — iterations (merged)

## Variant A

### products/products — variant A «دفتر الجرد» (Counter Ledger)

Skills: frontend-design:frontend-design (plan → review-against-brief, below), design:ux-copy.

## Plan (tokens are fixed — brand is locked; A differs by IA + interaction, not colour/font)

- **Thesis.** The list is a stock *ledger*, not a card gallery. Tightest readable rows, stock
  health is the loudest signal (leading colour rail), the Figma two-segment toggle
  «النشطة · 24 / الموقوفة · 3» replaces the never-built collapsible, sale-mode demoted to a quiet
  outline chip, one tap to every action.
- **Type.** Cairo only. Title row ~0.9375rem (15px) SemiBold; stock meta 0.8125rem (13px) Medium;
  price 0.8125rem numbers + «ج.م» 0.6875rem (11px) SemiBold; segment/chip 0.6875–0.75rem.
- **Layout.** AppScaffold app bar «المنتجات» + a ≥48dp «منتج جديد» filled action → search bar →
  CustomSegmentedControl (counts track query) → one white DividedList of ~56px two-line ruled rows.
  Each row: 4px leading health rail · title (+ identity subtitle only when custom-named) · trailing
  ⋮ (48px) · line 2 = stock (danger tone when low/negative) ⟷ price. Stopped segment = same list,
  rows carry «اتوقف {date}» + a ≥48dp «تفعيل», with the «مخفية من البيع والنقص · تاريخها محفوظ»
  reassurance kept at the top.

## Review against the brief (what I changed from the first-draft reflex)

- **Tone for low stock:** audit P1#1 says amber/warning; the directions baseline + widgets.md tone
  table put *shortage threshold → danger*. Using **danger** for both low and negative; the rail is
  never the only signal (text differs: «قرب يخلص» vs «سالب … · راجع العدّ»). Healthy rail = quiet
  `--c-outline-variant`.
- **Segment vs the 4 render states:** the segment is mutually exclusive, so the generic "fold the
  stopped section (expanded) into populated" becomes its **own render state** `stopped-expanded`
  (an inventory key) = الموقوفة selected. populated = النشطة selected with a negative row + a low
  row + a custom-named row folded in. Rendering with `--states populated,stopped-expanded,empty,
  loading,error`.
- **Quiet mode chip:** direction asks "CustomBadge outline"; CustomBadge today has only
  `text, tone, solid, icon` (no outline). Drawing an **outline chip** (transparent bg, grey200
  border, grey500 text) and logging a kit gap (CustomBadge needs an `outline`/`variant`) beside the
  FormFooter.tone and CustomSnackBar.action gaps. Keeps stock as the only colour — the thesis.
- **«ج.م» size:** the half-size money frame (amount 22–30 / suffix 11–15) is for hero amounts; on a
  13px price line half-size ≈ 6px, under the 11px floor. Using the audit's permitted **single
  trailing «ج.م»** marker at 0.6875rem (11px) SemiBold after the combined price string — one
  convention for the screen. (MoneyText `sm` = 15/11; a per-amount frame would double «ج.م» on a
  two-price line, so one trailing marker is the dense-ledger call.)
- **Plurals from ARB, not Figma:** =2 → «جركنين»/«عبوتين»; 3–10 → «جراكن»/«عبوات»; 11+ →
  «جركن»/«عبوة». Figma's «2 عبوة» is wrong.
- **Rows stay on a white DividedList** (card-less = the new-product form, not this list): grey500
  meta on the grey page is ~4.52:1, too tight; on white it passes.
- **Loading/error keep the app bar + search bar** (code draws AppSearchBar outside the BlocBuilder);
  the segment appears only after load. Error copy = ARB `genericError` «حصلت مشكلة، حاول تاني» +
  `retry` «حاول تاني».
- **New copy (ux-copy):** segment labels «النشطة» / «الموقوفة» (no ARB key yet — proposed, matches
  the app's register and the Figma frame; count binds after a middle dot per Figma). Everything else
  verbatim ARB.
- **No «مفيش نتايج» frame:** task says only if there's room; there isn't (5 states already).

## Iterations

- **iter 1** — Built all 5 states + 1.3× test. Rendered clean: no overflow, no clipped nodes, Cairo
  loaded, both scales. Saw: segment restores Figma «النشطة · 24 / الموقوفة · 3»; the leading red rail
  + red text make the negative and low rows the loudest thing on the page (stock owns colour, mode
  chip is a quiet grey outline); ⋮ on every active row (≥48px), «تفعيل» ≥48dp on stopped; «ج.م»
  trailing marker legible at 11px; identity subtitle appears only on the custom-named «زيت التاكسي»
  row; stopped reassurance line kept. At 1.3× long Latin titles wrap to their own line and rows grow
  via min-height — layout holds, nothing clips. Audit P1#1–#4 + P2#5–#8 all resolved. No change
  needed on the render's own checks; fixed the kit-fidelity + density defects below in iter 2.

- **iter 2** — Targeted fixes (render stayed clean at 1× and 1.3×, 6 states):
  - **Density thesis now holds at 1×:** moved the mode chip off line 1 to the start of line 2, so
    every title fits one line and healthy rows are a true two lines; `&nbsp;` binds «—&nbsp;N&nbsp;لتر»
    so the size never splits. Dense/alert rows (both-mode + loose + two prices, and the negative row)
    stay taller by design — they carry the most data and the most urgency.
  - **Kit fidelity:** error state rebuilt to match `CustomErrorView` (bare 40px red icon, one message
    «حصلت مشكلة، حاول تاني», a text «حاول تاني» retry with the restore icon — no invented title/body);
    empty state uses a bare 40px icon like `CustomEmptyView` (no circle glyph).
  - **A11y:** segment buttons raised 40→48px (track was 46px, under the hard rule).
  - **Token purity:** `.row` padding made logical (`padding-inline`), off-scale 3px/6px snapped to
    tokens.
  - **Code faithfulness:** stopped dates are `dayMonth` («اتوقف 15 أكتوبر», most recent first), not
    relative day.
  - **Added `stopped-search`** state (query «Valvoline», «النشطة 0 / الموقوفة 1», الموقوفة
    auto-selected, clear-× in the bar) so P1#4 + A's distinct search behaviour is visible in a render,
    not just claimed in a table.

## New / proposed copy (ux-copy)
- Segment labels «النشطة» / «الموقوفة» — no ARB key yet; matches the app's register and the Figma
  frame. Count follows the live query.
- Empty-state body «ضيف أول منتج علشان تبدأ تتابع المخزون والأسعار.» — `CustomEmptyView.message`
  supports it; the shipped first-run passes title + CTA only, so this is proposed copy.

## Audit coverage
| audit item | resolution |
|---|---|
| P1#1 low stock invisible | «قرب يخلص» + danger-tone stock text + red leading rail (danger, per directions/tone table — not amber) |
| P1#2 stop long-press only | visible ⋮ (48px) on every active row → combined action+confirm sheet; long-press kept as shortcut |
| P1#3 36dp CTAs | «منتج جديد» and «تفعيل» both min-height 48px |
| P1#4 search hides stopped matches | segment replaces the collapsible; الموقوفة always one tap; view auto-selects الموقوفة when the active result set is empty (behaviour; logged, not a separate render) |
| P2#5 no «ج.م» | single trailing «ج.م» marker, 11px SemiBold, one convention |
| P2#6 active count lost | «النشطة · 24» on the segment; counts track the query |
| P2#7 redundant identity | identity subtitle only on custom-named rows («زيت التاكسي») |
| P2#8 mode badge over-weighted | demoted to a quiet outline chip; stock is the only colour |

## Kit gaps this variant needs (for the decision stage)
- `CustomBadge` has no `outline`/`variant` — the QuietModeChip needs one (today only tone container/solid).
- `FormFooter` has no `tone` (shortage-toned «إيقاف» in the stop sheet).
- `CustomSnackBar` has no action slot (the «اتوقف · تراجع» undo footnote).
- New `AppIcons` entries a winner would need: `ellipsis-vertical` (e0b7, the row ⋮) and `info`
  (e0f9, the stopped reassurance line).
- Handoff note: `productAutoName` / `AppFormat` need a ` ` between the number and «لتر», or the
  size unit wraps away from its number the same way the HTML did before the `&nbsp;` fix.

## Variant B

### iter-b — products/products · Family B «نفس الشكل، مظبوط»

## Plan → review against brief (frontend-design)

**Thesis (family B):** today's shipped surface, corrected. Keep `AppScaffold`, the white-card
`DividedList`, the collapsible `StoppedProductsSection`. Spend the whole budget closing the audit's
P1/P2 with the existing kit — every change additive. No segmented control (that is A/C; shipped code
uses the collapsible). Brand fixed, light-only — so no palette/type choices to make; the design work
is density, hierarchy and the shortage signal.

**Tokens:** all from `template.html` `:root`. Cairo only. Lucide glyphs only. Shortage/negative =
**danger** tone (per `_directions.md` baseline: Home + Figma row 5 put shortage on danger, not the
audit's amber — directions override). Money frame: number + «ج.م» half-size SemiBold.

**Layout (populated):**
```
┌ AppBar: «المنتجات» ................ [ + منتج جديد ] (filled, ≥48dp) ┐
│ search: ابحث بالاسم أو الماركة أو اللزوجة                          │
│ ── scroll (pad 16) ──                                             │
│ [card] SectionHeader «النشطة»  (badge «24»)                       │
│   row: title + mode-badge ........... [⋮ stop 48dp]               │
│        (identity subtitle only if custom name)                    │
│        stock · [قرب يخلص]              جركن 950 ج.م · لتر 260 ج.م  │
│   … negative row: سالب … · راجع العدّ (danger)                    │
│ [card collapsible] «منتجات موقوفة» (badge 3) + hint + chevron     │
│   (expanded here) stopped row + [تفعيل] (≥48dp)                   │
└ bottom nav (5 tabs, المنتجات active) ─────────────────────────────┘
```

**Review against generic tells:** no ALL-CAPS eyebrow, no 01/02 numbering, no gradient pills, no
decorative middle-dot chains (the `·` here is the app's real stock/price separator from ARB joins,
not decoration). One shadow level on cards. Colour spent on one thing: stock health (danger). Mode
badge demoted to quiet info tint. Passes — nothing reads as templated; it mirrors the real kit.

**Fixes mapped to audit:**
- P1#1 low stock → `ShortageAnnotation`: danger «قرب يخلص» badge + danger stock number on `isRunningLow`.
- P1#2 hidden stop → `RowStopButton`: visible outlined `CustomIconButton` (⋮, 48dp, tooltip «إيقاف المنتج»); long-press kept.
- P1#3 36dp targets → «منتج جديد» and «تفعيل» ≥48dp.
- P1#4 search hides stopped matches → `AutoExpandStopped`: stopped section forced open while query active.
- P2#5 bare prices → «ج.م» money frame on price line.
- P2#6 no active count → `CountedSectionHeader` «النشطة» + badge «24».
- P2#7 redundant identity → drop `identity` subtitle for auto-named rows; keep for custom-named.
- P2#8 mode badge over-weights → stock health is the only loud colour; mode badge quiet info tint.

**States:** populated (active 24 incl. a low row + a negative row + a custom-named row; stopped
expanded, 3), empty (first-run «لسه مفيش منتجات» + CTA), loading (centered spinner), error
(«حصلت مشكلة، حاول تاني» + «حاول تاني»). no-results («مفيش نتايج», quiet, search icon, no CTA) noted
but omitted as a section — only the 4 required keys render; room is tight, left out per "subtly only if there is room".

## Iterations

- **iter 1** — Built all 5 sections (populated, empty, loading, error, +search). Render exit clean
  (no overflow/clip/missing-state/Cairo problems) for all states at 1× and 1.3×, and --full. Sheet
  review: active card «النشطة 7» with mode badge (quiet info tint), ج.م money frame on every price,
  danger «قرب يخلص» + danger stock number on the two low rows, inline danger «سالب … · راجع العدّ» on
  the negative row (no double-tag), identity subtitle only on the custom-named «شحم متعدد الأغراض»
  row, visible 48dp stop ⋮ ending each active row, collapsible stopped section expanded with 48dp
  «تفعيل». empty = first-run «لسه مفيش منتجات» + 48dp CTA; loading = spinner; error = «حصلت مشكلة،
  حاول تاني» + «حاول تاني»; search = query «Delvac», active card absent, stopped auto-expanded with the
  one match (makes P1#4 reviewable). 1.3×: titles wrap to 2 lines, badges/stock/price wrap, no clip
  or horizontal overflow — text-scale test passes. No defect worth a second pass; stopping at iter 1.

- **iter 2** — Audit-fix pass. (a) Removed the one raw hex (`#EEF0F3` on the stopped count badge) →
  `--c-surface`/`--c-on-surface` (AppTone.neutral container/onContainer), restoring rule-3 compliance.
  (b) Stop ⋮ button + search field boundary raised from `--c-outline-variant` (~1.2:1) to `--c-outline`
  (grey400, ≥3:1) to match the kit (`custom_icon_button.dart` outlined = `BorderSide(scheme.outline)`,
  input theme = `_inputBorder(outline)`) and strengthen the P1#2 affordance. (c) «تفعيل» border dropped
  (kit `tonal` = `FilledButton.tonal`, no side; blue100 fill / blue700 ink). Re-rendered all 5 states +
  --full + 1.3×: clean, stopped-section-expanded-in-populated verified in `--full`. Done.

## Deviations / notes for decision stage
- **Shortage tone = danger**, per `_directions.md` baseline (Home `low_stock_card.dart` + Figma row 5),
  overriding the audit's amber suggestion. Low and negative share the danger ink; «قرب يخلص» badge =
  `CustomBadge(tone: danger)` (red700 on red050, AA).
- **«ج.م» rendered at 0.6875rem (11px) SemiBold**, not literal half of the ~13px price line (≈6.5px
  would break the 11px floor). Matches `MoneyText` sizing spirit (currency = SemiBold, smaller than amount).
- **Stop affordance uses Lucide `ellipsis-vertical` `&#xe0b7;`** (overflow → stop sheet), a **new
  `AppIcons` entry** if this family wins (not in `AppIcons` today). Outlined 48×48, tooltip «إيقاف المنتج».
- Loose-litre decimals follow `NumberFormat.decimalPattern('en')` (trailing zeros dropped): «2.5», «1», «3».
- **New ARB keys** if this family wins: `activeProducts` «النشطة» (the counted active header — not in ARB today).
  Stop tooltip reuses existing `stopProduct` «إيقاف» (preferred) or a new «إيقاف المنتج»; rendered here as «إيقاف المنتج».
- `no-results` («مفيش نتايج», quiet, search icon, no CTA) omitted as a section — not among the 4
  required keys and the frame is tight; its treatment is the empty-view with the search icon and no CTA.

## Variant C

### iter-c — products/products — Family C «الرف» (stock-health first)

Skills: frontend-design:frontend-design · design:ux-copy

## Plan → review-against-brief (frontend-design)

Brand is fixed (blue600/700, Cairo, Lucide, light-only, Latin digits, «ج.م» money frame). So the
"distinctive identity" axis is spent on **one idea only**: *stock health is the organising principle*.
Everything else stays quiet — the audit's "What works" (pure kit, 700 inks, bidi isolation) is kept.

- **Color:** code tokens only. Health is the one place colour speaks — danger ink (`--c-danger-ink`)
  for low + negative stock (matches Home + the tone table; shortage/negative = danger, never warning).
  Blue reserved for primary (FAB, selected chip/segment). Grey page, white tiles.
- **Type:** Cairo only. The **stock number is the hero** of each tile — `TS.bold18/20` leading, unit
  label `TS.regular11` beneath. Title `TS.semi14`, price `TS.regular13`. No accented single words, no
  caps eyebrows, no middot decoration (dots are real separators inside stock/price lines only).
- **Layout:** one list, no collapsible. Sticky zone = SearchBar → StockHealthChips (filter+scope:
  الكل / قرب يخلص / سالب / الموقوفة, each with a live count — surfaces the «النشطة» count via الكل) →
  HealthSortToggle (نواقص أولاً / أبجدي). Tiles lead with the stock hero (right, in RTL), title +
  price·mode secondary. «منتج جديد» moves off the app bar to an extended FAB. Tap a row → peek
  (chevron affordance; the peek sheet itself is the stop-product-sheet surface).
- **Principles:** inventory, not a name list. Shortages float up and glow danger; healthy rows are
  calm. One shadow level, tonal surfaces, no animation.

**Review against brief (what I changed from the default I'd reach for):**
- Default would be a plain card list with a stop icon per row (that's Family B). C instead makes the
  *number* the hero and reorganises the whole list by health — the chips are a scope+sort machine, not
  decoration. Kept.
- Default FAB is a bare `+`. Made it an **extended FAB** carrying «منتج جديد» so the primary action
  keeps its label (audit P1#3: CTA must read, and be ≥48dp).
- Avoided a 3rd tone: low and negative both go danger (not amber), per the tone table + Home. No new
  colour, no gradient pill, no emoji.

## Data (real Egyptian oil-shop lines, shortages-first)
Castrol GTX 20W-50 4L (neg) · Total Quartz 5000 20W-50 4L (low) · Mobil Super 5W-30 4L · Shell Helix
HX7 10W-40 4L · Total Quartz 7000 10W-40 1L · Shell Advance 10W-40 1L. Chips: الكل 24 · قرب يخلص 5 ·
سالب 2 · الموقوفة 3 (سالب ⊆ قرب يخلص ⊆ الكل, matches `isRunningLow`).

## Copy (design:ux-copy, Egyptian register, verbatim ARB where it exists)
- empty (first-run): «لسه مفيش منتجات» + guidance «ضيف أول منتج علشان تتابع مخزونه وأسعاره» + CTA «منتج جديد».
- error: «مش قادرين نحمّل المنتجات» + «حاول تاني» (plain, no apology, actionable).
- health chips: الكل / قرب يخلص / سالب / الموقوفة. sort: نواقص أولاً / أبجدي. stock/price verbatim from ARB.

## Iterations
- **iter 1** — rendered all 4 states + 1.3× + --full. Saw: stock-hero-first tiles read clean,
  shortages (0/1) glow in a danger-container pill on the hero, health text present alongside colour
  («سالب 2 لتر · راجع العدّ», «قرب يخلص») so no colour-only reliance; chips carry live counts
  (الكل 6 surfaces the active count, سالب⊆قرب يخلص⊆الكل), stopped section folded in non-collapsibly
  with «مخفية من البيع والنقص · تاريخها محفوظ» + ≥48px «تفعيل»; FAB «منتج جديد» mirrors to the
  inline-end (bottom-left in RTL) above the nav and clears the last row. 1.3× survives: titles wrap,
  no overflow, no clipping. Chips wrap 3+1 at both scales (designed for).
- **iter 2** — fix: HealthSortToggle segments were 40px (< 48 target) → bumped to 48px min-height.
  Re-rendered all states clean (exit 0, no PROBLEMS).
- **iter 3** — hard-rule sweep (render.mjs doesn't catch these): font floors — `.nav` 10px→11px,
  «ج.م» 9px→11px; removed the FAB's raw-hex `box-shadow` (rule 3); wrapped every amount next to «ج.م»
  in `<bdi>` (rule 6); removed a dead `.tile.stopped{opacity}`. Counts/claims: الكل now 8 (= 6 active +
  2 stopped drawn), added a «النشطة 6» header mirroring «منتجات موقوفة 2» (surfaces the baseline count
  literally). FAB now also shows in loading + error (it's Scaffold-level, replacing the app-bar entry in
  every state; empty keeps only the body CTA). Error state corrected to match `CustomErrorView`: no
  title, message = `genericError` «حصلت مشكلة، حاول تاني» verbatim, «حاول تاني» retry. Made the
  sale-mode badge size-aware on the 1L/0.5L rows («عبوة بس» — resolves P2#9 on this surface). Dropped
  chip icons + tightened padding → all 4 chips fit one line at 1×, shorter sticky zone. Re-rendered all
  states + --full, clean.

## Handoff notes (new/kit changes a build needs)
- **New ARB:** empty-state guidance line «ضيف أول منتج علشان تتابع مخزونه وأسعاره.» (first-run only).
- **New ARB (unit-only plural):** the stock hero shows the number separately from the unit, so it needs
  a numeral-free unit plural (3–10 → جراكن/عبوات, else جركن/عبوة) — reuse the forms in
  `saleLineJerrycans`/`saleLineBottles`, not `stockJerrycans` (whose =1/=2 embed words «جركن واحد»/«جركنين»).
- **Kit:** `FloatingActionButton` (extended, carries «منتج جديد») — not in the current kit; add it.
  `ChoiceChips` used as scope/filter with a trailing count badge. Tap-row → ProductPeekSheet is the
  `stop-product-sheet` surface (chevron affordance only here, sheet built there).
- Health tone = `danger` for both low and negative (matches `lib/features/home/` + the tone table).
- Audit fixes landed: P1#1 low surfaced (hero pill + «قرب يخلص»); P1#2 visible stop path (tap→peek,
  long-press retired); P1#3 CTA→extended FAB & «تفعيل» ≥48dp; P1#4 stopped-only matches live under the
  الموقوفة chip / in-list; P2#5 «ج.م» money frame; P2#6 active count on the «النشطة 6» header; P2#7
  identity dropped for auto-named rows (shown only on «شحم متعدد الأغراض» custom name); P2#8 stock owns
  the colour, mode demoted to a quiet outline chip; P2#9 size-aware «عبوة بس» on 1L/0.5L rows.
