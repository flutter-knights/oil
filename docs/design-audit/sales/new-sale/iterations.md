# sales/new-sale — iterations

## Variant A


## Plan (frontend-design: plan → review-against-brief)

Brand is fixed (Cairo, blue600/700, light-only, tones from AppTone) — so boldness is NOT spent on
palette/type. It is spent on **one idea**: a card-less **ruled** fast-entry form where the running
total is the loudest thing, mirroring products-A's `RuledFieldGroup` idiom (hairline group heads,
no SectionCards). Everything else stays quiet kit.

- **Color/type:** fixed tokens only; money frame (amount bold + «ج.م» ~0.5× SemiBold onSurfaceVariant).
- **Layout:** AppScaffold-style back app bar (chevron-right = back in RTL) + «إلغاء» text action; one
  ruled scroll with three hairline groups العميل / الأصناف / الدفع; sticky footer carrying the total
  anchor + «حفظ وإصدار الفاتورة».
- **Component vocab (from directions):** RuledSaleForm (hairline groups), inline **dashed add-row**
  for «+ إضافة صنف», line rows (title / qty×price / line total, struck list price + «خصم» badge when
  discounted, whole-row tappable to edit), payment CustomSegmentedControl كاش/آجل, deferred warning
  callout with **neutral/info** remainder (not danger — P1-4), FormFooter total anchor.

## Review against brief (revise generic bits)
- No ALL-CAPS eyebrows, no 01/02 numbering (groups are labeled hairlines, not a sequence) — OK.
- No SaaS card stack: the form is deliberately **card-less ruled** (the A thesis), distinct from
  B's three SectionCards — not the default. OK.
- Remainder would default to danger-red (today's code) — revised to **info tint** per P1-4. OK.
- Struck list price kept low-salience but ≥11px, danger never used for discount (success badge). OK.

## Audit fixes folded in
- P1-2 discard guard: back/«إلغاء» note (documented; sheet is a separate surface, not a required state).
- P1-3 empty-lines: dashed add-row prompt + lifted add + error raised to 12px attached to the add-row.
- P1-4 remainder: info tint, no FittedBox (grows at 1.3×).
- P2: whole line row tappable (bigger edit target); fields shown disabled in a save; one-per-row debt
  fields so they survive 1.3×.
- Owner decision (flag, don't build): cash sale still requires a customer (code: `name.isRequired`);
  «نقدي»/blank-customer is a cubit change — not invented here.

## Required states
- `editing` — آجل sale, 2 lines (one discounted), deferred block filled, remainder info-tinted.
- `empty` — no lines yet: dashed add-row is the hero with inline prompt; footer total 0.
- `validation` — save attempt: customer error, lines error on the add-row, آجل plate error (per-field).

## New ARB keys this variant implies (for the decision stage)
- `newSaleDiscardTitle` «تلغي البيع؟» · `newSaleDiscardBody` «الأصناف اللي ضفتها هتتمسح ومش هتترجع.»
  · `newSaleDiscardConfirm` «امسح البيع» (danger) · `newSaleDiscardKeep` «ارجع للبيع».
- `newSaleLinesEmpty` «لسه مافيش أصناف — ابدأ بأول صنف» (empty-state prompt on the dashed add-row).
- `newSaleCustomerHint` «اكتب اسم العميل» (field placeholder).
- Reused verbatim: `newSaleNoLines`, `newSaleDebtDetails`, `newSalePaidNow`, `newSaleRemaining`,
  `newSalePlate`, `newSalePhone`/`Hint`, `newSaleNoPhone`, `newSaleCash`/`Debt`, `newSaleSave`,
  `newSaleListTotal`, `newSaleSaving`, `fieldRequired` «مطلوب», `saleLineDiscount`, `shortageNote`.

## Kit deltas this variant implies
- Discard confirm passes `FormFooter(primaryTone: AppTone.danger)` — a value to pass, not a new
  kit case (products-A already added `primaryTone`). Discard is genuinely destructive, the opposite
  of the warning-toned confirms.
- Owner decision (flag, not built): cash sale still requires a customer (`_validate`:
  `name.isEmpty` fires regardless of `isDebt`). «نقدي»/blank-customer is a cubit change.

## Iterations
- **iter 1** — rendered editing/empty/validation/discard + 1.3× + --full; render exit 0, no PROBLEMS.
  Saw: all four states clean; numbers reconcile (lines 1,900+1,560=3,460; list 3,660; وفّر 200;
  الباقي 2,460 = 3,460−1,000). Shortage line = danger container + StockPill-style note verbatim.
  آجل uses a 4px warning rail (no stacked amber box); remainder is a neutral tile (P1-4 fixed).
  At 1.3× the footer button wraps to 2 lines but does not clip and total stays beside it; lines
  wrap cleanly; no overflow.
- **iter 2** — fixed hard-rule + "What works" defects: edit button 44→48px + transparent bg; segment
  44→48px; scrim `rgba(...)`→`var(--c-on-surface)`+opacity (no raw hex, §6); the shortage note is
  now a plain full-width `TS.regular12` danger-ink line under the meta (not a white 999px pill on the
  danger tint — restores the audit's "What works" treatment; StockPill stays for short stock figures);
  «وفّر» 11→12px (`TS.semi12`); line counts as Latin digits «الأصناف · 2 / · 0» matching
  `newSaleLinesHeader`. Verified `shortageAmount(neg)` = «سالب 2 لتر». Re-rendered + read the --full
  editing PNG: P1-4 confirmed (warning rail, neutral «الباقي آجل 2,460» tile, no stacked amber box),
  plate/phone row bidi-isolated, numbers reconcile. Final.

## Variant B


Skills: frontend-design:frontend-design (plan → review), design:ux-copy.

## Plan (tokens are fixed brand — plan is IA/interaction, not palette)
- Brand locked: blue600/700, Cairo, light only, Lucide. No new colour/font. So "design" = closing the
  audit P1/P2 with the existing kit, additive to the three-SectionCard form already on screen.
- Type: TS scale. Footer total = money frame lg (bold24 + ج.م 12). Line total = TS.bold15. Labels TS.medium12.
- Layout: AppScaffold — appbar (title start/right, «إلغاء» text action end/left), scroll of 3 SectionCards
  (العميل / الأصناف / الدفع), sticky FormFooter (total + saving caption / «حفظ وإصدار الفاتورة»).

## Fixes carried (audit + family B vocabulary)
- P1-2 Discard guard → back/«إلغاء» opens confirm-discard when lines non-empty (documented; back glyph right).
- P1-3 Empty-lines → dashed add-row prompt inside the lines card; lift the add button; add-a-line error
  raised to TS.regular12 and attached under the button (not regular11, not post-save only).
- P1-4 Remainder «الباقي آجل» → neutral/info tint (not danger), no FittedBox (grows at 1.3×).
- P2 Debt field pairs → one-per-row flexible (survives 1.3×); fields disabled during save (not shown in
  static states, noted). Plate required `*`, phone optional chip + «من غير تليفون…» warning helper.
- Line card kept: sizedTitle, qty × price, struck list price + «خصم» success badge, total bold15, edit pencil.
- Shortage line recolor kept (danger container) — shown as a validation-adjacent note under the line.

## Advisor corrections folded in
- App bar RTL order: back `chevron-right` (right edge) → title → «إلغاء» ≥48 (left). Not products-B's wrong left-back.
- Add 4th state `discard` (min list + decision scores rendered): AppBottomSheet over dimmed editing host,
  destructive → `primaryTone: danger`. Copy «إلغاء البيع» (danger) / «كمّل البيع». New ARB keys flagged.
- Primary stays enabled in empty (submit always wired; the no-lines error only fires on tapping save). No disabled look.
- Footer = leading col (listTotal caption when discounted · «الإجمالي» · money-frame total) + primary ≤65% + «وفّر» caption.
- Remainder box: tinted, NO outline border (reads read-only), amount in `--c-on-surface`, no FittedBox/nowrap → grows at 1.3×.
- Empty/validation: ONE CTA — the prompt row itself is the ≥48 add affordance; header add button only when lines exist.
- Dashed border needs a CustomPainter in Flutter → use a solid `--c-outline-variant` row on light tint (cheaper). Logged.
- Numbers reconciled: Mobil 2 جركن × 950 = 1,900; Castrol 6 لتر سايب × 215 (list 230) = 1,290 (list 1,380);
  listTotal 3,280 · total 3,190 · «وفّر 90 ج.م»; paid 1,500 + remainder 1,690 = 3,190. quantityText/stockLoose real output.
- StockPill NOT placed inside the danger-container line card (pill fill = card fill = red050, invisible). Keep the kit's
  inline danger note; StockPill is the sheets' surface. Logged deviation.
- Segmented control ≥48 (code is compact). Plate + Latin grades `<bdi>`; phone LTR ascii.

## States (4, each the whole screen)
- editing: customer «ورشة الحاج مجدي»، 2 lines (Mobil Super 5W-30 — 4 لتر ×2; Castrol GTX 20W-50 — 4 لتر ×6
  discounted), payment=آجل, paidNow 1,500 / remainder 1,690 neutral, plate «ق ن ر 2190», phone set. Footer
  total 3,190 + «وفّر …» success.
- empty: customer empty, lines card = dashed add-row prompt «لسه مفيش أصناف» + lifted «+ إضافة صنف», payment=كاش,
  footer total 0 ج.م, primary disabled look.
- validation: customer required error, lines error «ضيف صنف واحد على الأقل» (12px, under add button), آجل plate
  required error, remainder neutral. Footer enabled.

## Review against brief (anti-generic)
- No new palette/type invented — brand fixed, correct for this brief (not a default dodge).
- No ALL-CAPS eyebrows, no 01/02 numbering, no middle-dot decoration, no gradient pills, no emoji.
- Reuses products-B form idioms (appbar, card, field, input, seg, callout, footer) verbatim for consistency.
- Boldness spent on one thing: the footer total as the money anchor; everything else quiet kit.

## Iterations
- iter 1: rendered editing/empty/validation/discard + editing --full + editing 1.3× --full. No overflow/clip/
  missing-state problems. Read sheet + 1.3× full. Saw: (a) edit pencil rendered as a filled blue-tint box —
  the kit's `CustomIconButton` here is `outlined, tone: info`, so switched to card bg + 1px primary border +
  primary-ink glyph. (b) At 1.3× the footer «الأصناف 3,280 قبل الخصم» wraps to two lines and the primary label
  «حفظ وإصدار الفاتورة» stays one line — layout survives the text-scale test. (c) Remainder box reads clearly
  read-only (blue tint, no outline) vs the bordered «المدفوع دلوقتي» field beside it; amount dark/on-surface so
  AA holds. (d) Line title bidi wrap at 1.3× («— 4 لتر» breaks after the Latin run) is authentic to the real
  `sizedTitle` composition — left as is. Re-rendered after the pencil fix: clean. Stopping at 1 iteration;
  no P1/P2 defect remains open.

- iter 2: review pass caught 5 issues, all fixed + re-rendered clean. (a) `.scrim` had a raw rgba literal →
  `var(--c-on-surface)` + `opacity:.45` (hard rule 3), matching stop-sheet-B. (b) Discount badge read «خصم 90»
  (that's the footer saving = listTotal−total); the per-unit `discount = listPrice−unitPrice` = 230−215 = 15 →
  «خصم 15». (c) Debt pairs never dropped to one-per-row — added `flex-wrap` + `flex:1 1 8.5rem` basis (a rem
  breakpoint standing in for a `textScaler` LayoutBuilder gate); 1.3× full now shows all four debt fields
  stacked. (d) The shortage recolor was claimed but undrawn — made the Mobil line a `.line.short` with the real
  composed note «المتاح جركن واحد بس · بعد البيع هيبقى سالب جركن واحد» (`stockJerrycans`/`stockNegative`, not
  `saleLine*`); set its qty/struck to `--c-on-surface` so text stays ≥AA on red050. (e) confirmed «مطلوب» =
  `fieldRequired` (real ARB). Stopping at iteration 2.

## Deviations / owner flags (problems_left)
- **Owner decision (not built):** blank/«نقدي» customer on a cash sale — code forces `customerName` required
  regardless of `isDebt` (new_sale_cubit.dart:165). Flagged, not designed; the empty/validation states still
  show the required `*`.
- **Scope-note vs code:** kept the real strings — «كاش» (not «نقدي»), «حفظ وإصدار الفاتورة» (not «حفظ البيع»),
  separate shortage sheet for qty>stock. Segmented is `state.isDebt`, not a `SaleMode` enum.
- **StockPill not placed in the line card:** the audit's "What works" keeps the danger-container line recolor;
  a StockPill inside it would be red050-on-red050 (invisible). StockPill stays the sheets' surface (03b/03c).
- **Dashed add-row → solid:** Flutter has no native dashed border (needs CustomPainter); used a solid
  `--c-outline-variant` row on the light tint — cheaper, same affordance. Family B is scored on impl cost.
- **New ARB for the discard sheet:** «تلغي البيع؟» (title), body «فيه صنفين في البيع ده لسه ما اتسجلوش. لو خرجت
  دلوقتي هيتلغوا.», «كمّل البيع» / «إلغاء البيع» (danger). Register matches the app.
- **before/** is a single stale figma.png (inline steppers/unit toggles that the code builds via the add-item
  sheet instead); audited from code, per the audit note.
- Fields-disabled-during-save (P2) and discard-guard interaction are behavioural — represented by the `discard`
  state; the disabled-during-save look is not drawn in the static states.
- **New ARB for placeholders:** code passes no hint to the customer or plate field, so «اكتب اسم العميل أو دوّر
  عليه» (customer), «مثال: س ب ع 2190» (plate) and the empty-prompt «ضيف أول صنف للبيع» are new keys if kept.
- **P2 borderline-contrast fix:** line cards drawn as white + `outline-variant` border (code uses grey050 no
  border); this lifts the quantity text grey500 from 4.51 → 4.84:1 on white. Logged as the intended fix, not drift.

## Variant C


## Plan → review-against-brief (frontend-design)

**Family C adaptation for this surface:** new-sale becomes a short **stepped flow** so the dense
payment block never shares width with the أصناف list. Steps: العميل → الأصناف → الدفع. `FormFooter`
pages «التالي» then «حفظ وإصدار الفاتورة». Running total pinned in the footer on every step. Discard
guard on back. Boldness is spent only on the money-flow framing (the pinned running total + the
step tape); everything else is quiet kit.

**Tokens (fixed brand, not invented):** blue600 primary, blue700 ink, grey050 page, white cards,
AppTone warning/info/success/danger, AppRadii (card 14 / field 10 / button 12 / segment 8 / pill
999), Cairo, Lucide. Light only. Latin digits, «ج.م» half-size SemiBold money frame.

**Type:** Cairo only — TS scale. Step labels semi12, field labels regular/medium, line title semi14,
running total money frame lg (22/11).

**Layout concept:** app bar (back chevron RIGHT, title «بيع جديد», «إلغاء» text action) → a slim
**step tape** (3 segments العميل/الأصناف/الدفع, done=check, current=blue) → one `SectionCard` for the
active step in the `.scroll` body → pinned `FormFooter` (running total leading + paging primary).

```
┌──────────────────────────────┐
│  إلغاء      بيع جديد      ›    │  app bar
├──────────────────────────────┤
│  ①العميل ─ ②الأصناف ─ ③الدفع  │  step tape (current highlighted)
├──────────────────────────────┤
│  ┌ card: active step ───────┐ │
│  │  (lines / dashed CTA /    │ │
│  │   payment block)          │ │
│  └───────────────────────────┘│
├──────────────────────────────┤
│ الإجمالي 1,240 ج.م   [التالي ›]│  pinned footer (running total)
└──────────────────────────────┘
```

**Review against brief — generic-default check:** a wizard with a step tape risks the `01/02/03`
numbering tell. Mitigation: the steps are a *real* sequence (customer → items → payment), so numbered
dots are legitimate — but keep them tiny and label-led, not giant eyebrow numerals; done steps carry
a `check`, not a number. No ALL-CAPS, no middle-dot chains, no gradient pills. One shadow level. The
money-flow boldness is the single pinned running total, not decoration.

## States (required: editing, empty, validation)
- **empty**: on step ②الأصناف, zero lines → dashed add-item CTA card (the start state); footer «التالي»
  shows running total 0. Fixes audit P1-3 (no empty-lines prompt today).
- **editing**: step ②الأصناف with 2 line cards (one discounted: struck price + «خصم» badge), running
  total pinned, footer «التالي». Core task.
- **validation**: step ③الدفع, آجل selected → customer autocomplete, segmented كاش/آجل, المدفوع دلوقتي,
  الباقي آجل (**info tint, not danger** — fixes P1-4), رقم اللوحة (required error shown), تليفون +
  noPhone warning; footer «حفظ وإصدار الفاتورة». Per-field errors shown (P1-3). Customer error on top.

## Back / exit model (no state draws it — logged per advisor)
- App-bar back (chevron RIGHT) and Android back → previous step. On step ① back = exit, guarded by
  the discard-confirm sheet (`showAppBottomSheet`) when `lines` non-empty (audit P1-2).
- «إلغاء» = exit with the same discard guard, lifted to ≥48px (today compact 36dp).
- No «رجوع» secondary added to `FormFooter`; the footer holds the pinned running total + the paging
  primary only. Paging primary = «التالي» on ①/② (chevron-left = forward), «حفظ وإصدار الفاتورة» on ③.

## Owner decisions / deferred (flag, don't build)
- **«نقدي» (no-customer) cash sale** — today `customerName.isRequired` fires regardless of `isDebt`
  (cubit:165); the stepped order compounds it (payment mode is chosen two steps after the customer).
  Keep ARB «كاش»/«آجل» (not «نقدي») and «حفظ وإصدار الفاتورة» (not «حفظ البيع»). Data-model change.
- Undo-on-discard would need an action slot on `CustomSnackBar` (kit change).

## Cost notes
- Add-item row is one tonal `primary-container` tile reused in empty + editing (cheaper than a dashed
  `CustomPainter` border; same ≥48px lifted CTA the audit P1-3 asks for).
- Step tape = a small custom widget (3 dots + connectors); everything else is existing kit
  (`AppScaffold`, `SectionCard`, `SaleLineCard`, `CustomSegmentedControl`, `CalloutPanel`,
  `FormFooter`, `MoneyText`, `AppAutocompleteField`).

## Iterations
- **iter 1** — built all three states; render clean (no PROBLEMS). Reviewed sheet: step tape reads
  RTL العميل✓→الأصناف→الدفع; editing shows 3 line cards incl. a danger-container shortage line with
  `shortageNote`; empty shows the cart prompt + tonal add row; validation shows آجل with the remainder
  in **info tint** (P1-4), a plate «مطلوب» error, and the noPhone amber warning. Arithmetic closes
  (1,800+570+2,460=4,830; listTotal 4,890, وفّر 60; remaining 4,830−2,000=2,830). Size-aware units
  correct (4 لتر→جركن, 1 لتر→عبوات). Fixed: per-line edit button 40→48px and segment buttons 42→48px
  for the ≥48 target. 1.3× holds — line titles wrap, the long save button wraps within its 62% cap,
  one-field-per-row payment survives.
- **iter 2** — ARB-accuracy + polish pass. Fixed copy to the real plural strings: shortage note
  «المتاح 4 جراكن بس · بعد البيع هيبقى سالب جركنين» (`stockJerrycans`: 4→few, 2→«جركنين»); single
  header «الأصناف · {count}» (`newSaleLinesHeader`), dropped the invalid «0 أصناف»/«3 أصناف». Discount
  is **per-unit** (`SaleLine.discount = listPrice − unitPrice` = 20), so badge «خصم 20» with struck
  «كان 210»; footer «وفّر 60 ج.م» (summed). Step tape now distinguishes done (primary-container +
  ink check) from current (solid primary). Empty «التالي» rendered **disabled** at 0 lines (so
  `newSaleNoLines` never fires on this step — a stepped-flow win). Realistic pricing: Shell HX7 4 لتر
  جركن at 1,150 → line 6,900, total 9,270, listTotal 9,330, remaining 9,270−2,000=7,270. Empty subline
  de-em-dashed (brief rule 11). Off-token nits fixed (`.footer .tot` gap→--s2, segment radius
  →--r-segment). `--full` validation confirms phone + noPhone warning sit below the fold and scroll
  cleanly; render exits with no PROBLEMS. Done at 2 iterations.
</content>
