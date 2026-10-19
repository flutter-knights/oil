# sales/void-sale — iteration logs (merged)

Three builders ran in parallel; each variant's log is below. Merged at the decision stage; the iter-*.md files were deleted.

---

## Variant A

# sales/void-sale — variant A — «الكشف بالتفصيل» (dense / power-user)

Family A: the owner authorises a ledger mutation, so **show the mutation** as an itemised effects list —
one row per thing that changes. Takes the **FORCE** pole: a collected sale cascades its collections in one
transaction (itemised, never silent), not a dead-end block.

## Plan (frontend-design pass 1)

The brand is fixed (tokens.md); design freedom is in **information architecture + density**, not palette or
type. So the plan is a token-faithful composition of the shipped winners, pushed to maximum scannability.

- **Color:** `--c-*` only. Danger ink/fill `#C42020`/`#DC2626` (void verb, retired number), warning
  `#B45309` (هتتفتح تاني re-open badges), success `#15803D` (done), neutral greys for quiet effect rows.
  No `--p-*` proposals.
- **Type:** Cairo only. Hero = the void title + the voided total (MoneyText 22/11 frame). Effect rows =
  `TS.semi14` title + `TS.regular12` meta; deltas (stock返, تحصيل) ride the money/stock frame.
- **Layout:** `AppBottomSheet` over a dimmed invoice-08 host (collection-sheet-B scrim idiom). Anatomy
  top→bottom: danger `SheetHeader` → read-only **subject summary** (what's destroyed) → **ledger** of
  itemised effects in a `DividedList` (statement-A ledger-row idiom) → danger `FormFooter`. The ledger IS
  the hero — the دفتر that won products/statement carried to a confirm.

```
 ┌ dimmed invoice 08 ─────────────┐
 │  ▓▓▓ scrim ▓▓▓                 │
 ├─ sheet ────────────────────────┤
 │ ⌟  [⌫ trash] إلغاء الفاتورة  ✕ │  danger header
 │  ── subject ───────────────── │
 │  فاتورة 1042   [آجل]  1,360 ج.م │  read-only, what dies
 │  دفع 800 من 1,360              │
 │  اللي هيحصل لما تلغيها          │  section label
 │  ├ Mobil 5W-30 — 4ل   يرجع 1 جركن
 │  ├ Castrol 20W-50     يرجع 2 عبوة
 │  ├ Shell HX7 سايب 3ل  يرجع 3 لتر
 │  ├ الرقم 1042 مش هيترجع
 │  └ المقدّم             800 ج.م يتلغي
 │  [ ألغِ الفاتورة ]  [ سيبها ]   │  danger / ghost
 └────────────────────────────────┘
```

- **Principles:** every row is **current-state wording**, not an audit log (addendum §5 — schema holds no
  void log). One strong colour at a time: danger owns the verb + header; effect rows stay quiet so the
  **blocked/force** state's warning badges read loud when they appear.

## Review against brief (pass 2 — what I changed and why)

- Rejected a prose consequence sentence (that is family **B**'s terse take). Family A's distinct axis is the
  **itemised per-effect list** — kept.
- Rejected ALL-CAPS/eyebrow/middle-dot tells (brief rule 11). Section labels are plain Arabic sentences
  («اللي هيحصل لما تلغيها»), not tracked labels.
- `blocked` state key = the **collected-invoice** case. Family A settles it by **force**, not a dead-end:
  the state still warns loudly (danger CalloutPanel «الفاتورة دي عليها تحصيل») but then **itemises the
  cascade** — each collection that reverses + each other invoice that re-opens («فاتورة 1057 هتتفتح تاني»)
  — and offers a danger confirm «ألغِ الفاتورة والتحصيلات», with a quiet out «راجع كشف الحساب الأول» (routes
  to /customer-statement by path; sales never imports debts). The section key stays exactly `blocked`.
- Restore deltas use the maintenance **StockPreview** idiom per line (a **neutral** `CustomBadge` diff «يرجع
  1 جركن» + the stock-after as a `StockPill` preset — `negative` if still below zero, else plain `stockLine`).
  No new green tone: inventory-maintenance §2 locks `StockPill` to `low`/`negative`/`ok`, and the consistency
  pass reads it. Danger stays on the void verb + the re-open warnings.
- **Deliberate departure from audit.md:** audit says the collected case has «Confirm button absent/disabled».
  Family A takes the **force** pole, so `blocked` keeps the confirm (danger «ألغِ الفاتورة والتحصيلات») and
  itemises the cascade; the «راجع كشف الحساب الأول» out lives on the `CalloutPanel`'s action slot (the kit
  slot the audit already used for «افتح كشف الحساب»), not a third footer button. Logged for the decision stage.
- Cascade numbers obey `allocate()` oldest-first: 1039 (older) was خالصة; a «800 ج.م · امبارح» collection put
  500 on 1039 then 300 on 1042. So 1042 (total 1,360, paid 800 = 500 at-sale + 300 collected) still has 560
  open, and the only invoice that «هتتفتح تاني» is the **older** 1039 (+500). After-balance = before − 560 + 500.
- `confirm` uses a **separate** آجل invoice composition (paid 800 all at-sale, no collection) so the force
  numbers don't leak into it; after-balance SummaryRow shown on both confirm (آجل) and blocked.
- `error` = an inline danger line above the footer (a root `SnackBar` renders under a modal barrier); eng note:
  a sheet-local `ScaffoldMessenger` if a snackbar is wanted. `done` is drawn over the **sales list (02)** with
  its bottom nav, the voided row gone, and the success snackbar + «اعمل فاتورة جديدة». «والمخزون رجع» drops when `!takesStock`.
- No ✕ in the header (collection-B/stop-B/actions-sheet have none): the ghost «سيبها» + scrim dismiss.

## Data notes for decision (voidPreview must add)
- per-line `usedOil` flag + current stock → the per-line restore delta + unit (today `takesStock` is one aggregate).
- per-collection rows (payment id, amount, day, the other invoices it paid) → the force cascade list, not just `collectedAmount`.
- customer's current `remaining` → the «المتبقي بعد الإلغاء» SummaryRow on the force state.

## ARB (Egyptian register, extends current-main keys)
`voidSaleTitle`=«إلغاء الفاتورة» · `voidSaleKeep`=«سيبها» · `voidSaleConfirm`=«ألغِ الفاتورة» ·
`voidSaleSubject`=«هيترجع المخزون، ويتشال المقدّم، والرقم مايترجعش» · `voidSaleEffectsHeader`=«اللي هيحصل لما تلغيها» ·
`voidLineReturns`=«يرجع {qty}» · `voidNumberRetired`=«الرقم {id} مش هيترجع» · `voidDownPaymentCleared`=«المقدّم يتلغي» ·
`voidSaleBlockedTitle`=«الفاتورة دي عليها تحصيل» · `voidCollectionReverses`=«تحصيل {amount} يترجع» ·
`voidInvoiceReopens`=«فاتورة {id} هتتفتح تاني» · `voidForceConfirm`=«ألغِ الفاتورة والتحصيلات» ·
`voidAfterBalance`=«المتبقي عليه بعد الإلغاء» · `voidSaleOpenStatement`=«راجع كشف الحساب الأول» ·
`voidSaleDone`=«الفاتورة اتلغت والمخزون رجع» · `voidSaleError`=«محصلش، حاول تاني» · `voidSaleReenter`=«اعمل فاتورة جديدة».
Reuses `saleBadgeCash/Debt/PaidOff`, `invoiceTitle`, `salePaidLine`.

## Iterations
- **iter 1** — built all five states (confirm, blocked, inProgress, done, error) from the corrected plan
  (advisor pre-build fixes: oldest-first cascade 1039/1042, StockPreview neutral-badge restore instead of a
  new green tone, done over sales-02, inline error line). Rendered all states + 1.3× + `--full blocked`.
  Saw: cascade reads clearly in full (callout → subject → «اللي هيرجع» → «التحصيلات اللي هتترجع» with the
  «فاتورة 1039 هتتفتح تاني · +500» warn badge → danger SummaryRow → force footer). No overflow/clip flagged;
  1.3× holds (product titles wrap to 2 lines, footer + summary survive). Fixed: callout «راجع كشف الحساب»
  action 40px→48px (touch target). Re-rendered clean. No further iterations needed — brand-faithful,
  composes statement-A ledger rows + collection-B sheet/scrim + invoice-C host + actions-sheet danger idiom.

## Rubric self-score (1–5)
hierarchy/scannability 5 · brand consistency 5 · RTL correctness 5 · accessibility 4 (1.3× summary money
wraps; targets ≥48) · density-fit 5 · Flutter cost 4 (voidPreview new read + per-collection rows; else pure
kit) · perf 5 (one shadow, no blur/gradient/animation).

## Skills used
frontend-design:frontend-design (plan → review-against-brief), design:ux-copy (Egyptian-register confirm/
error/done copy, consequence-labelled buttons «ألغِ الفاتورة» / «سيبها»).

---

## Variant B (winner)

# sales/void-sale — variant B · «نفس السهم، مظبوط» (most conservative extension)

Family B thesis: do the least new thing. Every void is the shipped **expense-delete confirm**
(AppBottomSheet + danger SheetHeader + FormFooter danger) with **one conditional prose consequence
line** — nothing structurally new. Collected = **hard block** via the kit CalloutPanel. Matches the
shipped sheet idiom (collection-sheet-B is the CSS parent).

## Plan (frontend-design pass 1)

Brand is fixed (brief §Brand): Cairo, blue `--c-*`, light-only, Latin digits, «ج.م» money frame.
No palette/type invention — the only "design" axis here is **IA + interaction**, per _directions.md.

- **Colour:** danger tone for the destructive action (red700 ink / red050 container / red200 border),
  reusing `--c-danger-*`. Everything else quiet (white card, grey meta). Blue only on the statement
  link in blocked. One strong colour = the danger header + footer button (frontend-design: spend
  boldness in one place).
- **Type:** Cairo only. bold18 sheet title, bold22-frame for the voided total, regular13 prose
  consequence, regular12 quiet retired-number note.
- **Layout:** AppBottomSheet over a dimmed **invoice (08)** host. Confirm = subject summary card
  (what's being destroyed) → one prose consequence line → quiet retired-number note → danger footer.
  Terse, top-down, read-only. No itemised list (that's family A), no before→after (family C).
- **Principles:** honest reversal, read-only summary, no reason field / no audit trail (schema holds
  none). The money frame and sale badge are the shipped idiom. Block, don't cascade.

### Review against brief (what I changed from the generic default)
- Generic default would be a bulleted "this will…" list. Family B is explicitly the **one-prose-line**
  pole — folded `voidSaleBody` sentence, not bullets. Kept.
- Generic default dialog = centered AlertDialog. Oil's idiom is a bottom sheet (showModalBottomSheet);
  reused collection-sheet-B's scrim+sheet CSS verbatim so it coheres with the shipped winner.
- No ALL-CAPS, no `01/02`, no emoji, no middle-dot decoration (meta dots only where the app already
  uses «·» as a real separator, e.g. «دفع 1,000 من 2,450»).

## States (one section each)
- **confirm** — آجل sale (richest): danger header «إلغاء الفاتورة» (trash-2), subject card
  (فاتورة 1057 · ورشة الحاج مجدي · آجل badge · total 2,450 · «دفع 1,000 من 2,450»), one prose line
  `voidSaleBody` «هتتشال الأصناف، المخزون يرجع زي ما كان، والمقدّم يتلغي.», quiet note «رقم 1057 مش
  هيترجع», danger footer «ألغِ الفاتورة» / ghost «سيبها».
- **blocked** — danger CalloutPanel «الفاتورة دي عليها تحصيل» + body + «افتح كشف الحساب» (→
  /customer-statement). Confirm button absent; only ghost «سيبها». Cash never hits this.
- **inProgress** — footer primary spinner, both buttons disabled, scrim.
- **done** — sheet gone; sales tab (02) host (voided invoice absent) + success snackbar «الفاتورة
  اتلغت والمخزون رجع» with action «اعمل فاتورة جديدة».
- **error** — confirm sheet still up over dimmed invoice; danger snackbar «محصلش، حاول تاني»; footer
  re-enabled (atomic, nothing written).

## Kit facts (verified against current main + DA kit — the family's real deltas)
- **CustomSnackBar has no `action` slot** (`showSuccess(message, duration)` only, auto-dismiss 3s).
  The done-state «اعمل فاتورة جديدة» action is **this family's one real kit delta** — add an additive
  `action: (label, onTap)` param + a longer duration (≈6s) when an action is present. Named honestly.
- **`FormFooter` has no `primaryTone`** in DA or current main → it's the **products §4 proposed delta**
  reused (stop-sheet-B already relies on it), not shipped. Primary is `required`, secondary is a 50/50
  `Expanded` ghost, primary first in DOM (right in RTL). inProgress = primary spinner-only, secondary
  disabled (`isLoading`).
- **blocked has no confirm**, so it is **not** a FormFooter: lone ghost «سيبها» (`CustomElevatedButton
  variant:ghost`) to dismiss, and «افتح كشف الحساب» lives **only** in the CalloutPanel action (not both).
- **Host footer (invoice 08, post-#29):** «واتساب» (success primary) + «مشاركة» (ghost), **no print**;
  the void entry is a new danger «إلغاء الفاتورة» text action (invoice-C footer gains it).
- **Error snackbar reuses `databaseError`** «حصلت مشكلة في بيانات المحل، حاول تاني» (views show
  `failure.localized`), **not** a new key. **«اعمل فاتورة جديدة»** uses the existing `newSale` noun «بيع».

## Copy matrix — `voidSaleBody*` (one ARB key per case, never concatenated fragments)
| case | key | text |
|---|---|---|
| stock + down-payment (آجل) | `voidSaleBody` | هتتشال الأصناف، المخزون يرجع زي ما كان، والمقدّم يتلغي. |
| stock only (كاش / آجل بلا مقدّم) | `voidSaleBodyStock` | هتتشال الأصناف والمخزون يرجع زي ما كان. |
| down-payment only (زيت مستعمل آجل) | `voidSaleBodyPaid` | هتتشال الأصناف والمقدّم يتلغي — المخزون مايتأثرش. |
| lines only (زيت مستعمل كاش) | `voidSaleBodyLines` | هتتشال الأصناف بس — المخزون مايتأثرش. |
Render the full `voidSaleBody` (آجل + stock + down-payment) in confirm. Retired number is **attached to
the summary** («فاتورة 1063 · الرقم مش هيترجع»), not a second consequence line (that drift = family A).

## Data (distinct from collection-sheet-B's 1042/1057 + أحمد سيد)
- confirm: فاتورة 1063 · ورشة الحاج مجدي · آجل · total 2,450 · دفع 1,000 من 2,450 (at-sale down-payment only).
- blocked: فاتورة 1058 · كراج النور · آجل · دفع 2,000 من 3,200 (= 500 مقدّم + 1,500 تحصيل بعد كده → block).
- done host: Sales tab 02, invoice 1063 gone; error host: dimmed invoice, sheet re-enabled.

## Iterations
- **iter 1** — built all 5 states by mirroring the shipped expense-delete confirm (sales §6) over a
  dimmed invoice (08) host; done = sales tab (02) + success snackbar. Render clean (no PROBLEMS).
  Saw: (a) invoice-host appbar placed the back chevron on the **left** — the 2-child `[back][titles
  flex:1]` layout mis-places the leading icon (the proven appbar is `done`'s 3-child / margin-auto
  form); (b) done snackbar overlapped the bottom nav labels.
- **iter 2** — misread the host appbar: swapped `[back][titles]`→`[titles][back]` thinking the chevron
  was mis-placed. It was NOT — `.appbar` first-child already lands at the start (right), as the shipped
  `done`/collection-sheet-B appbars prove; the swap actually **moved it to the wrong (left) side**.
  Also raised the done snackbar +68px to clear the nav bar. (Correction in iter 3.)
- **iter 3** — reverted the swap (back chevron back at the start/right in all four invoice hosts) and
  cleared the real issues a judge would catch: badge «آجل»→«آجل جزئي» on the part-paid 1063 + 1058
  rows (`saleBadgePartial`); Castrol ×6→×3 (230/لتر, inside 180–900, total unchanged); done metric
  «فاتورتين»→«فاتورة واحدة» to match its one آجل row; snackbar action «بيع جديد»→**«اعمل فاتورة
  جديدة»** (the cross-family locked void+re-enter string); error copy → `genericError` «حصلت مشكلة،
  حاول تاني» (on a device Drift errors surface as `UnknownFailure`, CLAUDE.md); touch targets
  `.callout__act`/`.snackbar__act`/`.hbtn` → ≥48px; spinner ring + snackbar-action colour → `--c-*`
  tokens only (dropped two `rgba(255,255,255,…)` values). Re-render: all five states clean, 1.3× on
  confirm + blocked survives (sheet grows, prose/CalloutPanel wrap, no clip, targets ≥48). **Stop at 3.**
- **Noted, not blocking:** the done/error snackbars are nudged above the host's bottom bar for the
  mockup; `CustomSnackBar` draws in the root overlay at `16 + viewPadding.bottom`, so on these screens
  it would sit over the nav / the re-enabled «ألغِ الفاتورة» — a positioning the kit can't vary (part
  of the snackbar delta below). `file-text` (e0cc) is a new `AppIcons` entry for «افتح كشف الحساب»;
  `message-circle` on the dimmed host is a stand-in only because the template loads no Font Awesome
  brand font — the real invoice button keeps `AppIcons.whatsapp`. One shadow level on the snackbar
  (Material elevation), as the template's own device shadow uses.

## Decision inputs for the merge stage (owner/eng Qs, ≤5)
1. Collected آجل invoice: **hard block + undo-collection-first** (this family) vs cascade (family A).
2. **Hard-delete vs `voidedAt` flag** — v1 has no soft-delete column.
3. Is **true line-level edit** ever needed, or is void+re-enter the accepted minimal path?
4. New read **`SalesLocalDataSource.voidPreview(saleId)`** (collectedAmount/atSaleAmount/customerId/
   takesStock) — needed to decide block, make the stock clause conditional, route to the statement.
5. **Kit deltas (the family's real cost — belong in `problems_left`, not `--p-*`):**
   `CustomSnackBar` needs an additive `action:(label,onTap)` param + a longer duration when an action
   is present (done «اعمل فاتورة جديدة», locked cross-family) — and a bottom-offset param, or the
   overlap with the host's bottom bar is accepted. `FormFooter.primaryTone` is the reused products §4
   proposal (stop-sheet-B relies on it), **not shipped**. blocked uses a lone ghost «سيبها» (not a
   FormFooter — its primary is required) with the recovery «افتح كشف الحساب» in the CalloutPanel only.
   New ARB: `voidSaleTitle/Keep/Confirm`, the `voidSaleBody*` matrix, `voidSaleBlockedTitle/Body`,
   `voidSaleOpenStatement`, `voidSaleDone`; reuse `saleBadgePartial`, `newSale` isn't reused for the
   snackbar (the locked string is `voidSaleReenter`=«اعمل فاتورة جديدة»), `genericError` for error.
   New read `SalesLocalDataSource.voidPreview(saleId)`; new `AppIcons.fileText` (e0cc).

---

## Variant C

# sales/void-sale — variant C «قبل وبعد» — build log

Skills: frontend-design:frontend-design, design:ux-copy.

## Plan (frontend-design pass)

Brand is fixed (brief): Cairo, blue600/ink, Lucide, light-only, Latin digits, «ج.م» frame. No
freedom on palette/type — the design argument is **information architecture + interaction**, the
axis the three families differ on.

Thesis (family C): a reversal is a **state change**, so show the state change, not the plumbing.
Every confirm leads with a before→after pair borrowed from the inventory-maintenance `StockPreview`
«قبل → بعد» idiom (two full-width pills + stacked `arrowDown` e042, scale-safe at 1.3×). The owner
reads the **outcome**, not an itemised ledger (that is family A) and not one prose line (family B).

Collected آجل = **guided undo-first** pole (not a dead-end block): a numbered two-step `CalloutPanel`
«١ ألغِ التحصيل · ٢ ألغِ الفاتورة» whose step 1 routes to `/customer-statement` by path.

Host per state (sheet over dimmed host inside the frame):
- confirm / blocked / inProgress / error → the **invoice (08)** preview screen, dimmed.
- done → the **sales list (02)**, sheet popped, success `CustomSnackBar`.

Confirm scenario = آجل (richest): before→after **balance flip** hero «عليه 5,600 → عليه 3,600»
(voidPreview adds the customer's current remaining; the drop = this invoice's `remaining`), then the
stock-restore block as **per-line StockPills** (N lines = N pills, «يرجع»), then conditional
consequence chips (المقدّم 680 يتلغي · الرقم 1042 مش هيترجع), then danger FormFooter
«ألغِ الفاتورة» / ghost «سيبها». كاش variant (stock-led hero, no balance) noted in decision, not a
separate state key.

Layout ASCII (confirm sheet):
```
[drag handle]
(!) إلغاء الفاتورة            فاتورة 1042 · آجل
────────────────────────────────────────
  الحساب قبل وبعد
  ┌ قبل ──────────────┐
  │  عليه  5,600 ج.م   │   (danger pill)
  └───────────────────┘
          ↓ (arrowDown)
  ┌ بعد ──────────────┐
  │  عليه  3,600 ج.م   │   (danger pill, still owed)
  └───────────────────┘
  المخزون هيرجع
   • Mobil Super 5W-30 — 4 لتر   يرجع 2 جركن
   • زيت الملكي — 4 لتر           يرجع 3 لتر
  [المقدّم 680 يتلغي] [الرقم 1042 مش هيترجع]
────────────────────────────────────────
[ سيبها ]            [ ألغِ الفاتورة ]  ← danger, right
```

## Review against brief (revise generic defaults)

- No ALL-CAPS eyebrows, no 01/02 numbering on a non-sequence — the blocked steps ARE a real ordered
  sequence (undo collection THEN void), so numbered ١/٢ is earned, not decoration.
- before→after is the one bold element; everything else (chips, footer) stays quiet. Spend boldness once.
- Danger tone (red ink/fill) not stop-sheet amber — addendum §3.
- Reuses only shipped kit (StockPreview, AppBottomSheet, SheetHeader, CalloutPanel, FormFooter,
  MoneyText, StockPill, CustomBadge, CustomSnackBar) — no new structural kit.

## Advisor corrections folded in before coding
- Latin digits on the step markers (1/2, not ١/٢).
- Drew the كاش stock-led hero in `error` so both hero kinds render under the five keys.
- After-balance «عليه 3,600» stays danger ink (still owed) — flip pills both danger, success only at 0.
- Restore deltas are neutral diff badges «يرجع n», not StockPill presets.
- StockPreview labels «دلوقتي» → «بعد الإلغاء»; header icon `trash-2` e18e.
- Litre lines on a جركن+لتر product (Mobil 5W-30 @ 260/لتر); lines sum to the total; balance drop = total − المقدّم (2,680 − 680 = 2,000 → عليه 5,600 → 3,600).
- Error surfaces via `CustomSnackBar` overlay (OverlayEntry floats above the modal sheet — verified against collection_sheet.dart), buttons re-enabled, nothing written (atomic).
- Blocked: step 1 pops + pushes `/customer-statement` by path; step 2 locked; footer ghost «سيبها» only, no danger primary.

## Iterations
- **iter 1** — built all 5 states; render clean (no PROBLEMS). Sheet review: the inline stock track
  «12 → 14» reversed under RTL bidi to «14 → 12» (reads as a decrease); the `error` snackbar sat on
  top of the sheet footer, hiding «ألغِ الفاتورة».
- **iter 2** — forced `dir="ltr"` on the `.track` runs (now read 12 → 14 / 1.5 → 4.5, before→after);
  raised the error snackbar to `bottom:104px` so footer + snackbar both read. Re-rendered
  confirm/error + confirm@1.3×: balance-flip hero holds as the hero, body scrolls, footer pinned,
  targets ≥48px.
- **iter 3** (advisor done-check) — hard-rule + current-main fixes: raised `.step .go`,
  `.snackbar .sb-act` and the live `.daynav .nvarrow` to 48px; replaced two raw rgba() with
  `--c-danger-border` and a tokened `--c-on-primary` border; dropped the busy button label (kit
  `isLoading` is spinner-only); rebuilt the 08 host footer to current main — primary «واتساب»
  (success; FA glyph not in icons.md so text-only) + secondary «مشاركة», no «طباعة» (the shop has no
  printer, CLAUDE.md); added the always-true «الأصناف هتتشال» fact to confirm + inProgress; changed
  the litre restore to «0.5 → 3.5» so loose stays under one 4 L container; `flex-wrap` on the step
  and snackbar rows for 1.3×. Note: the px font sizes in `.paper` are invoice-C's deliberate
  exception (PdfPreview rasterises the page, ignoring TextScaler), so rule 4 does not apply there.
  Re-rendered all five + blocked/done @1.3× — clean, no crowding → stop at iter 3.

## Data notes / kit deltas for the decision
- `SalesLocalDataSource.voidPreview(saleId)` must also return the **customer's current remaining**
  (for the آجل balance flip) and a **per-line `takesStock` + current stock** (N restore pills), not
  just the audit's single aggregate flag.
- A litre line opened sealed containers (`stockAfter` sealed→loose); a naive `looseMl += qty`
  restores the total but the wrong sealed/loose split — eng note (shown as «12 → 14» جركن vs
  «1.5 → 4.5» لتر).
- `CustomSnackBar` takes no action today — the done «اعمل فاتورة جديدة» needs an **action param**
  (kit extension), or the done state lands on 02 and offers re-entry elsewhere.
- Done copy is conditional: «الفاتورة اتلغت والمخزون رجع» for a stock sale; fallback
  «الفاتورة اتلغت» for an all-used-oil sale (no stock moved).

## Owner / eng questions (≤5)
1. Collected آجل: guided undo-first (this family) vs hard block vs force-cascade?
2. Hard-delete in one transaction vs a `voidedAt` flag (v1 has no soft-delete column)?
3. Is true line-level edit ever needed, or is void+re-enter the accepted minimal path?
4. Whole-invoice void only — confirm no partial/line void now or later?
5. `voidPreview` scope: add customer remaining + per-line stock, or keep the aggregate and drop the pills?
