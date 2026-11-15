# Old debts (مديونية قديمة) and the shop's feedback of 14 November

The shop owner asked for five things after using the release build.

1. **03b names the cost.** A price below cost read «السعر أقل من التكلفة» with no figure, so the seller
   guessed again. The error now reads «السعر أقل من التكلفة — التكلفة {cost} ج.م», with the same
   `SaleLine.unitCost` the check compares (per litre on a litre line).
2. **A sale on another day lands on that day.** 02's day navigator already dated expenses on the shown day
   at the clock's time. «بيع جديد» did not: `add()` stamped `DateTime.now()`. The tab now passes the shown
   day in `/new-sale`'s `extra`, 03 says «بتاريخ …» under its title, and the sale and its down-payment take
   `atClockOn(day, now())`. Home's «بيع جديد» stays today.
3. **Old debts.** A button on 06 («مديونية قديمة») opens a form: the customer, picked from the saved ones or
   typed as a new one exactly as on 03, an optional phone and plate, the amount and the date it was owed
   since (today by default, never later). It lands on that customer's 07.
4. **Sale mode on edit.** The edit screen locked «طريقة البيع» for every product, captioned «مربوط بفواتير
   قديمة», even with no sales. Sale lines store their own unit, so the mode is now editable; the size stays
   locked. «لتر بس» reads «سايب بس».
5. **Does an update keep the data?** Yes, when the new APK is signed with the same release key
   (`android/key.properties`), keeps `com.flutterknights.oil`, has a version code no lower than the
   installed one, and the schema is unchanged or migrated. This work changes no table, and the version is
   now 1.0.2+3.

## D1 — an old debt is a debt sale with no lines

No schema change. `schemaVersion` is 1 with no `onUpgrade`, and restore checks every table's columns, so a
new column would need a migration, a reworked restore, and would break the shop's existing Drive copies.
A `sales` row with `is_debt = 1`, the amount as `total`, plate `''` when none is typed, and no
`sale_lines` is unambiguous: 03 refuses a sale with no lines.

- **Not a sale.** 02's day and `watchMonthCustomers` filter `_hasLines`; `_periodSales` inner-joins the
  lines. So profits, home's day split and month comparison, and the «المبيعات»/«الأرباح» files never see it.
- **A debt.** Debts' ledger reads it like any debt sale, so 06's total, home's top debtors, 07 and the
  «العملاء» file include it, and a collection pays it oldest first. `DebtInvoice.isOpening` and
  `Invoice.isOpening` flag it.
- **Shown as one.** 07's card badges «مديونية قديمة» (warning) and drops an empty plate; `openPlates` and
  `Customer.plates` skip `''`, and `getInvoice` maps it to null. The invoice PDF prints «مديونية قديمة» in
  place of the column band; the statement PDF prints it beside the number.
- **Undo.** 07's card opens 08, whose «إلغاء الفاتورة» voids it like any invoice (no stock to return).

## Revision after review (2026-11-15)

- The plate is an autocomplete over the matched customer's earlier plates, with their pills, as on 03, at the
  shop owner's request; it converts digits like 03's, so one car is never saved two ways.
- The date is stored at that day's midnight, so an old debt sorts before the same day's invoices.
- `sale_lines(sale_id)` gets an index in `beforeOpen`; the ledger's per-row `EXISTS` was quadratic without it.
- The void sheet, 07b's chips, the paid-off row and the statement PDF's band all read an old debt as one.

## Out

Editing an old debt's amount (void and record it again), and a note field.
