# Corrections — variant directions (a, b, c)

Three families for the three NEW correction surfaces — `sales/void-sale`, `debts/void-payment`,
`debts/choose-invoice`. They differ by **information architecture and interaction only** (never
colour/font): how much reversal detail the confirm shows, how the void-sale collected/blocked case is
settled, how void-payment shows the re-opening invoices, and whether choose-invoice is single-pick or a
split editor. All Material-3, composed from the shipped sales/debts winners + the inventory-maintenance
danger-confirm pattern. Scope = current main, read-only (`/Users/sameh/Documents/flutter_projects/oil/lib`).

**Locked in every family** (addendum §5): no audit trail / edit-history / reasons / partial line edits;
**edit = void + re-enter** offered as the done-state follow-on «اعمل فاتورة جديدة»; voids are **danger-toned**
(red ink/fill, not the stop-sheet amber); a voided `sales.id` is retired («الرقم مش هيترجع»); sales never
imports debts (route to the statement by path). `Payment` has no `source` column yet — every void-payment
family adds `Payment.source` and shows **no void** on a `source:'sale'` down-payment row (a one-line hint:
it goes with its invoice via void-sale).

The three blocked-case poles the task names are split one-per-family so all three appear:
**A = force (cascade, itemised) · B = hard block · C = guided undo-first.**

---

## Family A — «الكشف بالتفصيل» (dense / power-user)

**Thesis.** The owner is an operator who authorises a ledger mutation, so show the mutation. Each confirm
is an **itemised effects list** — one row per thing that changes (stock per line, the retired number, the
at-sale down-payment, each re-opening invoice) — not a prose sentence. Maximum information, scannable, the
dense «دفتر» idiom that won products and statement carried to the confirms. This family also takes the
**force** pole: a collected sale cascades its collections in one transaction rather than blocking.

**Component vocabulary (reused):** `AppBottomSheet` + `SheetHeader` (danger) · `DividedList` of
`AppListTile` effect rows (the statement-A ledger row, trailing `MoneyText` + `CustomBadge`) · `StockPill`
(per-line stock delta) · `SummaryRow` (net total owed after) · `FormFooter(primaryTone: danger)` + ghost ·
`CustomSnackBar` · `InvoiceLedgerRow` (choose-invoice split rows) · `CustomNumericInput` per split row.

**per screen**
- **sales/void-sale** — itemised reversal ledger: a row per sale line «يرجع {n} {unit}» (StockPill-toned),
  a «الرقم {id} مش هيترجع» row, and on آجل a «المقدّم {amount} يرجع» row. *Collected = force:* the list
  also itemises each collection on the invoice and every other invoice it re-opens («تحصيل {amount} يترجع ·
  فاتورة {id} هتتفتح تاني»); cascade runs in sales over the shared tables. **Data note:** per-line stock
  itemisation needs a per-line used-oil flag and current stock on `voidPreview` (today `takesStock` is one
  aggregate); the collection list needs per-payment rows, not just `collectedAmount`. Word every row as
  current state, not an audit log.
- **debts/void-payment** — full re-open arithmetic: each paid invoice shows المتبقي **now → after** with
  the `+{amount}` and a warning «هتتفتح تاني» badge, closed by a danger `SummaryRow` «المتبقي عليه بعد
  الإلغاء». The owner reads the balance maths, not a sentence.
- **debts/choose-invoice** — the **split editor** (addendum §4 "or split"): open-invoice rows each carry an
  inline `CustomNumericInput`, a live «باقي للتوزيع» pool above, a sum check, each row capped at its
  `remaining`; `PaymentAllocationPreview` mirrors the manual split. **Cost:** one numeric field per row +
  pool fold + per-row cap. Default-primary footer (not danger — this isn't a void).

---

## Family B — «نفس السهم، مظبوط» (most conservative extension)

**Thesis.** Do the least new thing. Every void is the **shipped expense-delete confirm** (sales §6,
`AppBottomSheet` + danger `SheetHeader` + `FormFooter(primaryTone: danger)`) with **one** conditional prose
consequence line — the existing confirm anatomy, danger-toned, nothing structurally new. choose-invoice is
the **conservative** collection sheet (the as-built winner-B) with a single toggle bolted on. Takes the
**hard-block** pole, using the kit `CalloutPanel` the audit already proposes. Cheapest to ship, most
kit-faithful, matches collection-sheet-B (the shipped sheet idiom).

**Component vocabulary (reused):** `AppBottomSheet` + `SheetHeader` (danger) · `CalloutPanel` (blocked
banner) · `PaymentAllocationPreview` **run in reverse** (same rows, «هتتفتح تاني» warning badge) ·
`SummaryRow` · `FormFooter(primaryTone: danger)` + ghost · `CustomSegmentedControl` (choose-invoice toggle)
· `InvoiceLedgerRow` made selectable · `CustomSnackBar`.

**per screen**
- **sales/void-sale** — terse confirm: danger header «إلغاء الفاتورة» + the shipped `voidSaleBody` prose
  (stock/down-payment folded into one conditional sentence) + danger footer «ألغِ الفاتورة» / ghost «سيبها».
  *Collected = hard block:* danger `CalloutPanel` «الفاتورة دي عليها تحصيل» + body «ألغِ التحصيل الأول من كشف
  حسابه» + action «افتح كشف الحساب» → `/customer-statement` by path; confirm absent.
- **debts/void-payment** — reuse `PaymentAllocationPreview` literally, reversed: the same container + rows,
  «هتتفتح تاني» (warning) where §13 reads «هتتقفل», closed by a danger `SummaryRow` «المتبقي عليه بعد
  الإلغاء». One noun — «التحصيل» — in title, button («إلغاء التحصيل») and snackbar; secondary is «رجوع», never
  «إلغاء» (ambiguous).
- **debts/choose-invoice** — **single-pick** inline toggle «الأقدم الأول | اختار فاتورة»; chosen mode reveals
  selectable `InvoiceLedgerRow`s (leading selected dot, `showChevron:false`), excess **spills oldest-first**
  so «كل المتبقي» keeps meaning. No split. Confirm = the ordinary (non-danger) `PaymentAllocationPreview` +
  default-primary «تأكيد الدفعة». `open.length == 1` hides the chooser entirely.

---

## Family C — «قبل وبعد» (bolder rethink)

**Thesis.** A reversal is a state change, so **show the state change, not the plumbing**. Borrow the
inventory-maintenance `StockPreview` «قبل → بعد» idiom: every confirm leads with a before→after pair — the
thing's state now vs after the undo — so the owner reads the *outcome*. Takes the **guided undo-first** pole:
a collected sale is not a dead-end block but a staged two-step affordance that routes to the statement.

**Component vocabulary (reused):** `StockPreview`-style before→after pair (inventory-maintenance §3,
`StockPill` × 2 + `arrowDown` stacked) · `AppBottomSheet` + `SheetHeader` (danger) · a two-step
`CalloutPanel` (guided path) · `SummaryRow` (balance flip) · `FormFooter(primaryTone: danger)` + ghost ·
`CustomSnackBar` · `InvoiceLedgerRow` (invoice-led chooser).

**per screen**
- **sales/void-sale** — before→after hero. On آجل the hero flips the **balance** «عليه {x} → عليه {y}»; on
  كاش (no balance) it leads with «المخزون هيرجع» and the restored lines as compact per-line StockPills.
  Itemisation collapses into the two states. **Data note:** `voidPreview` must add the customer's current
  remaining for the آجل flip; a multi-line invoice is N stock pills, not one pair. *Collected = guided
  undo-first:* a numbered affordance «١ ألغِ التحصيل · ٢ ألغِ الفاتورة» whose step 1 pushes
  `/customer-statement` by path; highlighting *which* payments block would need more than `customerId` in
  `extra` (note for eng).
- **debts/void-payment** — the outcome is the headline: the hero flips «خالص الحساب / عليه {x} → عليه {y}»,
  and the touched invoices read as a compact state-flip list «فاتورة {id}: خالصة → مفتوحة». The re-open list
  is the two-state consequence, not an arithmetic table.
- **debts/choose-invoice** — **invoice-led** single pick: the owner taps the invoice the customer is asking
  about **first** (chooser leads the sheet), the amount pre-fills that invoice's «كل المتبقي», and the
  preview shows the directed split with the oldest-first spill. Single-target, but the flow is reframed
  around "which invoice" instead of amount-then-allocate. Default-primary footer.

---

## Distinctness check (the task's four axes)

| axis | A | B | C |
|---|---|---|---|
| reversal detail | itemised per-effect list | one prose line | before→after state pair |
| void-sale collected case | **force** (cascade, itemised) | **hard block** (CalloutPanel) | **guided undo-first** (staged, routes out) |
| void-payment re-open display | full now→after arithmetic | reverse `PaymentAllocationPreview` | state-flip headline (خالصة→مفتوحة) |
| choose-invoice | **split editor** (multi-target) | single-pick toggle (spill) | invoice-led single pick |
| character | dense / power-user | most conservative | bolder rethink |

Skills used: `frontend-design:frontend-design`, `design:ux-copy`.
