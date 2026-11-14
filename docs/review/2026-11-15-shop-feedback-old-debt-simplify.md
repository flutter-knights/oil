# Shop feedback and old debts — simplify

Target: branch `shop-feedback-old-debt` against `main` · Reviewer: `/simplify` (reuse, simplification,
efficiency, altitude) · Date: 2026-11-15

| # | angle | file | finding | status |
|---|---|---|---|---|
| 1 | reuse | `sales_local_data_source.dart`, `debts_local_data_source.dart` | Three hand-written `EXISTS (sale_lines …)` checks. | **fixed**: `AppDatabase.hasLines()` beside the schema; the ledger reads it as one extra column |
| 2 | efficiency | `sales_local_data_source.dart` | `voidPreview` ran two queries over the sale's lines. | **fixed**: one query over `products.usedOil` gives `isOpening` and `takesStock` |
| 3 | simplification | `sales_local_data_source.dart` | `watchDay` re-checked lines with a subquery although it already counts them. | **fixed**: `lineCount > 0` |
| 4 | simplification | `sales_local_data_source.dart` | `_costed` kept a null branch the inner join made dead. | **fixed**: `readTable` |
| 5 | reuse | `opening_debt_state.dart`, `opening_debt_cubit.dart` | Customer matching and the phone fill were copied from 03. | **fixed**: `Iterable<Customer>.named` and `phoneAfterMatch` in `customer.dart`, used by both |
| 6 | reuse | `opening_debt_cubit.dart` | A private `_day` beside `day_clock.dart`. | **fixed**: `dateOnly` in `day_clock.dart` |
| 7 | reuse | ARB | `openingDebtAmount` duplicated `amount` («المبلغ»). | **fixed**: removed |
| 8 | simplification | `edit_product_state.dart` | `product!` after a null check. | **fixed**: `if (product case final product? when …)` |
| 9 | simplification | `opening_debt_view.dart`, `app_router.dart` | `<String>[]` and a two-arm switch for an optional `extra`. | **fixed**: `const []`, `state.extra as DateTime?` |
| 10 | altitude | `opening_debt_cubit.dart` | A shared form base for 03 and the old-debt form. | **skipped**: two screens with different fields; the shared rules (5, 6) cover the duplication |
| 11 | altitude | schema | An `is_opening` column instead of "no lines". | **skipped**: a schema change breaks the in-place update and old Drive copies; "no lines" needs neither |

Suite: 2015 tests pass; `flutter analyze` is clean.
