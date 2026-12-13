# Invoice PDF: merge identical lines

Date: 2026-12-13. Branch `reminder-kinds-suppliers-pdf-merge`.

## Why

A customer read 7 L and a later 0.5 L of the same oil on one invoice as two purchases. The seller adds a
second line when the customer asks for a top-up; the app keeps them apart so each can be edited, but the
printed page should read as one purchase.

## Goal

In every PDF that prints sale lines, lines with the same **product**, the same **unit** (container or
litre) and the same **unit price** print as one row: quantities added, totals added, at the position of
the first of them. 7 L + 0.5 L → «7.5 لتر»; filter + filter → «2 قطعة».

## Non-goals

- The app does not merge: 03's lines, 08's screen data, `Invoice.lines` and the stored sale stay as they
  are. No schema change.
- No merge across invoices on the statement.

## Design

- `InvoiceLine` gains `productId` (read in `_invoiceLine`); two lines are the same product by id, never by
  name.
- A pure function `printedLines(List<InvoiceLine>)` (beside `InvoiceLine`, or in `invoice_text.dart`)
  returns `PrintedLine`s: the merged `InvoiceLine` (summed `qty`, the shared `unitPrice`) and its
  `total`, which is the **sum of the original lines' totals**. It is not recomputed from the merged
  quantity, because a litre line rounds to whole pounds (`LineUnit.charge`): ¼ L + ¼ L at 145 ج.م/L is
  36 + 36 = 72, while ½ L recomputed is 73. The sum keeps the printed rows adding up to the stored
  `sales.total`.
- Order: the merged row sits where the first of its lines was; the rest keep their order.
- The discount: `InvoiceLine` carries only the agreed `unitPrice`, which is what the PDF prints, so "the
  same discount" is "the same unit price". Lines of one product at different agreed prices stay apart.
- `pdfLineRow` takes the printed line (or the line and its total). `buildInvoicePdf` (both the preview
  and `withBalance`) and `buildStatementPdf` (each invoice's lines) print `printedLines(invoice.lines)`.
- Quantities: litre lines sum their ml, so 7000 + 500 = 7500 → «7.5 لتر» through the existing
  `invoiceLineQuantity`; whole lines sum counts.

## Tests

- `printedLines`: merges same product + unit + price; keeps different price, different unit, different
  product apart; keeps first-position order; the litre rounding case keeps the sum of totals.
- For each PDF builder, a sale with mergeable lines: the sum of printed row totals equals `invoice.total`,
  and the merged row's text («7.5 لتر») appears once (the PDF tests already read text through the
  existing `test/support/pdf.dart` helpers).
- 08's screen still shows the separate lines.
