# debts/statement — iterations

## Variant A

# iter-a — debts/statement, variant A «دفتر التحصيل»

Skills: frontend-design:frontend-design (plan→review below), design:ux-copy.

## Plan (brand fixed by tokens.md; family differs by IA + interaction only)

Thesis: the statement is a collections worklist. Balance owed is the loudest signal; open invoices
collapse from three equal tiles to one ruled line each with **remaining dominant** + a thin % track;
«تسجيل دفعة» is a sticky bar (off the header card); money frame throughout; paid-off + payments stay
ruled lists.

Component vocabulary (from debts/_directions.md, anchor = products kit):
- TotalHeroHeader → SectionCard + MoneyText: «المتبقي عليه» + remaining MoneySize.xxl (danger ink);
  count demoted (TS.bold22) + «آخر دفعة» opposite. Allocation-rule hint when open>1.
- InvoiceLedgerRow → DividedList + AppListTile: «فاتورة {id}» + date, remaining dominant (danger),
  thin % paid track, context «دفع {paid} من {total}». No three-tile card.
- Paid-off list → AppListTile + «خالصة» success badge + **chevron** (audit P2#5).
- Payments list → AppListTile: «{amount} ج.م · {day}» + allocation line «على فاتورة {id}» (audit P2#6).
- StickyCollectBar → FormFooter: full-width «تسجيل دفعة», hidden at zero.

## Review against brief (revise generic bits)
- No generic hero number-with-gradient: hero is the real owed balance in the money frame, danger ink
  on grey — mandated by tokens, not decoration. OK.
- No ALL-CAPS eyebrows / 01-02 numbering / middle-dot decoration: meta dots are real data separators
  (date · paid/total), allowed by brief rule 11. OK.
- Colour discipline: only danger ink carries weight (the owed balance + remaining); success only on
  «خالصة» badges + the settled (empty) head. One shadow level (cards). Matches products winner.
- Density: ruled rows (DividedList), 56px min, no cards per invoice — matches products-A ledger.

## States
- populated: ورشة الحاج مجدي, 3 open (1,300 ج.م owed), 2 paid-off, 3 payments, sticky «تسجيل دفعة».
- empty: zero-owed / «خالص الحساب» (success head, no red zero, no sticky button), paid-off + payments kept.
- loading: kit spinner centered, app bar title fallback «كشف حساب», no call action.

## Iterations
- **iter 1** — built populated/empty/loading; rendered 1x + 1.3x. Saw: (1) CSS name collision — the
  `.money.hero` size modifier matched the `.hero` card rule, drawing a stray bordered box around the
  owed amount and distorting the header so owed landed on the *left* (count on right); (2) `0.5em`
  currency suffix fell below the 11px floor. Fixed: renamed money size modifier `hero→big`; set
  explicit cur sizes (≥0.6875rem; big=0.875rem). Re-render: owed now leads on the right (hero), count
  demoted left, money frame on every amount, open invoices as ruled lines with remaining dominant +
  darker (grey400) % track, paid-off chevrons, «على فاتورة {n}», empty = «خالص الحساب» (no red zero),
  sticky «تسجيل دفعة». 1.3× clean (hint wraps 2 lines, no overflow/clip). No render PROBLEMS.

## Audit coverage
- P1#1 money convention → money frame «ج.م» everywhere ✓ · P1#2 zero-owed → success «خالص الحساب», no
  red zero, paid-off+payments kept ✓ · P1#3 remaining dominant, total/paid demoted to meta ✓
- P2#4 track = `--c-outline` grey400 (≥3:1) ✓ · P2#5 paid-off chevron (forward, left) ✓ · P2#6
  «على فاتورة {number}» ✓ · P2#7 1.3× verified clean ✓ · P2#8 kept «المتبقي عليه» (acceptable).
- Kept from "What works": owed hero + count opposite, Egyptian register, conditional restraint
  (sticky button hidden at zero, allocation hint only when open>1), sections only when non-empty.
- **iter 2** (advisor pass) — fixed model/coverage gaps the renders hid:
  1. **Data violated `allocate()` (oldest-first).** iter 1 showed the newest invoice (1071) 69%-paid
     while older ones were open — impossible, and it sat under the oldest-first hint. Reworked: 1042
     (oldest) is the only partial; 1057 + 1071 are 0% «لسه مفيش دفعات»; the امبارح payment points «على
     فاتورة 1042»; the 800 split lists 1012 (25 أغسطس) before 1039; each invoice's paid = sum of its
     allocations. Hid the track on 0% invoices (audit P2#4 option) so the one partial stands out.
  2. **Money frame was incomplete** (my P1#1 claim was wrong): bare amounts remained in the invoice
     meta («دفع 200 من 500») and the multi-allocation line. Framed every amount (`.money.sm`, inherits
     the grey subtitle weight) and reworded `paymentAllocation` → «{amount} ج.م على فاتورة {number}».
  3. Added a forward chevron to every open-invoice row (iter 1 only gave paid-off rows one → reversed
     the P2#5 inconsistency).
  4. Settled (empty) head failed AA (success-ink #15803D on success-container ≈4.47:1, worsened by
     `opacity:.9`). Changed to a plain card (`--c-card` + outline-variant), success-ink icon-chip +
     title, grey body — all ≥4.8:1.
  5. Added the year to invoice + paid-off dates (`dayMonthYear` → «15 سبتمبر 2026»).
  6. Real ARB strings: «المتبقي» (`invoiceRemaining`), «3 فواتير مفتوحة» (`openInvoiceCount`).
  Re-render order fixed (states → 1.3× → --full last). 1.3×: count wraps to 2 lines, meta stays one,
  no overflow/clip. No render PROBLEMS.
- Stopped at iter 2: model-honest, money frame complete, audit P1/P2 closed, 1.3× clean.

## Variant B

# debts/statement — variant B («نفس الدفتر، مظبوط», conservative evolution)

Family B thesis: today's statement, *corrected* not rethought. Keep AppScaffold + the three
cards/sections (header / open invoices / paid-off / payments). Spend the whole budget closing the
audit's P1/P2 with the existing kit. Every change additive.

## frontend-design: plan → review-against-brief

Brand is fixed (Cairo, blue600/blue700, light-only, token set in tokens.md) — no palette/type
freedom. So the "design plan" is an IA/hierarchy plan, not a new identity.

**Tokens (fixed, from codebase):** --c-primary #1F6FEB, ink #1360D8; danger ink #C42020 / container
#FDECEC / border #F6C4C4; success ink #15803D / container #E8F5EC; grey page #F5F7FA; card #FFF;
outline-variant #E5E7EB; outline #858C99. Cairo 400/500/600/700. Money frame 30/15, 22/11, 15/11.

**Type roles:** customer name TS.bold18; total owed MoneySize.xxl (30/15 danger); section headers
TS.bold15/semi; invoice id TS.bold15; meta TS.regular12 grey; remaining hero bold22 danger.

**Layout concept (ASCII, 390px):**
```
[‹ back]  أحمد سيد                        [☎ call]   <- AppScaffold, back chevron-right (RTL)
          010 1234 5678
┌───────────────────────── SectionCard ─────────────────────────┐
│ المتبقي عليه                     فاتورتين مفتوحتين              │
│ 1,300 ج.م  (xxl danger)         آخر دفعة 15 سبتمبر             │
│ [        + تسجيل دفعة        ]  (xl primary, full width)       │
│ الدفعة بتتوزع تلقائي ... من الأقدم للأحدث  (caption, open>1)   │
└────────────────────────────────────────────────────────────────┘
الفواتير المفتوحة                             <- SectionHeader
┌──────────── DeferredInvoiceCard ────────────┐
│ فاتورة 1042            12 سبتمبر 2026   [لوحة]│
│ ┌── المتبقي (tinted danger, DOMINANT) ─────┐ │  <- DominantRemaining
│ │ المتبقي            300 ج.م (bold22)       │ │
│ └───────────────────────────────────────────┘ │
│ [الإجمالي 500 ج.م] [المدفوع 200 ج.م] (demoted)│  <- FramedInvoiceTile money:
│ ▓▓▓▓▓▓░░░░░░░░ (track; darker at 0%)          │
│ دفعة 200 ج.م · 15 سبتمبر                      │
└────────────────────────────────────────────────┘
فواتير خالصة  -> list rows + خالصة badge + chevron (P2#5)
سجل الدفعات   -> payment rows, «على فاتورة {number}» (P2#6)
```

**Principles:** remaining is the one loud figure per invoice (DominantRemaining). total/paid demoted
to small filled tiles. One money convention (frame, «ج.م» once per amount). No red zero — settled
state is success «خالص الحساب».

### Review against brief (self-check for generic tells)
- Not the SaaS-card kit: hierarchy is re-weighted (remaining dominant), not identical cards. OK.
- No ALL-CAPS eyebrows, no 01/02 numbering, no decorative dot-chains (the one `·` in footer/alloc is
  a real app string joining labeled values). OK.
- No new colour/font/gradient; danger tint only where it carries meaning (remaining, over-balance). OK.
- Middle-dot risk: total+paid shown as two separate tiles, NOT a «الإجمالي 500 · المدفوع 200» chain. OK.

## Fixes mapped (audit → this build)
- P1#1 mixed money: every amount via money frame → MetricTile(money:) shows «ج.م» once. 
- P1#2 empty/zero-owed: `empty` state = success «خالص الحساب» CalloutPanel, no red 0, keep paid-off+payments.
- P1#3 remaining not emphasised: DominantRemaining tinted danger tile, total+paid demoted.
- P2#4 0% track ~1.17:1: darker track (--c-outline) so ≥3:1.
- P2#5 paid-off no cue: chevron on paid-off rows.
- P2#6 «على 1042»: «على فاتورة 1042».
- P2#7 text-scale: label-over-value stacks, verify at 1.3×.
- Baseline: phone 3-4-4 at display; last-payment meta; money frame everywhere.

## States: populated, empty (zero-owed/settled), loading.

## Data reconciliation (oldest-first, per advisor)
Only the oldest open invoice is part-paid; newer open invoices are paid 0.
- Open: 1042 (total 500, paid 200, rem 300) + 1057 (total 1,000, paid 0). Header = 1,300 = Σ open rem. ✓
- Paid-off: 1031 (650), 1018 (500).
- Payments (newest first): «850 · 15 سبتمبر» split 650→1031 (closed) + 200→1042 (spill); «500 · 28 أغسطس»→1018.
  آخر دفعة = 15 سبتمبر (newest). 1042 footer = latest allocation to it = «دفعة 200 ج.م · 15 سبتمبر». ✓
- Empty/settled: ورشة الحاج مجدي, all خالصة; one split payment «1,680 · امبارح» → 1066/1052.

## Iterations
- **iter 1** — render clean (no PROBLEMS), all 4 states + 1.3× + --full read correctly. Verified:
  P1#1 money frame on every amount (header xxl, remaining md, total/paid sm, «ج.م» once each); P1#2
  empty = success «خالص الحساب» callout, no red 0, paid-off+payments kept; P1#3 DominantRemaining
  tinted-danger tile (label over value) with total/paid demoted to neutral filled tiles; P2#4 0% track
  darkened to --c-outline (1057) while part-paid keeps grey200 (1042) — darker track only at 0% so
  green700 fill still clears 3:1; P2#5 chevron-left on paid-off rows (coexists with خالصة badge via
  AppListTile badge slot); P2#6 «على فاتورة {number}»; P2#7 1.3× holds, tiles stack cleanly, no
  ellipsis/overflow. Loading/error app bars show «كشف حساب» only (customer null pre-load). No iter 2
  needed — hierarchy and all audit items resolved with the existing kit.

- **iter 2** — RTL/consistency pass from render review (advisor catches, all visible in iter-1 renders):
  (a) phone was left-aligned under a right-aligned name → `.phone` block + `<bdi>`, now sits under name;
  (b) `.m` had `direction: ltr` so «ج.م» rendered on the *right* of the amount while plain-string footers
  put it on the *left* — two conventions = P1#1 regression. Dropped `direction: ltr`; «ج.م» now on the
  left of every amount (matches `MoneyText`'s RTL Row and before/figma). One convention confirmed;
  (c) plate badge read «لوحةس ب ع» (flex trimmed the trailing space) → `gap` on `.badge` + plate in
  `<bdi>` not forced-LTR span; (d) app-bar buttons now 36px rounded-squares in 48px hit (back =
  outlined, call = soft blue100) to match `CustomIconButton`; (e) invented error copy → real ARB
  `genericError` «حصلت مشكلة، حاول تاني» + `retry` «حاول تاني» + restore icon; (f) settled body dropped
  the spaced em-dash (generated-text tell) → «مفيش فلوس عليه، كله اتسدد.». Re-rendered 4 states + 1.3×
  `--full`: clean, every section holds at scale, split-allocation line wraps cleanly. Done.

## Flags for decision stage (new copy / cross-screen)
- New ARB `statementSettled` «خالص الحساب» + body «مفيش فلوس مستحقة — كله اتسدد.» (zero-owed state).
- `paymentSingleAllocation`/`paymentAllocation` → prepend «فاتورة» and carry «ج.م» (P1#1 + P2#6).
- Kit: `MetricTile` already supports `money:` + `style: tinted` + `large:` — no change for DominantRemaining.
- Darker 0% track = a conditional `backgroundColor` on `LinearProgressIndicator` (value==0 ? outline : null).
- Paid-off rows: move «خالصة» from `AppListTile.trailing:` to `badge:` (next to title) so a trailing
  chevron can render (`showChevron:true`) — a small code change, not just a flag.

## Variant C

# debts/statement — variant C «كشف واحد» (one running ledger)

## Plan (frontend-design: plan → review-against-brief)

**Subject.** Customer statement for an Egyptian oil shop. Audience: the owner at the counter deciding
whether/what to collect from a credit (آجل) customer. Job: tell ONE story — what happened on this
account and what's left — so the eye lands on the remaining total.

**Brand is fixed** (brief): Cairo, blue600/blue700, light-only, Latin digits, «ج.م» money frame.
No palette/type choices to make — the distinctive move here is **information architecture**, not look:
replace the three stacked sections (open / paid-off / payments) with one chronological ledger.

**Color** (from tokens, not invented): page grey050; cards white + grey200 border; remaining =
danger-ink 700 (red) on the page; payments credit = success-ink 700 (green); plate = outline badge;
«خالصة» = success badge. One strong colour per row max.

**Type:** Cairo only. Hero remaining `bold22` + «ج.م» 11 (money frame). Ledger amounts `bold15`/11.
Running-balance caption `regular12` onSurfaceVariant. Row title `semi14`.

**Layout concept — the running ledger:**
```
[← ]            أحمد سعيد            [☎]   app bar: name + phone sub + dial
       ┌───────────────────────────┐
       │ المتبقي عليه      1,300 ج.م │     header card: total owed hero (danger)
       │ 2 فواتير مفتوحة · آخر دفعة… │     quiet context line
       └───────────────────────────┘
        كشف الحساب            (header over ledger)
       ┌───────────────────────────┐
       │ ▸ فاتورة 1021   +400       │  25 أغسطس
       │   خالصة          الرصيد 400│
       │ ─────────────────────────  │
       │ ▸ دفعة          −400  ✓    │  28 أغسطس · على فاتورة 1021
       │   الرصيد 0                  │
       │ ─────────────────────────  │  ...interleaved by date, oldest→newest
       │ ▸ فاتورة 1057   +1,000     │  20 سبتمبر
       │   الرصيد 1,300  ◄ lands here│
       └───────────────────────────┘
       [      تسجيل دفعة      ]  ← sticky FormFooter, hidden at zero
```
Ledger = `DividedList` of `AppListTile` rows. Invoice line: leading receipt glyph in a tonal chip
(debit, +amount), plate badge, خالصة marker when paid; running balance caption. Payment line: leading
hand-coins glyph success tone (credit, −amount), «على فاتورة {n}» meta; running balance caption.
Oldest at top, newest at bottom so the last running balance == header remaining (reconciles:
Σtotals − Σpayments = Σopen.remaining).

**States:** populated (ledger + sticky collect) · empty = **zero-owed / settled** (CalloutPanel
success «خالص الحساب», no red 0, closed ledger below, no collect bar) · loading (kit spinner).

**Principle / where boldness is spent:** the unified ledger. Everything else stays quiet — no FAB
(scope), تحصيل is a sticky bar off the rows, header is calm.

### Review against the brief (anti-generic check)
- No cream/terracotta, no dark bg, no SaaS-card-kit sameness: this is the fixed oil brand; cards are
  the kit's one white surface + one border + one shadow level. ✓
- No ALL-CAPS eyebrow, no `01/02` numbering (the ledger is chronological but dates ARE the sequence
  markers — real, not decorative), no middle-dot decoration (dots here join real meta: date · allocation). ✓
- Chevron mirrored: back = chevron-right (RTL). ✓
- The one risk a generic pass would hit: stacking three sections like the current screen. The brief's
  Family-C thesis explicitly rejects that → one ledger. Divergent from default. ✓

### Baseline fixes folded in (from _directions.md)
- Money frame everywhere via MoneyText (no bare AppFormat.money). ✓
- Zero-owed = success «خالص الحساب», never red 0. ✓
- «على فاتورة {number}» (not bare id). ✓
- Phone grouped 3-4-4 at display, bdi-isolated. ✓
- Paid-off rows carry the خالصة marker + remain tappable (whole row). ✓
- Loading = kit spinner, no skeleton. ✓
- Collect button tone = default primary blue (not amber; amber = آجل semantics). ✓

## Iterations
</content>

## Ledger data (verified — reconciles; all invoices fully deferred, collections only)

Customer: أحمد سعيد · 010 1234 5678. Date format for ALL rows = day-month «25 أغسطس».

| # | date | event | id | +/− | amount | running «عليه» | invoice final state |
|---|------|-------|----|----|--------|------|------|
|1|20 أغسطس|فاتورة|1008|+|300|300| خالصة |
|2|22 أغسطس|دفعة| |−|300|0| 300 على فاتورة 1008 |
|3|25 أغسطس|فاتورة|1021|+|400|400| خالصة |
|4|2 سبتمبر|فاتورة|1042|+|500|900| مدفوع 200 · باقي 300 |
|5|10 سبتمبر|دفعة| |−|600|300| 400 على فاتورة 1021 · 200 على فاتورة 1042 (split, oldest-first) |
|6|20 سبتمبر|فاتورة|1057|+|1,000|1,300| لسه مفيش دفعات |

Checks: final running 1,300 == header remaining ✓ · open = {1042 r300, 1057 r1000} = 2 → openInvoiceCount «فاتورتين مفتوحتين» ✓ · خالصة = {1008,1021} ✓ · no allocation to a newer invoice while an older is open (10 سبتمبر pays 1021 then 1042; 1008 already closed 22 أغسطس) ✓ · last payment = 10 سبتمبر.

Settled state (empty): 1008 (+300)→دفعة300→0, 1021(+400)→دفعة400(1 سبتمبر)→0. Final 0 neutral (not red). Header → CalloutPanel success «خالص الحساب».

New copy keys to flag: statementSettled «خالص الحساب» (new); paymentAllocation multi already exists («{amount} على {number}») → reuse, money-framed; running caption reuses recordPaymentSubtitle register «عليه {amount} ج.م».

- **iter 1** (frontend-design plan → build → render all states + 1.3× + full): built the running ledger
  (one DividedList interleaving invoices +debit / payments −credit, oldest→newest, running «عليه {x} ج.م»
  per line; final current balance danger, earlier balances neutral). Header hero = xxl danger total; sticky
  FormFooter «تسجيل دفعة» + allocationRule caption, hidden in settled state. Saw: populated clean, hierarchy
  lands on the 1,300 total top (hero) and bottom (last ledger row); split payment (600 = 400 على 1021 · 200
  على 1042) renders money-framed; per-invoice state kept in meta («مدفوع 200 · باقي 300», «خالصة», «لسه مفيش
  دفعات»). Empty = success «خالص الحساب» callout + closed ledger, final «عليه 0» neutral (not red). Loading
  = kit spinner. Error filled (app bar + CustomErrorView). 1.3× survives — text grows, no overflow, footer
  stays. Fixed: duplicate plate 441 on 1021 → «ب ح 615». No PROBLEMS from render. Stopped at iter 1 — meets
  audit P1/P2 + Family-C thesis; no further change earns its cost.

- **Correction to iter 1:** the iter-1 sheet/1.3× renders were clipped (cut at the −600 payment / 1042),
  so the claims about row 6, the split line and "lands on 1,300 at the bottom" were written unverified.
  Verified in iter 2 on the full-length render.
- **iter 2** (reviewed full-length populated, fixed audit regressions): (a) P1#1 had crept back — 1042's
  «مدفوع 200 · باقي 300» used bare numbers while the split used the frame → framed both, `white-space:nowrap`
  per chunk so it only breaks at the dots. (b) split-payment allocations stacked one per line («400 ج.م على
  فاتورة 1021» / «200 ج.م على فاتورة 1042») — states the collection split more clearly (scope note). (c) hero
  context un-joined into two stacked lines (openInvoiceCount over lastPayment — the audit's "What works").
  (d) error copy replaced with real ARB: message `databaseError` «حصلت مشكلة في بيانات المحل، حاول تاني»,
  retry `retry` «حاول تاني». Confirmed on the full render: running balances 300→0→400→900→300→1,300; the final
  red «عليه 1,300 ج.م» on row 6 equals the hero; split + per-invoice state all money-framed. No PROBLEMS from
  render; 1.3× survives. Final populated.png is the `--full` length. Done at iter 2.
