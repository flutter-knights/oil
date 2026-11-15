# Shop feedback and old debts — code review

Target: branch `shop-feedback-old-debt` against `main` (the cost in 03b's error, a sale on the picked day, the
editable sale mode, «سايب بس», old debts) · Reviewer: `/code-review` (max effort) · Date: 2026-11-15

15 findings: 13 fixed, 2 rulings.

| # | kind | file | finding | status |
|---|---|---|---|---|
| 1 | perf | `debts_local_data_source.dart` | The ledger's correlated `EXISTS` over `sale_lines` had no index on `sale_id`: about 3.1 s for a year of history, against 13 ms before. | **fixed**: `beforeOpen` runs `CREATE INDEX IF NOT EXISTS sale_lines_sale_id`. Restore copies rows only, so old and new Drive copies are unaffected |
| 2 | data | `opening_debt_view.dart` | The plate was a plain field, so Arabic-Indic digits could save one car two ways. The shop owner also asked for 03's plate suggestions here. | **fixed**: an `AppAutocompleteField` over the matched customer's plates, with their pills, keyed by the match; `AppAutocompleteField` gained `isOptional` |
| 3 | data | `opening_debt_view.dart` | The phone field dropped 03's `DigitsInputFormatter.asciiDigits`, so `whatsappNumber` could read null. | **fixed** |
| 4 | order | `opening_debt_cubit.dart` | Stamping the clock's time sorted an old debt after the same day's invoices, so oldest-first paid it later. | **fixed**: stored at the day's midnight |
| 5 | PDF | `statement_pdf.dart` | A statement made only of old debts drew an empty column band. | **fixed**: the band is drawn when any invoice has lines |
| 6 | input | `opening_debt_view.dart` | The amount accepted a decimal that `wholeNumber` then refused. | **fixed**: `allowDecimal: false` |
| 7 | copy | `void_sale_sheet.dart` | The void sheet promised the old debt stays on 02 «ملغاة»; it was never there. | **fixed**: `VoidPreview.isOpening`, «المديونية هتتشال من حساب العميل، ومش بتظهر في المبيعات.», no stock sentence |
| 8 | copy | `debt_text.dart` | 07b's chips gave an old debt no mark and no year. | **fixed**: «مديونية قديمة · 20 سبتمبر 2025 · متبقي …» |
| 9 | copy | `debt_text.dart` | A paid-off old debt lost its plate. | **fixed**: the mark, then the plate when there is one |
| 10 | edge | `opening_debt_view.dart` | A clock moved back across midnight could save a date after today. | **fixed**: `submit` clamps to today |
| 11 | e2e | `.maestro` | Two flows still asserted the lock and «By the litre». | **fixed**: `edit-size-locked-sale-mode-changes.yaml` switches and saves; «Loose only» |
| 12 | layout | `deferred_invoice_card.dart` | Three children in a `spaceBetween` wrap floated the old-debt badge apart from the plate. | **fixed**: the badges sit in their own `Wrap` |
| 13 | copy | `sale_line_sheet.dart` | For a product listed under its cost, the error names the cost though the list price is the real floor. | **ruling: stands**. The message is true (the price is below cost); #44 stops new products being listed that way, so only old rows reach it |
| 14 | compat | `sales_local_data_source.dart` | A 1.0.1 build restoring a 1.0.2 copy reads old debts as 0-item sales. | **ruling: stands**. The shop runs one phone and updates it; 1.0.2 reads every copy correctly |
| 15 | tests | `sales_local_data_source_test.dart` | The month-customers assertion could not fail. | **fixed**: a second customer whose only record is an old debt |

Also from the review's overflow: the retry test now retries.
