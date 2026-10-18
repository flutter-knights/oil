# Iterations — products/new-product

## Variant A

# iter-a — products/new-product · Family A «دفتر الجرد» (Counter Ledger)

## Plan (frontend-design: plan → review-against-brief)

Brand is **fixed** (blue600, Cairo, Lucide, light-only, Latin digits, ج.م suffix). So the
distinctive axis is **information architecture + density**, not palette/type. Family A thesis:
the add-product form is a *card-less ruled ledger entry*, not two floating SectionCards — the
whole product fits one thumb-scroll, groups split by labeled hairline rules, 3-up numerics that
collapse to 2-up at scale, sticky «حفظ المنتج» footer, numeric keypads top-to-bottom.

- **Color (from tokens, not invented):** page/ledger surface white `--c-card`; grey page
  `--c-surface` only as the device gutter behind app bar + footer edges; field border
  `--c-outline`; group-rule + dividers `--c-outline-variant`; required `*` + errors
  `--c-danger-ink`; segmented selected `--c-primary`; callout warning tones.
- **Type (Cairo only):** group label semi ~0.8125rem grey500; field label semi 0.8125rem
  grey500; value 0.9375rem grey950; helper/error regular 0.75rem.
- **Layout:** one scroll, three labeled hairline groups — الأساسيات / البيع والسعر / المخزون.
  Name full-width + persistent auto-name helper line. 3-up grids via
  `repeat(auto-fit, minmax(7rem,1fr))` → 3-up at 1× collapse to 2-up at 1.3× automatically;
  inputs share a min-height so bottoms don't go ragged on long errors.
- **Principles:** stock/price entry reads like filling a ledger row; density beats whitespace;
  one tap to save; zero decorative chrome.

### review-against-brief (what I changed vs the generic default)
- Generic default = two rounded SaaS cards (the current app). Family A drops the cards for a
  single ruled surface → distinct, denser, faster. Kept.
- No ALL-CAPS eyebrows, no `01/02` numbering, no middle-dot meta chains, no gradients. Group
  labels are plain Arabic nouns with a hairline, which encode real structure (identity vs
  price vs stock) — not decoration.
- Boldness spent in one place: the ruled card-less density. Everything else stays quiet (kit
  fields, kit segmented, kit footer).

### Fixes folded in (audit P1/P2 + baseline)
- **P1 copy mismatch:** labels + saleMode whole segment are **size-aware** (`sizeMl<=1000` →
  عبوة, else جركن). At the 4-لتر sample → «جركن بس / سعر الجركن / جراكن مقفولة» (correct);
  flips to «عبوة / سعر العبوة / عبوات مقفولة» at ≤1L. FLAGGED in return.
- **P2-2:** «افتراضي من الإعدادات» helper under حد النقص while untouched.
- **P2-3:** auto-name preview is a persistent helper line «الاسم التلقائي: …», not the hint.
- **P2-4:** 3-up → 2-up at scale + shared field min-height.
- ج.م suffix on cost/price fields (half-size), لتر suffix on size.

## States: editing · validation · match-callout (4-لتر Mobil sample, saleMode=both)

## Proposed ARB keys (new copy drawn here — not yet in app_ar.arb)
- `saleModeWholeBottle` = «عبوة بس» (size-aware whole segment when sizeMl<=1000)
- `wholePriceBottle` = «سعر العبوة» (size-aware wholePrice label)
- `sealedQtyBottles` = «عبوات مقفولة» (size-aware sealedQty label)
- `saleModeBothBadgeBottle` = «عبوة + لتر» (not shown here; pairs with the fix)
- `autoNamePersistent` = «الاسم التلقائي: {name}» (helper form of autoNameHint)
- `minSealedDefaultHint` = «افتراضي من الإعدادات» (helper while minSealed untouched)
- `nameAutoPlaceholder` = «سيبه فاضي للاسم التلقائي» (name field placeholder)
- group labels: «الأساسيات» / «البيع والسعر» / «المخزون»

## Iterations
- **iter 1** — built the card-less ruled form: white ledger scroll, 3 labeled hairline groups,
  3-up numeric grids via `repeat(auto-fit, minmax(6.75rem,1fr))`, sticky footer. Rendered
  editing/validation/match-callout + 1.3× + full. render.mjs reported **no problems** (no
  overflow/clip, Cairo loaded). Sheet review: 3-up collapses cleanly to 2-up at 1.3×; grids use
  `align-items:start` so the long `tooLarge` error wraps under حد النقص while sibling boxes stay
  top-aligned (P2-4 solved); size-aware عبوة wording correct in the 1-لتر match state.
- **iter 2** — one targeted fix: the empty required سعر اللتر box showed «—» (read as a value) →
  made it a true empty field (ج.م pinned end, red border, «مطلوب» below). Re-rendered validation:
  clean.
- **iter 3** — correctness pass. `grep tooLarge\|aboveRemaining lib/features/products/` = empty:
  screen 05 only emits `FieldError.required` («مطلوب») and `invalidNumber` («رقم مش صحيح»); the
  audit's «لازم يكون أقل من الإجمالي» (tooLarge) is a **sales** string, not reachable here. Rebuilt
  validation from reachable errors only: سعر اللتر «مطلوب» + جراكن مقفولة «مطلوب»; حد النقص back to
  the untouched default 3 with its «افتراضي من الإعدادات» helper. Deleted the unused `.spin` rule
  (raw rgba). Final renders: `--full` on match-callout (the long state — callout pushes المخزون
  below the fold) + a three-state run to refresh the sheet.

**P2-4 correction:** on 05 the real risk under 1.3× is a label like «جراكن مقفولة» wrapping in a
~110px column, not a 3-line error (no long error is reachable). The 3-up→2-up auto-collapse gives
each field full width at scale, so labels and the short reachable errors never crush the row.

## Flutter mapping notes
- Card-less groups = `SectionHeader` + hairline `Divider` replacing `SectionCard` in the scroll;
  body wrapped in a white `ColoredBox` so grey500 labels keep 4.77:1 (not grey-on-grey).
- 3-up→2-up: pick column count from `MediaQuery.textScalerOf(context).scale(1) >= ~1.3` or a
  `LayoutBuilder` width check; fields share a `BoxConstraints(minHeight:)`.
- inProgress = `FormFooter(isLoading: true)` (spinner) — a status, not a rendered state here.
- Counter speed (this surface's adaptation): `textInputAction: next` on every field top-to-bottom,
  `done` on the last (حد النقص) which submits; `CustomNumericInput` fields raise the number keypad.
- P2-5 (silent open: start() swallows settings/brands load failures) — no open-error frame exists
  to design; noted as a gap, matching the audit.

## Variant B

# iter-b — products/new-product · Family B «نفس الشكل، مظبوط»

## Plan → review-against-brief (frontend-design)

Brand/type/colour are fixed by `tokens.md` (Cairo, blue600/700, light-only). So this is not a
palette/type exercise — the whole budget goes to IA fidelity + closing the audit. The
"distinctive choice" here is *restraint*: keep every structure exactly where today's app puts it
and spend effort only on the P1/P2 corrections, so the owner ships with zero behavioural surprise.

**Layout (keep the shape):** AppScaffold back app-bar (title right, outlined chevron-right button
left) · root flow, no bottom nav · scroll body, two `SectionCard`s (identity + stock) · sticky
`FormFooter` «حفظ المنتج». Warning `CalloutPanel` sits above the cards when a match exists.

**Review against brief / generic-default check:**
- No eyebrows, no 01/02, no middle-dot decoration, no gradients — the kit forbids them anyway. ✓
- Two-card form is the *existing* IA, not an imposed SaaS-card kit — correct for family B. ✓
- One shadow level (Card default), tonal surfaces on grey page. ✓

## Fixes mapped (audit P1/P2 → component)
| audit | fix | component |
|---|---|---|
| P1-1 copy mismatch (جركن hardcoded) | size-aware labels: ≤1000ml → عبوة wording on سعر العبوة / عبوات مقفولة / «عبوة بس» segment + badge | SizeAwareLabels (`CustomTextInput`/`FieldLabel`) |
| P2-2 minSealed default | helper «افتراضي من الإعدادات» while untouched | DefaultHelper (`CustomTextInput.helper`) |
| P2-3 auto-name in placeholder | persistent helper line «الاسم التلقائي: …» under name | helper line |
| P2-4 3-up buckles at 1.3×/long error | shared min-height: reserved 2-line label area + reserved caption/error slot so bottoms never go ragged | NumericGrid |
| P2-6 priceBottle wording | entry + display wording align per size (عبوة) | SizeAwareLabels |

## States
- **editing** — 4-لتر Mobil Super 5W-30, saleMode=both (جركن wording, correct at >1L); auto-name
  helper + DefaultHelper visible; no callout. The clean populated case.
- **validation** — 1-لتر Castrol GTX 20W-50, saleMode=both → **عبوة** wording (demonstrates the
  size-aware fix); brand empty «مطلوب» + لتر سايب «لازم يكون أقل من الإجمالي» (short + long error
  → proves shared min-height keeps the row aligned).
- **match-callout** — editing (4-لتر Mobil) with the warning `CalloutPanel` on top:
  «في منتج موقوف بنفس البيانات» + «تفعيل المنتج» / «لا، منتج جديد».

## FLAG to carry up
Copy mismatch is real: ARB hardcodes جركن (`saleModeWhole` «جركن بس», `wholePrice` «سعر الجركن»,
`sealedQty` «جراكن مقفولة») while 04's list switches عبوة/جركن by `countsBottles` (sizeMl≤1000).
Variant shows the resolved behaviour; the real fix is three ARB/label changes + `saleModeBadge`.

## Correction after gating reads
The form's `_validate` only emits `FieldError.required` («مطلوب») and `invalidNumber` («رقم مش
صحيح»); it never emits `tooLarge`/`aboveRemaining`. So the audit's P2-4 "long error «لازم يكون أقل
من الإجمالي»" is **not reachable** on this screen (that string is the deferred-sale payment error).
Validation state uses honest `required` errors; the ragged-bottom fix (shared min-height) stands on
its own — it's driven by label wrapping + any one-field caption, not that specific string.

State recast (per advisor): editing = 4L Mobil both (جركن, correct); validation = 4L both with
required errors (3-up stays 3-up, tests ragged bottoms); match-callout = 1L Castrol whole → عبوة
wording + 2-up stock. Every fix stays visible on believable products (no loose oil from a 1L bottle).

## New ARB keys the real fix needs (not reuse)
`saleModeWholeBottle` «عبوة بس» · `wholePriceBottle` «سعر العبوة» · `sealedQtyBottle` «عبوات مقفولة»
· `saleModeBothBadgeBottle` «عبوة + لتر» · `minSealedDefaultHelper` «افتراضي من الإعدادات». The
auto-name helper reuses the existing `autoNameHint` «تلقائي: {name}» / `autoNameEmpty` (moved from
hint to a persistent helper line — no new key).

## Kit gap
`CustomTextInput` exposes no `errorMaxLines`/`helperMaxLines`, and `inputDecorationTheme` sets
neither → Flutter defaults to 1 line + ellipsis. In a ~103px 3-up column, «افتراضي من الإعدادات» and
«الاسم التلقائي…» clip. The shared-min-height fix needs `helperMaxLines:2`/`errorMaxLines:2` added
(theme or widget). HTML reserves 2-line slots to mirror the intended behaviour.

## Iterations
- **iter 1** — rendered editing/validation/match-callout (1×) + editing/validation (1.3×). Clean
  exit, no overflow. Saw: all three states faithful to today's two-card shape; size-aware عبوة
  wording reads correctly on the 1L Castrol; required errors + default/auto-name helpers present;
  3-up bottoms stay aligned at 1× and 1.3× (reserved label/caption slots work); back chevron points
  right; «ج.م» not needed on this screen (entry prices are bare pound inputs, matching the real
  `CustomNumericInput` — no MoneyText here).
- **iter 2** — full-height renders (1× + 1.3×) exposed what the 844px crop hid, and fixed:
  1. **«ج.م» added** to cost/whole/litre-price inputs via `currencySymbol` in the field's `suffix`
     slot (same slot «لتر» uses on size) — number right, «ج.م» at the trailing edge, matching how a
     forced-LTR `CustomNumericInput`'s suffixIcon resolves under RTL. Satisfies the currency hard rule
     without changing the shape; counts (sealed/loose/minSealed) stay bare, loose keeps «لتر».
  2. **Inputs forced single-line** (`overflow:hidden` + ellipsis on the value) — a Flutter
     `TextField(maxLines:1)` never wraps; at 1.3× «Mobil Super» now ellipsizes instead of becoming
     taller than its row-mates (that wrap was itself re-creating P2-4).
  3. **Removed** an unused `.spin` rule that held raw `#fff`/`rgba(...)` — no raw colour outside
     `:root` now.
  4. **Labels bottom-aligned** on their inputs (`align-items:flex-end`); identity grid reserves one
     caption line (only «مطلوب» can show there), stock grids reserve two (wrapping label + wrapping
     helper) — tighter at 1×, still aligned at 1.3×.
  Full-height sheets confirm «عبوات مقفولة»/«سعر العبوة» (P1 عبوة fix) and the wrapping stock row +
  default helper at 1.3× — both were below the fold in iter 1. No defects left; stopping at 2.

## Flutter mapping notes (for the decision stage)
- **Shared min-height** has no 1:1 CSS→Flutter mirror. Implement each numeric row as
  `IntrinsicHeight` + `Row(crossAxisAlignment: stretch)`, each field a `Column` with the
  `FieldLabel` pushed to the bottom (`Spacer`/`Align` bottom) and a reserved caption via
  `helperMaxLines:2` + `errorMaxLines:2` on the `InputDecoration`. The reserved-`em` height here is
  the one place a non-text size tracks text scale, by design.
- **inProgress spinner** = `FormFooter.isLoading` (already wired, `CircularProgressIndicator` in the
  xl button). Not drawn because `inProgress` isn't a required state; the three states render the
  idle «حفظ المنتج».
- **«ج.م» on entry** = pass `suffix: l10n.currencySymbol` to the three money `CustomNumericInput`s.
</content>
</invoke>

## Variant C

# iter-c — products/new-product · Family C «الرف» (SteppedForm)

## Plan → review-against-brief (frontend-design)

**Subject.** Counter-side product entry for an Egyptian oil shop; one owner, RTL Arabic, light-only,
fixed brand (royal blue, Cairo, Lucide). Operate mode: speed + scannability.

**Family-C thesis for this surface.** The dense 3-up numeric grid never appears at full width. Split
the form into a short **stepped flow** of three focused chunks so numerics stay ≤ 2-up, and keep a
**live auto-name header** so the shopkeeper always sees the product being built.

- Steps: `1 أساسيات` → `2 طريقة البيع والأسعار` → `3 المخزون`.
- Progress header: «الخطوة 2 من 3» + current step title + a thin `LinearProgressIndicator`
  (true sequence → numbered steps are legitimate, not a design-generation tell).
- Footer pages: step 1/2 primary «التالي»; step 3 primary «حفظ المنتج» (+ `inProgress` spinner);
  steps 2/3 carry a ghost «السابق».

**Token/type plan (fixed brand — no freedom to spend).** Colour only via `--c-*`. Cairo only.
Boldness spent on ONE thing: the stepped clarity + the persistent auto-name strip. Everything else
quiet — SectionCard on grey page, one shadow, tonal surfaces.

**Review vs. generic default:** a plain scrolling 2-card form would be the default. The stepper is a
deliberate, brief-driven choice (kills the 3-up buckle structurally). Numbered steps are kept *only*
because the content is a genuine sequence (the skill's own exception). No ALL-CAPS, no dot-chains, no
gradient pills.

## Audit fixes carried (P1/P2)
- **P1-1 / FLAG** size-aware جركن↔عبوة on `countsBottles` (≤1L): editing (4 لتر) → «سعر الجركن /
  جراكن مقفولة»; validation uses a 1-لتر product → «سعر العبوة / عبوات مقفولة», proving both paths.
- **P2-2** «افتراضي من الإعدادات» helper + «افتراضي» chip on حد النقص while untouched.
- **P2-3** auto-name out of the placeholder → persistent header «الاسم التلقائي: …», live.
- **P2-4** 3-up grid gone — stepped chunks are ≤ 2-up by construction; long error
  «لازم يكون أقل من الإجمالي» shown in validation without buckling.

## Kit / cubit facts (read before coding)
- `FormFooter` HAS a secondary slot (`onSecondary`/`secondaryLabel`) → «السابق» is NOT a kit gap.
- `CustomTextInput` + `CustomNumericInput` both take `helper` and `suffix` → auto-name helper, «ج.م»
  suffix, «افتراضي من الإعدادات» helper all drop in.
- `_validate()` emits only `FieldError.required` («مطلوب») and `invalidNumber` («رقم مش صحيح»).
  `tooLarge`/`aboveRemaining` are **unreachable** on new-product → the audit's «لازم يكون أقل من
  الإجمالي» hypothetical is NOT real here. Validation uses the real errors. The 3-up buckle (P2-4) is
  fixed structurally by the ≤2-up stepped layout, not by rendering an unreachable error.
- Money fields enter whole pounds → «ج.م» suffix on cost/wholePrice/literPrice.

## Size-aware label table (FLAG fix — P1-1; drawn where it fits, tabled everywhere)
`countsBottles = sizeMl ≤ 1000` → عبوة; else جركن.
| field | ≤ 1 لتر (عبوة) | > 1 لتر (جركن) | ARB reuse |
|---|---|---|---|
| saleMode whole segment | عبوة بس | جركن بس | needs new «عبوة بس» |
| whole price label | سعر العبوة | سعر الجركن | needs new «سعر العبوة» |
| sealed qty label | عبوات مقفولة | جراكن مقفولة | needs new «عبوات مقفولة» |
| saleMode both badge | عبوة + لتر | جركن + لتر | needs new «عبوة + لتر» |
Drawn: editing (4 لتر → جركن side), validation (1 لتر → عبوة side) → both paths visible.

## State → step mapping (3 required states; two coherent realistic products prove both wordings)
- `editing` → Step 2 · **Mobil Super 5W-30 — 4 لتر**, saleMode = الاتنين (both): التكلفة full-width,
  then سعر الجركن + سعر اللتر 2-up (+ «ج.م» suffix). Persistent auto-name strip on top. (both case ✓)
- `validation` → Step 3 · **Castrol GTX 20W-50 — 1 لتر**, saleMode = عبوة بس: عبوات مقفولة (error
  «مطلوب») + حد النقص (3, «افتراضي» chip + helper). loose hidden (whole-only, realistic). 2-up ✓.
- `match-callout` → Step 1 · entering the 4-لتر Mobil: name (optional) + live helper «الاسم التلقائي:
  …», brand autocomplete (required), grade LTR (required), size (لتر). Warning CalloutPanel on top —
  the stepper's real win: the duplicate is caught before any price is typed.

## New ARB (decision stage) 
«التالي», «السابق», «الخطوة {n} من 3», step titles (أساسيات / طريقة البيع والأسعار / المخزون),
«سعر العبوة», «عبوات مقفولة», «عبوة بس», «عبوة + لتر», «افتراضي من الإعدادات», «الاسم التلقائي: {name}».
Cubit change: per-step validation on «التالي» (today `submit()` validates all at once).

## Iterations
- **iter 1** — built CSS + 3 states (editing/validation/match-callout), rendered. Saw the step-2
  2-up price grid overflow left (سعر اللتر cell clipped at the device edge): flex/grid children had
  intrinsic input min-width. Fixed with `min-width:0` on `.field` and `.ctrl`.
- **iter 2** — re-rendered + 1.3× on editing & validation. Grid now fits (التكلفة full-width; سعر
  الجركن + سعر اللتر 2-up). At 1.3× both steps survive: no overflow, «مطلوب» wraps under its box,
  labels «عبوات مقفولة»/«طريقة البيع والأسعار» don't buckle.
- **iter 3** — rule + state-validity pass. Removed dead CSS that broke hard rules (`.spinner` raw
  `#fff`/`rgba`, `.money` `em` sizing — no state used them; the save spinner is `FormFooter.isLoading`,
  unchanged). Killed the duplicate step heading (deleted the three `card-head` blocks; the step bar is
  now the sole heading, title leading / «الخطوة n من 3» trailing). match-callout was unreachable —
  `_withMatch` folds the full brand, so «Mob» never matches a stopped «Mobil»; set the field to the
  full «Mobil» and closed the popover, which also freed the grade/size row from behind the footer (no
  `--full` needed). Dropped the «افتراضي» chip (kept the helper «افتراضي من الإعدادات»), removed the
  grey `0` placeholder on the empty sealed field, and unified the product name to «Mobil 5W-30» across
  editing/match-callout. Re-rendered 3 states + 1.3×, clean. Shipped.

## FLAG (copy mismatch — carried to decision)
Today the form hardcodes jerrycan wording at every size (saleModeWhole «جركن بس», wholePrice «سعر
الجركن», sealedQty «جراكن مقفولة», saleModeBothBadge «جركن + لتر») while 04's list switches
bottle↔jerrycan by `countsBottles` (sizeMl ≤ 1000). Variant C fixes it: editing (4 لتر) shows the
جركن side, validation (1 لتر) shows the عبوة side («عبوات مقفولة», and «سعر العبوة» per the table
above). Needs the new ARB keys listed and a size-driven label selector in `new_product_view.dart`.
