# Corrections (إلغاء بيعة · إلغاء تحصيل · اختيار فاتورة) — design

Undo a mistaken sale, undo a mistaken collection, and direct a collection to a chosen invoice
(debts spec D10). The last designed phase. Owner decisions locked 2026-10-20 (below). Design source:
`../oil-design-audit` branch, `docs/design-audit/{sales/void-sale,debts/void-payment,debts/choose-invoice}/decision.md`.

Built on current `main` (has restock #36 + edit #37). Independent of the recount/⋮ stack. One branch
`corrections`, one PR.

## Locked owner decisions

- **D1 — Void a sale that has collections → void both together** in one transaction (not block, not
  undo-first). Voiding a sale also voids the collections allocated to it.
- **D2 — Soft-delete, marked «ملغاة».** A voided sale is **kept** and flagged, never hard-deleted — so a
  record survives for review. → a new nullable `voidedAt` column on `sales` (and on `payments`, for a
  voided collection). Schema stays **v1** (pre-first-release; a dev install clears data once, like every
  prior schema touch — no migration).
- **D3 — "Edit a sale" = void + re-enter.** No in-place line editor. (The edit affordance for a sale is out
  of this issue; void is the mechanism.)
- **D4 — Choose-invoice = single invoice.** When the owner directs a collection, the whole amount goes to
  **one** chosen open invoice. The automatic oldest-first `allocate()` stays the default when they don't
  choose. No manual split.

## What a void reverses (the real transactions)

- **Void a sale** (`SalesLocalDataSource`, one transaction): set `sales.voidedAt = now`; **restore stock**
  for each non-used-oil line (add back `stockAfter`'s delta — i.e. the inverse of `_takeStock`); set
  `voidedAt` on **every payment of this sale** — its at-sale down-payment (`source:'sale'`) **and** every
  `collection` payment with an allocation to this sale (D1). The sale's `sale_lines` stay (the invoice is
  still viewable, marked «ملغاة»).
- **Void a collection** (`DebtsLocalDataSource`, one transaction): set `payments.voidedAt = now` on a
  `source:'collection'` payment; its allocations stop counting, so the invoices it had paid re-open.
- **Choose-invoice:** `addCollection(customerId, amount, {int? saleId})` — when `saleId` is given, allocate
  the whole amount to that one open invoice (validated: it is open and `amount <= its remaining`); when
  null, keep today's oldest-first `allocate()`.

## Blast radius — exclude voided everywhere it would otherwise count (the review focus)

A voided sale/payment must be filtered from every aggregate; miss one and a total lies. Each gets
`voidedAt IS NULL` (or the folded-in-Dart equivalent):

| read site | change |
|---|---|
| `DebtsLocalDataSource._ledger()` | join only non-voided debt sales; fold only non-voided payments → debtors, statement, export statements all drop voided |
| `SalesLocalDataSource._periodSales` | exclude voided sales → profits, home, export month totals |
| `SalesLocalDataSource.watchMonthCustomers` | exclude voided → home's month-customers count |
| `SalesLocalDataSource.watchDay` | **keep** voided in the list but carry `isVoided` on `SaleSummary`; 02 shows it struck/«ملغاة» and the day's total/آجل metrics exclude it |
| `SalesLocalDataSource._paid` (allocations sum) | sum only non-voided payments' allocations |
| `getInvoice` | unchanged — a voided sale's invoice is still viewable (the void screen reads it); `Invoice` gains `isVoided` for the «ملغاة» banner |

Models: `SaleSummary` and `Invoice` gain `isVoided`; `Payment` gains `isVoided` (voided collections shown
struck in 07's history). A voided sale is **not** counted as a debtor and its lines' stock is already back.

## Screens

- **إلغاء الفاتورة (void-sale)** — a **danger** confirm `AppBottomSheet` (red, not the stop-sheet amber),
  opened from the invoice (08) footer and the sales row (02). Shows what will reverse: lines, stock restored,
  and — if آجل with collections — a line that its payments will be cancelled too (D1, no block). Reached only
  for a not-yet-voided sale. `VoidSaleCubit` → `confirm | inProgress | done | failed`.
- **إلغاء التحصيل (void-payment)** — a danger confirm from 07's payment-history row (a `collection` payment);
  shows which invoices re-open. `VoidCollectionCubit`.
- **اختيار فاتورة (choose-invoice)** — inside the collection sheet (07b): a picker over the customer's open
  `DebtInvoice`s (number · date · remaining); pick one → the amount targets it; default stays oldest-first.
  Extends `CollectionCubit`.

## As built (2026-10-20)

- **Schema:** `voidedAt` is declared last on `sales` and `payments`; the version stays 1. A phone that ran an
  older build clears its app data once, and a Drive copy taken before this build fails restore's column check
  (as with barcodes).
- **Known, accepted:** a voided sale is absent from the «المبيعات» export (not listed as «ملغاة»); on 02 the void
  is long-press only (08's app-bar action is the visible path). A litre line comes back as loose oil, so a
  container the sale opened stays counted as opened and can keep a product in «قرب يخلص» after the void
  (sale lines store no opened count to reverse). The collection sheet (07b), like the other form sheets on
  `main`, can still be closed mid-save; the write lands and only its snackbar is lost.
- **Known, accepted (owner, 2026-10-24):** a void adds the sale's quantities back onto the product's current
  stock. If a «جرد» ran between the sale and the void, the count already reflects the shelf, so the void
  counts those goods twice; the owner re-counts that product after such a void. It is rare (a void usually
  follows its sale within the day) and touches stock only, never profit or debts. Recording when each
  product was counted and skipping the restore for a product counted after the sale waits until it happens
  in the shop.
- **Void-sale copy:** one sentence per fact (`voidSaleStock`/`voidSaleNoStock`, `voidSaleDownPayment`,
  `voidSaleCollections`, `voidSaleReopens`, `voidSaleMarked`), from `VoidPreview(takesStock, hasDownPayment,
  hasCollections, reopens)`; the void-collection sheet's escape is «رجوع» (`goBack`).
- **D1 re-confirmed by the owner while building:** a collection that paid this sale **and** another invoice is
  voided whole, so the other invoice re-opens; re-recording the money is a new collection.
- **Void-sale shell is the mockup's variant B, without its block.** B hard-blocked a collected آجل invoice;
  D1 says void both, so the collected case shows `voidSaleWithCollections` and proceeds, and names the other
  invoices that collection paid (`VoidPreview.reopens`, `voidSaleReopens`). Its per-line before→after graft is
  not built.
- **Entry points:** long-press on a 02 row and an app-bar «إلغاء الفاتورة» action on 08 (08's footer keeps
  «واتساب»/«مشاركة»). A voided invoice shows a danger «ملغاة» `CalloutPanel`, **hides the send footer**, and its
  PDF prints «ملغاة» with only «الإجمالي»; 07's statement PDF and `lastPaymentAt` skip voided payments, while
  07's history keeps every voided collection with a «ملغاة» badge.
- **Stock restore rule (the design's open Q4):** a container line returns to `sealedQty`, a litre line to
  `looseMl` (`stockRestored`). An opened container is never re-sealed; the total volume is exact.
- **Void-payment:** offered only on `source:'collection'` rows (`Payment.isCollection`); a down-payment is
  voided only with its sale. The sheet shows each touched invoice: «هتتفتح تاني» if it was paid off, else
  «يبقى عليها …», and «المتبقي عليه بعد الإلغاء».
- **Choose-invoice:** a «الأقدم الأول | اختار فاتورة» switch shows only with two or more open invoices; choose
  mode disables «تأكيد الدفعة» until an invoice chip is picked and caps the amount at its remaining. The data
  source re-checks inside the transaction (`InvoiceClosedFailure`). `collectionStaleInvoice` was dropped: the
  failure's own copy covers the concurrent-close case.

## Out
- Manual split of a collection across invoices (D4); an in-place sale-line editor (D3); a voided-sales archive
  screen (02 shows them inline, marked); voiding a cash sale's "payment" (a cash sale has none).

## New ARB (Egyptian register, to confirm while building)
`voidSale` «إلغاء الفاتورة» · `voidSaleBody`/`voidSaleWithCollections` · `voidSaleConfirm` «ألغِ الفاتورة» ·
`saleVoided` «اتلغت الفاتورة» · `voidedBadge` «ملغاة» · `voidCollection` «إلغاء التحصيل» ·
`voidCollectionBody` (which invoices re-open) · `collectionVoided` · `chooseInvoice` «اختار فاتورة» ·
`onInvoice` «على فاتورة {number}». Reuse `cancel`, `genericError`, money/date helpers.
