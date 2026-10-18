# Iterations — products/stop-product-sheet

## Variant A


## Plan (frontend-design: plan → review-against-brief)

**Surface.** `showModalBottomSheet` confirm, opened from the 04 ledger row's trailing ⋮ (or swipe).
Family A fuses menu + confirm into **one** surface: there is only one row action (إيقاف — restock/edit
aren't built), so the ⋮ opens the confirm directly, one tap fewer than menu→dialog. Drawn over a dimmed
04 ledger inside the device frame. State: `populated` only.

**Tokens (fixed brand, not re-chosen).** Cairo, light-only, `--c-*` only. Scrim = standard Material
modal barrier `rgba(0,0,0,.45)` (not a brand colour; the only inline colour).

**Type scale (TS).** title `TS.bold18` (1.125rem), subtitle `TS.regular13`/onSurfaceVariant isolated
identity (kit `SheetHeader` default), body `TS.regular13` onSurfaceVariant (fixes audit #1 — body was
unstyled → non-Cairo), button label `TS.bold15` (xl size = 48px).

**Layout (kit = AppBottomSheet + FormFooter grammar).**
```
[ dimmed 04 ledger ]            ← host, scrim rgba(0,0,0,.45)
┌───────────────────────────┐
│          ▬ handle          │
│ (▲amber) إيقاف المنتج؟      │  ← warning circle 44px + title (header)
│         زيت التاكسي — 1 لتر │  ← subtitle = sizedTitle (isolated, +litres: fixes #2)
│ هيتخفى من البيع والنقص،     │  ← body TS.regular13 onSurfaceVariant (fixes #1)
│ وتاريخه محفوظ.             │
│ ┌───────────────────────┐ │
│ │        إيقاف          │ │  ← full-width warning-toned primary (fixes #3)
│ └───────────────────────┘ │
│ ┌───────────────────────┐ │
│ │        إلغاء          │ │  ← full-width outlined secondary
│ └───────────────────────┘ │
└───────────────────────────┘
```

**Family-A moves.**
- Subtitle = `sizedTitle(l10n)` — brand·grade + litres, `<bdi>`-isolated. I use a **custom-named**
  product («زيت التاكسي» = Castrol 20W-50, 1 لتر, visible in the dimmed ledger) to prove #2: a custom
  name still shows its size. Format = productAutoName «{name} — {litres} لتر».
- Primary «إيقاف» **warning-toned** (amber700 fill / white, 5.0:1) to unify the amber header + action
  (audit #3). Not danger red — stopping is reversible (reactivate), warning is correct.
- Buttons stacked **full-width** (direction: "full-width shortage-toned إيقاف"), primary on top = the
  purpose of the sheet, إلغاء below. Both ≥48px.
- Body styled Cairo regular13 onSurfaceVariant (audit #1).

**Review against brief (anti-generic check).**
- No ALL-CAPS eyebrow, no 01/02 numbering, no mid-dot decoration, no gradient pill, no emoji. ✓
- Not the SaaS-card kit: one surface, one shadow, tonal warning circle only. ✓
- Confirm-dialog copy follows ux-copy: title names the action as a question, body = consequence +
  reassurance, buttons are the verb («إيقاف»/«إلغاء»), reusing exact ARB strings. ✓
- Density (Family A thesis): tight sheet, no wasted vertical; stacked buttons kept compact. ✓

## Tone reconciliation (logged, deliberate)
Direction says "shortage-toned" but the same clause says "to match the warning header"; audit #3 asks
for **amber**, and "What works" calls warning (not danger) correct for a *reversible* hide. A red primary
under an amber header would undo the unification #3 wants. → primary «إيقاف» = **warning fill** (amber700
`--c-warning-ink`/.solid, white label). Contrast white-on-amber700 = **5.0:1** (AA pass).

## Kit gaps this variant leans on (name, don't invent)
- `FormFooter` needs a **`tone`** param for the warning-fill primary (already in directions baseline).
- **Stacked full-width** footer: `FormFooter` is side-by-side; a stacked two-button layout (or a hand
  `Column` of two `CustomElevatedButton`s) is a second change — diverges from the restore/shortage sheets,
  justified by the direction's "full-width إيقاف".
- Subtitle kept at the kit's `TS.regular13`/onSurfaceVariant (no `SheetHeader` change needed).
- Scrim = Flutter's default `showModalBottomSheet` barrier `black54` → `rgba(0,0,0,.54)` (the one inline
  colour; not a brand token). Sheet top radius 28px = M3 modal default (app sets no shape).
- Source-row affordance: trailing ⋮ (`CustomIconButton`) on every active row = A's one-tap entry; on the
  source row the ⋮ shows its pressed/warning state to anchor the sheet to its origin (a button state, not a
  row tint — row colour is reserved for stock-health rails in this family).

## Iterations
- **iter 1** — rendered populated + 1.3×. Dimmed 04 ledger reads behind `black54` scrim (status bar +
  home-indicator covered, no bright/grey bands); sheet shows warning circle, `sizedTitle` subtitle
  «زيت التاكسي — 1 لتر» (custom name **+ litres**, proving #2), Cairo body (#1), full-width amber «إيقاف»
  (#3) + outlined «إلغاء», both 48px. No overflow/clip at 1×; at 1.3× the sheet survives intact (host
  rows reflow, expected). All three audit P0/P1-P2 fixed, "What works" grammar kept. No PROBLEMS from
  render.mjs. Shipped at iter 1 — nothing left to fix against audit + rubric.
- **iter 2** (review pass) — raw `#fff` → `var(--c-on-primary)` (status bar + «إيقاف»); dropped the
  invisible sheet shadow (tonal over scrim); subtitle weight 500→400 and mark icon 20→18px to match kit
  `SheetHeader`; `<bdi>` on the subtitle name (full #2 isolation); removed the amber source-row tint —
  colour on a ledger row is reserved for stock-health rails, so the active ⋮ alone anchors the sheet.
  Re-rendered populated + 1.3×, exit 0, screen CSS + markup grep clean of raw hex.

## Variant B


Conservative evolution: keep the confirm sheet exactly where it is; spend the budget on the three
audit defects only. No new structure, no new feature, same AppBottomSheet + FormFooter grammar.

## Plan (frontend-design: plan → review-against-brief)

Brand is fixed by the brief (blue600 primary, Cairo, Lucide, light-only, Latin digits, «ج.م»).
So "design" here is tokens + layout discipline, not a new visual identity. Plan:

- **Token system** — reuse code tokens verbatim. Sheet = white `--c-card`, top radius `--r-card` (14px).
  Header circle = `--c-warning-container` amber050, icon `--c-warning-ink` amber700. Primary «إيقاف» =
  warning fill (amber700 = `--c-warning-ink`, text `--c-on-primary` white, ~5:1 AA). Secondary «إلغاء»
  = ghost outlined (white, `--c-outline` border, onSurface label).
- **Type** — Cairo only. Title `TS.bold18` (1.125rem), subtitle `TS.regular13` onSurfaceVariant,
  body `TS.regular13` onSurfaceVariant, buttons `TS.bold15` (xl).
- **Layout** — unchanged kit rhythm: handle 40×4 @ top 12 → header 20/14/20/0 (44px circle + 18px icon,
  12px gap) → body padding 20 → footer 20/0/20/16, two 48px buttons, 10px gap, primary at start (right).
- **Host** — dimmed 04 behind: AppBar «المنتجات» + 48dp «منتج جديد», search, «النشطة 24» section header,
  3–4 cards (قرب يخلص / ج.م / outlined stop button), nav bar. Scrim covers the nav (root navigator).

### Review against brief (what I changed from the generic default)

- A generic confirm sheet would leave the primary blue and the body unstyled — that IS today's app and
  the exact defects. The distinct move is **tonal unification**: header + primary share the warning amber
  so the warning signal runs the whole sheet instead of stopping at the icon. Not decoration — it encodes
  "this is a reversible warning, not a routine blue OK."
- No design-generation tells: no ALL-CAPS, no 01/02, no middle-dot decoration (the stock meta dots on the
  host are real data joins from `stockLine`/`priceLine`, not ornament), no gradient, no emoji.
- Boldness spent in one place: the amber action. Everything else stays quiet/identical to the kit.

## Tone reconciliation (directions vs audit)

Directions say "shortage-tone the «إيقاف» primary"; the products/products baseline maps shortage→danger
(red). But `_directions.md` line 37 states the purpose — «to match the warning header» — and line 40 says
«shortage/**warning**-toned». The audit's "What works" (keep) says warning amber is correct for a
**reversible** hide, not danger red. → Primary = **warning (amber)**, matching the amber header. A red
button would reintroduce the split finding #3 closes. Advisor concurred.

## ux-copy (design:ux-copy)

Reviewed against confirm-dialog patterns: title states the action as a question «إيقاف المنتج؟»; body =
consequence + reassurance «هيتخفى من البيع والنقص، وتاريخه محفوظ.»; buttons are action-labeled
«إيقاف»/«إلغاء» (not OK/Cancel). All three already meet the patterns and are the live ARB strings in the
app's Egyptian register. **Verdict: keep every string verbatim — Family B rewrites no copy.** The only
copy-adjacent fix is #2: subtitle uses `sizedTitle` (brand·grade·litres, bidi-isolated) so a custom-named
product no longer hides its size.

## Kit gap (for the decision stage)

`FormFooter` has no tone param → add `primaryTone` passed through to `CustomElevatedButton(tone:)`.
Only code change this variant needs; additive, no behaviour change.

## Iterations

- **iter 1** — rendered populated + 1.3×. Saw: all three defects closed. Body = Cairo grey500/13px;
  subtitle «زيت الملكي — 4 لتر» (sizedTitle, litres restored vs today's bare name); «إيقاف» amber fill
  (warning.solid = amber700 = `--c-warning-ink`) + white label, unified with the amber header circle;
  «إلغاء» ghost-outlined. Dimmed 04 behind reads correctly — «النشطة 24» count badge, «قرب يخلص» in
  danger tone + stock text, «ج.م» on every price (half-size semibold), outlined 48dp stop button per row,
  nav bar under the scrim. 1.3×: sheet holds (title/subtitle/body/two buttons, no overflow); host cards
  wrap the title/mode to two lines but that is the dimmed context, not the surface. render.mjs exit 0.
- **iter 2** — render.mjs only checks overflow/clipping, so it missed hard-rule issues; fixed six:
  (1) «ج.م» was 0.625rem (10px, below the 0.6875rem floor) → 0.6875rem; (2) sheet had its own bottom
  padding on top of the template home-indicator → grey strip under the white sheet; dropped it and painted
  `.home-indicator` with `--c-card` so the sheet reads white to the edge like the real `AppBottomSheet`;
  (3) the long-pressed custom-named row «زيت الملكي» was missing its `identity` line (Family B keeps it
  only when a custom name hides brand·grade·size) → added «<bdi>Shell</bdi> · <bdi>10W-40</bdi> · 4 لتر»;
  (4) host titles had `dir="ltr"` on the whole string, forcing «لتر» into the LTR run → wrapped only the
  Latin name in `<bdi>` (matches `autoName`), same for the sheet subtitle name; (5) row stop glyph →
  `ellipsis-vertical` (e0b7) to match the sibling `products/products/variant-b.html` RowStopButton, with
  `aria-label="إيقاف المنتج"` (also resolves the earlier "triangle reads as alert" worry);
  (6) «عبوة بس» confirmed NOT in ARB — Family B's proposed SizeAwareLabels copy for a bottle-size
  whole-only badge (today hardcoded «جركن بس»). Re-rendered populated + 1.3×: sheet holds cleanly, host
  correct, exit 0. Done at iteration 2.

## Variant C


## Plan (frontend-design: plan → review-against-brief)

**Reframe.** Not a long-press confirm dialog. Family C turns it into a **ProductPeekSheet**
opened by a *normal tap* on a row of the health-first 04 list. The sheet shows the product
read-only (identity · stock · price — only existing `Product` fields) and carries one action:
«إيقاف». The warning confirm folds into the same surface (InlineStopConfirm) — no second dialog.

**One populated state** (inventory: only `populated`). Rendered as the peek sheet over a dimmed,
health-first 04 (sticky health chips + sort, stock-hero rows, FAB) so the family reads as one system.

**Tokens** — all fixed by brand, nothing invented:
- Surface white sheet on grey050 page; info block on grey050 tint; warning confirm on amber050 / amber200.
- Type: Cairo only. sizedTitle bold18; stock hero bold22 + «جركن» semi half-ish; money frame (amount bold / «ج.م» ~0.5× semi variant); body regular13 variant.
- Warning (amber) tone for icon + confirm block + «إيقاف» button — unifies header-signal and action (audit #3).

**Layout (sheet, top→bottom)**
```
── drag handle ──
[droplet·info]  Mobil Super 5W-30 — 4 لتر        [جركن + لتر]   ← peek identity (sizedTitle)
┌ grey050 info block ──────────────────────────┐
│ المخزون        6 جركن · 2.5 لتر سايب          │   ← stock = hero (bold22)
│ ───────────────────────────────────────────  │
│ السعر          جركن 720 ج.م · لتر 195 ج.م     │   ← money frame
└───────────────────────────────────────────────┘
┌ amber050 / amber200 confirm ─────────────────┐
│ ⚠ إيقاف المنتج؟                               │
│ هيتخفى من البيع والنقص، وتاريخه محفوظ.        │
└───────────────────────────────────────────────┘
[  إيقاف (amber)  ] [  إلغاء  ]                     ← FormFooter, both xl 48dp
```

## Review against brief (revise generic defaults)
- Default confirm dialog = title+body+two buttons. Revised: the confirm rides inside a *peek*, so
  the shopkeeper sees which product (stock + price) before hiding it — kills audit #2 wrong-product risk.
- No ALL-CAPS eyebrows, no 01/02 numbering, no gradient pills, no emoji. Middle-dot only where the app
  itself uses it (stock/price/identity lines are real app strings), not as decoration.
- Boldness spent on one thing: the stock number as hero inside the peek. Everything else quiet.
- Fixes all three audit P1/P2: body styled Cairo regular13/variant (#1), sizedTitle + bidi (#2),
  warning-toned «إيقاف» (#3). Keeps "what works": AppBottomSheet grammar, warning (not danger) tone,
  48dp targets, logical-property RTL, header semantics.

## Kit gap (name once)
- `FormFooter` has no `tone` param — the amber «إيقاف» needs one added (same gap across all 3 confirm sheets).

## Resting vs armed (one surface, two states)
- **Resting** (not drawn — only `populated` exists for this ID): tap a row → peek opens showing
  identity · stock · price, footer = one quiet warning-*outlined* «إيقاف». A sheet for looking never
  opens on a filled stop question.
- **Armed** = the rendered `populated`: tapping «إيقاف» swaps the footer area in place for the warning
  callout (icon + «إيقاف المنتج؟» + body) and a filled amber «إيقاف» / «إلغاء». «إلغاء» here returns to
  the resting peek, not close. No second dialog — InlineStopConfirm.

## Data (shows the P1 fixes)
- Custom-named product «كاسترول الأحمر» (Castrol GTX 20W-50 · 1 لتر, عبوة): `sizedTitle` adds «— 1 لتر»
  and the `identity` subtitle «Castrol · GTX 20W-50 · 1 لتر» earns its place (audit #2). 1 L exercises
  عبوة wording; stock 8 = «8 عبوات» (ARB `few`). «الحد 3» = `lowStockMin`, Family C's organising data.

## Kit mapping / gaps
- Peek block → label/value rows inside the feature-local `ProductPeekSheet` on a grey050 surface
  (not `SectionCard`, which is white + `child, padding` only); callout → `CalloutPanel(tone: warning)`;
  header → `SheetHeader`; buttons → `FormFooter`; sheet top radius = `AppRadii.card` (14, matches
  `light_theme.dart` `bottomSheetTheme`). **Gaps:** `FormFooter` needs a `tone` param for the amber
  «إيقاف»; the read-only peek body + inline-confirm is a new feature-local widget (`ProductPeekSheet`).
- Icons all exist in `AppIcons`: products `e129`, warning `e193`, search `e151`, add `e13d`, nav glyphs,
  chevron `e06e`. No new codepoints.

## Iterations
- **iter 1** — render clean (no PROBLEMS), 1× + 1.3×. Saw: header product circle, callout ⚠ and button ⚠
  all sit at the start (right) — RTL correct; sizedTitle + bidi identity present; stock «8» reads as hero;
  amber callout + amber «إيقاف» unify the warning signal; grey050 peek text in on-surface (contrast safe);
  1.3× wraps the body cleanly, footer never clips. All three audit P1/P2 resolved; «what works» kept.
- **iter 2** — host chips/sort `min-height` 40→48px (rule 5 target floor, and matches the family-C 04
  reused behind the scrim); dropped the raw-`rgba()` sheet shadow (rule 3 colours-only + rule 9 one
  shadow / no large blur — the 50% scrim already lifts the sheet); sheet top radius 24px → `--r-card`
  (14) to match `bottomSheetTheme`. Re-rendered 1× + 1.3× clean.
