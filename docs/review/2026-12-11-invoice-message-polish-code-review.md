# Code review (correctness): invoice message polish

Branch `invoice-message-settings`, `git diff origin/main...HEAD`. Verified by reading every touched file, `flutter analyze` (clean) and `flutter test test/features/sales test/features/debts` (677 pass).

## Findings

### 1. Important: a Maestro flow still expects the old file name

`.maestro/flows/11-export-share/invoice-share-opens-share-sheet.yaml` passes `MATCH: 'فاتورة 1[.]pdf'` to `share_sheet_back.yaml`. The shared file is now «فاتورة 1 - dd-MM-yyyy.pdf», so the match fails, and the flow's `name:` line still says «فاتورة 1.pdf». The statement flow already uses the dated form (`كشف حساب [0-9]{2}-[0-9]{2}-[0-9]{4}[.]pdf`), so use `'فاتورة 1 - [0-9]{2}-[0-9]{2}-[0-9]{4}[.]pdf'` and fix the name. No unit test covers `.maestro`, so CI stays green while the e2e suite breaks. Nothing else in `.maestro`, README or `android/` mentions the caption or the PDF name.

## Checked, no defect

- **Caption.** `\n*إجمالي حسابك لحد النهارده: {owed} ج.م*` has no space inside the asterisks, so WhatsApp bolds it. It starts and ends with Arabic letters, so bidi cannot swap the markers. The `\n` survives both the intent text extra and the `SharePlus` fallback. `AppFormat.isolate` still wraps the name and shop, and the new line has none.
- **`owesOnOthers`** is `owed > remaining`, so these cases come out right:
  - an owed amount of 0 gives no line;
  - a customer whose only debt is this invoice gets no line;
  - a paid cash or آجل invoice plus an old debt gets the line, and the old debt is counted through `Invoice.owed`.

  A voided invoice cannot send: the WhatsApp footer is hidden and `remaining` is 0.
- **File name.** `AppFormat.fileDate` uses `'en'`, so the digits are Latin and the name has no illegal character (`/`, `:`). `createdAt` is the sale's own date, so a back-dated sale gets its sale day, the same one the PDF header prints with `numericDate(createdAt)`. Share and WhatsApp both call `_fileName(invoice)`, so the name is identical. The name is stable per invoice, so `writeAsBytes` overwrites a repeat send. A stale «فاتورة N.pdf» from an older build is never read and stays in the cache directory until Android clears it (the folder already grew without bound before this change).
- **Tests.** The caption tests use exact string equality, so they would fail on a wrong marker or newline. `_pdfName` ('25-09-2026') comes from `DateTime(2026, 9, 25, 15, 40)` in local time, and `fileDate` formats in local time too, so there is no time-zone or locale brittleness. The balance-line cases cover cash, آجل and paid-off آجل, and the case with no line is kept.
- **Removed keys.** `whatsappInvoiceOwed` and `whatsappDebtInvoiceOwed` appear in no `lib/`, `test/`, `.maestro/` or `CLAUDE.md` file. They remain only in the historical #48 spec and plan, plus the old 2026-10 whatsapp spec and plan, which is acceptable. `lib/l10n/gen` matches the ARBs: `whatsappBalanceLine` and the new `whatsappDebtInvoice` are present in both locales, and no sentences are concatenated; the only joins are the `\n` and the markers, as intended.
- **Dropped settings card.** No trace in the diff. It touches nothing under `lib/features/settings`, `backup` or `core`, nothing hydrated, and not `pubspec.yaml`, the database or the Drive restore. A grep for message-settings names (`InvoiceMessage`, `MessageSettings`, `balanceLineEnabled`) finds nothing in `lib`, `test`, `.maestro`, `docs` or `CLAUDE.md`. The spec's "was designed and built, then dropped" sentence is history, not code.
- **House rules.** The diff adds no comments, redundant annotations or hex literals, and no schema, database or backup change. The CLAUDE.md "real users" rewrite of the schema note is consistent with the memory rule.

## Minor, optional

- `invoice_view_test.dart` never asserts the balance line through `InvoiceView` (the WhatsApp text there always comes from `_withPhone`, whose `owed` equals `remaining`). `sale_text_test.dart` covers the string, but nothing pins that the view passes the invoice it previews into the caption. Low risk.
- The CLAUDE.md sentence "the lines below that say a phone 'clears its app data once' describe how the earlier columns were added" is accurate but leaves several stale "clears its app data once" lines standing. Harmless.

## Verdict

One real defect, the Maestro flow, which is a one-line fix. Nothing else needs changing before merge.
