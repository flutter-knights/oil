# debts/collection-sheet — iterations

## Variant A


Skills: frontend-design:frontend-design, design:ux-copy.

## Plan (frontend-design pass 1)

Brand is fixed (tokens.md) — palette/type/radii are not design freedom here. Boldness is spent on **one**
thing, per family A: **density**. The sheet is the fastest path to «تأكيد الدفعة» — field + one preset row +
a ruled allocation, nothing stacked into cards.

- **Host:** reuse statement-A populated as the dimmed backdrop (scrim `--c-on-surface` @ ~45%). Sheet over it.
- **Type/colour/radii:** tokens only. Money always through the 22/11 frame (amount bold rem, «ج.م» ~0.5× SemiBold,
  on-surface-variant). Danger ink = remaining/after; success ink = allocated + «خالصة».
- **Layout concept (compact, one thumb-scroll):**
  ```
  ╭──────── drag handle ────────╮
  [◎ info]  تسجيل دفعة
            ورشة الحاج مجدي · عليه 1,500 ج.م
  ┌ المبلغ ───────────────── ج.م ┐   ← LTR digits, suffix ج.م
  [كل المتبقي 1,500][500][1,000]      ← one preset-chip row, money frame
  ── التوزيع · الأقدم الأول ──────     ← CompactAllocation, ruled lines in a toned frame
    فاتورة 1042   15 سبتمبر          300 ✔ هتتقفل
    فاتورة 1057   20 سبتمبر          500   يفضل 500 ج.م
  المتبقي عليه بعد الدفعة            700 ج.م  (danger; success «خالصة» at 0)
  ╰────────── [ تأكيد الدفعة ] ──────╯  ← default primary blue (NOT amber)
  ```

## Review against brief (pass 2) — what I changed and why

- **Not a card stack.** Default would be 3 equal invoice tiles + a boxed preview. Family-A thesis = ruled lines
  in one toned frame; remaining/allocated dominant, meta demoted. Kept.
- **No ALL-CAPS eyebrow / middle-dot decoration / numbered markers.** The `·` in «الأقدم الأول» and the subtitle
  is real meta (app's own ARB strings), not decoration. OK.
- **Confirm tone = default primary**, not products' amber warning (directions: in debts, warning=آجل; success is
  only the «خالصة» after-row). Avoids the generic "one accent on everything".
- **Header icon:** hand-coins (تحصيل), info/neutral tone — matches the iconful-sheet sibling pattern; not decoration.

## Audit fixes applied

- **P0** piasters: field is `allowDecimal: true`; «كل المتبقي» fills the exact `remaining` (not `~/100`). Data proves
  it — invoice 1071 remaining = **212.50**, total **1,512.50**; «كل المتبقي 1,512.50» reaches «خالصة». Owner Q
  (round the ledger to whole pounds?) stays a footnote, not a reason to skip the fix.
- P1-1 live over-balance: validation state shows «أكبر من المتبقي عليه» live AND the preview stays visible
  (keeps the **last valid** amount — small cubit change: don't null the preview on an invalid edit; capped-with-خالصة
  under an error would contradict, so last-valid is used).
- P1-2 after==0 → success «خالصة», never red 0.
- P1-3 / P2 money one convention: chips + allocation + «يفضل» + after all via the 22/11 money frame.
- P2 grouping: allocation in a toned/bordered frame (not grey-on-white borderless).
- P2 «يفضل» neutral (on-surface-variant), not danger; «هتتقفل» keeps success.
- 1.3× safety: allocation row trailing column holds the **amount only**; status («هتتقفل»/«يفضل») on line 2 under
  the invoice id. Sheet body scrolls, footer pinned.

## New AppIcons entry
- `hand-coins` (e5b8) — sheet header glyph (تحصيل), info/neutral tone.

## State coverage (populated + validation together show all four signals)
- **populated** = «كل المتبقي 1,512.50» selected → every row «هتتقفل», after-row success «خالصة» (P0 + P1-2).
- **validation** = over-balance 2,000 typed → live «أكبر من المتبقي عليه»; preview kept at last valid 800 →
  1042 «هتتقفل», 1057 neutral «يفضل 500 ج.م», after 712.50 danger (P1-1, neutral يفضل, danger after).

## Iterations
- **iter 1** — rendered populated + validation (1× / 1.3×). States read right (chip highlight, all «هتتقفل» → «خالصة»;
  live error + kept preview). But two hard-rule misses render.mjs couldn't catch: (a) at 1.3× `.sbody` flex children
  had default `flex-shrink:1`, so `.alloc` shrank and its `overflow:hidden` **clipped** rows — a Flutter Column in a
  scroll view never shrinks, so this misrepresented the sheet; (b) `.money .cur { 0.5em }` rendered «ج.م» at 6–8px,
  breaking rule 4 (rem only) and rule 5 (≥0.6875rem). Also dropped `.alloc.dim` (opacity pulled variant text under AA)
  and changed the over-balance value 2,000→8,000 so the kept «last-valid» 800 preview is an actual prefix.
- **iter 2** — `.sbody > * { flex:none }`, `.cur` → 0.6875rem (xl 0.75rem), `.sm` → 0.75rem, removed dim. Re-rendered:
  suffixes legible; at 1.3× allocation rows flow and scroll under the pinned footer (no clip), after-row below fold.
  render.mjs clean both passes. Shipping iter 2.

## Variant B


Skills: frontend-design:frontend-design, design:ux-copy.

## Plan (frontend-design pass 1)

Brand fixed (tokens.md) — palette/type/radii aren't design freedom. Family B = conservative evolution:
keep today's sheet shape (drag handle → header → field → preset chips → allocation preview → after-row →
footer). Spend the whole budget closing the audit's P0/P1/P2 with the existing kit. Every change is
**additive** to what is already on screen. Drawn over the **dimmed statement (07, host = statement-B)**.

Kept shape (collection_sheet.dart): `AppBottomSheet` (title «تسجيل دفعة», subtitle «{name} · عليه {amount} ج.م»)
→ `CustomNumericInput` (المبلغ, suffix ج.م) → `ChoiceChips` (كل المتبقي / 500 / 1,000) →
`PaymentAllocationPreview` (per open invoice) → `SummaryRow` (المتبقي عليه بعد الدفعة) → `FormFooter` (تأكيد الدفعة).

```
░░ dimmed statement behind (scrim --c-on-surface @ ~45%) ░░
╭──────── drag handle ────────╮
( ◎ hand-coins, info )  تسجيل دفعة
                        أحمد سيد · عليه 1,300 ج.م
┌ المبلغ ───────────────── ج.م ┐   ← LTR digits, allowDecimal; error «أكبر من المتبقي عليه» live (validation)
[ كل المتبقي · 1,299.50 ج.م ][ 500 ج.م ][ 1,000 ج.م ]   ← money frame on every chip
┌ التوزيع · الأقدم الأول ───────────┐  ← FramedAllocation: --c-surface + 1px --c-outline-variant border
│ فاتورة 1042  12 سبتمبر·متبقي 300ج.م   300ج.م ✔هتتقفل │
│ ───────────────────────────────────── │
│ فاتورة 1057  20 سبتمبر·متبقي 999.50ج.م 999.50ج.م ✔هتتقفل│
└──────────────────────────────────────┘
[ المتبقي عليه بعد الدفعة        ✔ خالصة ]  ← after==0 → success, NOT red 0
╰────────── [ تأكيد الدفعة ] ──────────╯   ← default primary blue (NOT amber)
```

## Review against brief (pass 2) — decisions

- **Money one convention.** Every amount (chips, allocation rows, «يفضل», after-row) through the 22/11-style
  money frame (tokens.md: 22/11, 24/12…). Kills the audit's "three ways" (P1-3). Amount bold rem, «ج.م» ~0.5×
  SemiBold onSurfaceVariant.
- **Confirm tone = default primary blue**, NOT products' amber — directions: in debts warning=آجل; success is
  only the «خالصة» after-row. Avoids "one accent on everything".
- **Header icon** hand-coins (info tone) — matches the iconful-sheet sibling (`stock_shortage_sheet` carries one);
  additive, audit P2.
- **No ALL-CAPS / numbered markers / middle-dot decoration.** `·` in «الأقدم الأول» and subtitles is real ARB meta.
- **Toned/bordered preview** (P2): the preview container gets success-container tint + 1px border so it reads as a
  card on the white sheet, not grey-on-white borderless.

## Audit fixes applied

- **P0 piasters (NOT dodged — baseline, every family):** field is `allowDecimal: true` and «كل المتبقي» fills the
  **exact** `remaining`, so a piaster-carrying balance reaches «خالصة». Data proves it: فاتورة 1057 is a per-ml line,
  `remaining = 999.50`, so total owed = **1,299.50 ج.م**. The chip reads «كل المتبقي · 1,299.50 ج.م», the field shows
  `1,299.50`, and the after-row reaches «خالصة». *Owner Q flagged: round the ledger to whole pounds instead?*
- **P1-1 live over-balance:** validation shows «أكبر من المتبقي عليه» live AND keeps the **last valid** preview visible.
  Cubit change: `amountChanged` keeps the last valid `value`/`allocations` and only sets `error` — today it nulls them.
- **P1-2 after==0 → success «خالصة»**, never a red 0 (shown in populated).
- **P1-3 / P2 money one convention:** money frame everywhere — chips, allocation trailing, allocation subtitle
  «متبقي … ج.م», «يفضل … ج.م», after-row, and the header subtitle «عليه … ج.م». (ج.م honours the 11px floor, so in the
  small subtitle it sits at 11px next to a 13px amount rather than a true 0.5×.)
- **P2 grouping:** allocation in a **`--c-surface` + 1px `--c-outline-variant`** frame — NOT success-container (that
  fill is the «هتتقفل» badge's and the «خالصة» tone's; a green panel would eat the badge's edge and spend the tone).
- **P2 «يفضل» neutral** (onSurfaceVariant), not danger; «هتتقفل» keeps success (shown in validation's kept preview).
- **P2 chips dim while busy** — rule modelled in CSS (`.chips.busy`), noted; busy isn't a required render state.

## Kit gaps this variant implies (implementable, note for decision)
- `CustomNumericInput(allowDecimal: true)` on this field; `payAll` fills exact `remaining` (P0).
- `ChoiceChips` must accept a **widget** label (framed money), not only a `String`, so a chip can carry the money frame.
- `CollectionCubit.amountChanged` keeps last valid `value`/`allocations` + sets `error` instead of nulling (P1-1). The
  kept preview is a **reference**, not a pending payment.
- **Primary disabled while `state.error != null`** — `FormFooter.onPrimary` is null on error (`submit()` validates
  `typed` and never pays the kept `value`), so the owner can't confirm the stale amount from the validation state.
- `FormFooter` takes only `primaryLabel` (no icon slot) — the confirm button is label-only (icon dropped; least surprise).
- `showAppBottomSheet` already sets `isScrollControlled: true` (`app_bottom_sheet.dart:184`), so the ~88% sheet height
  is honest — not a gap.

## States (exact keys)
- **populated** — «كل المتبقي» selected (1,299.50 of 1,299.50): both invoices «هتتقفل», after-row success «خالصة».
  Shows the headline fix (red-zero→success, incl. the P0 piaster settle) + money-frame chips + toned preview.
- **validation** — typed `5,000` (the extra-zero slip from `500`, so 500 is a real prior prefix → the kept preview is
  genuine): live error «أكبر من المتبقي عليه»; last valid preview (500) KEPT visible — فاتورة 1042 → 300 «هتتقفل»,
  فاتورة 1057 → 200, neutral «يفضل 799.50 ج.م»; after-row 799.50 ج.م danger. Shows P1-1 + neutral يفضل + danger after.

## Skills (invoked, not recalled)
- `frontend-design:frontend-design` — brand is pinned by the brief, so boldness is spent on the one fix that matters
  (the settle-to-«خالصة» moment); no generic tells (the `·` runs are real ARB meta, not decoration); confirm stays
  default primary, not a second accent.
- `design:ux-copy` — all copy quoted from the real ARB (Egyptian register): «تسجيل دفعة», «المبلغ», «كل المتبقي»,
  «التوزيع · الأقدم الأول», «متبقي», «هتتقفل», «يفضل … ج.م», «المتبقي عليه بعد الدفعة», «خالصة», «أكبر من المتبقي عليه»,
  «تأكيد الدفعة». «خالصة» = celebratory-but-quiet; the error is specific and actionable.

## Iterations
- **iter 1** — rendered populated + validation (1× and 1.3×). Saw: sheet draws cleanly over the dimmed statement;
  money frame consistent on field/chips/alloc/after/subtitle; populated after-row = success «خالصة» (no red 0);
  validation shows live «أكبر من المتبقي عليه» with the last-valid 500 preview KEPT (one «هتتقفل» + neutral
  «يفضل 799.50 ج.م») + danger after 799.50; toned/bordered preview reads as a card; targets ≥48px; token
  discipline clean (no raw hex / rgba / gradient / blur outside `:root`). At 1.3× the layout holds and chips wrap;
  the success after-row scrolls under the pinned footer in the populated sheet-body (expected scroll behaviour, no
  overflow error).
- **iter 2** — three fixes: (a) validation primary drawn **disabled** (`--c-outline-variant` fill) — the kept preview
  is a reference, confirming the stale 5,000 must be blocked; (b) tightened `.sheet-body` gap 12→10 and field
  min-height 52→48 so the headline «خالصة» after-row clears the footer at 1.3× instead of slicing; (c) dropped the
  check icon from «تأكيد الدفعة» (`FormFooter` has no icon slot — label-only, least surprise). Re-rendered populated +
  validation at 1× and 1.3×. Shipping iter 2.

## Variant C


Family C = the statement as one running ledger; the sheet (07b) is **amount-first**.

## Plan (frontend-design: plan → review-against-brief)

Brand is fixed (Cairo, blue600/700, light-only, oil-shop). Distinctiveness lives in IA/interaction,
not palette/type — so the frontend-design pass is spent on the *restructure*, not new tokens.

- **Color/type/layout:** inherit the code tokens (`--c-*`) and Cairo exactly; no new vars. One shadow.
- **The one bold thing:** the amount field is the hero — large money entry at the top of the sheet,
  everything under it (presets, the closing-invoices preview, after-balance) reads as consequence of
  that number. Nothing else competes.
- **Host:** the sheet is drawn over the dimmed family-C statement (RunningLedger + total hero + the
  StickyCollectBar that opened it), behind a scrim.

### Sheet anatomy (top → bottom)
1. SheetHeader — hand-coins icon (info tone), «تسجيل دفعة» + subtitle «{customer} · عليه {remaining} ج.م».
2. **Amount hero** — big `CustomNumericInput`, `allowDecimal: true` (P0), suffix «ج.م», money-frame scale.
3. Presets — **prominent «كل المتبقي»** (fills the *exact* remaining, P0) + 500 / 1000 `ChoiceChips`.
4. «بتتقفل الفواتير دي» — the auto oldest-first split reframed (replaces «التوزيع · الأقدم الأول»);
   `DividedList` of invoice lines: id · date, allocated amount (success money frame), «هتتقفل» / «يفضل {amount}».
5. After-balance — SummaryRow money frame; **at zero → success «خالصة»**, not red «0 ج.م».
6. FormFooter — «تأكيد الدفعة», **default primary tone** (not products' amber; amber = آجل here).

### review-against-brief (did I drift to a default?)
- No ALL-CAPS eyebrow, no 01/02 numbering (the invoice list is a set, dots only in real meta), no
  gradient pills, no emoji, no second theme. ✔
- Not the SaaS-card kit: one surface (the sheet), the preview is a toned/bordered panel (P2 grouping fix), not identical cards. ✔
- Money one way only — the 22/11 frame everywhere (P1 #3): chips, preview amounts, after-row. ✔
- «كل المتبقي» as a prominent affordance is a *family* choice (amount-first), not decoration. ✔

### Baseline/audit fixes folded in
- P0 piasters → `allowDecimal: true`, «كل المتبقي» = exact `remaining`.
- P1 #1 → live «أكبر من المتبقي عليه»; preview stays visible in the validation state.
- P1 #2 → after==0 success «خالصة» (`saleBadgePaidOff`), success tone.
- P1 #3 / P2 → one money frame; preview in a toned+bordered panel; «يفضل» neutral not red.

### States (required: populated, validation)
- **populated:** «كل المتبقي» → full 2,450 settles all 3 invoices → after «خالصة» (the signature moment).
- **validation:** typed 3,000 > 2,450 → live field error, preview + after stay visible (the fix).

### Decisions locked from advisor pass
- Data **carries piasters** so the P0 fix is visible: remaining 1,300.94 (فاتورة 1057 باقي 1,000.94
  from a per-ml line + فاتورة 1042 باقي 300). «كل المتبقي» = exact 1,300.94 → after 0 → «خالصة».
  Proves P0 + P1 #2 in one state.
- **validation** = clamped preview `min(typed, remaining)`: both invoices show closing, preview stays
  visible (dimmed), **after-row hidden** (so no green «خالصة» contradicts the red field error), confirm
  disabled, error = exact ARB «أكبر من المتبقي عليه». A `CollectionState` clamp getter would back this.
- Copy: header «بتتقفل الفواتير دي» carries the close; per-row «هتتقفل» badge dropped (one fact, one
  place). A partial payment would sit as its own «يفضل {amount}» line under the closing ones.
- Host reuses statement-C's customer (أحمد سعيد) + anatomy; scrim = `--c-on-surface` @ .45, sheet has
  no shadow. Header icon = `e204` (AppIcons.debts wallet) — no new AppIcons entry.

## Iterations
- **iter 1** — built host + scrim + amount-first sheet, both states. Render: layout, hierarchy and the
  «خالصة» success all read; 1.3× scrolls cleanly, footer pinned, no clip. Caught: `.money .cur` at
  `0.5em` makes «ج.م» 7.5px on the `.sm` frame (below the 11px floor; real `MoneyText.sm` keeps 11px),
  and the 500/1000 preset chips weren't in the money frame (baseline: frame everywhere).
- **iter 2** — pinned `.cur` to 0.6875rem (11px, scales with text) and ran preset chips through the
  frame. Re-render: «ج.م» consistent across hero/chips/preview/after; 1.3× still clean.
- **iter 3** (advisor pass) — three fixes: (a) **un-dimmed** the validation preview — `.55` opacity
  failed AA contrast and partly undid P1 #1 (keep the preview visible); (b) **restored oldest-first
  transparency** (a "What works" item): preview header now «بتتقفل الفواتير دي · من الأقدم للأحدث»,
  and the dimmed host collect bar regained statement-C's caption «الدفعة بتتوزع تلقائي من الأقدم
  للأحدث» — the per-row «هتتقفل» badge stays dropped (the header owns that fact now); (c) closing-row
  meta shows only the date (dropping «متبقي X» which just repeated the allocated amount — P1 #3 money
  convention); removed the text caret (LTR cursor sat on the wrong side). Confirmed `FormFooter.onPrimary`
  is nullable and it has a `caption` slot, so the disabled confirm and the oldest-first line are
  drop-ins, not kit changes. Re-render: clean, 1.3× scrolls with footer pinned. Shipping.
</content>
</invoke>
