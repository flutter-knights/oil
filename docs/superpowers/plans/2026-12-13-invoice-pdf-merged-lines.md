# Invoice PDF merged lines Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Every PDF that prints sale lines prints lines of the same product, unit and unit price as one row, with quantities and totals added; the app's lines stay separate.

**Architecture:** `InvoiceLine` gains `productId`; a pure `printedLines()` folds an invoice's lines into `PrintedLine`s (merged line + summed total); `pdfLineRow` draws a `PrintedLine`; the invoice and statement PDF builders print `printedLines(invoice.lines)`.

**Tech Stack:** Flutter 3.44.6, `pdf` 3.13.1, flutter_test.

**Spec:** `docs/superpowers/specs/2026-12-13-invoice-pdf-merged-lines-design.md`

## Global Constraints

- No code comments; no redundant type annotations (CLAUDE.md global rules).
- No schema change. `Invoice.lines`, 03 and 08's screen data stay unmerged.
- A merged row's total is the sum of its lines' `total`, never recomputed from the summed quantity.
- `flutter analyze` and `flutter test` clean after every task.

## Review Focus

- ¼ L + ¼ L of one product at 145 ج.م/L: the merged row prints 72, and the printed rows still add to `invoice.total` (Task 1 test).
- Same product at two agreed prices: two rows (Task 1 test).
- Same product sold once by the container and once by the litre: two rows (Task 1 test).
- A voided invoice and an old debt (no lines) print exactly as before (Task 2: existing tests stay green).
- Three lines A, B, A: prints A(merged), B, in that order (Task 1 test).

---

### Task 1: `productId` on `InvoiceLine` and `printedLines()`

**Files:**
- Modify: `lib/features/sales/model/invoice.dart` (`InvoiceLine`: add `final int productId`, required, first in the constructor, in `props`)
- Modify: `lib/features/sales/data/sales_local_data_source.dart` (`_invoiceLine` passes `productId: line.productId`)
- Modify: every `InvoiceLine(` call site under `test/` (start with `test/support/sales.dart`; give distinct ids to lines that are distinct products)
- Test: `test/features/sales/model/invoice_test.dart`

**Interfaces:**
- Produces: `class PrintedLine extends Equatable { final InvoiceLine line; final Money total; }` and `List<PrintedLine> printedLines(List<InvoiceLine> lines)`, both in `lib/features/sales/model/invoice.dart`.

- [ ] **Step 1: Write the failing tests** in `invoice_test.dart`, group `printedLines`:
  - `'7 L and a later 0.5 L of one oil print as 7.5 L'`: two liter lines, productId 1, qty 7000 and 500, unitPrice 150 ج.م → one `PrintedLine` with `line.qty == 7500` and `total == Money.pounds(1125)`.
  - `'two filters print as 2 pieces'`: two whole lines of a piece product (sizeMl 0), qty 1 each → one line, `qty == 2`, total doubled.
  - `'a quarter litre twice keeps the sum of its rounded totals'`: two liter lines, qty 250, unitPrice 145 ج.م → total `Money.pounds(72)` (not 73).
  - `'another price, unit or product stays its own row'`: lines (1, liter, 150), (1, liter, 140), (1, whole, 150), (2, liter, 150) → 4 rows, unchanged.
  - `'the merged row sits where its first line was'`: A(id 1), B(id 2), A(id 1) → rows `[A merged, B]`.
  - `'printed totals add up to the invoice total'`: for a mixed list, `printedLines(lines).fold(total)` equals `lines.fold(line.total)`.

- [ ] **Step 2: Run** `flutter test test/features/sales/model/invoice_test.dart` — expect compile failure (`printedLines` undefined).

- [ ] **Step 3: Implement** `productId`, `PrintedLine`, `printedLines`. Key = `(productId, unit, unitPrice)`; keep the first line's fields, sum `qty` and `total` in first-seen order. Fix every `InvoiceLine(` call site.

- [ ] **Step 4: Run** `flutter analyze && flutter test test/features/sales` — PASS.

- [ ] **Step 5: Commit** `git commit -m "Invoice lines carry their product; printedLines merges identical lines"`.

### Task 2: Print merged rows in the invoice and statement PDFs

**Files:**
- Modify: `lib/features/sales/view/invoice/pdf_parts.dart` (`pdfLineRow(AppLocalizations ar, PrintedLine printed)`; quantity and unit price from `printed.line`, amount from `printed.total`)
- Modify: `lib/features/sales/view/invoice/invoice_pdf.dart` (iterate `printedLines(invoice.lines)`)
- Modify: `lib/features/debts/view/statement/statement_pdf.dart` (first row and the rest from `printedLines(invoice.lines)`)
- Modify: `test/features/sales/view/invoice/pdf_parts_test.dart` (wrap the line in a `PrintedLine`)
- Test: `test/features/sales/view/invoice/invoice_pdf_test.dart`, `test/features/debts/view/statement/statement_pdf_test.dart`

**Interfaces:**
- Consumes: `PrintedLine`, `printedLines` (Task 1).

- [ ] **Step 1: Write the failing tests**:
  - invoice_pdf_test `'identical lines print as one row'`: render `sampleInvoice` with lines [A 7000 ml, A 500 ml] and again with [A 7500 ml] (same totals); `pdfTextCount(drawing)` is equal for both, and less than for [A 7000 ml, B 500 ml]. Same assertion with `withBalance: true`.
  - statement_pdf_test `'identical lines on an invoice print as one row'`: a statement whose one open invoice has [A, A] draws as many text objects as one with [A] merged.
- [ ] **Step 2: Run** both test files — FAIL (text counts differ).
- [ ] **Step 3: Implement** the three changes above.
- [ ] **Step 4: Run** `flutter analyze && flutter test` — all PASS (existing PDF tests unchanged).
- [ ] **Step 5: Commit** `git commit -m "Invoice and statement PDFs print identical lines as one row"`.

### Task 3: CLAUDE.md

- [ ] Add to the invoice (08) bullet in "Current state": the PDF prints lines of the same product, unit and agreed price as one row (`printedLines`, totals summed, never recomputed, so a quarter-litre pair keeps its rounded sum); the app and the stored sale keep them apart; the statement PDF does the same. Spec link.
- [ ] Commit `git commit -m "CLAUDE.md: merged PDF lines"`.
