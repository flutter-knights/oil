# Supplier accounts — final design (binding for the build)

Decision inputs: four HTML variants (a Debts mirror, b Running ledger, c Action-first, d Invoice cards) in the
git-ignored `docs/design-audit/suppliers/accounts/`, judged by a UX judge (measured probes) and a Flutter judge.
Base **C** (best total, densest, the counter jobs above the fold), with **A**'s stacked sections and sheets, and
grafts named per element. Picked by me on the judges' scores: the owner was away and asked for the judged winner.
Spec: `2026-12-13-supplier-accounts-design.md`.

## Rubric (UX judge 6 axes + Flutter judge 2, two judges summed, /80)

| Variant | UX judge /40 | Flutter judge /40 | Total |
|---|---|---|---|
| A Debts mirror | 34 | 34 | 68 |
| B Running ledger | 26 | 27 | 53 |
| C Action-first | 37 | 36 | **73** |
| D Invoice cards | 31 | 29 | 60 |

Both judges asked for C's segment to become A's stacked 07 sections; the Flutter judge preferred A for reuse. C's
rows are plain `AppListTile`s, so the combined design costs no more than A.

## 1. Entry on 06 (debts tab)

- A `CustomIconButton(icon: AppIcons.store, tooltip: «الموردين», style: soft)` before the existing «مديونية
  قديمة» text button. Two text actions clip the title «المديونيات» at 1.3× on 360 dp (all four variants).
  New `AppIcons.store` (Lucide store, e3e4). (cross-cutting fix)

## 2. Suppliers list (`/suppliers`, «حسابات الموردين»)

- App bar: back, title, «مورد جديد» (filled, compact, plus icon). (C)
- Summary `SectionCard` in 06's hero-card shape: caption «علينا للموردين», `MoneyText` lg danger with the total,
  and «{n} موردين من {m} لسه ليهم فلوس» (C; plural through ARB). Not a blue hero.
- Caption «مرتبين من الأكتر علينا», then a `DividedList` of `AppListTile` rows: title the name; subtitle «علينا
  {amount} ج.م» (owed) or a success `CustomBadge` «خالص» (nothing owed); no phone badge. Sorted by owed descending, then name. One tap target per row → `/supplier`
  (no inline «دفعة»). (C, cross-cutting fix)
- Empty: `CustomEmptyView` «لسه مفيش موردين», message «ضيف الشركة اللي بتاخد منها زيت بالأجل، وسجّل فواتيرها
  ودفعاتها، وهتعرف فاضل كام لكل شركة.», action «ضيف أول مورد». (C)
- Loading: kit spinner. Error: `ScrollableCenter` + `CustomErrorView(onRetry)`. (cross-cutting fix)

## 3. Supplier page (`/supplier`, the id in `extra`)

- App bar: back, the supplier's name (one line, ellipsis), the phone under it as subtitle when present (stored
  shape through `AppFormat.isolate`), a dial `CustomIconButton` (AppIcons.phone) when a phone exists. (C)
- Counter card (`SectionCard`): «فاضل علينا» over `MoneyText` lg danger; «{n} فواتير مفتوحة»; full-width row of
  «دفعة» (filled, first) and «فاتورة جديدة» (tonal). When nothing is owed: «خالص» success badge in place of the
  amount, and «دفعة» is hidden, as 07 hides «تسجيل دفعة». (C, cross-cutting fix)
- Then stacked sections, no segment (A):
  1. `SectionHeader` «الفواتير المفتوحة» with its count, a `DividedList` of compact rows: title the day («10
     سبتمبر»; the year only when it is not this year, and always on an opening balance), subtitle «الدفع {paid}
     من {total}» or «لسه مفيش دفعات», trailing «فاضل» over the remaining in danger. An opening balance carries a
     neutral badge «مديونية قديمة». Caption under the list: «الدفعة بتسدد الأقدم الأول». (C)
  2. «فواتير خالصة»: same rows, a success «خالصة» badge, subtitle «الإجمالي {total}». (C)
  3. «سجل الدفعات», newest first: title the day, subtitle the split («على فاتورة 10 سبتمبر» for one;
     «18,000 على المديونية القديمة · 7,000 على فاتورة 10 سبتمبر» as two lines for several), trailing the amount.
     A paid-now carries an info badge «مع الفاتورة» and is not tappable; one caption under the list: «اللي اتدفع مع
     الفاتورة بيتلغي مع فاتورته». A voided payment: danger «ملغاة» badge, amount struck through, no `Opacity`.
     (C, d's split wording)
- A tap on an open or paid-off invoice row opens the void-invoice sheet; a tap on a «دفعة» row opens the
  void-payment sheet. A voided invoice is not listed (its payments stay in the history, «ملغاة»).
- Loading / error as the list.

## 4. Sheets (all `showAppBottomSheet`, `FormFooter` primary first)

- **New supplier** («مورد جديد»): «اسم المورد» (required; duplicate → «فيه مورد بالاسم ده»), «التليفون» optional
  with `ContactPhoneButton`, «مديونية قديمة» optional: amount and «من يوم» date button in one row (C), helper
  «لو علينا فلوس للشركة دي من قبل التطبيق». Save «حفظ المورد».
- **New invoice** («فاتورة جديدة», subtitle the supplier): day as a full-width tonal date button «النهارده، 13
  ديسمبر» (d) over `showDatePicker(lastDate: today)`; «إجمالي الفاتورة» (required, > 0); «دفعت كام دلوقتي» with
  helper «لو ما دفعتش حاجة سيبها 0» (A) and a «كله · {total}» `ChoiceChips` (A); error above the total «أكبر من
  إجمالي الفاتورة»; `SummaryRow` «هيفضل علينا من الفاتورة دي» (danger). Save «حفظ الفاتورة».
- **Payment** («دفعة», subtitle «{supplier} · علينا {owed}»): «المبلغ» (required), «كل المتبقي · {owed}» chip,
  error «أكبر من اللي علينا»; the oldest-first preview «التوزيع · الأقدم الأول», one row per invoice it touches:
  «فاتورة {day}» with «متبقي {remaining}» and a trailing amount, «هتتقفل» success badge or «يفضل {x}»; then
  `SummaryRow` «فاضل علينا بعد الدفعة». Save «تأكيد الدفعة». (C, 07b)
- **Void invoice** («إلغاء فاتورة {day}», or «إلغاء المديونية القديمة» for the opening balance, danger, `enableDrag: false`, no handle, `PopScope` while busy): a small
  card of the invoice (day, total, paid) (b), then one sentence per consequence, each ending in its amount (d):
  the invoice leaves the account and is no longer owed, its payments staying in the history marked «ملغاة»; the paid-now is voided with it; each
  payment allocated to it is voided whole; each other invoice those payments also paid owes again («فاتورة 15
  سبتمبر هترجع علينا 10,000 ج.م»). `SummaryRow` «فاضل علينا بعد الإلغاء». Footer «إلغاء الفاتورة» (danger) and
  «رجوع». (A, b, d)
- **Void payment** («إلغاء الدفعة», same sheet rules): the payment's day and amount, each invoice it paid
  («هتتفتح تاني» or «يبقى عليها {x}»), `SummaryRow` «فاضل علينا بعد الإلغاء», «إلغاء الدفعة» (danger) and «رجوع».
  (cross-cutting fix, 07's void-collection sheet)

## 5. Copy rules

- «علينا» beside every owed figure on both screens and every sheet; never rely on the red alone (06 uses the same
  red for «لينا»).
- Amounts through `MoneyText` / `AppFormat.money` with «ج.م» after; Latin digits.
- Dates day and month; the year only when it differs from today's, and on an opening balance.

## Flutter mapping

- `lib/features/suppliers/`: `model/` (Supplier, SupplierInvoice, SupplierPayment, SupplierAccount with open,
  paidOff, payments, remaining), `data/` (local data source + repository), `view/` (`suppliers_view.dart`,
  `supplier_view.dart`, `widgets/` for the five sheets and the rows), `view_model/` (SuppliersCubit,
  SupplierCubit, NewSupplierCubit, SupplierInvoiceCubit, SupplierPaymentCubit, VoidSupplierInvoiceCubit,
  VoidSupplierPaymentCubit), `suppliers_di.dart`.
- Kit only: AppScaffold, SectionCard, SectionHeader, DividedList, AppListTile, CustomBadge, MoneyText, SummaryRow,
  CustomElevatedButton, CustomIconButton, CustomTextInput, CustomNumericInput, ContactPhoneButton, ChoiceChips,
  FormFooter, showAppBottomSheet/AppBottomSheet, CustomEmptyView, CustomErrorView, CustomSnackBar. New
  `AppIcons.store` only. The debts widgets (`DeferredInvoiceCard`, `PaymentAllocationPreview`) stay untouched:
  they are typed to `DebtInvoice`, and the compact rows here need neither.
- Shared logic: the oldest-first split moves to `lib/core/utils/allocation.dart` as a function over `(id,
  remaining)` records; debts' `allocate()` calls it. Effort: M.

## Known, not changed here

- The kit's success badge pair (green700 on green050) measures 4.47:1, just under AA. It is the shipped
  `AppTone.success`, pinned by `app_tone_test.dart` and used by 07's «خالصة»; changing it is a theme change for
  every screen, reported for a separate fix.
