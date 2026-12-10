# The account total on an invoice sent on WhatsApp — Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** 08's WhatsApp caption ends with the customer's whole balance when they owe on another invoice.

**Architecture:** `getInvoice` reads one more number, `Invoice.owed`, from the customer's live آجل sales;
`InvoiceText.whatsappMessage` picks one of two new full-sentence captions when `owed > remaining`.
No screen, PDF or schema changes.

**Tech Stack:** Flutter 3.44.6, Drift, flutter_test, gen-l10n.

**Spec:** `docs/superpowers/specs/2026-12-10-invoice-account-total-design.md`

## Global Constraints

- Captions are always Arabic, built with `lookupAppLocalizations(const Locale('ar'))`, names and shop isolated
  with `AppFormat.isolate`, amounts with `AppFormat.money`.
- New copy, exact: `whatsappInvoiceOwed` = «أهلًا يا {name}، دي فاتورتك رقم {number} من {shop}. الإجمالي
  {total} ج.م. وإجمالي اللي عليك لحد النهارده {owed} ج.م»; `whatsappDebtInvoiceOwed` = «أهلًا يا {name}،
  دي فاتورتك رقم {number} من {shop}. الإجمالي {total} ج.م، والباقي عليك {remaining} ج.م. وإجمالي اللي
  عليك لحد النهارده {owed} ج.م». English: «… Your total balance today is {owed} EGP».
- Sales never imports debts in `lib/`. No comments in code. No schema change.

## Review Focus

- Another customer's debts must never reach the caption → Task 1 test «owed reads this customer only».
- A voided sale, and a voided collection, must not move `owed` → Task 1 tests.
- An old debt (a debt sale with no lines) counts as owed → Task 1 test.
- A cash sale to a debtor, and a paid-off آجل invoice of one, still add the total → Task 2 tests.
- `owed` must equal 06/07's `Statement.remaining` for the same ledger → Task 1 parity test.

---

### Task 1: `Invoice.owed` read by `getInvoice`

**Files:**
- Modify: `lib/features/sales/model/invoice.dart`, `lib/features/sales/data/sales_local_data_source.dart`
- Modify: `test/support/sales.dart` (`sampleInvoice(owed:)`, default `Money.zero`)
- Test: `test/features/sales/data/sales_local_data_source_test.dart` (group `'the customer’s balance'`),
  `test/features/debts/data/owed_parity_test.dart`

**Interfaces:**
- Produces: `Invoice.owed` (`Money`, constructor `this.owed = Money.zero`, in `props`) and
  `bool get owesOnOthers => owed > remaining` (add `operator >` to `Money` only if it is missing).

- [ ] **Step 1: Write the failing tests** in the new group, with `addSaleAt`, `allocate`, `addCustomer`,
  `markSaleVoided`, `markPaymentVoided`:
  - two debt sales of 1,000 and 600 for كريم, 400 collected on the first → `getInvoice(second).owed` is
    1,200.
  - a cash sale of كريم with that debt → its `owed` is 1,200 and `owesOnOthers` is true.
  - a third debt sale voided → `owed` unchanged; the 400 collection voided → `owed` 1,600.
  - `addSaleAt(..., isDebt: true, itemized: false)` (an old debt of 500) → counted.
  - another customer's debt sale of 900 → not counted («owed reads this customer only»).
  - a customer whose one debt is this invoice → `owed == remaining`, `owesOnOthers` false.
- [ ] **Step 2:** `flutter test test/features/sales/data/sales_local_data_source_test.dart` → FAIL (no `owed`).
- [ ] **Step 3: Implement.** In `getInvoice`, after reading the sale, select the customer's sales with
  `isDebt` and `voidedAt.isNull()`, add `_paid()`, and sum `total − paid` where it is above zero.
- [ ] **Step 4:** the same command → PASS.
- [ ] **Step 5: Parity test.** In `owed_parity_test.dart`, seed one ledger (two debts, an old debt, a
  collection, a voided collection, a voided sale) and expect
  `(await sales.getInvoice(id)).owed == (await debts.watchStatement(customer).first).remaining`.
  Run it → PASS.
- [ ] **Step 6: Commit** «getInvoice reads what the customer owes in all».

### Task 2: the caption carries the total

**Files:**
- Modify: `lib/l10n/arb/app_ar.arb`, `lib/l10n/arb/app_en.arb` (with `@` descriptions and placeholders
  like `whatsappDebtInvoice`'s, plus `owed`), then `flutter gen-l10n`
- Modify: `lib/features/sales/view/widgets/sale_text.dart` (`InvoiceText.whatsappMessage`)
- Modify: `CLAUDE.md` (the WhatsApp bullet: «08's caption ends with the customer's whole balance when they
  owe on another invoice»)
- Test: `test/features/sales/view/widgets/sale_text_test.dart`, `test/features/sales/view/invoice_view_test.dart`

**Interfaces:**
- Consumes: `Invoice.owed`, `Invoice.owesOnOthers` from Task 1.

- [ ] **Step 1: Write the failing tests** in `group('InvoiceText')`:
  - cash, `owed: Money.pounds(1250)` → `'$head. وإجمالي اللي عليك لحد النهارده 1,250 ج.م'`.
  - آجل part-paid (remaining 2,090), `owed: Money.pounds(3340)` →
    `'$head، والباقي عليك 2,090 ج.م. وإجمالي اللي عليك لحد النهارده 3,340 ج.م'`.
  - paid-off آجل (`paid: Money.pounds(3090)`), `owed: Money.pounds(500)` →
    `'$head، والباقي عليك 0 ج.م. وإجمالي اللي عليك لحد النهارده 500 ج.م'`.
  - آجل with `owed == remaining` → today's caption, no «إجمالي اللي عليك».
  - In `invoice_view_test.dart`: a آجل invoice with a phone and `owed` above its remaining sends
    `args['text']` ending «وإجمالي اللي عليك لحد النهارده … ج.م».
- [ ] **Step 2:** run both files → FAIL.
- [ ] **Step 3: Implement** the two ARB entries, `flutter gen-l10n`, and the switch in `whatsappMessage`.
- [ ] **Step 4:** run both files → PASS; then `flutter analyze` → «No issues found!» and `flutter test` → all pass.
- [ ] **Step 5: Commit** «08's WhatsApp caption ends with the customer's whole balance».
