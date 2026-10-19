# debts/void-payment — iterations

Merged build logs for variants a, b, c. Decision: see decision.md (winner b, effort S).

---

# debts/void-payment — variant A «الكشف بالتفصيل» (dense / power-user)

Family A: the owner authorises a ledger mutation, so **show the mutation** — itemised, not prose.
For void-payment the mutation is the **re-open arithmetic**: each invoice the voided collection had
paid shows المتبقي **now → after** with `+{amount}`, warning «هتتفتح تاني» on re-opening (paidOff→open)
rows, closed by a **danger** `SummaryRow` «المتبقي عليه بعد الإلغاء». No block state (dropping
allocations only lowers `paid`, so any collection is safely voidable — audit).

## frontend-design plan → review-against-brief

- **Colour:** brand-fixed, light-only. Danger confined to 3 places (header icon badge, primary button,
  after-money summary) — «no wall of red» (audit). Re-open badge is **warning** amber, not red. Rows,
  arithmetic chrome stay neutral/`--c-card`. Nothing invented.
- **Type:** Cairo only, `TS`-mapped. Money frame = number + «ج.م» half-size SemiBold. After-balance is
  the loudest number (danger `MoneyText` md/xxl); per-row new-remaining danger md dominant, now-value muted.
- **Layout:** `showModalBottomSheet` over the dimmed statement (07). Sheet = `SheetHeader`(danger) →
  re-open list (toned/bordered container, `PaymentAllocationPreview` run in reverse) → danger `SummaryRow`
  → `FormFooter(primaryTone: danger)` + ghost «رجوع».
- **Review vs generic:** no eyebrows, no 01/02, no middle-dot decoration (the `·` here is real meta:
  plate · date, matching statement-A). The dense itemised ledger is the statement/products winning idiom
  carried to the confirm — a deliberate family-A choice, not a default card kit. ✓

## Data (real current-main models: Payment, Allocation, Statement, DebtInvoice)

Host: **ورشة الحاج مجدي** · 010 1234 5678 (statement-A host). Voiding a `source:'collection'` payment of
**1,000 ج.م · امبارح**, allocated oldest-first: 700 → فاتورة 1012 (closed it), 300 → فاتورة 1042 (part).
- فاتورة 1012: total 700, was paid 700 → **خالصة**; after void remaining **700** → re-opens (badge).
- فاتورة 1042: total 600, was paid 300 (remaining 300); after void remaining **600** → stays open (no badge).
- Untouched open فاتورة 1071 remaining 450 (shows in done hero). Customer remaining now 750 → after **1,750**
  (= 750 + 1,000). Always danger money (never «خالصة» branch — audit).

This mixes **both** idioms: a state-flip (خالصة → 700, badge) and a pure arithmetic grow (300 → 600, no badge).

## Copy (design:ux-copy, Egyptian register, quoting existing ARB)

- title `voidCollectionTitle` «إلغاء التحصيل» · subtitle = `paymentTitle` shape «1,000 ج.م · امبارح»
- re-open header `voidReopenHeader` «الفواتير اللي هتتفتح تاني»
- row remaining `invoiceRemaining` «المتبقي»; `badgeReopens` «هتتفتح تاني» (warning)
- summary `owesAfterVoid` «المتبقي عليه بعد الإلغاء» (mirrors `owesAfterPayment`), danger
- primary «إلغاء التحصيل» (one noun «التحصيل» in title+button+snackbar); ghost «رجوع» (never «إلغاء»)
- done snackbar `collectionVoidedClosedMany` «اترجع تحصيل 1,000 ج.م · فاتورتين اتفتحوا تاني»
  (mirrors `collectionSavedClosedMany`)
- error = `failure.localized` inline «حصل خطأ، حاول تاني»; footer → `retry` «حاول تاني»

## States: confirm · inProgress · done · error

- **confirm** — dimmed statement behind; sheet: danger header, re-open list (2 arithmetic rows),
  danger summary 1,750, footer «إلغاء التحصيل» / «رجوع».
- **inProgress** — footer `isLoading` spinner; rows + badges dimmed; «رجوع» disabled.
- **done** — sheet popped; statement re-emitted: hero «المتبقي عليه 1,750», 1012/1042 back under الفواتير
  المفتوحة, سجل الدفعات row gone; danger→success `CustomSnackBar` with the void mirror copy.
- **error** — sheet stays; inline danger failure line above footer; footer primary → «حاول تاني».

## Iterations

- iter 1 (plan): wrote plan above; data + copy fixed before coding.
- iter 2 (build + render): built 4 states from collection-sheet-B's CSS (sheet-over-dimmed-host,
  money frame, badge, after-row, footer) + statement-A's ledger/track idiom. Advisor grafts applied:
  (a) `Payment.source` made visible — done-state «سجل الدفعات» shows a `source:'sale'` مقدّم فاتورة 1071
  row with **no void** + hint «مقدّم الفاتورة · بيتلغي معاها»; (b) paid-off now-state is success «خالصة»,
  never a red 0; (c) now→after uses `chevron-left` (in-kit) not the tofu arrow, each value its own
  `<bdi>` MoneyText; plate on every row (statement graft #3); (d) voided the **latest** payment
  (sidesteps open-Q2), host hero 750→1,750 consistent before/after; (e) snackbar verb matches button
  «اتلغى التحصيل…», inline error = real `genericError` «حصلت مشكلة، حاول تاني», no «حاول تاني» twice.
  Render: no PROBLEMS, all 4 states clean. Read sheet PNG — reads as intended.
- iter 3 (polish, final render): signed delta forced `dir:ltr` (`+700`/`+300` stay ordered). Advisor
  round-2 fixes: (1) **token-purged** the snackbar + spinner — raw `#11271A`/`#fff`/`#7EE2A8`/rgba gone;
  snackbar = `--c-success-ink` on `--c-on-primary` (CustomSnackBar success), spinner = `--c-on-primary`
  ring with `border-right-color:transparent`; grep confirms no raw hex/rgba in screen CSS. (2) **done
  now shows the sticky «تسجيل دفعة» footer** (statement-A always shows it while owed > 0), snackbar floats
  above it. (3) 1071 open-row date → `dayMonthYear` «18 أكتوبر 2026» (payment-row «· امبارح» stays
  `relativeDay`). (4) hint → one phrase «بيتلغي مع الفاتورة». Re-rendered 4 states + 1.3× confirm: no
  PROBLEMS, sheet body scrolls, nothing clipped, footers ≥52px. Final.

---

# debts/void-payment — variant B «نفس السهم، مظبوط»

Family B: most conservative extension. Do the least new thing. The void is the shipped
collection-sheet idiom run in reverse — same AppBottomSheet shell, danger-toned, reusing
PaymentAllocationPreview literally with «هتتفتح تاني» where §13 reads «هتتقفل», closed by a
danger SummaryRow. One noun «التحصيل» in title/button/snackbar. Secondary «رجوع», never «إلغاء».

## frontend-design plan

Brand is FIXED (brief §Product): blue600 #1F6FEB, Cairo, Lucide, light-only, Latin digits,
«ج.م» money frame. No palette/type freedom to spend — the design axis is interaction &
hierarchy, not aesthetics. So the plan is a token-reuse plan, not a new identity.

- **Color:** code `--c-*` only. Danger (red700 ink / red600 fill) carried by header icon tile +
  primary button + after-money ONLY — not a wall of red. Re-open badge = warning (amber, the
  آجل colour), per direction. Everything else neutral/card.
- **Type:** Cairo per `TS`. Sheet title bold18-ish, money frame SemiBold number + half-size «ج.م».
- **Layout:** the shipped sheet idiom (collection-sheet-B), mirrored:
  ```
  [ drag handle ]
  SheetHeader(danger)   rotate-ccw ⟳ | إلغاء التحصيل / 1,300 ج.م · 15 سبتمبر
  one prose consequence line (danger-ink, light): الدفعة هترجع والفواتير دي هتتفتح تاني
  ┌ reverse PaymentAllocationPreview (toned container) ─────────┐
  │ header: الفواتير اللي هتتفتح تاني                            │
  │ فاتورة 1042 · ل ن ر ٥٦٧٨    +300 ج.م   [هتتفتح تاني] (warn) │
  │ فاتورة 1057 · ق ب ج ١٢٣      +1,000 ج.م                      │
  └────────────────────────────────────────────────────────────┘
  SummaryRow(danger): المتبقي عليه بعد الإلغاء        2,299.50 ج.م
  FormFooter: [ إلغاء التحصيل ](danger)   [ رجوع ](ghost)
  ```
- **Principles:** spend boldness in one place — the after-balance going UP. Restraint = the brief
  (family B). Outcome-legible copy; active Egyptian voice matching «خالصة»/«قرب يخلص».

## Review-against-brief (did the plan drift to a generic default?)

- No ALL-CAPS eyebrow, no 01/02 numbering, no middle-dot decoration (the «·» is real meta:
  amount · date, invoice · plate — legitimate), no gradient pills, no emoji. ✓
- Not the SaaS-card kit: one shadow (the sheet), tonal container for the preview, not identical
  cards. ✓
- Danger used as signal, not mood (rule: header icon + button + after-money only). Warning for
  re-open (آجل colour) avoids a wall of red. ✓
- Conservative = the brief's explicit ask for this family; faithfully reuses the shipped winner
  rather than inventing. The one memorable element is the money that grows, not decoration. ✓

## Data (realistic, from real models — Payment/Allocation/Statement/DebtInvoice)

Customer أحمد سيد · 010 1234 5678 (consistent with statement/collection examples). Voiding a
collection of 1,300 ج.م from «15 سبتمبر», allocated oldest-first:
- فاتورة 1042 (total 300) got 300 → paidOff → re-opens +300, badge «هتتفتح تاني».
- فاتورة 1057 (total 1,999.50) got 1,000 → still open, remaining 999.50 → grows +1,000.
After-balance = current عليه 999.50 + 1,300 = **2,299.50 ج.م** (always danger, never «خالصة»).

## States
- confirm — sheet over dimmed statement.
- inProgress — footer spinner; rows + badges dim.
- done — sheet popped; statement re-emits (row gone, 1042+1057 both under الفواتير المفتوحة,
  hero «المتبقي عليه 2,299.50», sticky «تسجيل دفعة» back); CustomSnackBar «اتلغى التحصيل · 1,300 ج.م».
- error — inline `failure.localized` line in the sheet; footer primary → retry (no block path).

## Advisor fixes folded in before coding
- Data made physically possible: voided collection dated **22 سبتمبر** (after both invoices it paid).
  1057 is an آجل sale with a 500 at-sale down-payment (source:'sale') + the 1,000 collection
  allocation → remaining 999.50 now, 1,999.50 after void. 1042 total 300, paidOff → re-opens +300.
  after = 999.50 + 1,300 = 2,299.50. Verified across confirm/done/snackbar.
- Plates use Latin digits + Arabic letters, matching statement-A (`ج ن ب 507`, `ق ر م 318`).
- Reverse PaymentAllocationPreview keeps BOTH row kinds: paidOff → warning badge «هتتفتح تاني»;
  still-open → neutral mirror of §13's «يفضل» as «يبقى عليها 1,999.50 ج.م». Row amount tone = neutral
  (not green = good-news, not red = reserved). `+` wrapped `.ltr` so it doesn't reorder.
- Consequence line is neutral (`--c-on-surface-variant`), conditional (names the re-opening invoice,
  not «الدفعة هترجع» which read as cash-back). Preview header reworded truthful for both rows:
  «التحصيل هيترجع على الفواتير دي».
- source:'sale' row drawn in the done statement: «مقدّم فاتورة 1057», no chevron, info hint
  «المقدّم بيتلغي مع الفاتورة»; the surviving collection «441 ج.م على فاتورة 1012» is tappable (chevron).
- Snackbar = (message only, no action); mirrors `collectionSavedClosedOne`:
  «اتلغى تحصيل 1,300 ج.م · فاتورة 1042 اتفتحت تاني». inProgress disables «رجوع» too.
- error line quotes the real `genericError` «حصلت مشكلة، حاول تاني»; retry primary = `retry` «حاول تاني».

## Iterations
- **iter 1** — rendered confirm/inProgress/done/error + confirm@1.3× + done --full. Clean exit, no
  PROBLEMS. Sheet reads cleanly: danger header/button/after-money only, warning re-open badge, neutral
  preview. 1.3× survives — after-row and footer stay above the fold, badge wraps, no overflow. Full done
  shows sticky «تسجيل دفعة» returning under the success snackbar, and the sale-vs-collection row contrast
  legible.
- **iter 2** — advisor review caught 5 issues; fixed all: (1) two raw colours removed — snackbar icon →
  `--c-success-container`, footer spinner → `--c-danger-border`/`--c-on-primary` (hex/rgba grep now clean
  outside :root + template chrome/shadows); (2) hero count demoted to one-line `0.75rem/500/variant` (was
  statement-A's raw `1.375rem/700` competing with the owed amount); (3) copy — preview header →
  «الفواتير اللي كان عليها التحصيل ده» (truthful for the re-opening and the growing row, no cash-back
  implication), consequence → «فاتورة 1042 هترجع مفتوحة، والمتبقي على أحمد سيد هيزيد.»; (4) done open rows
  gained the §7 % track (1042 darkened-at-0%, 1057 ~20%) + hero allocation hint (open>1); (5) error state
  keeps the danger after-balance above the inline error line so retry isn't blind. Plus the dimmed host
  collection row got the paymentAllocation meta + chevron to share the done collection row's anatomy.
  Re-rendered all states + 1.3× + done --full: clean exit, no PROBLEMS, layout still survives 1.3×. Shipped.

---

# iter-c — debts/void-payment, family C «قبل وبعد»

## Plan (frontend-design pass 1)

**Subject.** A danger confirm sheet, drawn over the dimmed customer statement (07), that reverses one
`source:'collection'` payment. Audience: one Egyptian oil-shop owner at the counter. Primary job: let him
read the **outcome** of the undo — who he will owe again — before he taps, then confirm.

**Brand is fixed** (light-only, blue `#1F6FEB`, Cairo, Lucide, «ج.م» money frame). No palette/type freedom
to spend; the distinctiveness axis the direction assigns family C is **information architecture**: the
confirm leads with a before→after state pair, not plumbing.

**Color** — code tokens only. Danger confined to: the header `rotate-ccw` tile, the «بعد» balance state,
the after `SummaryRow`, the primary button. Re-open flip badge = **warning** (آجل colour), never red — no
wall of red. Everything else neutral/card.

**Type** — Cairo only, `TS` scale. Hero before/after amounts = money frame (bold + half-size «ج.م» semi).

**Layout concept (the thesis).**
```
dimmed statement host (hero now reads «خالص الحساب»)
┌──────────── AppBottomSheet (drag handle) ────────────┐
│ [rotate-ccw danger tile]  إلغاء التحصيل               │  SheetHeader danger
│                           800 ج.م · امبارح            │
├──────────────────────────────────────────────────────┤
│  BEFORE→AFTER PAIR  (StockPreview idiom, stacked)     │
│   قبل:  ✓ خالص الحساب        (success pill, full-w)   │
│          ↓  (arrowDown)                               │
│   بعد:  عليه 800 ج.م         (danger pill, full-w)    │
├──────────────────────────────────────────────────────┤
│  الفواتير اللي هتتفتح تاني        (section label)      │
│   فاتورة 1012 · لوحة ب ع ٢١٩٠                          │
│      خالصة → مفتوحة   [هتتفتح تاني]        +500 ج.م    │  state-flip row
│   فاتورة 1039 · لوحة ط ر ٤٤١                           │
│      خالصة → مفتوحة   [هتتفتح تاني]        +300 ج.م    │
├──────────────────────────────────────────────────────┤
│  SummaryRow  المتبقي عليه بعد الإلغاء        800 ج.م   │  danger
├──────────────────────────────────────────────────────┤
│  [إلغاء التحصيل  danger]            [رجوع ghost]       │  FormFooter danger
└──────────────────────────────────────────────────────┘
```
The re-open rows are a **two-state consequence** («خالصة → مفتوحة»), not family-A's now→after arithmetic
table: the flip is the content, the `+amount` is the trailing money frame.

**Scenario (real current-main models).** أحمد سيد, 010 1234 5678, currently **خالص الحساب**. Payment X =
800 ج.م, امبارح, `source:'collection'`, allocations [{1012: 500}, {1039: 300}] — both paid-off invoices.
Void → both re-open fully, he owes 800 again. The cleanest expression of the خالصة→مفتوحة headline.

**States:** confirm · inProgress (footer spinner, body dim) · done (sheet popped, statement re-emits:
hero flips to «المتبقي عليه 800 ج.م», the two invoices back under «الفواتير المفتوحة», sticky «تسجيل دفعة»
returns, `CustomSnackBar` «اتلغى تحصيل 800 ج.م») · error (inline `failure.localized`, primary → retry).

## Review against brief (pass 2)
- No generic tells: no ALL-CAPS eyebrow, no 01/02 numbering (not a sequence), no middle-dot decoration
  (the «·» in the subtitle is the app's own `saleSubtitle`/payment-row convention, data not ornament), no
  gradient/blur. One shadow level (the sheet). ✓
- Danger discipline (audit lock): red only on header tile + بعد state + after summary + primary; flip
  badge is warning. Matches «keep danger to header + primary + after-money». ✓
- Composition: StockPreview before→after (maintenance §3) + AppBottomSheet/SheetHeader danger (sales §6) +
  SummaryRow (debts §14) + FormFooter danger + MoneyText + CustomBadge warning + CustomSnackBar. No new
  structural kit. ✓
- One noun «التحصيل» in title + button + snackbar; secondary «رجوع» (never «إلغاء»). ✓
- Not generic default: the before→after balance pair as the confirm hero is the family-C bet, distinct
  from A (itemised arithmetic) and B (one prose line). ✓

## Scenario arithmetic (airtight, from the real models)
- Customer ورشة الحاج مجدي, 010 1234 5678, currently **خالص الحساب**.
- فاتورة 1012 · 25 أغسطس 2026 · لوحة ط ر 441 · total 500 · آجل, no down-payment.
- فاتورة 1039 · 8 سبتمبر 2026 · لوحة س ب ع 2190 · total 400 · آجل with a 100 ج.م مقدّم (`source:'sale'`) at sale.
- Payment X (the one voided) = 800 ج.م · امبارح · `source:'collection'`, `allocate()` oldest-first → {1012:500}, {1039:300}. Closes both. Paid 900 = invoiced 900 → خالص.
- **Void** removes X + its two allocations: 1012 paid 500→0 (خالصة→مفتوحة, +500, remaining 500); 1039 paid 400→100 (خالصة→مفتوحة, +300, remaining 300, 25% track kept). After-balance 800 ج.م, two open, «آخر دفعة 8 سبتمبر» (the مقدّم survives).
- **No-flip case note (for decision):** this خالص scenario makes every allocation a paidOff→open flip. A partial allocation (payment grew an already-open invoice) would render as a re-open row with the «+amount» and **no flip pair** — just the warning «مفتوحة» kept, no green «خالصة». Family A owns the full now→after arithmetic; C keeps it to the flip.

## Iterations
- **iter 1** — built confirm/inProgress/done/error from collection-sheet-B's host+sheet CSS; danger-toned
  header tile (rotate-ccw), before→after balance pair as the hero (خالص الحساب → 800 ج.م, `arrow-down`
  stacked), state-flip re-open rows (خالصة → `chevron-left` → مفتوحة, warning badge replacing «هتتفتح تاني»
  double-encoding), after-summary merged **into** the pair (no duplicate 800), source:'sale' مقدّم row drawn
  no-void in done with hint «بيتلغي مع الفاتورة», snackbar mirrors `collectionSavedClosedMany`. Render clean
  (no PROBLEMS); 1.3× confirm survives — pair + flip rows + footer all intact, no overflow. Danger confined
  to header tile / بعد state / primary button; re-open amounts neutral, flip badge warning.
- **iter 2** — advisor fixes: (a) killed raw colours — `.spinner` + `.snack` now use `color-mix` over
  `--c-*` only (grep of my block = NONE); (b) the `+500`/`+300` sign was painting right of the Latin digits
  in the RTL run — wrapped each in `.ltr` (isolate) so it sits on the left; (c) snackbar matched to the
  shipped `CustomSnackBar` success tone (green700 `--c-success-ink` **solid** + white, not grey950); (d)
  error copy → `genericError` «حصلت مشكلة، حاول تاني» (device Drift errors surface as `UnknownFailure`, not
  `DatabaseFailure` — CLAUDE.md); (e) 1039 host meta → «دفع 100 ج.م من 400 ج.م»; (f) added فاتورة 1005
  (closed by its own 250 collection) so done shows a «فواتير خالصة» section AND a visibly tappable collection
  row (`chevron-left` drill) beside the no-void مقدّم row — the `source:'collection'` vs `source:'sale'`
  contrast now reads. Re-rendered all states + 1.3× + done `--full`: clean, no overflow.

**Flutter-mapping note (chevrons):** HTML `e06e` = Lucide chevron-left (static left-pointing). The invoice/
payment drill chevrons = `AppIcons.forward` (mirrors under RTL → points left, the drill glyph statement-A
uses). The **state-flip** arrow (خالصة→مفتوحة) is a fixed visual progression, NOT nav, so in Flutter it is a
plain `Icon(LucideIcons.chevronLeft)` with `matchTextDirection:false` — it must always point toward «مفتوحة»
(reading-forward = left in RTL), never mirror. The balance pair uses `AppIcons.arrowDown` (StockPreview idiom).

## Advisor fixes applied (pre-code)
- Dropped literal `→` (doesn't mirror in RTL): inline flip uses Lucide `chevron-left` e06e (static,
  `matchTextDirection:false` — see Flutter-mapping note), balance pair stacks with `arrow-down`. Plates in
  **Latin** digits + `<bdi>`.
  Single host customer across all states. Removed the duplicate bottom SummaryRow (pair is the flip).
  Re-open rows single-encode (flip replaces the badge). `Payment.source` drawn (مقدّم no-void row). Error
  copy reuses `databaseError`/`retry` ARB keys.

## New ARB to confirm with owner (Egyptian register, quoting existing keys)
- `voidCollectionTitle` «إلغاء التحصيل» · `voidCollectionReopenHeader` «الفواتير اللي هتتفتح تاني»
- `voidCollectionAfter` «المتبقي عليه بعد الإلغاء» (mirrors `owesAfterPayment`) · badge `invoiceReopens` «مفتوحة»
- `back` secondary «رجوع» (NOT `cancel`=«إلغاء») · `collectionVoided` «اتلغى تحصيل {amount} ج.م · {closed} اتفتحوا تاني» (mirrors `collectionSavedClosedMany`)
- `downPaymentHint` «مقدّم مع فاتورة {number} · بيتلغي مع الفاتورة» (source:'sale' no-void). Reused: `saleBadgePaidOff` «خالصة», `databaseError`, `retry` «حاول تاني».

## Owner/eng questions (≤5)
1. Hard-delete the `payments` row vs a `voided` flag — v1 has no soft-delete column (addendum §5).
2. Void **any** collection or only the latest? A non-latest void re-opens an older invoice while later allocations stand.
3. Need extra friction (typed/second confirm) or is one danger tap enough?
4. Is true edit-payment needed, or is void + re-collect the honest minimal path?
5. May a `source:'sale'` مقدّم ever be voided here, or strictly via void-sale (current: no-void, hint only)?
</content>
</invoke>
