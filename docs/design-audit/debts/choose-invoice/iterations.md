# debts/choose-invoice — iterations (merged)

Merged from iter-a.md, iter-b.md, iter-c.md (per-variant build logs). Decision in decision.md.

---

## Variant A

# debts/choose-invoice — variant A (الكشف بالتفصيل · dense / split editor)

Family A = dense/power-user. choose-invoice pole = **split editor** (addendum §4 "or split"):
per-invoice inline numeric input, a live «باقي للتوزيع» pool, a sum check, each row capped at its
`remaining`; `PaymentAllocationPreview` mirrors the manual split. **Default-primary footer** (this
is a collection, not a void — debts never passes `primaryTone`).

## Plan (frontend-design plan pass)

Brand is pinned by `brief.md`/`tokens.md` (royal-blue, Cairo, Lucide, light-only, Latin digits,
«ج.م» frame). No palette/type latitude — frontend-design's "distinctive palette" freedom is spent
by the brief. The design expression goes into **IA + the pool device + copy**, not colour/type.

- **Color:** code `--c-*` only. Primary blue for the active split + footer; `--c-success-ink` for a
  closing invoice («هتتقفل»); `--c-danger-ink` for owed/remaining + the over-cap error; neutral
  greys for meta. The pool banner is an **info tint** (`--c-primary-container` + `--c-primary-ink`)
  while undistributed, flips to **success tint** at 0.
- **Type:** Cairo only. `TS.bold22` on the amount field (emphasised, kit cap) and the per-row money;
  `semi`/`medium` on invoice titles; `regular` meta. No all-caps, no eyebrows.
- **Layout (split editor):**
  ```
  ┌ تسجيل دفعة · ورشة الحاج مجدي · عليه 1,500 ج.م ───────┐
  │ [ الأقدم الأول | ▸اختار فاتورة ]  segmented           │
  │ المبلغ  [ 1,200 ]ج.م         chips: كل المتبقي·500·1,000│
  │ ┌ باقي للتوزيع  ·  0 ج.م ───────────── info→success ┐ │
  │ وزّعها على الفواتير:                                   │
  │ ┌ فاتورة 1057   [ 1,000 ]ج.م  هتتقفل ────────────┐    │
  │ │ 20 سبتمبر · متبقي 1,000 ج.م                      │    │
  │ ┌ فاتورة 1071   [  200  ]ج.م  هتتقفل ────────────┐    │
  │ │ 7 أكتوبر · متبقي 200 ج.م                         │    │
  │ ┌ فاتورة 1042   [   0   ]ج.م ────────────────────┐    │
  │ │ 15 سبتمبر · متبقي 300 ج.م · هيفضل زي ما هو        │    │
  │ المتبقي عليه بعد الدفعة            300 ج.م            │
  │ [ تأكيد الدفعة ]  (ghost: الأقدم الأول / رجوع)        │
  └──────────────────────────────────────────────────────┘
  ```
  Drawn over the **dimmed statement (07)** host inside the device frame. Logical order (title start,
  input trailing). Long → render `--full`.
- **Principles:** the owner authorises a ledger mutation, so *show the ledger* — one input per
  invoice, a running pool that must reach 0 (the sum check), each row showing its cap and whether it
  closes. Maximum scannable information; the «دفتر» idiom that won statement/products, carried to the
  directed split. One bold element: the pool line (the single number the owner is steering to 0).

## Review against brief (revise generic tells)

- No cream/serif/terracotta, no dark acid look, no SaaS-card uniformity — brand is fixed, every
  surface is a kit sheet. Pass.
- Tell check: no ALL-CAPS eyebrow, no `01/02` numbering (invoice ids are real numbers, not a
  sequence I invented), no middle-dot decoration beyond the app's own «·» meta (which the real ARB
  uses: `allocationSubtitle`, `recordPaymentSubtitle`), no gradient pills, no emoji. Pass.
- Distinct from B (single-pick toggle, spill) and C (invoice-led single): A is the only multi-target
  manual split with per-row inputs + pool + sum check. Pass.
- Autonomy: never ask; picked spill-vs-cap = **cap per row + sum check** (A's pole), split = **yes**.
  Owner Qs go to decision (not this file).

## States (6, each a full screen; sheet over dimmed statement)
1. **editing** — toggle on «الأقدم الأول» (default); plain collection sheet (amount + chips +
   oldest-first preview). Chooser hidden. This is the one-tap default.
2. **populated** — toggle on «اختار فاتورة»; split rows + pool **> 0** (mid-edit: 1,000→1057, 1071/1042
   empty, pool «باقي للتوزيع 200 ج.م» info).
3. **validation** — split mode; 400 typed into فاتورة 1071 (cap 200) → row error «أكبر من المتبقي
   عليه» (`fieldAboveRemaining`), input capped, pool/preview kept (last-valid).
4. **confirm** — split mode fully distributed (pool **0**, success); mirror
   `PaymentAllocationPreview` «التوزيع · اللي اخترته» with هتتقفل badges; `SummaryRow` after-balance;
   footer «تأكيد الدفعة» ready/emphasised.
5. **saved** — host statement active + `CustomSnackBar` success
   (`collectionSavedClosedMany` «اتسجلت دفعة 1,200 ج.م · فاتورتين اتقفلوا»).
6. **error** — sheet + `CustomSnackBar` error, stale-pick copy «الفاتورة اتقفلت من تحصيل تاني ·
   جرّب تاني» (guard/stale), preview kept.

## Iterations log
- **iter 1** — built 6 states + CSS; rendered all + 1.3× + --full on populated/confirm. Saw:
  after-balance pinned in `FormFooter.leading` stays visible at 1.3× (the thing A lost on in
  collection-sheet — fixed); footer correctly disabled in populated (pool 200) + validation, enabled
  in confirm (pool 0)/editing; no overflow at --full.
- **iter 2** — removed the wrong chip-selection on `populated` (1,200 is typed, no preset matches);
  added number↔«ج.م» spacing. I also dropped the `confirm` `PaymentAllocationPreview` to save height
  and folded the outcome onto the rows — **this was wrong** (see iter 3): the audit defines `confirm`
  *by* that preview, and the after-balance was already pinned so height wasn't the constraint.
- **iter 3** — reversed iter 2's drop and cleared hard-rule misses:
  (1) restored `PaymentAllocationPreview` «التوزيع · اللي اخترته» in every split state
  (populated = 1057; validation = last-valid 1057; confirm/error = 1057 + 1071) and moved «هتتقفل»
  **off** the rows — rows now carry only the inline input + «متبقي X» (the cap); the preview is the
  single home of the outcome.
  (2) rule 5 floors: every «ج.م» suffix raised to 0.6875rem (was 9–10px); the money frame's half-size
  stops at the 11px floor.
  (3) ≥48px targets: mode-toggle segment, sheet close, chips, statement back button all 48.
  (4) chips restored to validation/confirm/error (same sheet, one layout); `payAll` «·» added;
  `saved` paid-off list shows all four (1071, 1057 just-closed; 1039, 1012 prior) with their own
  plates; `error` snackbar lifted above the footer; `#fff` snackbar text → `--c-on-primary`.
  (5) `--full` made to expand the sheet (it targets `.scroll`; my sheet uses `.sheet-scroll`), so the
  overflow check actually shows the whole sheet. Re-rendered all 6 + 1.3× + --full: clean, after-balance
  pinned at 1.3×, preview fully visible at --full.

## Design decisions settled (autonomy — no user asked)
- **spill vs cap:** per-row **cap** + a **sum check** (pool must reach 0) — family A's manual-split
  pole. The footer is disabled until the pool is 0 and no row is over its cap.
- **split, not single:** family A is the multi-target split editor (B/C take single-pick).
- **rows start blank** on switching to «اختار فاتورة» (pool = full amount), so the owner directs from
  scratch; the segmented control flips back to oldest-first with no data loss (amount kept).
- **after-balance** lives in `FormFooter.leading` (pinned, primary capped ~65%), not in the scroll
  body — keeps «المتبقي عليه بعد الدفعة» above the fold at 1.3×.
- **single primary, no ghost:** the segmented toggle is the "back to oldest-first" path (matches
  shipped collection-sheet-B, which has one primary).

## Proposed ARB (Egyptian register; quote existing keys where they fit) — for decision.md
Existing, reused: `recordPayment` «تسجيل دفعة», `recordPaymentSubtitle`, `amount` «المبلغ»,
`payAll`, `confirmPayment` «تأكيد الدفعة», `owesAfterPayment`, `allocationHeader` «التوزيع · الأقدم
الأول», `allocationCloses` «هتتقفل», `allocationLeft` «يفضل {amount} ج.م», `saleBadgePaidOff`
«خالصة», `collectionSavedClosedMany`, `genericError` «حصلت مشكلة، حاول تاني».
New keys this surface needs:
- `chooseInvoiceMode` «اختار فاتورة» (segmented label) · `oldestFirstMode` «الأقدم الأول».
- `distributeOnInvoices` «وزّعها على الفواتير» (split-list label).
- `poolLeft` «باقي للتوزيع» + `{amount}` · `poolDone` «اتوزّع كله» (pool at 0) ·
  `poolOver` «وزّعت زيادة {amount} ج.م» (sum > amount).
- `fieldAboveInvoiceRemaining` «أكبر من متبقي الفاتورة · {amount} ج.م» (per-row cap; the existing
  `fieldAboveRemaining` is the customer's whole balance, not a per-invoice cap).
- `distributeRest` «لسه باقي {amount} ج.م توزّعهم» (footer caption, pool > 0) ·
  `fixOverCap` «صحّح المبلغ اللي فوق المتبقي عشان تأكّد» (footer caption, a row over cap).
- `directedAllocationHeader` «التوزيع · اللي اخترته» — if a directed-mode `PaymentAllocationPreview`
  is kept in a future merge (not used in this variant; folded into the rows).
- Optional stale-pick `Failure`: `staleInvoiceClosed` «الفاتورة دي اتقفلت من تحصيل تاني · جرّب تاني»
  (this variant shows the safe `genericError`; the stale-pick copy needs a new `Failure` subtype).

## Eng notes (not UI — for the decision/handoff)
- `PaymentAllocationPreview` pairs `allocations[i]` with `open[index]` **by position** today; a split
  that skips an invoice (e.g. 1042 at 0) would mislabel. It must look up by `allocation.saleId`.
- `CollectionCubit` gains: a `mode` (oldestFirst | chosen), a `Map<int, Money>` of per-row amounts,
  a per-row `FieldError`, and the pool (`amount − Σrows`). `amountChanged` keeps last-valid (already a
  needed collection-sheet change). `addCollection` must take **explicit** allocations (not just an
  amount); the closed-id list = rows where split == `remaining`, indexed against `Statement.open`.
- `open.length == 1` hides the whole chooser (plain collection sheet) — the (single) state.
- No `--p-*` colour proposals: pool/row tints all map to existing `--c-primary-container` /
  `--c-success-container` / `--c-danger-container`.
- New `AppIcons`: `coins` (e097, pool), `list` (e106, mode toggle) — Lucide, note in handoff;
  `hand-coins` (e5b8, header) already proposed by collection-sheet.
</content>
</invoke>

---

## Variant B

# debts/choose-invoice — variant B log («نفس السهم، مظبوط»)

Family B = most conservative extension. Base = the shipped collection-sheet-B (07b). Do the least new
thing: bolt ONE toggle «الأقدم الأول | اختار فاتورة» onto the as-built sheet; chosen mode reveals selectable
InvoiceLedgerRows (leading dot, no chevron); excess spills oldest-first so «كل المتبقي» keeps meaning.
No split. Confirm = the ordinary (non-danger) PaymentAllocationPreview + default-primary «تأكيد الدفعة».
`open.length==1` hides the chooser. Error uses the kit CalloutPanel for the stale-pick case.

## frontend-design plan (brand FIXED — tokens locked, light only)
- **Color:** no new colour. `--c-primary`/`--c-primary-ink` (toggle fill, selected dot, chosen tint),
  `--c-danger-ink` (remaining / still-owes), `--c-success-ink` + `--c-success-container` («هتتقفل», «خالصة»),
  `--c-surface`/`--c-outline-variant` (preview container, rows), `--c-warning-*` (CalloutPanel stale-pick).
- **Type:** Cairo only. Money frame (amount bold + «ج.م» ~0.5× SemiBold). Reuse the collection-sheet-B
  `.m` tiers. No display face; this is Operate-mode density.
- **Layout:** the collection-sheet-B sheet, unchanged order, + a segmented toggle directly under the
  sheet header and (in chosen mode) a selectable open-invoice list between toggle and amount field.
  ```
  [handle]
  [glyph] تسجيل دفعة / ورشة الحاج مجدي · عليه 1,500 ج.م
  [ الأقدم الأول | اختار فاتورة ]        ← CustomSegmentedControl (NEW, one bolt-on)
  ── chosen mode only ──
  (•) فاتورة 1057   20 سبتمبر · ... · متبقي 1,000   ← selectable InvoiceLedgerRow, leading dot, no chevron
  ( ) فاتورة 1042   ...
  المبلغ *  [ 1,300 ] ج.م
  [كل المتبقي·1,500] [500] [1,000]
  التوزيع · من الفاتورة المختارة   ← header reworded off «الأقدم الأول» when directed
    فاتورة 1057  هتتقفل 1,000   (chosen first)
    فاتورة 1042  هتتقفل 300     (oldest-first spill)
  المتبقي عليه بعد الدفعة  → 200 ج.م / خالصة
  [ تأكيد الدفعة ]
  ```
  Alignment: RTL logical; amount LTR in field; every amount `bdi`/`.ltr`.
- **Principles:** one surface, no stacked picker; the toggle is the only new control; the directed order
  (chosen → oldest-first) is shown IN the existing preview, not a new widget.

## review against brief (did I default?)
- Toggle under header, not a new route or stacked sheet → matches audit "inline reveal". Good.
- Selectable rows = InvoiceLedgerRow with a leading dot instead of chevron → reuses statement-A's row,
  no new structural kit. Good.
- «كل المتبقي» kept meaning via spill, not cap → audit "spill, not cap". Good.
- Confirm is NON-danger (debts never passes primaryTone) — don't copy the sibling void's red footer. Good.
- No ALL-CAPS, no 01/02, no emoji, no gradient. Money frame is the one money convention. Good.
- Risk of default: a radio list can read generic. Mitigate: the dot is a tonal primary fill with a check
  (reuses the «هتتقفل» check glyph), rows carry the real plate + remaining so they're dense, not a bare list.

## data (real current-main models — DebtInvoice{id,createdAt,plate,total,paid,remaining})
ورشة الحاج مجدي · 010 1234 5678 · عليه 1,500 ج.م. Open: فاتورة 1057 (20 سبتمبر · لوحة ر ط ب 4471 · متبقي
1,000), فاتورة 1042 (15 سبتمبر · دفع 200 من 500 · متبقي 300), فاتورة 1071 (17 أكتوبر · متبقي 200). Customer
is asking about 1057 → owner directs the money there first.

## states
editing (oldest-first default, chooser hidden) · populated (chosen 1057, 1,300 directed: 1057 closes,
spill closes 1042, still owes 200) · validation (5,000 > 1,500 → «أكبر من المتبقي عليه», preview kept,
footer off) · confirm (كل المتبقي 1,500 directed → all close → «خالصة», footer on) · saved (statement
un-dimmed + snackbar collectionSavedClosedOne) · error (stale pick: CalloutPanel «الفاتورة اللي اخترتها
اتقفلت دلوقتي» + «اختار فاتورة تانية»).

## proposed ARB (Egyptian register, quoting existing keys)
- reuse: allocationHeader, owesAfterPayment, confirmPayment, payAll, fieldAboveRemaining, allocationCloses
  «هتتقفل», allocationLeft, saleBadgePaidOff «خالصة», collectionSavedClosedOne.
- new: allocModeOldest «الأقدم الأول» · allocModeChoose «اختار فاتورة» · allocationHeaderDirected
  «التوزيع · من الفاتورة المختارة» · allocOldestHint «بتتوزع من الأقدم للأحدث» · staleInvoiceClosed
  «الفاتورة اللي اخترتها اتقفلت دلوقتي» · staleInvoiceClosedBody «اختار فاتورة تانية أو سيبها للأقدم الأول».

## single-invoice case (open.length==1)
Not a required section. When one invoice is open the chooser is pointless: hide the toggle + picklist
entirely → the plain collection sheet (the directed order can't differ from oldest-first). One-line note
for eng; no extra `<section>` drawn.

## eng notes (flagged for the decision)
- Stale pick needs a distinct `Failure` (e.g. `InvoiceClosedFailure`) so the view can word
  «الفاتورة اللي اخترتها اتقفلت دلوقتي»; a bare `failure.localized` resolves to `genericError`
  («حصلت مشكلة، حاول تاني») and can't name the stale invoice. `addCollection` re-reads open in-txn.
- `CollectionCubit` gains chosen `saleId?` + `invoiceChosen(id)`; closed-ids index the SAME reordered
  open list (chosen first, then oldest-first) — audit §Data.
- Confirm is non-danger (debts never passes `primaryTone`) — don't copy the sibling void's red footer.

## iterations
- **iter 1** — built all 6 states on the collection-sheet-B tree + one CustomSegmentedControl toggle +
  selectable InvoiceLedgerRows (leading dot, no chevron) + warning CalloutPanel for the stale pick.
  1× sheet: all states read; after-balance visible in populated/confirm. Saved numbers reconciled to
  the 1,300 case (ClosedMany, not ClosedOne — advisor catch). Host drawn as statement-A, not the old
  `.inv` backdrop.
- **iter 2** — 1.3× test: confirm's «خالصة» after-row was pushed BELOW the footer (3 alloc rows +
  picklist overflow). This is exactly the property B won collection-sheet on. Fix: pinned the
  after-balance SummaryRow with the footer in a fixed `.sheet-foot` (flex:none, hairline top) so the
  outcome stays above the fold however tall the body scrolls. Re-rendered 1.3×: after-row visible in
  both. (Flutter: SummaryRow + FormFooter in the sheet's non-scrolling bottom slot.)
- **iter 3** — chips clipped the «1,000» preset at 1.3× under flex-nowrap → reverted to `flex-wrap:
  wrap` (collection-sheet-B's behavior; extra height just scrolls, outcome still pinned). Bumped the
  segmented buttons 44→48px (brief ≥48px touch targets; kit CustomSegmentedControl is ≥48dp). Made the
  pick-row text column an explicit flex column. Then a correctness pass (advisor review):
  - **Picker was squashed, not scrolled.** `.sheet-body` is a flex column so `.picklist`
    (`overflow:hidden`) shrank to a sliver — hidden rows were unreachable. Fix: `.sheet-body > * {
    flex-shrink: 0 }`. Now the body truly scrolls and all open rows show under the toggle.
  - **Consistent open list.** Draw 1042 · 1057 · 1071 in statement oldest-first order in populated,
    validation AND confirm, 1057 selected **in place** (no float-to-top — rows jumping on tap is a
    defect). Only the *preview* reorders chosen-first («من الفاتورة المختارة»). After fix 1 the preview
    can sit below the fold at 1×/1.3×; that's acceptable because the after-balance row is pinned.
  - **Font floor.** Dropped the 10px «متبقي» micro-label from picker rows (trailing danger amount is
    enough); raised `.pick-tag` 10→12px.
  - **Raw hex.** Snackbar was a dark bar + mint `#7CE0A0`. `CustomSnackBar.showSuccess` actually draws
    `AppTone.success` solid + `onSolid` → rebuilt as `--c-success-ink` fill + `--c-on-primary` text/icon
    (no green600/`--c-success-solid` token exists; ink is the closest and AA-safe). No hex outside :root.
  - **Saved host.** Added statement-A's sticky «تسجيل دفعة» footer (balance 200 > 0, "whole screen"
    rule), snackbar raised above it. Made 1042's plate «لوحة ن ص ر 2190» match across picker and host.
  Final render + 1.3× clean, no PROBLEMS; after-row pinned in both.

## kit question for the decision
07b's `CustomNumericInput`+preview+SummaryRow live in the scrolling sheet body today. This variant pins
the `SummaryRow` + `FormFooter` in a non-scrolling bottom slot so the outcome survives the taller directed
sheet at 1.3×. `AppBottomSheet` needs a fixed footer slot that holds both (or `SummaryRow` moves into
`FormFooter`'s region) — a small kit addition, flagged for the decision.
</content>
</invoke>

---

## Variant C

# debts/choose-invoice — variant C (قبل وبعد · bolder rethink · invoice-led single pick)

Family C thesis (directions): a reversal/mutation is a **state change — show the state change, not the
plumbing**. Borrow inventory-maintenance's `StockPreview` «قبل → بعد» idiom: the confirm leads with a
before→after pair so the owner reads the *outcome*. choose-invoice pole = **invoice-led single pick**:
the owner taps the invoice the customer is asking about **first** (chooser leads the sheet), the amount
pre-fills that invoice's «كل المتبقي», the preview shows the directed split with oldest-first spill.
Single-target. **Default-primary footer** (a collection, not a void — debts never passes `primaryTone`).

## Plan (frontend-design plan pass)

Brand is pinned by `brief.md`/`tokens.md` (royal-blue, Cairo, Lucide, light-only, Latin digits, «ج.م»
frame). No palette/type latitude. The design expression goes into **IA + the before→after device + copy**.

- **Color:** code `--c-*` only. Owed amounts in `--c-danger-ink` (the statement/collection convention);
  the picked-invoice selection + footer in `--c-primary`; a closing invoice `--c-success-ink` («هتتقفل»);
  the balance-after at 0 flips to success «خالص الحساب» (no red 0). The before→after pair pills are
  danger-toned (owed money), neutral signed-diff badge — never a new tone.
- **Type:** Cairo only. `TS.bold24/12` money frame on the before→after pair (the single bold moment);
  `TS.bold22/11` on the amount field; `semi`/`medium` on invoice titles; `regular` meta. No all-caps,
  no eyebrows, no one-word accent.
- **Layout — invoice-led (distinct from B's amount-first toggle, A's split editor):**
  ```
  ┌ تسجيل دفعة · ورشة الحاج مجدي · عليه 1,500 ج.م ──(hand-coins)┐
  │ على أنهي فاتورة؟                                             │
  │ ┌○ وزّعها بالأقدم الأول        أقدم فاتورة مفتوحة ───────┐   │  ← oldest-first as the first row
  │ ┌● فاتورة 1057   20 سبتمبر · س ع 441       متبقي 1,000 ج.م┐ │  ← picked (the one asked about)
  │ ┌○ فاتورة 1042   15 سبتمبر · ق ط 2190      متبقي 300 ج.م ┐ │
  │ ┌○ فاتورة 1071   7 أكتوبر · م 741          متبقي 200 ج.م ┐ │
  │ المبلغ  [ 1,200 ]ج.م        chips: كل المتبقي · 500 · 1,000│
  │ ┌ قبل وبعد ───────────────────────────────────────────┐   │  ← the C signature: balance flip
  │ │   عليه دلوقتي   1,500 ج.م                             │   │
  │ │        ↓            أقل بـ 1,200                      │   │
  │ │   هيبقى عليه     300 ج.م                              │   │
  │ ┌ التوزيع · على اللي اخترته ──────────────────────────┐    │  ← directed preview + spill
  │ │ فاتورة 1057   1,000 ج.م  ✓هتتقفل                      │    │
  │ │ فاتورة 1042     200 ج.م  يفضل 100                     │    │  ← spill oldest-first
  │ [ تأكيد الدفعة ]   (ghost: رجوع)                           │
  └──────────────────────────────────────────────────────────┘
  ```
  Drawn over the **dimmed statement (07)** host inside the device frame. Logical order (title start,
  amount trailing). Long → render `--full`.
- **Principles:** reframe the decision from "how much, then where" (B) to **"which invoice, then confirm
  the outcome"**. The chooser *leads*; picking an invoice is one tap that also fills the amount. The
  single bold element is the **before→after balance pair** — the owner reads «1,500 → 300», not a split
  table. The oldest-first default is not lost: it is the *first row* of the same chooser, so one model
  covers both «اختار فاتورة» and «الأقدم الأول» without a separate toggle.

## Review against brief (revise generic tells)

- No cream/serif/terracotta, no dark-acid, no broadsheet, no SaaS-card uniformity — brand fixed, kit sheet.
- Tell check: no ALL-CAPS eyebrow; «على أنهي فاتورة؟» is a plain question header, not a tracked label.
  No `01/02` numbering — invoice ids are real DB numbers, not an invented sequence. Middle dots only where
  the app's own meta uses «·» (`debtorSubtitle`, `salePaidLine`). No gradient pills, no emoji, no «→» in
  button text (the arrow is the `arrowDown` glyph inside the preview device, carrying meaning, not decoration).
- **before→after as the bold moment** (frontend-design "spend boldness in one place") — everything else
  (chooser rows, chips, preview) stays quiet/disciplined. The arrowDown is **stacked** (scale-safe at 1.3×,
  per inventory-maintenance §3), not a horizontal chevron.
- Distinct from B (amount-first + segmented toggle, chooser revealed below; spill) and A (per-row numeric
  split editor + pool + sum check): C is **invoice-first**, single-target, outcome-led.
- Autonomy: never ask. Spill-vs-cap = **spill oldest-first** (keeps «كل المتبقي» meaning). Single, not split.
  Owner Qs go to decision.md, not here.

## Advisor resolutions (applied before coding)
- **editing = oldest-first preselected**, not empty. `CollectionCubit.saleId == null` means oldest-first;
  the first chooser row «وزّعها بالأقدم الأول» is the selected default, the amount/chips/preview behave
  exactly as collection-B, footer enabled once an amount is in. "Chooser leads" is layout order only.
- **«كل المتبقي» always means the customer's total (1,500)** — never relabel the chip. Tapping an invoice
  row writes *that invoice's* remaining into the amount field and deselects the chip. One rule, drawn the
  same everywhere.
- **Scroll body + sticky footer**; chooser rows kept to one tight two-line row; verify the before→after
  pair + footer sit above the fold at 1× and nothing clips at 1.3×. Cut from chooser rows first if tight.
- Data matches the statement-A host behind the sheet: 1042 (15 سبتمبر, 300), 1057 (20 سبتمبر, 1,000),
  1071 (**17** أكتوبر, 200). Oldest order = 1042, 1057, 1071.
- **No ghost button** — single full-width «تأكيد الدفعة» like collection-B. The pair *replaces* the
  `SummaryRow`; don't draw both.

## UX copy (design:ux-copy) — Egyptian register, exact current-main `app_ar.arb` keys

Reused verbatim: `recordPayment` «تسجيل دفعة», `recordPaymentSubtitle` «{name} · عليه {amount} ج.م»,
`statementOwes` «المتبقي عليه», `fieldAboveRemaining` «أكبر من المتبقي عليه», `payAll` «كل المتبقي · {amount}»,
`allocationSubtitle` «{day} · متبقي {amount}», `allocationCloses` «هتتقفل», `allocationLeft` «يفضل {amount} ج.م»,
`confirmPayment` «تأكيد الدفعة», `saleBadgePaidOff` «خالصة»,
`collectionSavedClosedOne` «اتسجلت دفعة {amount} ج.م · فاتورة {number} اتقفلت».

Proposed new keys (list → decision.md), in the app's «آجل/تحصيل» voice, aligned to StockPreview wording:
| key (proposed) | copy | note |
|---|---|---|
| `chooseInvoicePrompt` | «على أنهي فاتورة؟» | chooser header; the owner's real counter question |
| `allocateOldestOption` | «وزّعها بالأقدم الأول» / sub «من أقدم فاتورة» | oldest-first default as the first chooser row (= `saleId==null`) |
| `directedAllocationHeader` | «التوزيع · على اللي اخترته» | `allocationHeader` reworded off «الأقدم الأول» when directed |
| `afterPaymentCard` | «بعد الدفعة» | before→after card title (StockPreview «بعد التوريد» idiom, not «قبل وبعد») |
| `balanceNowLabel` / `balanceAfterLabel` | «دلوقتي» / «هيبقى» | the two pills; after → «خالص الحساب» at 0 |
| `balanceDropBadge` | «أقل بـ {amount}» | neutral signed diff (never «نقص»/«سالب») |
| `collectionStaleInvoice` | «الفاتورة دي اتقفلت من تحصيل تاني · اختار فاتورة تانية» | error: stale pick (in-txn re-read), tells the owner what to do |

## States (6, each a full screen; sheet over dimmed statement)
1. **editing** — chooser leads; «وزّعها بالأقدم الأول» preselected (the `saleId==null` default), amount
   empty, oldest-first preview, footer «تأكيد الدفعة» (enabled once an amount is in). The one-tap default
   is preserved; the chooser merely leads the layout.
2. **populated** — فاتورة 1057 picked (the one asked about), amount auto-filled 1,000 (its «كل المتبقي»);
   before→after «1,500 → 500»; preview 1 row «هتتقفل»; footer enabled.
3. **validation** — amount typed 1,800 > owed 1,500 → field error «أكبر من المتبقي عليه»; preview + pair
   kept at last-valid (1,200).
4. **confirm** — amount 1,200, spill: 1057 closes + 200 spills oldest-first to 1042 («يفضل 100»);
   before→after «1,500 → 300» is the hero; footer «تأكيد الدفعة» ready/emphasized. The outcome-led confirm.
5. **saved** — host statement active + `CustomSnackBar` success «اتسجلت دفعة 1,200 ج.م · قفلت فاتورة 1057».
6. **error** — sheet kept + `CustomSnackBar` error, stale-pick copy; preview kept.

## Iterations log
- (iter 1) plan + copy written; built variant-c.html in chunks (CSS → 6 sections).
- (iter 2) rendered all six + 1.3×. Saw: (a) populated's 4-row chooser + pair + directed preview
  overflowed, scrolling the **picked invoice out of view** in the flagship state; (b) saved hero read
  «فاتورة واحدة مفتوحة» but two stay open after the spill. Fixed: dropped the redundant directed
  preview from populated (the «بعد الدفعة» pair already shows the outcome; the split detail now belongs
  to confirm only) → the selected فاتورة 1057 + amount + pair all read at scroll-top, 1× and 1.3×.
  Corrected saved count to «فاتورتين مفتوحتين» (1042→100, 1071→200, hero 300). No render PROBLEMS at
  1× or 1.3×; confirm's before→after pair stays above the footer at 1.3×.
- (iter 3) advisor caught the real cause: `.sbody` flex children (`.pick`/`.prev`, `overflow:hidden`)
  were **shrinking to 0** and hiding their own rows — not scrolling — so render.mjs reported nothing while
  the picked invoice vanished. Fix: `.sbody > * { flex-shrink: 0 }` (now scrolls like a `ListView`), restored
  the directed preview in populated. Also: chips 36→**48px** + the «كل المتبقي» amount lifted out of the
  10px suffix into the money frame; `.pcur`/`.cur` 10px→**11px** (floor); `.hbtn` 44→48; `.summ`/«تغيير»
  made a 48px+ target; scrim → `var(--c-on-surface)` opacity (matches collection-B), snack → `var(--c-on-primary)`.
  **Collapse rule** (resolves populated-vs-confirm): picking a row keeps the chooser **open** (= populated);
  **editing the amount after a pick collapses** it to the «تغيير» summary (= confirm). Validation is an
  edited amount, so it is drawn collapsed too (and the pick stays visible). Editing uses the real
  `allocationRule` string; error preview gained the 1042 spill row; saved moves the closed 1057 under
  «فواتير خالصة». Footer check-icon dropped to match collection-B.
- (iter 3, final) re-rendered the all-states sheet + 1.3× sheet; no PROBLEMS; chooser scrolls, the pair
  stays above the footer at 1.3×.

## Result vs rubric (self-score)
hierarchy 5 (before→after pair is the single bold moment; confirm collapses the chooser to lead with it) ·
brand 5 (only `--c-*`, Cairo, Lucide, «ج.م» frame, 700 inks) · RTL 5 (logical order, `<bdi>` on every
number/plate/phone, back = chevron-right, stacked arrowDown) · a11y 5 (≥48px rows/chips/footer, body ≥12px,
danger/success inks on surfaces) · density 4 (invoice-led adds the chooser; kept to tight rows + scroll) ·
flutter_cost 4 (reuses collection-sheet-B tree + selectable `InvoiceLedgerRow` + a feature-local
before→after card borrowed from inventory-maintenance `StockPreview`; one `CollectionCubit.saleId?` add) ·
perf 5 (one shadow, no blur/gradient/animation).

## Distinctness (vs siblings)
A = per-row split editor (pool + sum check, multi-target). B = amount-first + segmented toggle, chooser
revealed below, spill. **C = invoice-first**: the chooser leads, a tapped invoice pre-fills its «كل المتبقي»,
and the confirm is an outcome-led before→after balance flip (the inventory-maintenance «بعد» idiom), single
target, spill oldest-first, default-primary footer.

## Owner/eng questions (→ decision.md)
1. Directed collection: **spill** the excess oldest-first (this variant) or **cap** at the chosen invoice?
2. **Single-target** (this variant) or a multi-invoice split?
3. Pre-fill the picked invoice's remaining into the amount on tap (this variant) — or leave the amount as
   typed and only reorder allocation?
4. `CollectionCubit` gains `saleId?` (null = oldest-first, as the first chooser row) + `invoiceChosen(id)`;
   `addCollection` must reorder the open list **chosen-first then oldest-first** and index closed-ids against
   that same reordered list.
5. New ARB keys (listed above) + reword `allocationHeader` to a directed variant when `saleId != null`.

**Stale-pick edge case (the error state):** `addCollection` re-reads the open invoices in-txn, so if the
chosen 1057 was closed by another collection between pick and confirm, the owed total drops to 500 and the
1,200 amount is now > remaining — surfaced as the error snackbar «الفاتورة دي اتقفلت من تحصيل تاني · اختار
فاتورة تانية», the pick kept so «تغيير» re-opens the chooser.
