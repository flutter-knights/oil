# Iterations — sales/sale-line-sheet

## Variant A

# sale-line-sheet — variant A «يومية المبيعات» (dense, keypad-first add-line sheet)

## Plan (frontend-design: plan → review-against-brief)

Brand/type/colour are fixed (tokens.md); copy is the verbatim ARB. So the design axis here is
**density, hierarchy and the live over-sell signal** — not palette or font. "Spend boldness in one
place": the one bold move is making **«متاح» live next to the stepper and flip into the StockPill
danger** the instant qty drives stock negative — killing the post-close 03c surprise (audit P1-1/2).

- **Host:** `showAppBottomSheet` over a **dimmed /new-sale** (reuse new-sale-A editing backdrop so the
  group is visually one system). Scrim `--c-on-surface` @ .45, sheet bottom-anchored, 14px top radius.
- **Flow (dense, top→bottom, keypad-first):** picker → unit+qty row → **متاح readout beside stepper** →
  price → price hint (one line) → summary total → footer.
- **Components mapped:** AppBottomSheet (handle+header), AppAutocompleteField (picker, search prefix,
  clear ×), CustomSegmentedControl (نوع البيع: جركن/لتر, only when saleMode==both), QuantityStepper
  (framed, LTR, ± grown toward 48 — P2-1), **StockPill** (the متاح readout; quiet text when ok, danger
  container + «راجع العدّ»/shortageNote when negative — the products group's one danger surface),
  CustomNumericInput (price, suffix «ج.م», `isRequired *` — P2-2), StruckPrice + «رجوع للأساسي» on one
  line (P2-3), CustomBadge success (saving), SummaryRow (إجمالي الصنف), FormFooter (add = full-width
  «إضافة للفاتورة», no secondary).
- **Gating (P1-3):** qty + price disabled until a product is picked. Both required states have a product,
  so gating is carried in CSS (`.box.disabled`) and noted here, not given its own section.
- **States:** `populated` (happy path, discount + saving), `validation` (qty over stock → live StockPill
  danger beside stepper reusing `shortageNote`; + price empty → required error «مطلوب» — shows both the
  P1-1 live signal and the real submit-blocking validation together).

## Review against brief (anti-generic check)
- No cream/serif/acid defaults — fixed oil tokens only. No ALL-CAPS eyebrows, no 01/02, no middle-dot
  decoration (the «·» in stockLine is the real ARB join, not ornament), no gradients, one shadow level.
- RTL: logical props; `<bdi>` on Latin grades, plate, money; stepper row LTR; back/no chevron needed
  (sheet, not a pushed route).
- Reuses the anchor (products) StockPill / CustomBadge-outline / FormFooter / SectionHeader idioms and
  AppRadii/AppTone/AppSpacing — nothing reinvented.

## Decisions locked before build (advisor pass)
- **Tone override (documented, not a slip):** audit says "warning-tone hint", task says "StockPill
  warning"; but products `_components.md`/`_directions.md` pin StockPill to **danger** and new-sale-A
  already renders the over-sell line in danger. Ship **danger** here for one-system consistency.
- **Over-sell is advisory, not blocking:** «إضافة للفاتورة» stays blue/enabled; 03c (with
  `primaryTone: warning` + «أضِف برضه») still follows. No warning primary on *this* sheet.
- **Blocking error = empty price only** → `FieldError.required` = «مطلوب» (verified in
  `enum_localization.dart` + ARB). Qty can't be empty (stepper min 1), so no qty error. Empty price →
  total «0 ج.م» (matches code).
- **Numbers (reuse new-sale-A so hosts agree):** validation line = Castrol GTX 20W-50 — 4 لتر,
  sealedQty 0 · looseMl 4000, unit لتر, qty 6, سعر اللتر 260, total 1,560, note «المتاح 4 لتر بس ·
  بعد البيع هيبقى سالب 2 لتر». populated = Mobil Super 5W-30 — 4 لتر (saleMode==both → exercises the
  unit+stepper stacking at 1.3×), unit جركن, سعر الجركن, list 2,100 → agreed 1,900, خصم 200, وفّر 200.
  Sheet product is NOT in the host's lines (would shrink «متاح»).
- **Added `empty` state** (beyond the two required) to render the **P1-3 gating** fix: sheet just
  opened, picker focused, qty + price drawn disabled — otherwise gating is undrawn.
- **Keypad-first** = numeric `keyboardType` + `textInputAction` chain in Flutter; not drawable in HTML,
  noted here only.
- Layout: unit+stepper in a `repeat(auto-fit, minmax(9rem,1fr))` grid (stacks at 1.3×); «متاح» a
  full-width line under it (danger strip in over-sell — a sentence, so not a pill). Sheet max-height +
  scrolling body + pinned footer so 1.3× never clips the frame.
- **Out of scope / problems_left:** edit-mode subtitle (P2-4) and danger-toned «حذف» footer (P2-5) —
  add mode only is drawn.

## Iterations
- **iter 1** — Built all three states + 1× and 1.3× renders; render.mjs exit 0 (no overflow/clip/Cairo
  problems). Sheet reads clean: picker→unit+qty→**متاح beside stepper**→price→hint→total→footer.
  - populated: جركن/لتر seg (saleMode==both), qty 1, quiet «متاح: 8 جراكن · 2.5 لتر سايب», سعر الجركن
    1,900 with struck 2,100 + «رجوع للأساسي» on one line, «خصم 200 على الجركن», «وفّر 200 ج.م», total 1,900.
  - validation: qty 6 over stock → **StockPill danger** «المتاح 4 لتر بس · بعد البيع هيبقى سالب 2 لتر»
    dominant; سعر اللتر empty → red field + «مطلوب»; total 0; primary stays **blue/enabled** (advisory).
  - empty: picker focused, qty + price **disabled** (P1-3 gating visible), primary disabled.
  - 1.3×: unit+stepper grid **stacks to 1-up** as designed. **But** (caught on review, not by exit-0):
    (a) the discount badge was unstyled — `.summary .save` selector didn't reach the `.pricehint` badge,
    so «خصم 200 على الجركن» rendered as big black text, cut at the scroll edge; (b) «متاح»/StockPill sat
    under the **unit segment**, not the stepper (RTL inline-start) — missed P1-2 intent; (c) the live
    **total fell below the fold** at 1.3× (scope wants it always visible). Also: `السعر` and «اختر الصنف»
    were coined strings, and the × close isn't in the real sheet (kit supports `onClose` but the sheet
    passes none).
- **iter 2** — (a) made `.save` a bare class so the discount pill styles everywhere; dropped its inline
  `margin:auto` so it wraps under the struck price. (b) Moved `.avail` + `.stockpill` **inside the الكمية
  field after the stepper** — now attached to the stepper (and full-width when the grid stacks at 1.3×).
  (c) Ported new-sale-A's footer pattern: **SummaryRow total is now pinned in the footer beside
  «إضافة للفاتورة»**, so the scan-anchor total stays visible at 1.3× and the body is shorter. Fixed empty
  price label → «سعر الجركن» (code default `wholePrice`); removed coined «اختر الصنف» (empty focused
  field); removed the invented × close. Re-rendered populated/validation/empty + populated,validation@1.3×:
  all exit-0, total visible, StockPill dominant (full-width at 1.3×, 3-line in its half-column at 1×,
  acceptable — danger is meant to dominate). Stopped at 2.
- **Audit fixes landed:** P1-1/2 (live over-sell StockPill beside stepper), P1-3 (gating, empty state),
  P2-1 (±48 stepper), P2-2 (price `*`), P2-3 (struck+reset one line + styled discount pill).
- **problems_left:** P2-4 (edit-mode subtitle) and P2-5 (danger-toned «حذف») — add-mode only is drawn;
  the live over-sell warning needs a view-level `stockAfter(available, count)` or a new `SaleLineState`
  getter (cubit doesn't compute it today) — flag for the owner; «متاح:» prefix label has no ARB key yet
  (reuses `saleLineAvailable` «متاح: {stock}», fine).

## Variant B

# sales/sale-line-sheet — variant B «نفس الشكل، مظبوط»

## Plan (frontend-design: plan → review-against-brief)

Brand is pinned by the brief (Cairo, blue600/700, light-only, AppTone, AppRadii, AppSpacing).
So "distinctive identity" is spent on **interaction**, not palette/type. Family B = keep the
existing picker→unit→qty→price sheet; close the audit's P1/P2 with the existing kit, additively.

**Tokens** — all from `tokens.md` / template `:root`. No new `--p-*`.
**Type** — Cairo only, TS scale. Sheet title TS.bold18; labels 0.75rem/500; inputs 0.875rem/500;
total amount 1.1875rem bold + «ج.م» ~half SemiBold.

**Layout concept** — `showAppBottomSheet` over a **dimmed /new-sale-B host** (reuse new-sale-B
chrome so the family reads consistent). Sheet = handle → title → body → FormFooter.
```
┌ handle ──────────────────────┐
│ إضافة صنف                      │  title
│ [🔍 الصنف * ............. ×]  │  picker (required *)
│ نوع البيع      الكمية          │  labels
│ [جركن|لتر]   [ − 9 + ]        │  unit segmented | qty stepper
│ ⚠ المتاح 8 جركن بس · بعد البيع │  ← StockPill NEGATIVE, full-width,
│    هيبقى سالب جركن (راجع العدّ) │     beside/under the stepper (P1-1/2)
│ سعر الجركن *   [ 950    ج.م]  │  price (required *, P2-2)
│ السعر الأساسي 980  رجوع للأساسي│  price hint (one line, P2-3)
│ إجمالي الصنف   8,550 ج.م [وفّر]│  summary
├──────────────────────────────┤
│       [ إضافة للفاتورة ]       │  FormFooter primary (blue; add is non-destructive, not warning)
└──────────────────────────────┘
```

**The signature fix** — the «متاح» readout leaves the picker helper slot and sits under the
qty/unit row, where it becomes the **StockPill negative** live as qty drives stock below zero,
reusing `shortageNote`. Stops the post-close 03c surprise (P1-1/2). StockPill = danger (per
products `_components.md`, which overrides the audit's loose "warning" word — shortage is danger,
never amber). The footer primary stays blue: adding an over-sell line is allowed, 03c still confirms.

**States**
- `populated` — product picked, qty 9 vs 8 available → the **live StockPill over-sell warning** is
  the hero of the stock slot; price 950 with a struck 980 + «وفّر 270». Shows: متاح moved beside
  stepper, live warning, price-required *, discount, total. The marquee fix in the main state.
- `validation` — submit pressed with **no product** → picker shows «مطلوب»; qty stepper + price are
  **gated/disabled** (P1-3), price * greyed, stock slot a muted «اختر الصنف الأول». Shows the gating
  + product-required validation.

**Gating** (P1-3): qty/price disabled until a product is picked — shown in `validation`.

## Review against the brief (what I changed vs the generic default)
- No app-generation tells: no ALL-CAPS, no 01/02, no middle-dot decoration (the one «·» is inside
  the real ARB `shortageNote` string, content not chrome), no gradient pills, no emoji.
- Over-sell shown in the *primary* state, not hidden — the redesign's whole point is "the warning
  lives in the sheet now." Paired with a discount so the state reads informational, not alarmist.
- Default would bury متاح under the picker (today's bug) — moved it to the decision point.
- One danger surface only (StockPill); everything else quiet kit. Boldness spent on the stock signal.

## Advisor corrections folded in (before coding)
- Over-stock is **non-blocking** (audit corrects the task): it is not a `validation` error — 03c still
  confirms on save. So the over-sell StockPill lives in `populated`, not `validation`. Decision stage
  should NOT read the over-sell state as "missing from validation".
- Exact ARB (grepped `sale_text.dart` / `product_text.dart`): `shortageNote` =
  «المتاح {available} بس · بعد البيع هيبقى {after}»; `available`=`stockJerrycans(n)` («3 جراكن», 3=few),
  `after`=`stockNegative(stockJerrycans(n))` («سالب جركنين»). Price label = `l10n.wholePrice` «سعر الجركن».
- StockPill holds only the short after-number («سالب جركنين»); the full `shortageNote` sits under it
  as a 0.75rem `--c-danger-ink` caption, so nothing wraps into a blob at 1.3×.
- Product = `Total Quartz 5W-40 — 5 لتر` (NOT in the dimmed host's Mobil/Castrol lines → no contradiction).
  available 3 جراكن, qty 5 → after سالب جركنين. price 1,350 vs list 1,420 → وفّر 350, total 6,750.
- Sheet `max-height: calc(100% - 44px)`, inner body scrolls, FormFooter pinned — survives 1.3× (no `--full`).
- Validation: show only the product «مطلوب»; price field gated so its error is suppressed
  (handoff: `errorText: picked == null ? null : …`). Gated hint «اختار الصنف الأول» = new ARB key (flag).
- ≥48px: stepper ± boxes grown toward 48 (P2-1), picker clear ×, «رجوع للأساسي» hit area.

## Iterations
- **iter 1** — rendered populated + validation (1x + 1.3x). Clean exit, no PROBLEMS. Sheet holds at
  1.3× (max-height + scrolling body, footer pinned). Saw: over-sell StockPill («سالب جركنين» pill +
  full `shortageNote` caption) reads as the hero of the stock slot in populated; validation shows the
  picker «مطلوب» error with qty/price gated. Price hint sits on one line. «وفّر 350» on the total row.
  RTL/digits/«ج.م» correct. No horizontal overflow.
- **iter 2** — one faithfulness fix: `QuantityStepper` renders `[−] value [+]` in forced LTR
  (`quantity_stepper.dart`), so flipped both steppers from `[+] n [−]` to `[−] n [+]`. Re-rendered 1×.
- **iter 3** — review fixes: (a) touch targets — clear × 36→48, «رجوع للأساسي» 44→48, stepper
  buttons 44×40→48×48 (fill the track, covers P2-1); (b) over-sell is now the **single danger
  surface** — dropped the danger-container box/border, kept just the warning glyph + StockPill
  («سالب جركنين», danger-container fill + danger ink) on one row with the full `shortageNote`
  caption under it (matches `_components.md §1`, not a second callout); (c) copy faithfulness —
  gated price label «السعر»→«سعر الجركن» (real default: unit=whole, countsBottles=false). Re-rendered
  1× + 1.3×, both clean, no overflow. Stopped at 3.

## Not drawn / handoff (out of the two required states)
- Healthy (non-over-sell) stock slot = `saleLineAvailable` «متاح: 3 جراكن» as a grey 0.75rem caption
  in the same slot (the `.stock.ok` style is defined for it).
- Edit mode (P2-4/P2-5): `subtitle: product.sizedTitle(l10n)`; «حذف» as a danger-toned text button
  (kept secondary to the filled primary) — not in populated/validation.

## Variant C

# sales/sale-line-sheet — variant C «الشريط» (StockHeroLineSheet)

Family C, money-flow/stock-health first. Sheet over a dimmed new-sale. Light only, RTL.
Skills: frontend-design:frontend-design, design:ux-copy.

## Plan → review against brief

**Thesis for this surface (from `_directions.md` C-row):** StockHeroLineSheet — the stock
readout is the **hero** beside the stepper; qty/price gated to a picked product; a live
over-sell warning replaces the post-close surprise (03c). Boldness is spent only on the
stock-health framing; everything else is quiet kit.

**Reuse (anchor = products):** StockPill (danger container + danger ink; `ok`=plain text,
`negative`=«سالب … · راجع العدّ»; the ONLY danger surface), AppBottomSheet (drag handle +
header), AppAutocompleteField (product picker, search prefix, required `*`), QuantityStepper
(framed, ± grown toward 48 per P2-1), CustomSegmentedControl (unit عبوة/لتر, ≥48), CustomNumericInput
(price, required `*` P2-2, «ج.م» suffix SemiBold ~half), SummaryRow + MoneyText money frame,
FormFooter (add: full-width «إضافة للفاتورة»), StruckPrice. AppRadii / AppTone / AppSpacing.

**Hero (the one bold move):** after a product is picked, a tonal stock-health card leads the
body: «المتاح الآن {n unit}» beside the «الكمية» stepper, then a result line «بعد البيع» →
plain number when positive (quiet), **StockPill negative** when qty drives it under zero, with
the reused `shortageNote` «المتاح {a} بس · بعد البيع هيبقى {after}» right there. This answers
audit P1-1 (no in-sheet over-sell signal), P1-2 («متاح» buried as picker helper), P1-3
(qty/price live before a pick — here they are gated/attached to the hero that only exists once
a product is chosen).

**Tones:** positive بعد البيع = plain text (no pill). Over-sell = danger StockPill + warning-tone
shortage note line (warning container/ink), matching 03c register. No amber on the stock number
(shortage=danger, per products conflict #5 / _components §1).

**States (required, exact keys):**
- `populated` — Castrol GTX 20W-50 — 1 لتر (saleMode both → عبوة/لتر; sizeMl≤1000 → عبوة). متاح
  18 عبوة, qty 3, بعد البيع 15 عبوة (positive, plain). Price 165 (list 180) → struck 180 +
  «رجوع للأساسي» on one line (P2-3); total 495 ج.م, «وفّر 45» badge on the total row. Footer
  «إضافة للفاتورة».
- `validation` — Total Quartz 5W-40 — 5 لتر (جركن/لتر). متاح 4 جركن, qty 6 → بعد البيع **StockPill
  negative** «سالب 2 جركن · راجع العدّ» + shortageNote. Price **empty → required `*` + «مطلوب»**
  (the real submit validation: product+price). Total «—». Demonstrates P1-1 live warning AND
  P2-2 required price together.

**Review vs brief — generic-default check:** no cards-everywhere (one hero tonal surface + plain
fields), one shadow max, no gradient/eyebrow/all-caps/mid-dot-decoration. Hero is a stock-flow
device, justified by the subject (a counter clerk's stock decision), not decoration. Latin grades
(`Castrol GTX 20W-50`) bidi-isolated; Latin digits; «ج.م» after the amount. Back chevron n/a
(sheet). Everything maps to a standard/kit widget. Passes.

## Pre-pick gating (P1-3) — not a drawn state (both states have a product)
Before a product is picked the body shows only the picker field (required `*`); the hero slot
carries a one-line hint «اختَر صنف الأول عشان تشوف المتاح», and the unit segment, the stepper and
the price field are disabled (greyed, non-interactive). They activate the moment a product is
chosen — which is what both drawn states show. Recorded here so the decision stage can grade the fix.

## Copy notes (design:ux-copy)
- Hero legs lift the app's own before/after framing straight from `shortageNote`
  («المتاح … · بعد البيع هيبقى …»): right leg «المتاح», left leg «بعد البيع». Both verbatim from the
  app's own shortage string — not reworded domain terms.
- Over-sell shown once, one tone (danger): the StockPill carries the projected «سالب جركنين» (no
  «راجع العدّ» — that copy is for an already-negative row; here it's only projected), and a single
  danger-ink caption `shortageTitle` «المخزون مش كفاية». No amber, no repeated numbers (the متاح/qty
  are already in the hero).
- Over-sell does NOT block «إضافة للفاتورة» (stays enabled); 03c still confirms on submit. The only
  blocking error drawn is the required, empty price → `fieldRequired` «مطلوب».
- Total with no valid price renders «—» (code shows «0 ج.م»); a deliberate, quieter choice.

## Iterations
- **iter 1** — Built host (dimmed new-sale الأصناف step, family-C stepped flow) + scrim (.4
  on-surface) + the sheet. Rendered populated, validation, and both at 1.3×. Saw: hero متاح→بعد البيع
  flow reads clean; validation hero flips to danger-container with the StockPill + «المخزون مش كفاية»
  and the price-required error; footer stays enabled. 1.3× survives on both (hint row stays one line,
  footer pinned, body scrolls, no clip; render exited clean, no PROBLEMS).
- **iter 2** — Review (design-critique / accessibility-review) caught what the renderer can't: (a) the
  neg hero had two danger surfaces (danger-container card + inverted white pill) and grey500 caps on
  the tint failed AA -> hero now **neutral white** in both states, `.spill` is the real StockPill
  (danger-container fill + danger ink), one triangle (on the caption only). (b) Raw `rgba()` sheet
  shadow dropped (the scrim separates it); `em` «ج.م» sizes -> explicit rem (host 0.6875rem, total
  0.75rem); stray `3px` -> `2px`. (c) «0» placeholder + «—» total moved off grey400 (`--c-outline`,
  ~3.5:1) to `--c-on-surface-variant` (~4.8:1 on white). (d) Hero cap -> «المتاح» (verbatim from
  `shortageNote`). (e) Bidi: split the size out of the isolate — `<bdi>brand grade</bdi> — N لتر`,
  exactly how `sizedTitle` (`productAutoName` «{brandGrade} — {litres} لتر») composes it. Verified the
  total row holds one line at 1.3x via a max-height-none render. Clean — stopped at iter 2.

## Rubric (1-5)
hierarchy & scannability 5 · brand consistency 5 · RTL correctness 5 · accessibility 5 ·
density fit 4 · Flutter implementation cost 4 (hero = a small feature-local widget over the kit
QuantityStepper + StockPill; everything else is reused kit) · perf risk 5.
