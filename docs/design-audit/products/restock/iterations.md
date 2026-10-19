# products/restock — iterations (merged)

## Variant A


Skills: frontend-design:frontend-design (plan → review-against-brief below), design:ux-copy.

## Plan (frontend-design)

Brand/type/palette step is **N/A** — brand is fixed, light-only, kit decided. All
distinctiveness is spent on IA + interaction (per directions). So the "plan" is the IA plan.

- **Container:** a **lean bottom sheet** over the live products-A list (no navigation, no mode
  toggle). Compose stop-sheet-B shell: `AppBottomSheet` (`SheetDragHandle` + `SheetHeader`, 14px
  radius) scrim over the dimmed products-A ledger.
- **Header:** `SheetHeader` title «توريد» + subtitle `product.sizedTitle` (bidi) + the current
  **StockPill** (products-A planned component) pulled to the end — stock health is the one strong
  colour, read before you type.
- **Body (densest):** two/three fields only —
  1. «الكمية المضافة» (sealed, whole; suffix جركن/عبوة via `countsBottles`),
  2. «لتر سايب» (optional; shown only when `saleMode != whole`),
  3. «سعر التوريد» (prefilled current cost seeded-while-untouched; suffix ج.م; helper «ده بيبقى
     آخر سعر للتكلفة» — latest-price tie).
- **Preview:** collapses to **one `FormFooter.caption` line** — «بعد التوريد: {stockLine after} ·
  +{added}» — the signed diff, most compact. No current/after row, no SummaryRow.
- **Footer:** `FormFooter(decorated:false, isLoading)` primary «زوّد المخزون» (full width in a
  sheet). No price-bump path (one cost-entry). Back/close is the drag handle + scrim tap (sheet).
- **Negative base:** a `CalloutPanel(warning)` «المخزون سالب — راجع العدّ بالجرد الأول» with a جرد
  button, prepended above the fields when `isNegative`. Danger stays only on the StockPill.
- **Home «قرب يخلص» shortcut:** Home pushes the products tab with the id in `extra`; the products
  view auto-opens this sheet (named cost prefilled from `Product.cost`). Named in decision.

## Review against brief (did I drift to a default?)

- No palette/type freedom to spend, so no cream/serif/acid tells possible. Good.
- Not a SaaS-card kit: the sheet is the kit's own `AppBottomSheet`; the host is the shipped
  `DividedList` ledger. One shadow level (scrim). No gradients, no eyebrows, no middle-dot meta
  chains as decoration (the `·` in stock lines is the app's real `ProductText` join, not decor).
- Risk check: is a dense sheet the generic answer? The genuine variant axis is sheet vs full
  screen (B/C take full screen). A is the sheet take — fewest taps, no route, no load state —
  which is the family's distinct thesis, not a default. Kept.
- Preview as a single caption line (vs B's current/after StockPill row, C's twin-pill hero) is the
  compact end of the axis — matches "collapses to one FormFooter.caption line". Kept.

## States

editing · validation · inProgress · saved · error. Each = sheet drawn over the dimmed products-A
ledger inside the 390×844 frame.

- **editing:** canonical running-low both-mode product (Shell Helix HX7 10W-40 — 4 لتر, جركن +
  لتر, current جركنين · قرب يخلص). Added 10 جراكن typed, سعر التوريد prefilled 780 → preview
  flips health to ok. Loose field present (both mode).
- **validation:** added total 0 + سعر التوريد blank → red captions («ضيف كمية الأول»,
  «اكتب السعر»), primary disabled. `FieldError.addedRequired` + `required`.
- **inProgress:** `FormFooter(isLoading)`, inputs + primary disabled, single write.
- **saved:** sheet dismissed, snackbar «المخزون اتزوّد» over the list; HX7 row now healthy (rail
  + stock quiet).
- **error:** `CustomSnackBar.showError` over the kept sheet (form intact), from `failure.localized`.

## Iterations

- **iter 1** — built the lean sheet over the products-A ledger (stop-sheet-B shell + new-product-B
  fields + FormFooter caption preview + header StockPill). All 5 states render clean (no PROBLEMS).
  Saw: (a) error snackbar covered the «زوّد المخزون» button; (b) validation cost field
  double-messaged (placeholder «اكتب السعر» + caption «لازم تكتب سعر التوريد»). Changed: raised the
  error snackbar to `bottom:84px` so the primary stays visible under it (form kept); collapsed the
  cost error to one clean caption «اكتب سعر التوريد» with an empty field. 1.3× text-scale on editing
  holds — no overflow; subtitle truncates gracefully with ellipsis; targets stay ≥48px.
- **iter 2** (review pass) — fixed five things: (1) the signed diff rendered «10+» (a leading
  `+` resolves RTL in an Arabic paragraph) → wrapped every `+10` in `<bdi dir="ltr">`, so the sign
  stays on the left (Flutter: through U+200E / `AppFormat.isolate`, like negatives). (2) Rendered the
  negative-base handling as a **6th state** `negativeBase` (kept `editing` as the clean canonical):
  `rail neg` host row + negative StockPill «سالب 2 جركن · راجع العدّ», an amber `CalloutPanel`
  «المخزون سالب» + «افتح الجرد» (≥48px), and a **neutral** preview «بعد التوريد: 8 جراكن» that
  visibly clears «راجع العدّ» — the exact harm the callout warns (audit Q1). (3) `.callout .go`
  40→48px. (4) Removed raw colours (`.spin` rgba, `.snack` shadow) — spinner now `--c-on-primary`
  ring, snackbar needs no shadow. (5) inProgress: kept the primary **filled** with a visible white
  spinner and the label «زوّد المخزون» (one action, one name — the kit's `isLoading` swaps the icon
  slot, not the label). All 6 states + negativeBase@1.3× render clean (exit 0).

## Additive requirement found

`lib/core/widgets/app_bottom_sheet.dart` has **no `ScaffoldMessenger`** (grep = 0). For the error
state's "form kept + snackbar", the sheet needs its own `ScaffoldMessenger`/`Scaffold` wrapper, else
a `CustomSnackBar` paints behind the modal route. Record in the decision as an additive requirement.

## Notes / decisions carried

- **Negative base (audit Q1, A-locked):** when `isNegative`, a `CalloutPanel(warning)` «المخزون
  سالب — راجع العدّ بالجرد الأول» + a جرد button is prepended above the fields (CSS `.callout` in
  place). Canonical editing renders the common non-negative running-low case for clarity; the
  negative variant is the same sheet + the callout. `danger` stays only on the StockPill.
- **Home «قرب يخلص» shortcut:** Home pushes the products tab with the id in `extra`; the products
  view auto-opens this sheet, cost prefilled from `Product.cost` (named cost = latest-price, locked).
- **Additive, named in decision:** `ProductsRepository.restock`; `FieldError.addedRequired`;
  after-`StockPill` compute (no `copyWith`); `AppIcons.package-plus` intended for the save glyph
  (rendered with the available `add`/plus until the codepoint is added).
- **New ARB (Egyptian register, ux-copy):** `restock` «توريد» · `addedSealed` «الكمية المضافة» ·
  `restockCost` «سعر التوريد» (helper «ده بيبقى آخر سعر للتكلفة») · `afterRestock` «بعد التوريد» ·
  `restockConfirm` «زوّد المخزون» · `restockSaved` «المخزون اتزوّد» · `addedRequired` «ضيف كمية
  الأول». Reuse: `looseLitres` «لتر سايب», `stockRecount` «راجع العدّ», `genericError`.

## Variant B


Skills: frontend-design:frontend-design, design:ux-copy.

## Plan → review against brief (frontend-design, palette/type step N/A — brand locked, light-only)

Family B = smallest literal extension of the shipped winners, zero new container pattern. Restock is a
**full-screen `/restock` route** (new-product-B form language), reached from the actions sheet «توريد»
and Home «قرب يخلص» (same route, uniform). Latest-price cost replaces `Product.cost`. No price bump, no
change-with-warning, no history UI.

- **Color/type:** reuse the shipped `--c-*` tokens + Cairo + `TS` scale exactly. No new axis. (N/A per directions.)
- **Layout concept:** AppScaffold (back on the **right**). One read-only header card (sizedTitle + current
  StockPill). One editable `SectionCard` (new-product-B kit): «الكمية المضافة» (+ «لتر سايب» only when
  `saleMode != whole`) + «سعر التوريد». A preview `SectionCard` row «بعد التوريد» with current→after StockPill
  side by side (not SummaryRow — Money-only). Sticky `FormFooter` «زوّد المخزون».
- **Preview mechanic (B axis):** current low/negative StockPill (right) → after StockPill (left, quiet `ok` =
  no pill when healthy), so the health flip is the signal. Uses `stockLine(l10n, afterLevel)`.
- **Distinctiveness spent on:** the current→after twin-pill preview row and the latest-price cost helper.
  Everything else is literally new-product-B, by design (consistency is the deliverable).

### Review vs generic defaults
- No ALL-CAPS eyebrow, no `01/02`, no middle-dot decoration, no gradient pill, no emoji. Header card is one
  tonal surface; one shadow level; chips are outline only. StockPill is the one strong-colour signal.
- Risk of templated SaaS-card sameness is intentional here: family B's thesis is "same shape as the shipped
  form". The preview row keeps it from being a plain clone — it is the one memorable element.

## States (exact keys)
editing · validation · inProgress · saved · error. (Route loading/not-found deferred — not in required set.)
Data: Mobil Super 5W-30 — 4 لتر (saleMode both → loose shown), current 2 جركن · 1.5 لتر سايب (low, حد 3),
cost 820 → restock +10 جركن @ 860 → after 12 جركن (healthy, quiet).

## Iterations

- **iter 1 — build + render (editing, validation, inProgress, saved, error) + 1.3× scale test.**
  Saw: all five states render, no PROBLEMS. Back chevron (e06f) on the **right**/start in RTL + title «توريد»
  (AppScaffold). Header card: `sizedTitle` (bdi) + current low StockPill «2 جركن · 1.5 لتر سايب · قرب يخلص».
  Form card «الكمية اللي جت»: الكمية المضافة (جركن, whole) + optional لتر سايب (saleMode both) + سعر التوريد
  (prefilled 860, helper «ده بيبقى آخر سعر للتكلفة» = latest-price tie). Preview card «بعد التوريد»: current red
  pill → after quiet `ok` pill (health flips 2→12 جركن). validation: addedRequired «زوّد كمية أول» + سعر
  التوريد «مطلوب», preview after stays low. inProgress: FormFooter spinner «بيتسجّل…» disabled. saved: popped
  to products-A list (Mobil now healthy 12 جركن) + green snackbar «المخزون اتزوّد» over the bottom nav. error:
  form kept + red snackbar «حصلت مشكلة، حاول تاني» (`genericError`). **1.3× test:** layout survives — header pill
  and twin preview pills fit one line, no overflow/clip, footer intact. No fixes needed; shipped iter 1.

- **iter 2 — fixes after review-against-brief + advisor.** Corrected five things, re-rendered 7 states + 1.3×:
  1. **1.3× overflow (blocking).** iter-1's `nowrap` StockPill clipped «قرب يخلص»/«لتر سايب» at the card edge
     (worse once plurals lengthened). Fixed structurally: `.pill{flex-wrap:wrap;max-width:100%}`, `.n` stays
     nowrap, `.w` wraps. Re-checked `variant-b--validation--ts1.3.png` — pills wrap to two lines, nothing clipped.
  2. **Real ARB plurals.** `stockJerrycans`: 2→«جركنين» (header + preview, every state), 3→«3 جراكن» (Shell row);
     11+ stays «{n} جركن» (12, 18 unchanged). Current pill text matched to `stockLine` «جركنين · 1.5 لتر سايب»;
     the field suffix «جركن» stays (unit label).
  3. **No price bump (family B).** `saved` Mobil row had drifted to 980·265 (implicit price edit); restored the
     products-A/new-product-B baseline 950·260 — only stock + cost change on توريد.
  4. **Added `loading` + `notFound`** — the visible cost of B's `/restock` + `getById` choice (adaptation line +
     audit route variant). loading = app bar + kit spinner (no skeleton, conflict #7). notFound = `CustomErrorView`
     shell «المنتج ده مش موجود» + «رجوع للمنتجات».
  5. **Cheap checks:** dropped the header thumbnail tile (products-A has no thumbnail, conflict #1 — zero new
     pattern); removed SectionHeader icons (real `section_header.dart` has no icon param); `isLoading` footer is
     spinner-only (real `custom_elevated_button.dart` swaps child for a `CircularProgressIndicator`), dropped the
     «بيتسجّل…» label; spinner ring colour now `color-mix(var(--c-on-primary) …)` (no raw rgba on fills).
  Shipped iter 2. 1.3× survives; no PROBLEMS from `render.mjs`.

Route loading/not-found are now **in** the file (7 sections). Required set (editing/validation/inProgress/saved/error)
is complete; the two extras cover B's route choice for the decision pass.

## New ARB copy (Egyptian register, from design:ux-copy — quote existing keys so terms stay consistent)
- `restock` «توريد» · `restockConfirm` «زوّد المخزون» (FormFooter primary) · `restockSaved` «المخزون اتزوّد» (success snackbar)
- `addedSealed` «الكمية المضافة» (unit جركن/عبوة via `countsBottles`) · `restockArrived` «الكمية اللي جت» (SectionHeader)
- `restockCostField` «سعر التوريد» + helper `restockCostHelper` «ده بيبقى آخر سعر للتكلفة» (ties to `cost` = latest price)
- `afterRestock` «بعد التوريد» (SectionHeader) · preview keys `stockNow` «دلوقتي» / «المخزون دلوقتي», `stockAfter` «هيبقى»
- `FieldError.addedRequired` → «زوّد كمية أول» (total added > 0)
- `restockNotFound` «المنتج ده مش موجود» + `restockNotFoundHint` «يمكن يكون اتشال. ارجع للمنتجات وجرّب تاني.» + «رجوع للمنتجات»
- **reuse:** `looseLitres` «لتر سايب», `stockRecount` «راجع العدّ», `fieldRequired` «مطلوب», `genericError`
  «حصلت مشكلة، حاول تاني» (error snackbar = `failure.localized`), `newProduct` «منتج جديد», plurals `stockJerrycans`/`stockBottles`.

## Variant C


## Plan → review-against-brief (frontend-design, before coding)

Brand/type/colour are LOCKED (blue600, Cairo, light-only, Lucide). frontend-design's palette+type
step is N/A — all distinctiveness is spent on **information architecture and interaction**, per the
group directions. So the "plan" is the IA/interaction concept, reviewed against the brief.

### Concept
One **two-mode full-screen** surface (`AppScaffold`, back on the right) opened in **زيادة** (restock).
A `CustomSegmentedControl` at the top flips زيادة ↔ عدّ; the owner can switch without leaving. This
is the bold axis vs families A/B (two separate surfaces). It also dissolves restock open-Q #1: a
negative base lands in زيادة with a `CalloutPanel` offering a one-tap switch to عدّ — never silently
clears «راجع العدّ».

### Hero = the twin StockPill preview
The memorable element (frontend-design "spend boldness in one place"): two large products-A StockPills
— **current → after** — with an arrow between, size-aware, flipping tone (ok/low/negative) live as the
owner types. Everything else (inputs, price group) stays quiet. No `SummaryRow` (it's Money-only).

### زيادة mode fields
- `الكمية المضافة` (CustomNumericInput, whole, suffix جركن/عبوة via countsBottles)
- optional `لتر سايب` (only when saleMode ≠ whole)
- `سعر التوريد` (CustomNumericInput, suffix ج.م; prefills current cost, seeded-while-untouched;
  helper «ده بيبقى آخر سعر للتكلفة» — latest-price costing, LOCKED)
- optional collapsed `تحديث الأسعار؟` group — **the only family that bumps wholePrice/literPrice**
  (directions C). Collapsed by default; expand reveals سعر الجركن/العبوة + سعر اللتر with «كان {old}»
  helper. Carried as owner Q.

### Review against the brief — generic-default check
- No AI tells: no ALL-CAPS eyebrows, no 01/02 numbering, no gradient pills, no middle-dot decoration,
  no emoji. The twin-pill hero is subject-specific (stock health), not a "big number + gradient" default.
- Rule 10 lifted by addendum §1 (these flows ARE the task). Composes shipped winners (products-A
  StockPill, new-product-B SectionCard/FormFooter, stop-sheet-B AppBottomSheet) — reads as same app.
- Colours only via --c-*; danger only on StockPill; ج.م frame; Latin digits; RTL + bdi; ≥48px targets.
- Flutter-implementable: AppScaffold + SegmentedControl + SectionCard + CustomNumericInput +
  CalloutPanel + FormFooter + an ExpansionTile-style group + AppBottomSheet (change-with-warning, not
  needed on restock). All map to standard widgets / the kit.
- Realistic data from the real Product model: Shell Helix HX7 10W-40 — 4 لتر, negative Castrol, etc.

Revised? The one thing I almost defaulted to: a plain "current: X / after: Y" text row (that's the
B family's preview). Changed to the twin-pill hero with a live-flipping arrow, which is C's whole
thesis and the distinctive take. Kept.

## ARB copy (design:ux-copy) — new keys, Egyptian register
- `restock` «توريد» · `restockTitle` «توريد مخزون»
- `adjustMode` segment: `adjustModeAdd` «زيادة» / `adjustModeCount` «عدّ»
- `addedSealed` «الكمية المضافة» (unit جركن/عبوة via countsBottles) · reuse `looseLitres` «لتر سايب»
- `restockCost` «سعر التوريد» · helper `restockCostHelper` «ده بيبقى آخر سعر للتكلفة»
- `afterRestock` «بعد التوريد» · current label `currentStock` «المخزون دلوقتي»
- price group: `updatePrices` «تحديث الأسعار؟» · `priceWasHint` «كان {old}»
- `restockConfirm` «زوّد المخزون» · `restockSaved` «المخزون اتزوّد»
- negative callout: title «المخزون سالب» body «الرقم ده غلط؟ افتح العدّ وظبّطه بدل ما تزوّد عليه.»
  action «روح للعدّ» (switch to عدّ mode)
- `FieldError.addedRequired` «زوّد كمية الأول» · `FieldError.negativeCount` (عدّ only, unused on restock)
- reuse: `cost` «التكلفة», `cancel` «إلغاء», `stockRecount` «راجع العدّ»

## Build decisions / traps handled (pre-build)
- States = `editing, negative, validation, inProgress, saved, error` (negative is the 6th, carries the callout).
- StockPill hero: `ok` = quiet (plain, faint outline-variant border, NO green/amber); `low`/`neg` = danger
  container + danger ink. Same footprint both sides. Additive **large size flag** on StockPill (not a new widget).
- Plurals from ARB: 2 = «جركنين», 3–10 = «N جراكن», 11+ = «N جركن». low = `sealedQty ≤ minSealed`.
- No arrow glyph in icons.md → join pills with **chevron-left `&#xe06e;`** (current right → after left).
  Pill hero = the full count phrase; loose/«راجع العدّ» remainder goes in a caption under each pill.
- **Honest negative:** adding جراكن does NOT clear a loose negative. Castrol 0/−2000 + 6 → «6 جراكن · سالب 2 لتر
  · راجع العدّ», after pill STAYS neg (danger). Demonstrates "never silently clears".
- CalloutPanel tone = **warning** (danger only on StockPill). Back button **first in DOM** → right (`&#xe06f;`).
- App-bar title «توريد» + subtitle = sizedTitle (bidi); the action's name carries through the flow, follows the mode.
- «تحديث الأسعار؟» = ExpansionTile pattern (no kit widget); expanded in editing (سعر الجركن 820→860, «كان 820 ج.م»),
  collapsed elsewhere. size-aware label; سعر اللتر only when saleMode ≠ whole (editing uses Shell = whole → hidden).
- CSS: host list in `saved` scoped under `.host` prefix to avoid collision with form classes.
- Render editing with `--full` (form > 844px); 1.3× on editing for the scale test.

## Iterations log
- **iter 1** — built 7 sections (editing, negative, validation, inProgress, saved, error, loading).
  Rendered all states (light), editing `--full`, and editing+negative at 1.3×. Render exit 0, no
  PROBLEMS. Saw: twin-StockPill hero reads clearly (2 جركن red-low → chevron → 8 جراكن quiet-ok);
  negative state's callout correctly keeps both pills negative with «راجع العدّ» (honest no-clear);
  validation reds; inProgress spinner + disabled segment; saved = products-A list with the Shell row
  now «8 جراكن» green + «جركن 860», green snackbar; error keeps form + red snackbar; loading spinner.
  Full form fits under 844px incl. the expanded «تحديث الأسعار؟» group. 1.3× survives — twin pills
  wrap (flex:1/min-width:0), no overflow or clipping anywhere. Fix applied: callout action button
  44→48px (touch-target rule). Re-render clean.
- **iter 2** — fixed judge-catchable issues against the real ARB + products-A host: (1) 2 renders as the
  dual «جركنين» in the pill (no digit → the word is the hero), matching products-A — not «2 جركن»; (2)
  لتر سايب helper «للبيع بالتقسيط» (installments, wrong meaning) → «للبيع باللتر»; (3) Castrol سعر التوريد
  780 was its selling price → 640 (real margin); (4) enabled the footer in validation + negative (errors
  surface on submit, as new-product-B does), disabled only in inProgress; (5) dropped the invented green
  `.fresh` stock in saved (success colour is the snackbar's job); (6) «تحديث الأسعار؟» now persists in
  inProgress + error (collapsed, «معدّل») so the states read as one session that bumped 820→860→saved 860;
  (7) snackbar now matches `custom_snackbar.dart` — `colors.solid` fill, button radius, trailing close ✕,
  no made-up shadow — and sits **above** the footer (error) / nav (saved) so it never hides the primary
  action. Cleanup: removed the two raw `rgba()` literals (spinner track → `--c-primary-050`; dropped the
  snackbar shadow) and the duplicate «بعد التوريد» preview caption. Re-render clean, exit 0.
  (Preview arrow = `AppIcons.forward` in Flutter — mirrors in RTL; HTML uses chevron-left.)

## Rubric self-score (1–5) — after iter 2
hierarchy 5 · brand 5 · RTL 5 · a11y 4 (dense twin-pill + form; AA met, targets ≥48) · density 4 (hero
trades a little density for the live preview — the thesis) · flutter-cost 4 (getById + adjustStock add|set,
StockPill `large` preset, the price-bump group; all additive, all named) · perf 5. The twin-pill hero is
the one bold element; everything else stays quiet.

## Carried gaps / owner questions
1. **Vocabulary split:** the mode segment says «زيادة/عدّ» while the actions sheet routes say
   «توريد/جرد». Intentional (verb vs noun), but confirm the two pairs read as the same action.
2. **Price bump on توريد** (this family only): keep the optional «تحديث الأسعار؟» group here, or keep
   all price edits on تعديل? If kept, `productActionRestockHint` should mention it.
3. **StockPill `large` preset:** additive — `ok` here shows a quiet outlined pill (not "no pill") so
   the twin preview keeps a matching footprint current↔after. Confirm that preset.
4. **Honest negative after-state:** توريد never clears a loose-litre negative; the callout promotes
   عدّ. Confirm this over silently zeroing «راجع العدّ».
</content>
</invoke>
