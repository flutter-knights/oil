# Corrections (إلغاء فاتورة · إلغاء تحصيل · اختيار فاتورة) — code review

Target: `main...corrections` · Reviewer: `/code-review` (max effort) · Date: 2026-10-20

15 findings, all verified against the code before fixing. Findings 1–8 are correctness, 9–10 rule
breaches, 11–15 cleanup and efficiency. Five of the ten finder forks hit the session rate limit; their
angles (removed behaviour, cross-file, language pitfalls, wrappers, conventions) ran in the main context.

| # | severity | file | finding | status |
|---|---|---|---|---|
| 1 | important | `payment_allocation_preview.dart` | The preview paired allocation *i* with `open[i]`, so choosing 1057 drew the payment against 1042 (with «يفضل -200») under «الأقدم الأول». | **fixed** — rows matched by `saleId`; a chosen invoice reads «التوزيع · على الفاتورة المختارة» |
| 2 | important | `debts_local_data_source.dart` | The voided-sale filter in the sales join's ON clause also dropped that sale's allocations, so a collection whose only invoice was voided vanished from 07 entirely. | **fixed** — the join keeps voided sales; `_fold` leaves them out of `open`/`paidOff` but reads their allocations, so the collection stays in history, «ملغاة» |
| 3 | important | `invoice_view.dart` | The void sheet could be closed mid-void; the void still committed, but 08 kept showing a live invoice with «واتساب». | **fixed** — `PopScope(canPop: !isBusy)` on both void sheets; a drag bypasses `PopScope` (`Navigator.pop` in `onClosing`), so 08 reloads whenever its sheet returns no answer |
| 4 | important | `collection_sheet.dart` | In choose mode before a pick, an amount typed earlier kept the oldest-first preview on screen. | **fixed** — no preview or balance until an invoice is picked |
| 5 | minor | `collection_cubit.dart` | Above a chosen invoice's remaining showed «أكبر من المتبقي عليه» (more than the customer owes) — false. | **fixed** — `FieldError.aboveInvoiceRemaining` «أكبر من المتبقي على الفاتورة دي» |
| 6 | important | `void_sale_sheet.dart` | The collected-sale copy always claimed other invoices re-open, and never named them when they did. | **fixed** — `VoidPreview.reopens` lists the other live invoices; the body says the collection on this invoice is voided, and a second line names the re-opened ones |
| 7 | important | `invoice.dart` / `invoice_pdf.dart` | A voided آجل invoice's PDF read الإجمالي 1,000 · المدفوع 0 · الباقي 0 — inconsistent, and reading as paid off. | **fixed** — a voided invoice's PDF prints «ملغاة» (red) and only «الإجمالي»; rendered with `pdftoppm` and checked by eye |
| 8 | minor | `invoice_view.dart` | `CustomIconButtonStyle.plain` ignores `tone`, so the trash action drew grey. | **fixed** — `soft` + `AppTone.danger` |
| 9 | minor | `void_sale_sheet.dart` | The subtitle composed the raw customer name (localization rule: isolate user text). | **fixed** — `AppFormat.isolate` |
| 10 | minor | `sale_tile.dart` / `statement_view.dart` | `Opacity(0.6)` on still-tappable voided rows pushed text to ~2.3:1, below the AA rule. | **fixed** — no opacity; the danger «ملغاة» badge marks the row and 02 strikes the total through |
| 11 | minor | `debts_local_data_source.dart` | The directed-allocation rule was written twice (data source and sheet state), and the data source lacked the `amount > 0` guard. | **fixed** — one `allocateTo` beside `allocate()`, used by both |
| 12 | minor | `sales_local_data_source.dart` | `_restoreStock` duplicated `_takeStock`. | **fixed** — both go through `_moveStock` |
| 13 | minor | `sales_local_data_source.dart` | `_paid()` used a non-correlated `IN (SELECT id FROM payments …)`, scanning every payment per run. | **fixed** — an inner join on live payments inside the sum; a live re-emit test proves the streams still follow a payment-only write. The `payment_allocations.sale_id` index is pre-existing debt, left for its own change |
| 14 | minor | `sales_local_data_source.dart` | `voidPreview` built a full `Invoice` (four queries) to read a name and a flag. | **fixed** — `VoidPreview(customerName, hasCollections, reopens)` from three narrow queries |
| 15 | minor | `void_collection_sheet.dart` | The void's balance arithmetic lived in the View. | **fixed** — `Statement.reopenedBy(payment)` and `remainingWithout(payment)`, unit-tested |

Each fix is pinned by a test: preview pairing and the pending-pick state (collection sheet), the
voided-sale collection in 07's history (debts data source), the reload after an unanswered close and the
trash style (08), the re-open line (void sheet and `voidPreview`), the struck total (sale tile), the
voided PDF (invoice PDF), `allocateTo`, and the `Statement` arithmetic. `flutter analyze` clean; full suite
green (1740).
