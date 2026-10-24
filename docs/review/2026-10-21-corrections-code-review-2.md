# Corrections — code review, second pass

Target: `main...corrections` after `/simplify` · Reviewer: `/code-review` (max effort) · Date: 2026-10-21

15 findings. 11 fixed, 4 recorded as known or pre-existing (one of them accepted by the owner).

| # | severity | file | finding | status |
|---|---|---|---|---|
| 1 | important | `void_sale_sheet.dart` | The sheet never said a آجل sale's down-payment is voided too, and promised a stock return for a used-oil-only sale. | **fixed** — `VoidPreview(takesStock, hasDownPayment, hasCollections, reopens)`; one sentence per fact |
| 2 | important | `sales_local_data_source.dart` | A void after a «جرد» adds the sale's quantities onto a count that already reflects the shelf, so the goods are counted twice. | **known, accepted by the owner** (2026-10-24) — re-count the product after such a void (spec "Known, accepted") |
| 3 | important | `collection_sheet.dart` | Choose-mode chips read only «فاتورة {id}»; the spec's picker shows number · date · remaining. | **fixed** — «فاتورة {id} · {day} · متبقي {amount}» from `allocationSubtitle` |
| 4 | important | tests | No test ran the real `voidSale` with a split collection and a bystander payment, so D1's scope was unpinned. | **fixed** — split collection voided whole, bystander live, the other invoice keeps only the bystander's 100 |
| 5 | minor | `stock.dart` | A litre void comes back loose, so a container the sale opened stays opened and can keep the product «قرب يخلص». | **known, accepted** — the locked restore rule; sale lines store no opened count (spec "Known, accepted") |
| 6 | minor | `void_collection_sheet.dart` | The escape read «إلغاء» beside «ألغِ التحصيل»; the design says «رجوع». | **fixed** — `goBack` «رجوع» |
| 7 | minor | tests | `voidPreview`'s live-payment filter was unpinned. | **fixed** — an already-voided collection is neither attached nor re-opens anything |
| 8 | minor | `app_ar.arb` | «يبقى عليها {amount}» had no «ج.م». | **fixed** — «يبقى عليها {amount} ج.م» / "Owes {amount} EGP" |
| 9 | minor | `app_ar.arb` | `voidSaleReopens` said «فواتير تانية» for a single invoice. | **fixed** — «وهترجع عليها فلوس تاني: {invoices}», no count in the wording |
| 10 | minor | `statement_view.dart` | A collection row opened a destructive sheet with no chevron, and looked like an inert down-payment row. | **fixed** — collection rows keep the kit chevron; down-payment rows read «المقدّم بيتلغي مع الفاتورة» |
| 11 | minor | `app_bottom_sheet.dart` | A no-drag sheet still drew a grab bar. | **fixed** — `AppBottomSheet(showHandle: false)` on both void sheets |
| 12 | minor | `statement_view.dart` | 07's rule line stated oldest-first as absolute. | **fixed** — «… من الأقدم للأحدث، أو على فاتورة تختارها» |
| 13 | minor | `collection_sheet.dart` | 07b can be closed mid-save; only its snackbar is lost. | **pre-existing** on `main` (and the expense and shop sheets); recorded, not changed here |
| 14 | nit | `collection_sheet.dart` | `CustomSegmentedControl<bool>(` spelled an inferred type. | **fixed** |
| 15 | nit | `CLAUDE.md` | Payment editing was cited to the corrections spec; the deferral is debts spec D10. | **fixed** |

New tests cover each fix: the down-payment and no-stock lines, the absent drag handle, D1's scope with a
bystander, `voidPreview` ignoring a voided collection and a used-oil-only sale, 07's hint, and
`showHandle`. `flutter analyze` clean; full suite green (1748).
