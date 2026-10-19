# products/edit-product — iterations (merged)

## Variant A

# iter-a — products/edit-product · Family A «على البنك» (dense / power-user)

## frontend-design plan → review-against-brief (brand/type step = N/A, locked)

Per `_directions.md`: brand is fixed, light-only, kit decided — all distinctiveness is spent on
**IA + interaction**, not colour/type. So the frontend-design "palette + typeface" pass is N/A;
the plan below is the IA/density plan and its review against the brief.

**Subject:** one Egyptian oil-shop owner fixing a product's identity/prices/threshold/barcode at
the counter. Job: correct a record fast, never touch stock counts, never break past-sale math.

**Family-A thesis applied to edit:** leanest, most locked. Full screen (too tall for a sheet) but
**one tight `SectionCard`** of editable fields only; `sizeMl`/`saleMode` **read-only + one
`lockedByHistory` note**; stock shown **read-only compact** (not a field); reactivate via a **top
`CalloutPanel(warning)`**; **no price-bump** anywhere; back on the **right**.

### Layout concept (ASCII)
```
┌ app bar ──────────────────────── تعديل المنتج  [>] ┐   ← back chevron-right, RIGHT edge
│ (reactivate state only) ┌ CalloutPanel warning ──┐ │
│                         │ ⚠ المنتج ده موقوف · [تفعيل]│ │
│                         └────────────────────────┘ │
│ ┌ SectionCard (the only editable card) ──────────┐ │
│ │  الأساسيات                                      │ │  ← in-card SectionHeader
│ │  [ اسم المنتج            اختياري ]  (auto-name) │ │
│ │  [ الباركود  LTR ⌗ ]                            │ │
│ │  [ الماركة ] [ اللزوجة ] [ الحجم 🔒 ]           │ │  ← size locked (read-only)
│ │  طريقة البيع  🔒 جركن + لتر                      │ │  ← saleMode locked chip
│ │  مش بيتغير — مربوط بفواتير قديمة                 │ │  ← ONE lockedByHistory note
│ │  البيع والسعر                                   │ │  ← in-card SectionHeader
│ │  [ سعر الجركن ج.م ] [ سعر اللتر ج.م ]           │ │
│ │  [ حد النقص ]                                   │ │
│ └────────────────────────────────────────────────┘ │
│ ┌ read-only compact stock strip (tinted, not card)┐ │
│ │ المخزون الحالي · 12 جركن · 2.50 لتر سايب        │ │  ← StockPill when low/neg
│ │ الكمية من توريد أو جرد                           │ │
│ └────────────────────────────────────────────────┘ │
├ sticky FormFooter ─────────────────────────────────┤
│              [   حفظ التعديلات   ]  (xl)            │
└────────────────────────────────────────────────────┘
```
Alignment: RTL, logical start = right. Fields right-aligned; numeric values lay out LTR inside.

### Review against brief (what I changed vs. the generic default)
- A generic "edit form" would clone new-product-B's **two** cards. Family-A brief says **one tight
  SectionCard** → merged identity + price into one card with two in-card `SectionHeader`s; stock is
  a compact read-only strip, not a third card. Changed: denser, one card.
- Generic default shows every field equal. Here the **locked** `sizeMl`/`saleMode` are visibly
  demoted (muted read-only, one shared note) so the eye lands on editable fields. No per-field lock
  icons repeated — ONE note (leanest).
- No ALL-CAPS eyebrows, no `01/02`, no middle-dot decoration (the `·` in stock/price lines is real
  data separation, matching shipped `ProductText`), no gradient/shadow stacking. One card border +
  one tinted strip. StockPill is the only strong colour (danger), per the group's rule.
- Money: value then «ج.م» half-size SemiBold as a muted field suffix (matches new-product-B render).

## States (exact keys)
editing · validation · inProgress · saved · error · barcode-taken · used-oil · reactivate
Sample product: **Castrol GTX 20W-50 — 4 لتر** (jerrycan, `both`, سعر الجركن 780 · سعر اللتر 215,
stock 12 جركن + 2.50 لتر سايب, حد النقص 3, باركود 6221031069187).
- validation: سعر الجركن cleared → «مطلوب» under it.
- barcode-taken: «الباركود ده على منتج تاني» under barcode.
- used-oil: زيت مستعمل 20 لتر — name + container size + سعر الجركن only; no barcode/cost/stock/
  saleMode/minSealed/lock note. (Q5 → used-oil `sizeMl` editable per addendum §5: no stock to break.)
- reactivate: a stopped product (Shell Helix HX5 15W-50 — 1 لتر) → top CalloutPanel(warning).
- saved: success snackbar «اتحفظت التعديلات». error: «حصلت مشكلة، حاول تاني».

## New ARB (Egyptian register; reuse existing terms)
New: `editProductTitle` «تعديل المنتج» · `saveChanges` «حفظ التعديلات» · `changesSaved`
«اتحفظت التعديلات» · `editStoppedTitle` «المنتج ده موقوف» · `editStoppedBody`
«مخفي من البيع والنقص — فعّله تاني علشان يرجع.» · `lockedByHistory` «مش بيتغير — مربوط بفواتير قديمة»
· `editStockLabel` «المخزون الحالي» · `editStockHint` «الكمية من توريد أو جرد».
Reuse: `reactivateProduct`, `fieldBarcodeTaken`, `barcode`, `wholePrice`/`wholePriceBottle` (size-
aware), `literPrice`, `minSealed`, `cost`, `fieldRequired`, `genericError`, `size`, `litreUnit`,
`productName`, `brand`, `grade`, `saleModeBothBadge`, and `ProductText.stockLine`/`priceLine`.

## Iterations
- iter 1 — built all 8 states + base form. Saw: strong dense single-card form, back on right,
  locked الحجم/طريقة البيع with ONE shared note, read-only stock strip + footer compose on a --full
  render, 1.3× survives (lock note wraps to 2 lines, no overflow, frow stays 2-col). Fixed in flight:
  (a) locked-field trailing glyph was `gauge` (e1bf) → read as a meter; swapped to **`lock` (e10b)**,
  a real padlock (additive `AppIcons.lock` — note in decision). (b) auto-name helper + barcode LTR +
  money «ج.م» half-size suffix verified against new-product-B render.
- iter 2 — a11y hard-rule pass: back-button hit area was 44px → bumped `.iconbtn` to **48×48**. The
  in-field scan button stays a 32px visual inside a 48-tall control (maps to CustomIconButton.plain's
  48 hit area, as new-product-B). Re-rendered all 8 states clean (no PROBLEMS).

## Rubric self-score (1–5)
hierarchy 5 (locked fields demoted, editable fields lead, StockPill reserved) · brand 5 (tokens only,
one shadow-free card + tinted strip) · RTL 5 (back right, bdi on Latin, size-aware عبوة↔جركن) ·
a11y 5 (≥48 targets, 700 inks on page, danger only on StockPill) · density 5 (one tight card, counter
-speed) · Flutter cost 5 (AppScaffold + 1 SectionCard + FormFooter + CalloutPanel, all shipped kit;
additive: `AppIcons.lock`, `lockedByHistory`/`editStock*` ARB) · perf 5 (no blur/gradient/anim).

## New `AppIcons` entry implied
`lock` (Lucide `lock` 0xe10b) — the read-only `sizeMl`/`saleMode` affordance. Lucide-only, additive.

## Variant B

# iter-b — products/edit-product · variant B «نفس الشكل، مظبوط»

Skills: `frontend-design:frontend-design`, `design:ux-copy`.

## Plan (frontend-design pass 1)

Brand is locked + light-only, so the palette/type axis is **N/A** (directions §25): every token
comes from the template `--c-*`, Cairo only, Lucide only. All distinctiveness is spent on IA +
interaction. Family B's thesis = the smallest, most literal extension of the shipped winners —
**zero new container pattern**. So the design IS new-product-B, seeded.

- **Color/Type:** template tokens only. No new variables, no `--p-*`. Not a design axis here.
- **Layout:** identical to new-product-B — `AppScaffold` (back on the **right**), a `.scroll` of
  two `.card`s, sticky `.footer`. Card 1 = الأساسيات, card 2 = البيع والسعر + حد النقص + read-only
  stock context. Full screen, route `/edit-product`, id in `extra`.
- **Principles:** familiarity is the deliverable. An owner who learned «منتج جديد» already knows
  this screen; the only new marks are (a) the amber reactivate `CalloutPanel` at the top of a
  stopped product, (b) the `lockedByHistory` note under the two locked fields (الحجم, طريقة البيع),
  (c) a quiet read-only «المخزون الحالي» row that routes the owner to توريد/جرد instead of editing.

### Wireframe (editing)
```
┌ تعديل المنتج            [‹] ┐   appbar (title start, back end/right)
│ ┌───── card: الأساسيات ────┐ │
│ │ اسم المنتج      [اختياري] │ │
│ │ [__________________]      │ │   auto-name helper
│ │ الماركة  اللزوجة  الحجم🔒 │ │   size locked + note
│ │ طريقة البيع 🔒  [جركن|لتر|الاتنين] note
│ │ الباركود (LTR)            │ │
│ ├───── card: البيع والسعر ──┤ │
│ │ سعر الجركن   سعر اللتر    │ │   per saleMode
│ │ حد النقص                  │ │
│ │ ─ المخزون الحالي (read-only)─ 10 جراكن · التعديل من توريد/جرد
│ └──────────────────────────┘ │
├──────────────────────────────┤
│ [       حفظ التعديلات       ] │   FormFooter xl, dirty-gated
└──────────────────────────────┘
```

## Review against brief (frontend-design pass 2)

- Did I reach a generic default? The whole point of family B is to be the literal/consistent
  extension — "sameness" is the brief's explicit ask, not a tell. Kept. No ALL-CAPS, no 01/02, no
  middle-dot décor, no gradient. The one read-only stock meta line uses « · » the way the shipped
  `stockLine` already does (`ProductText.stockLine` joins with ` · `) — that is code parity, not
  decoration.
- Locked decisions honoured: latest-price cost (no cost history UI); used-oil excluded from stock
  actions and reduced to name + container + سعر الجركن; no history/ledger UI; sizeMl/saleMode
  read-only + `lockedByHistory`; barcode editable (ASCII, LTR, ungrouped); reactivate = top amber
  callout, reactivate-only (discards edits); إيقاف NOT on this screen (row sheet).
- Dirty-gate (Q3): save disabled until a field changes — shown as a dimmed footer in `editing`
  (pristine seed) and enabled once edited. Keeps "same shape" but prevents a no-op write.
- before→after (Q4): no «كان {old}» helper (that is family C); family B takes the timid choice —
  the seeded current value *is* the before. Matrix row: "edit form = full two-card new-product-B".

## Copy (ux-copy) — new keys, Egyptian register
- `editProductTitle` «تعديل المنتج» · `saveChanges` «حفظ التعديلات» · `changesSaved` «اتحفظت التعديلات»
- `editStoppedTitle` «المنتج ده موقوف» · `editStoppedBody` «مخفي من البيع والنقص — فعّله تاني علشان يرجع.»
- `lockedByHistory` «مش بيتغير — مربوط بفواتير قديمة»
- read-only stock row label «المخزون الحالي»; hint «التعديل من توريد أو جرد» (new: `stockEditHint`).
- Reuse: `reactivateProduct` «تفعيل المنتج», `productReactivated` «اتفعّل المنتج»,
  `fieldBarcodeTaken` «الباركود ده على منتج تاني», `barcode`, `wholePrice` «سعر الجركن»,
  `literPrice` «لتر …», `minSealed` «حد النقص», `cancel`, `genericError` «حصلت مشكلة، حاول تاني»,
  `fieldRequired` «مطلوب», size-aware جركن↔عبوة via `countsBottles`.

## Decisions settled (advisor pass)
- **Q2 cost — NOT edited here.** Cost = latest price via توريد (locked decision §5, one cost-entry
  path); `cost` is absent from the inventory `key_fields`. Card 2 = prices + حد النقص only, no
  التكلفة column. This is the consistency-first read of the family.
- **Q5 used-oil container (`sizeMl`) — editable** (no lock note). Addendum §5 explicitly allows
  used oil to edit name + container + سعر الجركن; used oil has no stock/liter math to break.
  Regular products keep `sizeMl` **locked**. (saleMode is absent for used oil anyway.)
- **Field order = current main** (`new_product_view.dart`): name → barcode (scan suffix,
  `AppIcons.scanBarcode` 0xe535) → [brand · grade · size(locked)] → saleMode(locked) in card 1;
  prices → حد النقص → read-only stock context in card 2. used-oil switch is NOT shown (identity).
- **used-oil name is required** (`isRequired: state.usedOil`) — no «اختياري» chip, no auto-name
  helper in the `used-oil` state; stock row replaced by read-only `usedOilIdentity` «… لتر · من غير مخزون».
- **Back button** first in DOM, title after, `flex-start` → renders on the **right** in RTL
  (conflict #6 fix; new-product-B's space-between render had the bug).
- **Lock affordance:** `enabled:false` on `CustomTextInput`/`CustomNumericInput` (الحجم) — free,
  already in the kit. saleMode lock needs **additive `CustomSegmentedControl(enabled:false)`** —
  named extension. `lockedByHistory` note uses `AppIcons.info` (e0f9, already proposed §9), not an
  emoji/lock glyph.

## Iterations
- **iter 1** — built all 8 states on the new-product-B shell. Render exit 0 (no overflow/tofu/
  missing state); `--full` on editing+reactivate shows the whole form + footer, no clipping; 1.3×
  on editing survives (grid stays 3-up, «Mobil S…» ellipsis as designed, footer intact). Confirmed
  the scan glyph `0xe535` and info glyph `0xe0f9` render (not tofu). Back button sits on the
  **right** (chevron-right at the edge, title to its left) — conflict #6 fixed.
- **iter 2** — the locked saleMode segment read grey-on-grey (weak contrast, ambiguous). Changed
  `.seg.lock` to the disabled-selected pattern: whole control at .7 opacity, the selected segment
  stays primary-blue, the rest grey — now clearly "current value, locked." Re-render exit 0.
- **iter 3** (advisor review pass) — six corrections, one re-render, exit 0:
  (1) added the missing «الأساسيات» in-card `SectionHeader` to card 1 (conflict #8 shape = 3 headers
  over 2 cards); (2) `barcode-taken` now shows a *different* code (`6221234567906`) so it reads as
  another product's code, not the seeded own code (which is allowed); (3) «تفعيل المنتج» is now the
  **primary (blue)** button inside the amber callout, matching new-product-B's `match-callout` — amber
  stays reserved for إيقاف; (4) `inProgress` keeps the real «حفظ التعديلات» label with a token-drawn
  spinner (kit: `isLoading` disables + spins the icon slot, label stays), dropped the render-only
  override; (5) `validation` shows only the clearly-reachable `required` «مطلوب» on سعر الجركن
  (a typed `invalidNumber` is unreachable on this screen's whole-number fields); (6) used-oil reuses
  «البيع والسعر» (no new header key) and the stock hint no longer repeats «من غير مخزون».
- **Stopped at iter 3** — all 8 states correct; reads as the shipped Products group.

## Additive kit extensions this variant implies (name in decision)
- `CustomSegmentedControl(enabled: false)` — one flag; renders the locked saleMode. (`onSegmentChanged`
  is currently required/non-null, so a disabled path is additive.)
- `CustomTextInput`/`CustomNumericInput` already carry `enabled` — the locked الحجم uses it, no change.
- `AppIcons.info` (`e0f9`, already proposed in products `_components.md` §9) for the lock note.
- `ProductsRepository.getById` (seed the form) — additive; no `restock`/`setStock` here (stock not edited).
- New ARB: `editProductTitle`, `saveChanges`, `changesSaved`, `editStoppedTitle`, `editStoppedBody`,
  `lockedByHistory`, `stockEditHint` «المخزون بيتعدّل من توريد أو جرد», used-oil container helper
  «حجم الجركن». Reuse everything else (§Copy).

## Variant C

# iter-c — products/edit-product, variant C «ضبط المخزون» (bolder rethink)

Skills: frontend-design:frontend-design, design:ux-copy.

## Plan (frontend-design plan → review-against-brief)

Brand + type are LOCKED (Cairo, blue600/700, light-only). The frontend-design palette/type pass
is N/A per the group directions — all distinctiveness is spent on IA + interaction. So the plan is
an interaction plan, not a visual one.

**Subject:** the edit-product form for an Egyptian oil shop, opened from the ⋮ actions sheet
(تعديل). Seeded from an existing `Product`. Owner fixes identity, prices, threshold, barcode, and
can reactivate a stopped product. Stock counts are NOT edited here (توريد/جرد own them).

**Family-C signature (what makes this variant distinct, not templated):**
1. **Bolder before→after without a diff panel** — a changed price shows a live
   `CustomTextInput.helper` «كان {old} ج.م». The old value stays visible beside the new one, so
   the owner always sees what he is overwriting. This is the family's "before→after" take carried
   onto the one surface that is a form, not a stock screen.
2. **change-with-warning `sizeMl`/`saleMode`** — the ONE family that lets these change. They render
   locked (field-shaped, lock glyph, `lockedByHistory` note) with a «تغيير» text button; tapping
   opens a warning-tone `AppBottomSheet` that explains the past-sale impact before unlocking. This
   is the signature interaction → shown as the extra `warn-unlock` section.
3. Reactivate = top `CalloutPanel(warning)`, reactivate-only (discards edits), so save/reactivate
   never compete.

**Compose the shipped winners (addendum §3):**
- Form shell = new-product **B**: `AppScaffold` (back on the RIGHT), two `SectionCard`s with in-card
  `SectionHeader`s, `CustomTextInput`/`CustomNumericInput`, size-aware labels, sticky `FormFooter`.
- Dimmed host under the warn sheet = the edit form itself (a sheet over its own screen).
- Scrim + `AppBottomSheet` shell = stop-sheet **B** (SheetDragHandle + SheetHeader 14px + FormFooter).

**Locked decisions honoured:** latest-price cost → `cost` is NOT a field here (entered on توريد,
one cost-entry path; resolves audit Q2); no history/ledger UI; used oil = name + container + سعر
الجركن only; `barcode` editable unique/ASCII/LTR/ungrouped/blank→null/`barcodeTaken`; stock shown
read-only for context only; back on the right.

**Card layout (new-product-B graft #8):**
- Card 1 «الأساسيات» (`SectionHeader`): name (auto-name helper) · [brand · grade · size] ·
  saleMode · barcode. size + saleMode are the locked/warn controls.
- Card 2 «البيع والسعر» (`SectionHeader`) over prices [wholePrice · literPrice], then «حد النقص»;
  a compact read-only «المخزون الحالي» stock line (StockPill-styled) sits under, labelled "تعدّله من
  توريد أو جرد" so the owner knows where stock lives.

**Dirty-gate (audit Q3):** save enabled only once a field changes (pairs with the «كان {old}»
before→after theme). The `editing` state is shown mid-edit (جركن price bumped 950→980) so the
helper + enabled save are both visible.

### Review against brief (did I land on a generic default?)
- No ALL-CAPS, no 01/02 numbering, no middle-dot decoration, no gradient pills, no emoji — checked.
- Colour discipline: the ONLY strong colour is the StockPill (`danger`) + the warning callout/sheet
  (`amber`). Everything else is quiet (ink on grey/white). Matches group rule "`danger` only on the
  StockPill".
- The before→after helper and warn-unlock sheet are genuinely family-C specific (A/B both go
  read-only + note, no helper), so the distinctiveness is real, not decoration.
- Risk: the edit form is tall. Mitigate — size/saleMode locked rows are compact single-line;
  stock read-only is one line; render `--full` to confirm no overflow.

## States (exact keys)
editing · validation · inProgress · saved · error · barcode-taken · used-oil · reactivate
(+ extra `warn-unlock`: the change-with-warning `AppBottomSheet` over the dimmed edit form — the
family signature.)

## Product data
- Main: «Mobil Super 5W-30 — 4 لتر», جركن + لتر, 4 لتر (>1000 → جركن wording), جركن 980 (كان 950),
  لتر 265, حد النقص 3, باركود 6221031070203, مخزون 8 جراكن · 3.5 لتر سايب.
- Used oil: «زيت مستعمل», جركن 20 لتر, سعر الجركن 120 — no barcode/cost/stock/saleMode.
- Reactivate: «Shell Helix HX7 10W-40 — 4 لتر» (موقوف), seeded, top warning callout.

## Advisor corrections folded in (before coding)
- Lock note is C-specific «مربوط بفواتير قديمة — تغييره بيأثر عليها» (not `lockedByHistory`, which
  reads "can't change" beside a change button). New ARB key.
- Warn-sheet body made TRUE against `sale_lines_table.dart`: a line snapshots `unit`, `qty`,
  `listPrice`, `unitPrice`, `costSnapshot` — NOT `sizeMl`/`saleMode`. So past invoices keep their
  prices; only the live stock count (figured from size + sale mode) can go wrong. Body says exactly
  that.
- App bar: back button FIRST in DOM → right edge in RTL (fixes new-product-B's left-edge bug).
- size stays in B's 3-up grid (locked, dashed, padlock); saleMode segmented locked in place; ONE
  full-width «تغيير الحجم وطريقة البيع» button + note under them; one warn sheet covers both.
- Cost KEPT (full new-product-B; avoids the fake-restock trap for a cost typo). Gets the «كان»
  helper too. Resolves audit Q2 = cost editable here.
- Validation state shows only the error on a bad field, never error + «كان» helper together.
- Mobil at 8 جراكن / threshold 3 is healthy → read-only stock is quiet text, NO danger pill.
- Real ARB keys quoted by value: `fieldRequired` مطلوب, `fieldInvalidNumber` رقم مش صحيح, `size`,
  `saleMode`, `wholePrice`, `literPrice`, `fieldBarcodeTaken`, `usedOil`, `usedOilHint`.
- Icons verified by codepoint: lock `0xe10b` (NOT 0xe0fb — arithmetic slip caught in render 1),
  scan-barcode `0xe535` (= current-main `AppIcons.scanBarcode`), tag `0xe17f`, package `0xe129`.
- Reactivate: dirty-gate means footer save is disabled (untouched); the callout's «تفعيل المنتج»
  is the only live primary → save/reactivate don't compete.
- Replaced all four template sections (no blank empty/loading). No `populated` key — ran the
  1.3× and `--full` checks on `editing`.
- warn-unlock host = the edit form itself (deliberate; the task's "(products-A list)" is the group
  default for the actions sheet, not this sheet).

## Iterations
- **iter 1** — Built all 9 sections (8 required + `warn-unlock`). First render caught the lock glyph
  rendering as a stray mark → fixed codepoint 0xe0fb→0xe10b. Full render + 1.3× + all-states sheet:
  render.mjs reported **no PROBLEMS** (no overflow, no clip, Cairo loaded) on every state and scale.
  The «كان 950 ج.م» before→after cue, the dashed+padlock locked fields, the quiet read-only stock
  block, the amber reactivate callout, and the honest warn-unlock sheet all read as intended.
- **iter 2 (polish)** — saving-footer kept primary-blue with a white spinner (was greyed), matching
  `FormFooter(isLoading:true)`. Re-rendered inProgress clean.
- **iter 3 (advisor round 2)** — batched 8 fixes the render checks don't catch: (1) removed all raw
  colours from screen CSS — `.spin` → `--c-on-primary` + transparent cap, dropped `.snack` box-shadow
  (the only raw hex left is the template's hidden dev toolbar); (2) barcode-taken now shows a
  *different* scanned code `5449000000996` (own code can never clash); (3) validation's invalid value
  is a realistic `0` (not stray Latin letters `CustomNumericInput` can't produce), the errored field
  drops its helper while سعر الجركن keeps «كان 950 ج.م»; (4) reactivate hides the liter-price field
  (Shell is جركن بس → `grid two`) and draws «تفعيل المنتج» **primary-filled** inside the amber panel
  (amber-fill is the إيقاف tone); (5) «كان» helper declared as an additive `helperTone` param (fixed
  the "no new param" contradiction); (6) warn-sheet copy made TRUE against `getInvoice` — the line
  title reads the **live** `product.sizeMl`, so a reprinted old invoice shows the new size; prices
  stay (snapshotted); (7) used-oil note moved to a **neutral** callout (was amber, echoing the stopped
  panel) and its size field uses the real `size` «الحجم» label; (8) «تتعدّل» → «بيتعدّل» (المخزون is
  masculine). Re-rendered all 9 states + validation `--full`: **no PROBLEMS**. Stopped at 3.

## New ARB copy (Egyptian register; quoting existing keys for consistency)
New keys: `editProductTitle` «تعديل المنتج» · `saveChanges` «حفظ التعديلات» · `changesSaved`
«اتحفظت التعديلات» · `editStoppedTitle` «المنتج ده موقوف» · `editStoppedBody`
«مخفي من البيع والنقص — فعّله تاني علشان يرجع.» · `priceWas` «كان {old} ج.م» (the before→after cue)
· `sizeModeLockedNote` «مربوط بفواتير قديمة — تغييره بيأثر عليها» · `changeSizeAndMode`
«تغيير الحجم وطريقة البيع» · `changeSizeWarnTitle` «تغيّر الحجم وطريقة البيع؟» · `changeSizeWarnBody`
«أسعار الفواتير القديمة محفوظة ومش هتتغير. بس الحجم بيتطبع من المنتج دلوقتي — فاتورة قديمة تتطبع
تاني هتبان بالحجم الجديد، والمخزون الحالي كمان ممكن يتحسب غلط.» (true to `getInvoice`, which reads
the live `product.sizeMl`) · `changeAnyway` «تغيير برضه» · `keepAsIs`
«سيبها زي ما هي» · `currentStockLabel` «المخزون الحالي» · `stockEditedElsewhere` «بيتعدّل من توريد أو
جرد». (Used-oil's container field reuses the existing `size` «الحجم» label, as 05's used-oil form
does — no new key.)
Reuse: `reactivateProduct` «تفعيل المنتج», `productReactivated` «اتفعّل المنتج», `fieldBarcodeTaken`,
`fieldRequired`, `fieldInvalidNumber`, `barcode`, `cost`, `wholePrice`, `literPrice`, `minSealed`,
`saleModeWhole`/`saleModeLiter`/`saleModeBothBadge`, `size`, `saleMode`, `brand`, `grade`,
`productName`, `usedOil`, `usedOilHint`, `genericError`. Size-aware جركن↔عبوة switched on seeded
`sizeMl` via `countsBottles` (4 لتر → جركن here).

## Additive kit extensions (named, no new structural kit)
- `ProductsRepository.getById(id)` + `reactivate(id)` (reactivate-only, discards edits).
- `AppIcons`: `lock` (0xe10b) for the locked-field affordance. (`scanBarcode` already shipped.)
- `CustomTextInput.helper` for the «كان {old} ج.م» cue, drawn in the **info/primary** tone (it is a
  meaningful "this changed" signal, not neutral help) → one additive `helperTone` param on
  `CustomTextInput` (default null = the theme's grey helper), exactly like `FormFooter.primaryTone`.
- `EditProductCubit` mirrors `NewProductCubit`, seeded from `Product`; emits `FieldError`
  (`fieldRequired`/`fieldInvalidNumber`/`fieldBarcodeTaken`); dirty-gated save.
- Change-with-warning: a status-carrying confirm (`NeedsUnlock`) → `showAppBottomSheet<bool>`,
  the state-management "confirm-then-continue" pattern; `true` unlocks `size`/`saleMode`.

## Open questions for the owner (≤5)
1. Cost is editable here AND replaced by توريد (latest-price). Two cost-entry paths — keep both, or
   make توريد the only one and drop cost from edit? (I kept it to fix a 05 typo without a fake restock.)
2. Dirty-gate the save (disabled till a field changes), confirmed? It pairs with the «كان {old}» cue.
3. change-with-warning for `size`/`saleMode` unlocks BOTH together — acceptable, or should each
   unlock on its own?
4. Used oil: container size edits freely (no stock, no sale mode to break; past lines keep snapshot
   prices). Confirm no warning needed for used oil.
5. The «كان {old}» helper is shown only on prices. Extend it to `minSealed`/barcode, or prices only?
