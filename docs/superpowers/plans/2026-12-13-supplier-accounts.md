# Supplier accounts («حسابات الموردين») Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** The owner records each distributor, its invoices, its payments and an opening balance, and reads what the shop still owes each one and in total, with voids that work like 06/07's corrections.

**Architecture:** A new feature, `lib/features/suppliers/`, built as debts in reverse: four new tables in schema 3, one local data source that folds one join (`_ledger()`) into a `SupplierAccount` per supplier, one repository, seven Cubits, two root-flow screens (`/suppliers`, `/supplier`) and five sheets. The oldest-first split moves to `lib/core/utils/allocation.dart`, which debts' `allocate()` and suppliers both call. Suppliers imports no other feature. Only the router, DI and 06's app bar (by path) reach it.

**Tech Stack:** Flutter 3.44.6, Drift 2.35, flutter_bloc (Cubit), dartz, GetIt, go_router, mocktail.

**Spec:** `docs/superpowers/specs/2026-12-13-supplier-accounts-design.md` (rules) and the binding `docs/superpowers/specs/2026-12-13-supplier-accounts-final.md` (layout, copy, sheets). Read both before any task. Where the final design quotes Arabic, that quote is the copy.

## Global Constraints

- **Run order.** The shop is live on schema 2. Schema 3 belongs to the reminder-kinds plan (`docs/superpowers/plans/2026-12-13-reminder-kinds.md`, Task 2): it sets `schemaVersion => 3`, owns the `if (from < 3)` block, `test/fixtures/schema_v2.sql` and the restore of v2 copies. That task must land before Task 1 here.
- **What this plan adds to schema 3.** It only appends:
  - four `createTable` calls at the end of the `if (from < 3)` block;
  - four `_addedIn` entries at 3;
  - one `beforeOpen` index;
  - assertions in the existing migration and restore tests.
- **Money.** Amounts are `Money` (integer piasters), typed as whole pounds and read with `DigitsInputFormatter.wholeNumber` → `Money.pounds`. Never a `double`.
- **Dates.** Build every date with the `DateTime` constructor, never a `Duration`. Use `dateOnly` and `atClockOn` from `core/utils/day_clock.dart`.
- **Imports.** Suppliers imports no other feature. Nothing imports suppliers except `app_router.dart` and `dependency_injection.dart`. 06 pushes `AppRoutes.suppliersPath` by path.
- **Copy.**
  - «علينا» sits beside every owed figure, on both screens and every sheet.
  - Amounts go through `MoneyText` or `AppFormat.money`, followed by «ج.م».
  - Digits are Latin.
  - A date is day and month (`AppFormat.dayMonth`). Use `AppFormat.dayMonthYear` when the year differs from today's, and always on an opening balance.
  - A supplier's name inside a sentence goes through `AppFormat.isolate`.
- **Voided rows.** A voided row is never dimmed with `Opacity`. It gets a danger `CustomBadge` «ملغاة» (`l10n.voidedBadge`) and a struck-through amount.
- **UI.** Use the kit only (`.claude/rules/widgets.md`). The one new token is `AppIcons.store = IconData(0xe3e4, fontFamily: _family)` (Lucide `store`, 58340 in `lucide_icons_flutter` 3.1.20's `codepoints.json`).
- **User rules.** No comments or doc comments anywhere. No redundant type annotations: no `<Widget>[`, no typed closure parameters, no `final Foo x =`.
- **ARB.** `lib/l10n/arb/app_ar.arb` is the template and carries each `@key` description. `app_en.arb` carries translations. Run `flutter gen-l10n` and commit `lib/l10n/gen/`. Reuse an existing key only where this plan names it.
- **Drift.** Regenerate with `dart run build_runner build --delete-conflicting-outputs` and commit `app_database.g.dart`.
- **Builds.** The disk is nearly full. Never build an APK.
- **Each task ends** with `flutter analyze` → "No issues found!", `flutter test` → all pass, and one commit. Each commit message ends with `Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>`.
- **Mocktail.** Call `registerFallbackValue` for `SupplierDraft`, `SupplierInvoiceDraft` and `Money.zero` wherever `any()` matches them.
- **Out.** These are not built:
  - choosing which invoice a payment pays;
  - editing an invoice or a payment;
  - editing or deleting a supplier;
  - supplier invoice numbers;
  - WhatsApp, PDF or Excel;
  - any link to products, restock, profits, home or the export.

## Review Focus

1. **A payment that paid two invoices, then one of them is voided.** The other invoice must owe again by exactly that payment's share. The void sheet's «فاضل علينا بعد الإلغاء» must equal what the page shows after the void. Task 4 pins this in `'voiding an invoice voids its paid-now and every payment on it, and reopens what they also paid'`, by comparing `voidOf(...).after` read before the void with `remaining` after it.
2. **History after an invoice void.** The voided invoice leaves the lists, but its payments stay in «سجل الدفعات», still worded «على فاتورة 10 سبتمبر». So a share must keep its invoice's day even when that invoice is voided. Task 4 pins this in `'a voided invoice leaves the lists, and its payments keep its day in the history'`.
3. **Two names that differ only in spelling or spaces** («شركة النيل» and « شركه  النيل ») are the same supplier. `SearchText.fold` makes them equal. Task 6 pins this in `'a name that folds to an existing one is a duplicate'`.
4. **Paid-now equal to the total, or left blank.** At the total, the invoice goes straight to «فواتير خالصة». Blank writes no payment row. Task 4 pins both.
5. **An invoice dated the same day as the opening balance, or earlier.** The opening balance sits at midnight, so it is paid before a same-day invoice. An invoice back-dated before it is older and is paid first. Task 4 pins this in `'a same-day invoice is paid after the opening balance, an earlier one before it'`.

## File Structure

```
lib/core/database/tables/suppliers_table.dart              Suppliers (SupplierRow)
lib/core/database/tables/supplier_invoices_table.dart      SupplierInvoices (SupplierInvoiceRow)
lib/core/database/tables/supplier_payments_table.dart      SupplierPayments (SupplierPaymentRow)
lib/core/database/tables/supplier_allocations_table.dart   SupplierAllocations (SupplierAllocationRow)
lib/core/utils/allocation.dart                             allocateOldestFirst over (id, remaining) records
lib/features/suppliers/
├── model/supplier.dart                 Supplier
├── model/supplier_invoice.dart         SupplierInvoice
├── model/supplier_payment.dart         SupplierShare, SupplierPayment
├── model/supplier_account.dart         SupplierAccount, InvoiceVoid
├── model/supplier_drafts.dart          SupplierDraft, SupplierInvoiceDraft
├── data/suppliers_local_data_source.dart
├── data/suppliers_repository.dart
├── view_model/suppliers_cubit.dart + suppliers_state.dart
├── view_model/supplier_cubit.dart + supplier_state.dart
├── view_model/new_supplier_cubit.dart + new_supplier_state.dart
├── view_model/supplier_invoice_cubit.dart + supplier_invoice_state.dart
├── view_model/supplier_payment_cubit.dart + supplier_payment_state.dart
├── view_model/void_supplier_invoice_cubit.dart, void_supplier_payment_cubit.dart, void_supplier_state.dart
├── view/suppliers_view.dart            /suppliers
├── view/supplier_view.dart             /supplier
├── view/widgets/supplier_text.dart     day and share wording
├── view/widgets/supplier_tiles.dart    SupplierInvoiceTile, SupplierPaymentTile
├── view/widgets/new_supplier_sheet.dart
├── view/widgets/supplier_invoice_sheet.dart
├── view/widgets/supplier_payment_sheet.dart
├── view/widgets/void_supplier_invoice_sheet.dart
├── view/widgets/void_supplier_payment_sheet.dart
└── suppliers_di.dart
test/support/suppliers.dart             MockSuppliersRepository and sample builders
```

---

### Task 1: Schema 3 gains the four supplier tables

**Files:**
- Create: the four `lib/core/database/tables/supplier*_table.dart` files above
- Modify: `lib/core/database/app_database.dart` (+ `app_database.g.dart`), `lib/features/backup/data/backup_local_data_source.dart` (`_addedIn` only)
- Test: `test/core/database/migration_test.dart`, `test/features/backup/data/backup_local_data_source_test.dart`

**Interfaces:**
- Consumes: reminder-kinds Task 2 (`schemaVersion => 3`, the `if (from < 3)` block, `schema_v2.sql`, its tests).
- Produces the tables. Their column order is the restore contract. Copy the shape of `payments_table.dart`:
  - `Suppliers` (`@DataClassName('SupplierRow')`):
    - `id` (autoIncrement)
    - `name` (`text()`)
    - `phone` (`text().nullable()`)
  - `SupplierInvoices` (`SupplierInvoiceRow`):
    - `id`
    - `supplierId` (`integer().references(Suppliers, #id)`)
    - `createdAt` (`dateTime()`)
    - `total` (`integer().customConstraint('NOT NULL CHECK (total > 0)')`)
    - `isOpening` (`boolean().withDefault(const Constant(false))`)
    - `voidedAt` (nullable)
  - `SupplierPayments` (`SupplierPaymentRow`):
    - `id`
    - `supplierId`
    - `amount` (`NOT NULL CHECK (amount > 0)`)
    - `createdAt`
    - `source` (`customConstraint("NOT NULL CHECK (source IN ('invoice', 'payment'))")`)
    - `voidedAt` (nullable)
  - `SupplierAllocations` (`SupplierAllocationRow`):
    - `id`
    - `paymentId` (`references(SupplierPayments, #id)`)
    - `invoiceId` (`references(SupplierInvoices, #id)`)
    - `amount` (`NOT NULL CHECK (amount > 0)`)
- Produces `db.suppliers`, `db.supplierInvoices`, `db.supplierPayments` and `db.supplierAllocations`.
  - Append them to `@DriftDatabase(tables: [...])` after `Reminders`, parents first, in the order above. Restore deletes in reverse order, so children go first.
  - Append at the end of `if (from < 3) { … }`, outside its `if (from == 2)`:

    ```dart
    await m.createTable(suppliers);
    await m.createTable(supplierInvoices);
    await m.createTable(supplierPayments);
    await m.createTable(supplierAllocations);
    ```

  - Append to `beforeOpen`: `CREATE INDEX IF NOT EXISTS supplier_allocations_invoice_id ON supplier_allocations (invoice_id)`.
- Produces in `BackupLocalDataSource`:

  ```dart
  static const _addedIn = {
    'reminders': 2,
    'suppliers': 3,
    'supplier_invoices': 3,
    'supplier_payments': 3,
    'supplier_allocations': 3,
  };
  ```

- [ ] **Step 1: Write the failing tests.**

  In `migration_test.dart`:
  - Add the top-level `const _supplierTables = ['suppliers', 'supplier_invoices', 'supplier_payments', 'supplier_allocations'];`.
  - Add `Future<void> _expectSupplierTables(AppDatabase db)`. For each table, `SELECT count(*) AS n FROM $table` reads 0. Then `SELECT name FROM sqlite_master WHERE type = 'index' AND name = 'supplier_allocations_invoice_id'` returns one row.
  - Call it at the end of three existing tests:
    - `'a schema 1 database keeps every row and gains an empty reminders table'`
    - `'a schema 2 database keeps each reminder, filled from its sale'`
    - `'a fresh database is created at 3 with reminders'`
  - New `'supplier tables refuse a zero total, a zero amount and an unknown source'`. Each of these throws `isA<SqliteException>()`:
    - an invoice with `total: 0`;
    - a payment with `source: 'sale'`;
    - an allocation with `amount: 0`.

  In `backup_local_data_source_test.dart`:
  - Add `Future<void> _addSupplierAccount(AppDatabase database)`. It inserts one supplier, one invoice of 3,200,000 piasters, one `'invoice'` payment of 1,200,000, and its allocation.
  - `'restores a version 1 copy and leaves reminders empty'`:
    - call `_addSupplierAccount(db)` before the restore;
    - after it, assert `rows[t]` is empty for each of the four tables;
    - `await _addSupplierAccount(db)` completes.
  - `'a version 2 copy maps its reminders onto their sales'`: the same four-empty assertion.
  - New `'a version 3 copy brings its suppliers back'`:
    1. `_seed(db)`, then `_addSupplierAccount(db)`;
    2. `copy = await source.snapshot()`, then `rows = await _rows(db)`;
    3. delete the four tables' rows, children first, then add a second account;
    4. `restore(copy)`;
    5. expect `await _rows(db) == rows`.
  - New `'a copy whose supplier_invoices has other columns is refused'`: `brokenCopy(['ALTER TABLE supplier_invoices ADD COLUMN note TEXT'])` → `InvalidBackupFailure`.
- [ ] **Step 2:** Run `flutter test test/core/database/migration_test.dart test/features/backup/data/backup_local_data_source_test.dart`. Expected: FAIL to compile, because `db.suppliers` and the other tables do not exist yet.
- [ ] **Step 3:** Write the four tables, then edit `AppDatabase` and `_addedIn` as above. Run `dart run build_runner build --delete-conflicting-outputs`.
- [ ] **Step 4:** Run the two files again. Expected: PASS. Then `flutter analyze` → clean, and `flutter test` → all pass.
- [ ] **Step 5:** Commit `Schema 3: suppliers, their invoices, payments and allocations; older copies restore with them empty`.

### Task 2: The oldest-first split moves to core

**Files:**
- Create: `lib/core/utils/allocation.dart`
- Modify: `lib/features/debts/model/allocation.dart` (`allocate` only; `Allocation` and `allocateTo` stay)
- Test: `test/core/utils/allocation_test.dart` (new). `test/features/debts/model/allocation_test.dart` stays **unchanged** and must stay green.

**Interfaces:**
- Produces:

  ```dart
  typedef Owed = ({int id, Money remaining});
  typedef Share = ({int id, Money amount});
  List<Share> allocateOldestFirst(Money amount, List<Owed> open);
  ```

  - It walks `open` in the order given.
  - It throws `ArgumentError.value(amount, 'amount')` when `amount` is ≤ 0 or above the sum of `remaining`. That is the body of today's `allocate`.
- Debts' `allocate(amount, open)` maps each `DebtInvoice` to `(id: invoice.id, remaining: invoice.remaining)`, calls `allocateOldestFirst`, and maps each `Share` back to `Allocation(saleId: share.id, amount: share.amount)`.

- [ ] **Step 1: Write the failing tests** in `test/core/utils/allocation_test.dart`:
  - `'splits oldest first and stops when the amount runs out'`: open `[(1, 300), (2, 1000), (3, 500)]` in pounds, amount 1000 → `[(id: 1, amount: 300), (id: 2, amount: 700)]`.
  - `'everything owed closes every entry'`: amount 1800 → three shares equal to each `remaining`.
  - `'takes the order given, not the ids'`: `[(9, 100), (2, 100)]`, amount 150 → `[(9, 100), (2, 50)]`.
  - `'zero, a negative or more than is owed throws'`: amounts `Money.zero`, `Money(-1)` and 1801 → `throwsArgumentError`.
- [ ] **Step 2:** Run `flutter test test/core/utils/allocation_test.dart`. Expected: FAIL to compile.
- [ ] **Step 3:** Implement `allocateOldestFirst`, and make `allocate` call it.
- [ ] **Step 4:** Run `flutter test test/core/utils/allocation_test.dart test/features/debts/`. Expected: PASS, with no debts test edited. Then `flutter analyze` → clean.
- [ ] **Step 5:** Commit `Core: the oldest-first split works on (id, remaining) records; debts calls it`.

### Task 3: Supplier models

**Files:**
- Create: the five files in `lib/features/suppliers/model/`, and `test/support/suppliers.dart` (sample builders only; the mock comes in Task 4)
- Test: `test/features/suppliers/model/supplier_account_test.dart`

**Interfaces:**
- Consumes: `allocateOldestFirst` (Task 2).
- Produces these models. Each is an `Equatable` with every field in `props`:
  - `Supplier({required int id, required String name, String? phone})`
  - `SupplierInvoice({required int id, required DateTime createdAt, required Money total, required Money paid, bool isOpening = false})`, with `Money get remaining => total - paid`.
  - `SupplierShare({required int invoiceId, required DateTime invoiceAt, bool isOpening = false, required Money amount})`. `invoiceAt` and `isOpening` are the invoice's own, kept even when that invoice is voided.
  - `SupplierPayment({required int id, required DateTime createdAt, required Money amount, required List<SupplierShare> shares, bool withInvoice = false, bool isVoided = false})`. `withInvoice` means a paid-now, stored as `source = 'invoice'`.
  - `SupplierAccount({required Supplier supplier, required List<SupplierInvoice> open, required List<SupplierInvoice> paidOff, required List<SupplierPayment> payments})`:
    - `open` is oldest first, `paidOff` newest first, `payments` newest first.
    - `Money get remaining`: the sum of `open`'s `remaining`.
    - `List<SupplierShare> split(Money amount)`: `allocateOldestFirst` over `open`, each share carrying its invoice's `createdAt` and `isOpening`. It throws as Task 2 does.
    - `List<({SupplierShare share, Money owed, bool reopens})> reopenedBy(SupplierPayment payment)`: the same rule as `Statement.reopenedBy`. `owed` is the invoice's current remaining (zero when it is not in `open`) plus the share. `reopens` is true when the invoice is not in `open`.
    - `Money remainingWithout(SupplierPayment payment)`: `remaining` plus the payment's shares.
    - `InvoiceVoid voidOf(SupplierInvoice invoice)`.
  - `InvoiceVoid({required Money paidNow, required List<SupplierPayment> payments, required List<SupplierShare> reopened, required Money after})`, also in `supplier_account.dart`. Its rules:
    - Look only at live payments (`!isVoided`) that have a share on `invoice.id`.
    - `paidNow` is the sum of those with `withInvoice`.
    - `payments` holds the others, in account order.
    - `reopened` holds those payments' shares on *other* invoices. Sum them per `invoiceId`, keep the first share's `invoiceAt` and `isOpening`, and order by `invoiceAt`, then `invoiceId`.
    - `after = remaining - invoice.remaining + (sum of reopened amounts)`.
  - `SupplierDraft({required String name, String? phone, Money? opening, required DateTime owedSince})`
  - `SupplierInvoiceDraft({required int supplierId, required DateTime createdAt, required Money total, Money paidNow = Money.zero})`
- Produces in `test/support/suppliers.dart`:
  - `sampleSupplier(...)`, `sampleSupplierInvoice(...)`, `sampleSupplierPayment(...)` and `sampleSupplierAccount(...)`, with named parameters defaulting to the fixture below.
  - `final supplierToday = DateTime(2026, 12, 13);`

  The fixture:
  - Supplier: id 3, «شركة النيل لتوزيع الزيوت», phone `'01001234567'`.
  - Open invoice 1: opening, `DateTime(2026, 9, 1)`, total 25,000, paid 18,000.
  - Open invoice 2: `DateTime(2026, 9, 10, 10)`, total 32,000, paid 7,000.
  - Payment 5: `DateTime(2026, 9, 20, 11)`, amount 25,000, shares `[1: 18,000 (opening), 2: 7,000]`.
  - `remaining` is 32,000.

- [ ] **Step 1: Write the failing tests** in `supplier_account_test.dart`:
  - `'remaining sums the open invoices'`: the fixture → 32,000.
  - `'split pays the opening balance first and carries each invoice's day'`: `split(10,000)` → `[SupplierShare(invoiceId: 1, invoiceAt: DateTime(2026, 9, 1), isOpening: true, amount: 7,000), SupplierShare(invoiceId: 2, invoiceAt: DateTime(2026, 9, 10, 10), amount: 3,000)]`.
  - `'split refuses more than is owed'`: `split(32,001)` → `throwsArgumentError`.
  - `'reopenedBy reopens a paid-off invoice and adds to an open one'`. Use `paidOffOpening`: the fixture with invoice 1 moved to `paidOff` as `sampleSupplierInvoice(id: 1, isOpening: true, total: 18,000, paid: 18,000)`. Add it to `test/support/suppliers.dart`. For payment 5 → `[(share 1, owed 18,000, reopens true), (share 2, owed 32,000, reopens false)]`.
  - `'remainingWithout adds the payment back'`: → 32,000 + 25,000.
  - `'voidOf voids the paid-now and each payment on the invoice, and reopens what they also paid'`. Build the account:
    - opening A (id 1, 25,000) is paid off;
    - invoice B (id 2, `DateTime(2026, 11, 8, 10)`, total 32,000) is open with remaining 14,000;
    - paid-now N (id 6) is 12,000 on B;
    - payment P (id 7, `DateTime(2026, 11, 15)`) is 31,000, split A 25,000 and B 6,000.

    `voidOf(B)` → `paidNow` 12,000, `payments [P]`, `reopened [share A 25,000 opening]`, `after` 25,000.
  - `'voidOf skips voided payments'`: the same account with P `isVoided: true` → `paidNow` 12,000, and `payments` and `reopened` both empty.
  - `'voidOf an invoice with no payments drops only its remaining'`: the fixture plus open invoice 9 of 5,000 with nothing paid → `after == 32,000`, i.e. the account's 37,000 minus 5,000.
- [ ] **Step 2:** Run `flutter test test/features/suppliers/model/`. Expected: FAIL to compile.
- [ ] **Step 3:** Implement the models.
- [ ] **Step 4:** Run the file again → PASS. Then `flutter analyze` → clean.
- [ ] **Step 5:** Commit `Suppliers: models, the oldest-first split and what a void undoes`.

### Task 4: Local data source and repository

**Files:**
- Create: `lib/features/suppliers/data/suppliers_local_data_source.dart`, `lib/features/suppliers/data/suppliers_repository.dart`
- Modify: `test/support/suppliers.dart` (add `class MockSuppliersRepository extends Mock implements SuppliersRepository {}`)
- Test: `test/features/suppliers/data/suppliers_local_data_source_test.dart`, `test/features/suppliers/data/suppliers_repository_test.dart`

**Interfaces:**
- Consumes: the Task 1 tables, and the Task 3 models and `SupplierAccount.split`.
- Produces `SuppliersLocalDataSource({required AppDatabase db})`. It throws and never catches. It holds:
  - `Stream<List<SupplierAccount>> watchAccounts()`: every supplier, settled ones too, sorted by `remaining` descending, then `name`, then `id`.
  - `Stream<SupplierAccount> watchAccount(int supplierId)`
  - `Future<int> addSupplier(SupplierDraft draft)`: in one transaction, insert the supplier. When `opening != null`, also insert an invoice with `isOpening: true` at `dateOnly(draft.owedSince)`. Returns the supplier id.
  - `Future<int> addInvoice(SupplierInvoiceDraft draft)`:
    - It throws `ArgumentError` when `paidNow` is above `total`.
    - In one transaction, insert the invoice at `draft.createdAt`.
    - When `paidNow` is above zero, also insert a payment (`source: 'invoice'`, the same `createdAt`) and one allocation of the whole `paidNow` to the invoice.
    - Returns the invoice id.
  - `Future<void> addPayment(int supplierId, Money amount)`: in one transaction:
    1. fold `_ledgerOf(supplierId).get()`;
    2. take `account.split(amount)`, which throws above the owed amount or at zero;
    3. insert a payment (`source: 'payment'`, `createdAt: DateTime.now()`) and one allocation per share.
  - `Future<void> voidInvoice(int invoiceId)`: in one transaction. If the invoice is missing or already voided, it does nothing. Otherwise it sets `voided_at` on the invoice, then on every live payment that has an allocation to it, in one `UPDATE … WHERE voided_at IS NULL AND id IN (SELECT payment_id FROM supplier_allocations WHERE invoice_id = ?)`.
  - `Future<void> voidPayment(int paymentId)`: one `UPDATE` on that id, limited to `source = 'payment'` and `voided_at IS NULL`.
- The private `_ledger()` mirrors `DebtsLocalDataSource._ledger()`:
  - `suppliers` LEFT JOIN `supplier_invoices` LEFT JOIN `supplier_allocations` ON `invoice_id` LEFT JOIN `supplier_payments` ON `payment_id`;
  - ordered by invoice `created_at`, invoice `id`, allocation `id`;
  - `_ledgerOf(id)` adds the supplier filter.
- `_fold` mirrors debts' `_Ledger`:
  - A voided invoice stays out of `open` and `paidOff`, but its row still gives its shares `invoiceAt` and `isOpening`.
  - `paid` sums live payments only.
  - Every payment, voided or not, is in `payments`, ordered by `createdAt` then `id`, descending.
  - `withInvoice` is `source == 'invoice'`.
- Produces `SuppliersRepository({required SuppliersLocalDataSource local})`. Each method is a `guard`, or a `guardStream` for a `watch…`:
  - `Stream<Either<Failure, List<SupplierAccount>>> watchAccounts()`
  - `Stream<Either<Failure, SupplierAccount>> watchAccount(int supplierId)`
  - `Future<Either<Failure, int>> addSupplier(SupplierDraft draft)`
  - `Future<Either<Failure, int>> addInvoice(SupplierInvoiceDraft draft)`
  - `Future<Either<Failure, Unit>> addPayment(int supplierId, Money amount)`
  - `Future<Either<Failure, Unit>> voidInvoice(int invoiceId)`
  - `Future<Either<Failure, Unit>> voidPayment(int paymentId)`

- [ ] **Step 1: Write the failing data-source tests.** Use `testDatabase()` from `test/support/dependencies.dart`, and read each stream's first emission.
  - `'a new supplier with no opening balance owes nothing'`: `open`, `paidOff` and `payments` are empty, and `remaining` is zero.
  - `'an opening balance is an opening invoice at its day's midnight'`: `owedSince: DateTime(2026, 9, 1, 15, 30)` → `open.single` has `createdAt` `DateTime(2026, 9, 1)`, `isOpening` true and total 25,000.
  - `'paid-now is one invoice payment allocated whole to its invoice'`: total 32,000 and paid 12,000 → `open.single.paid` is 12,000, and `payments.single` has `withInvoice` true and `shares == [SupplierShare(invoiceId: id, invoiceAt: createdAt, amount: 12,000)]`.
  - `'paid-now left at zero writes no payment'` (Review Focus 4): `payments` is empty, and `SELECT count(*) FROM supplier_payments` is 0.
  - `'paid-now equal to the total lands the invoice in paid-off'` (Review Focus 4): `open` is empty and `paidOff.single.remaining` is zero.
  - `'paid-now above the total throws and writes nothing'`: `throwsArgumentError`, and no invoice row.
  - `'a payment splits oldest first and is stored'`:
    - an opening balance of 25,000 at `DateTime(2026, 9, 1)`;
    - an invoice of 32,000 at `DateTime(2026, 9, 10, 10)`;
    - `addPayment(31,000)` → the opening balance moves to `paidOff`, the invoice shows paid 6,000, and the payment's shares are `[25,000 on the opening, 6,000 on the invoice]`.
  - `'a same-day invoice is paid after the opening balance, an earlier one before it'` (Review Focus 5):
    - an opening of 1,000 owed since `DateTime(2026, 9, 1, 18)`, stored at midnight;
    - an invoice of 1,000 at `DateTime(2026, 9, 1, 9)`;
    - an invoice of 1,000 at `DateTime(2026, 8, 30, 9)`;
    - `addPayment(1,500)` → the shares are `[Aug 30 invoice 1,000, opening 500]`.
  - `'a payment above what is owed throws and writes nothing'`.
  - `'voiding an invoice voids its paid-now and every payment on it, and reopens what they also paid'` (Review Focus 1). Build the Task 3 `voidOf` scenario through the data source:
    1. read `before = (await first).voidOf(invoiceB).after`;
    2. `voidInvoice(B)`;
    3. the next emission has `remaining == before` (25,000), `open` holds only the opening balance (remaining 25,000), and payments N and P are `isVoided`.
  - `'a voided invoice leaves the lists, and its payments keep its day in the history'` (Review Focus 2): after the void, `payments` still holds N and P, and N's share `invoiceAt` is B's `createdAt`.
  - `'voiding an invoice twice changes nothing'`: the second call leaves `voided_at` unchanged.
  - `'voidPayment reopens what it paid'`: void P alone → the opening balance is back in `open` at 25,000.
  - `'voidPayment never voids a paid-now'`: `voidPayment(N)` → N stays live.
  - `'watchAccounts sorts by owed, then name, settled last'`: «ب» owes 100, «أ» owes 100, «ج» owes 0 → `[أ, ب, ج]`.
  - `'watchAccount follows a write'`: after `addInvoice`, the next emission holds it.

  Repository tests:
  - `'a refused payment is a Left'`: `addPayment` above the owed amount → `isLeft()`.
  - `'watchAccounts emits Right accounts'`.
- [ ] **Step 2:** Run `flutter test test/features/suppliers/data/`. Expected: FAIL to compile.
- [ ] **Step 3:** Implement the data source and the repository.
- [ ] **Step 4:** Run the files again → PASS. Then `flutter analyze` → clean.
- [ ] **Step 5:** Commit `Suppliers: one ledger join folds every account; invoices, payments and voids in one transaction each`.

### Task 5: List and page Cubits, and DI

**Files:**
- Create: `lib/features/suppliers/view_model/suppliers_cubit.dart`, `suppliers_state.dart`, `supplier_cubit.dart`, `supplier_state.dart`, and `lib/features/suppliers/suppliers_di.dart`
- Modify: `lib/core/di/dependency_injection.dart` (call `initSuppliers()` right after `initDebts()`)
- Test: `test/features/suppliers/view_model/suppliers_cubit_test.dart`, `supplier_cubit_test.dart`, and `test/features/suppliers/suppliers_di_test.dart`

**Interfaces:**
- Consumes: `SuppliersRepository` (Task 4).
- Produces the list's states (sealed, Equatable):
  - `sealed class SuppliersState`
  - `SuppliersLoading`
  - `SuppliersLoaded(List<SupplierAccount> accounts)`, with:
    - `Money get total`
    - `int get owing`: the number of accounts with `remaining` above zero
    - `List<String> get names`
  - `SuppliersError(Failure failure)`
- Produces the page's states:
  - `sealed class SupplierState`
  - `SupplierLoading`
  - `SupplierLoaded(SupplierAccount account, DateTime today)`
  - `SupplierError(Failure failure)`
- Produces the Cubits:
  - `SuppliersCubit({required SuppliersRepository repository})` with `void watch()`. It re-subscribes as `DebtsCubit.watch` does and cancels in `close`.
  - `SupplierCubit({required SuppliersRepository repository, DateTime Function() now = DateTime.now})` with `void watch(int supplierId)`. Each emission sets `today = dateOnly(now())`.
- Produces `void initSuppliers()`:
  - `registerLazySingleton` for the data source and the repository;
  - `registerFactory` for both Cubits.

- [ ] **Step 1: Write the failing tests.**
  - `'emits loaded with the total and the count still owed'`: one account owing 32,000 and one settled → `total` 32,000, `owing` 1, `names` holds both.
  - `'a failure emits error, and watching again recovers'`
  - `'the page emits the account with today at midnight'`: `now` is `DateTime(2026, 12, 13, 15)` → `today == DateTime(2026, 12, 13)`.
  - In the DI test, mirror `debts_di_test.dart`:
    - `'one suppliers repository and data source share the app database'`;
    - `'each screen gets its own SuppliersCubit and SupplierCubit on the shared repository'`.
- [ ] **Step 2:** Run the three files. Expected: FAIL to compile.
- [ ] **Step 3:** Implement.
- [ ] **Step 4:** Run them → PASS. Then `flutter analyze` → clean, and `flutter test` → all pass.
- [ ] **Step 5:** Commit `Suppliers: list and page Cubits, registered from DI`.

### Task 6: Form and void Cubits

**Files:**
- Create in `lib/features/suppliers/view_model/`:
  - `new_supplier_cubit.dart` + `new_supplier_state.dart`
  - `supplier_invoice_cubit.dart` + `supplier_invoice_state.dart`
  - `supplier_payment_cubit.dart` + `supplier_payment_state.dart`
  - `void_supplier_invoice_cubit.dart`, `void_supplier_payment_cubit.dart`, `void_supplier_state.dart`
- Modify:
  - `lib/core/error/field_error.dart`: add `duplicateSupplier`, `aboveTotal` and `aboveOwed`, after `priceBelowCost`
  - `lib/core/presentation/utils/enum_localization.dart`
  - both ARB files (+ gen)
  - `lib/features/suppliers/suppliers_di.dart`: five more `registerFactory`
- Test: one test per Cubit in `test/features/suppliers/view_model/`, and two more cases in `suppliers_di_test.dart`

**Interfaces:**
- Consumes: `SuppliersRepository`, `SupplierAccount`, and the drafts.
- Produces the new-supplier form:
  - `enum NewSupplierField { name, phone, opening }`
  - `enum NewSupplierStatus { editing, inProgress, saved, failed }`
  - `NewSupplierState({List<String> names = const [], Map<NewSupplierField, String> input = const {}, required DateTime owedSince, Map<NewSupplierField, FieldError> errors = const {}, NewSupplierStatus status = NewSupplierStatus.editing, Failure? failure, int? savedId})`, with `String text(NewSupplierField field)` (trimmed) and `bool get isBusy`.
  - `NewSupplierCubit({required SuppliersRepository repository, DateTime Function() now = DateTime.now})`. `owedSince` starts as `dateOnly(now())`. It has:
    - `DateTime get today`
    - `void start(List<String> names)`
    - `void fieldChanged(NewSupplierField field, String text)`, which clears that field's error
    - `void owedSinceChanged(DateTime day)`, which keeps the date only and ignores a day after today
    - `Future<void> submit()`
  - Validation:
    - a blank name is `required`;
    - a name whose `SearchText.fold` equals a folded `names` entry is `duplicateSupplier`;
    - a non-blank opening whose `wholeNumber` is null or ≤ 0 is `invalidNumber`.
  - The draft carries the trimmed name, `phone` (null when blank), `opening` (`Money.pounds` or null) and `owedSince`.
- Produces the new-invoice form:
  - `enum SupplierInvoiceField { total, paidNow }`
  - `enum SupplierInvoiceStatus { editing, inProgress, saved, failed }`
  - `SupplierInvoiceState({required SupplierAccount account, required DateTime day, Map<SupplierInvoiceField, String> input = const {}, Map<SupplierInvoiceField, FieldError> errors = const {}, SupplierInvoiceStatus status = SupplierInvoiceStatus.editing, Failure? failure})`, with:
    - `Money? get total`: null when blank, unreadable or ≤ 0
    - `Money? get paidNow`: blank is `Money.zero`, unreadable is null
    - `Money? get left`: `total - paidNow` when both are readable and `paidNow` ≤ `total`
    - `bool get isBusy`
  - `SupplierInvoiceCubit({required SuppliersRepository repository, DateTime Function() now = DateTime.now})`, with:
    - `DateTime get today`
    - `void start(SupplierAccount account)`, which sets `day = today`
    - `void fieldChanged(SupplierInvoiceField field, String text)`
    - `void dayChanged(DateTime day)`, which keeps the date only and ignores a day after today
    - `Future<void> submit()`
  - Validation:
    - `total`: blank is `required`; unreadable or ≤ 0 is `invalidNumber`.
    - `paidNow`: unreadable is `invalidNumber`; above the total is `aboveTotal`.
  - The draft is `SupplierInvoiceDraft(supplierId: account.supplier.id, createdAt: atClockOn(state.day, now()), total, paidNow)`.
- Produces the payment form:
  - `enum SupplierPaymentStatus { editing, inProgress, saved, failed }`
  - `SupplierPaymentState({required SupplierAccount account, String amount = '', FieldError? error, SupplierPaymentStatus status = SupplierPaymentStatus.editing, Failure? failure})`, with:
    - `Money? get typed`
    - `Money? get value`: above zero and at most `account.remaining`
    - `List<SupplierShare> get shares`: `account.split(value)`, or `const []`
    - `Money get after`
    - `bool get isBusy`
  - `SupplierPaymentCubit({required SuppliersRepository repository})` with `start(SupplierAccount account)`, `amountChanged(String text)` and `submit()`.
  - Validation: blank is `required`; unreadable or ≤ 0 is `invalidNumber`; above `remaining` is `aboveOwed`.
  - It saves through `addPayment(account.supplier.id, value)`.
- Produces the void Cubits, which share one state:
  - `enum VoidSupplierStatus { confirm, inProgress, voided, failed }`
  - `VoidSupplierState({VoidSupplierStatus status = VoidSupplierStatus.confirm, Failure? failure})`, with `bool get isBusy` (in progress or voided)
  - `VoidSupplierInvoiceCubit({required SuppliersRepository repository})` with `Future<void> confirm(int invoiceId)`
  - `VoidSupplierPaymentCubit({required SuppliersRepository repository})` with `Future<void> confirm(int paymentId)`
  - Both mirror `VoidCollectionCubit`.
- ARB:

  | key | ar | en |
  |---|---|---|
  | `fieldDuplicateSupplier` | فيه مورد بالاسم ده | A supplier has this name |
  | `fieldAboveTotal` | أكبر من إجمالي الفاتورة | More than the invoice total |
  | `fieldAboveOwed` | أكبر من اللي علينا | More than we owe |

- [ ] **Step 1: Write the failing tests.**

  `new_supplier_cubit_test.dart`:
  - `'a blank name is required'`
  - `'a name that folds to an existing one is a duplicate'` (Review Focus 3): names `['شركة النيل']`, typed `' شركه  النيل '` → `errors[name] == FieldError.duplicateSupplier`, and `addSupplier` is never called.
  - `'saves the trimmed name, a null phone and no opening'`: `verify(() => repository.addSupplier(SupplierDraft(name: 'شركة الأمل', owedSince: DateTime(2026, 12, 13))))`, and the state ends `saved` with `savedId`.
  - `'an opening amount saves with its day'`: «25,000» and `owedSinceChanged(DateTime(2026, 9, 1, 14))` → `opening: Money.pounds(25000), owedSince: DateTime(2026, 9, 1)`.
  - `'an opening of 0 is invalid'`
  - `'a day after today is ignored'`
  - `'a failed save keeps the form and the failure'`

  `supplier_invoice_cubit_test.dart`:
  - `'the total is required and must be above 0'`
  - `'paid-now above the total is aboveTotal on paid-now'`
  - `'blank paid-now saves as zero'`
  - `'left is the total minus paid-now'`: 32,000 and 12,000 → 20,000.
  - `'a back-dated day saves at that day's clock'`: `now` is `DateTime(2026, 12, 13, 15, 20, 5)`, day is `DateTime(2026, 12, 10)` → `createdAt == DateTime(2026, 12, 10, 15, 20, 5)`.
  - `'a day after today is ignored'`

  `supplier_payment_cubit_test.dart`:
  - `'the preview splits oldest first'`: with the fixture, «10,000» → `shares` as in Task 3, and `after` is 22,000.
  - `'above what is owed is aboveOwed and saves nothing'`
  - `'a valid amount saves through addPayment'`

  For each void Cubit:
  - `'confirm voids once and ends voided'`
  - `'a second confirm while busy is ignored'`
  - `'a failure ends failed with it'`

  In `suppliers_di_test.dart`: `'every sheet gets its own Cubit on the shared repository'`, over the five new factories.
- [ ] **Step 2:** Run `flutter test test/features/suppliers/`. Expected: FAIL to compile.
- [ ] **Step 3:** Implement. Add the ARB keys and their `enum_localization.dart` arms, then run `flutter gen-l10n`.
- [ ] **Step 4:** `flutter analyze` → clean, and `flutter test` → all pass.
- [ ] **Step 5:** Commit `Suppliers: new supplier, invoice, payment and void Cubits`.

### Task 7: 06's entry, the suppliers list and the new-supplier sheet

**Files:**
- Create: `lib/features/suppliers/view/suppliers_view.dart`, `lib/features/suppliers/view/widgets/new_supplier_sheet.dart`
- Modify:
  - `lib/app/theme/app_icons.dart`: add `store`
  - `lib/app/routes/app_routes.dart`: `suppliersPath = '/suppliers'` and `supplierPath = '/supplier'`
  - `lib/app/routes/app_router.dart`: the `/suppliers` `GoRoute` through `_page`, with `BlocProvider(create: (_) => sl<SuppliersCubit>()..watch(), child: const SuppliersView())`
  - `lib/features/debts/view/debts_view.dart`
  - both ARB files (+ gen)
- Test:
  - `test/app/theme/app_icons_test.dart`: add `(AppIcons.store, 0xe3e4)` to `_codepoints`
  - `test/features/debts/view/debts_view_test.dart`
  - `test/features/suppliers/view/suppliers_view_test.dart`
  - `test/features/suppliers/view/widgets/new_supplier_sheet_test.dart`
  - `test/app/routes/app_router_test.dart`

**Interfaces:**
- Consumes: `SuppliersCubit`/`SuppliersState` (Task 5) and `NewSupplierCubit` (Task 6).
- Produces `const SuppliersView()`.
- Produces `Future<int?> showNewSupplierSheet(BuildContext context, {required List<String> names, PhonePick pickPhone = pickContactPhone})`. It builds `sl<NewSupplierCubit>()..start(names)` and pops with `savedId` once saved. The list then follows its stream, with no navigation and no snackbar.
- 06: in `DebtsView.actions`, before the «مديونية قديمة» button, add `CustomIconButton(icon: AppIcons.store, tooltip: l10n.suppliersTooltip, style: CustomIconButtonStyle.soft, onTap: () => context.push(AppRoutes.suppliersPath))`.
- The list, per final design §2:
  - **App bar:** `AppScaffold(title: suppliersTitle)`. Its action is a compact filled `CustomElevatedButton(icon: AppIcons.add)` «مورد جديد», which opens the sheet with `names` from `SuppliersLoaded`, or `const []` before that.
  - **Loading:** a centred `CircularProgressIndicator`.
  - **Error:** `ScrollableCenter(CustomErrorView(onRetry: cubit.watch))`.
  - **Empty:** `CustomEmptyView(title, message, icon: AppIcons.store, action:)`. The action is a filled button «ضيف أول مورد» that opens the sheet.
  - **Loaded:**
    - a `SectionCard` holding: the caption «علينا للموردين»; `MoneyText(total, size: MoneySize.lg, tone: AppTone.danger)`; and `suppliersOwing(owing, count)`;
    - then the caption «مرتبين من الأكتر علينا»;
    - then a `DividedList` of `AppListTile` rows. Each row's title is the name. When something is owed, the subtitle is `supplierOwes(AppFormat.money(remaining))`. When nothing is owed, there is no subtitle and the badge is `CustomBadge(supplierSettled, tone: AppTone.success)`.
    - A row's `onTap` pushes `AppRoutes.supplierPath` with `extra: supplier.id`.
- The new-supplier sheet: `AppBottomSheet(title: newSupplier)`, holding:
  - **Name:** `CustomTextInput` «اسم المورد», `isRequired`, with its error.
  - **Phone:** «التليفون» (`supplierPhone`), copied from `shop_sheet.dart`'s phone field: `isOptional`, phone keyboard, `TextDirection.ltr`, `DigitsInputFormatter.asciiDigits`, and a `ContactPhoneButton(pick: pickPhone)` suffix.
  - **Opening balance:** one `Row`:
    - an `Expanded` `CustomNumericInput` «مديونية قديمة» (`openingDebt`, `isOptional`, `allowDecimal: false`), with helper `supplierOpeningHelper` and its error;
    - a tonal `CustomElevatedButton(icon: AppIcons.calendar)` reading `supplierSince(supplierDay(owedSince, …, withYear: true))`. It opens `showDatePicker(initialDate: owedSince, firstDate: DateTime(2000), lastDate: cubit.today)`.

    `supplierDay` comes in Task 8. Until then, this task writes `AppFormat.dayMonthYear` directly; Task 8 swaps it.
  - **Footer:** `FormFooter(primaryLabel: saveSupplier, onPrimary: submit, isLoading: isBusy)`.
  - **Failure:** a failed save shows `CustomSnackBar.showError` with `failure.localized(l10n)`.
- ARB:

  | key | ar | en | placeholders |
  |---|---|---|---|
  | `suppliersTooltip` | الموردين | Suppliers | |
  | `suppliersTitle` | حسابات الموردين | Supplier accounts | |
  | `newSupplier` | مورد جديد | New supplier | |
  | `suppliersOwedCaption` | علينا للموردين | We owe suppliers | |
  | `suppliersOwing` | `{owing, plural, =0{مفيش مورد ليه فلوس من {count}} one{مورد واحد من {count} لسه ليه فلوس} two{موردين من {count} لسه ليهم فلوس} few{{owing} موردين من {count} لسه ليهم فلوس} many{{owing} مورد من {count} لسه ليهم فلوس} other{{owing} مورد من {count} لسه ليهم فلوس}}` | `{owing, plural, =0{None of {count} suppliers is owed} =1{1 of {count} suppliers still owed} other{{owing} of {count} suppliers still owed}}` | owing int, count int |
  | `suppliersSorted` | مرتبين من الأكتر علينا | Most owed first | |
  | `supplierOwes` | علينا {amount} ج.م | We owe {amount} EGP | amount String |
  | `supplierSettled` | خالص | Settled | |
  | `suppliersEmpty` | لسه مفيش موردين | No suppliers yet | |
  | `suppliersEmptyMessage` | ضيف الشركة اللي بتاخد منها زيت بالأجل، وسجّل فواتيرها ودفعاتها، وهتعرف فاضل كام لكل شركة. | Add each company you buy oil from on credit, record its invoices and payments, and see what is left for each. | |
  | `suppliersEmptyAction` | ضيف أول مورد | Add the first supplier | |
  | `supplierName` | اسم المورد | Supplier name | |
  | `supplierPhone` | التليفون | Phone | |
  | `supplierOpeningHelper` | لو علينا فلوس للشركة دي من قبل التطبيق | If we owed this company before the app | |
  | `supplierSince` | من يوم {day} | Since {day} | day String |
  | `saveSupplier` | حفظ المورد | Save supplier | |

- [ ] **Step 1: Write the failing tests.**

  `suppliers_view_test.dart` uses a fake Cubit like `debts_view_test.dart`'s `_FakeDebtsCubit`:
  - `'shows the total owed, the count still owed and one row per supplier'`: one account owing 32,000 and one settled → «32,000», «علينا 32,000 ج.م», «خالص», and «مورد واحد من 2 لسه ليه فلوس».
  - `'empty shows «لسه مفيش موردين», and «ضيف أول مورد» opens the new-supplier sheet'`
  - `'an error retries by watching again'`
  - `'a row pushes /supplier with its id'`: a `GoRouter` stub, as in `'a row opens its customer\'s statement'`.
  - `'holds at 320 wide and 1.3x text'`, for each of `testLocales`, plus `expectMeetsGuidelines`.

  `new_supplier_sheet_test.dart` registers the factory over a `MockSuppliersRepository`:
  - `'saves the name, phone and opening and pops the new id'`
  - `'a duplicate name shows «فيه مورد بالاسم ده»'`
  - `'the contact button writes the picked number'`: the fake pick returns `'+20 100 123 4567'` → the field reads `01001234567`.
  - `'the day button opens a calendar that ends today'`

  `debts_view_test.dart`:
  - `'the store button sits before «مديونية قديمة» and opens /suppliers'`: its tooltip is «الموردين».
  - Re-run the existing 320-wide test; it must still pass.

  `app_router_test.dart`:
  - `'06's store button opens the supplier list over the bar'`: use `pumpRouter`, go to the debts tab, tap the «الموردين» tooltip → `SuppliersView` shows «لسه مفيش موردين», and back lands on 06.
- [ ] **Step 2:** Run those files. Expected: FAIL.
- [ ] **Step 3:** Implement. Add the ARB keys, then run `flutter gen-l10n`.
- [ ] **Step 4:** `flutter analyze` → clean, and `flutter test` → all pass.
- [ ] **Step 5:** Commit `Suppliers: 06's store button, the suppliers list and the new-supplier sheet`.

### Task 8: Day wording, the invoice sheet and the payment sheet

**Files:**
- Create: `lib/features/suppliers/view/widgets/supplier_text.dart`, `supplier_invoice_sheet.dart`, `supplier_payment_sheet.dart`
- Modify: `new_supplier_sheet.dart` (use `supplierDay`), both ARB files (+ gen)
- Test: `test/features/suppliers/view/widgets/supplier_text_test.dart`, `supplier_invoice_sheet_test.dart`, `supplier_payment_sheet_test.dart`

**Interfaces:**
- Consumes: the Task 6 Cubits.
- Produces in `supplier_text.dart`:
  - `String supplierDay(DateTime day, String languageCode, {required DateTime today, bool withYear = false})`: `AppFormat.dayMonthYear` when `withYear` is set or the year differs from today's; otherwise `AppFormat.dayMonth`.
  - `String supplierInvoiceName(AppLocalizations l10n, String languageCode, {required DateTime day, required bool isOpening, required DateTime today})`: «المديونية القديمة» (`supplierOpeningTitle`) for an opening balance, else `supplierInvoiceTitle(supplierDay(...))`.
  - `String supplierSharesLine(AppLocalizations l10n, String languageCode, SupplierPayment payment, {required DateTime today})`:
    - one share reads `supplierShareOn(day)` or `supplierShareOnOpening`;
    - several shares read one line each, `supplierShareLine(AppFormat.money(amount), day)` or `supplierShareLineOpening(amount)`, joined by `'\n'`.
- Produces `Future<bool?> showSupplierInvoiceSheet(BuildContext context, {required SupplierAccount account})`. It builds `sl<SupplierInvoiceCubit>()..start(account)` and pops `true` once saved. Inside `AppBottomSheet(title: supplierNewInvoice, subtitle: account.supplier.name)`:
  - **Day:** `FieldLabel` «اليوم», then a full-width tonal `CustomElevatedButton(icon: AppIcons.calendar)`. It reads `supplierToday(dayMonth)` when the day is today, else `supplierDay(...)`. It opens `showDatePicker(initialDate: day, firstDate: DateTime(2000), lastDate: cubit.today)`.
  - **Total:** `CustomNumericInput` «إجمالي الفاتورة», required, whole number.
  - **Paid now:** `CustomNumericInput` «دفعت كام دلوقتي», with helper «لو ما دفعتش حاجة سيبها 0» and its error.
  - **Chip:** while `total != null`, `ChoiceChips` with one option, `(total, supplierPayAll(AppFormat.money(total)))`. A tap writes `DigitsInputFormatter.grouped` into the paid-now controller and calls `fieldChanged`.
  - **Summary:** when `left != null`, `SummaryRow(label: supplierInvoiceLeft, amount: left, tone: AppTone.danger)`.
  - **Footer:** `FormFooter(primaryLabel: saveSupplierInvoice)`.
  - **Failure:** a snackbar.
- Produces `Future<bool?> showSupplierPaymentSheet(BuildContext context, {required SupplierAccount account, required DateTime today})`. It builds `sl<SupplierPaymentCubit>()..start(account)` and pops `true`. Inside `AppBottomSheet(title: supplierPay, subtitle: supplierPaymentSubtitle(AppFormat.isolate(name), AppFormat.money(remaining)))`:
  - **Amount:** `CustomNumericInput` «المبلغ» (`l10n.amount`), required, with its error.
  - **Chip:** `ChoiceChips` `[(remaining, payAll(AppFormat.money(remaining)))]`.
  - **Preview:** while `shares` is not empty, `SectionHeader(title: allocationHeader)` and a `DividedList`. Each share is one `AppListTile`:
    - title: `supplierInvoiceName(...)`;
    - subtitle: `supplierAllocationRemaining(AppFormat.money(before))`, where `before` is that open invoice's `remaining`;
    - trailing: `MoneyText(share.amount)`;
    - badge: `CustomBadge(allocationCloses, tone: AppTone.success)` when the share equals `before`, else `CustomBadge(allocationLeft(AppFormat.money(before - share)), tone: AppTone.neutral)`.
  - **Summary:** `SummaryRow(label: supplierAfterPayment, amount: after, tone: AppTone.danger)`.
  - **Footer:** `FormFooter(primaryLabel: confirmSupplierPayment)`.
- ARB. These existing keys are reused: `amount`, `payAll`, `allocationHeader`, `allocationCloses`, `allocationLeft`.

  | key | ar | en | placeholders |
  |---|---|---|---|
  | `supplierNewInvoice` | فاتورة جديدة | New invoice | |
  | `supplierPay` | دفعة | Payment | |
  | `supplierDayLabel` | اليوم | Day | |
  | `supplierToday` | النهارده، {day} | Today, {day} | day String |
  | `supplierInvoiceTotal` | إجمالي الفاتورة | Invoice total | |
  | `supplierPaidNow` | دفعت كام دلوقتي | Paid now | |
  | `supplierPaidNowHelper` | لو ما دفعتش حاجة سيبها 0 | Leave 0 if you paid nothing | |
  | `supplierPayAll` | كله · {amount} | All · {amount} | amount String |
  | `supplierInvoiceLeft` | هيفضل علينا من الفاتورة دي | Left on this invoice | |
  | `saveSupplierInvoice` | حفظ الفاتورة | Save invoice | |
  | `supplierPaymentSubtitle` | {name} · علينا {amount} ج.م | {name} · we owe {amount} EGP | name String, amount String |
  | `supplierInvoiceTitle` | فاتورة {day} | {day} invoice | day String |
  | `supplierOpeningTitle` | المديونية القديمة | The old debt | |
  | `supplierAllocationRemaining` | متبقي {amount} | {amount} left | amount String |
  | `supplierAfterPayment` | فاضل علينا بعد الدفعة | Left after the payment | |
  | `confirmSupplierPayment` | تأكيد الدفعة | Confirm payment | |
  | `supplierShareOn` | على فاتورة {day} | On the {day} invoice | day String |
  | `supplierShareOnOpening` | على المديونية القديمة | On the old debt | |
  | `supplierShareLine` | {amount} على فاتورة {day} | {amount} on the {day} invoice | amount String, day String |
  | `supplierShareLineOpening` | {amount} على المديونية القديمة | {amount} on the old debt | amount String |

- [ ] **Step 1: Write the failing tests.**

  `supplier_text_test.dart`, with today `DateTime(2026, 12, 13)`:
  - `'the year shows only off this year, and always with withYear'`: Sept 10 2026 → «10 سبتمبر»; Dec 10 2025 → «10 ديسمبر 2025»; `withYear` → «10 سبتمبر 2026».
  - `'one share reads «على فاتورة 10 سبتمبر», an opening one «على المديونية القديمة»'`
  - `'two shares read as two lines'`: «18,000 على المديونية القديمة\n7,000 على فاتورة 10 سبتمبر».

  `supplier_invoice_sheet_test.dart` registers the factory with a fixed `now` of `DateTime(2026, 12, 13, 15)`:
  - `'the day button reads «النهارده، 13 ديسمبر»'`
  - `'saves the day, total and paid-now and pops true'`: verify `addInvoice` with total 32,000, paid 12,000 and `createdAt == DateTime(2026, 12, 13, 15)`.
  - `'paid-now above the total shows «أكبر من إجمالي الفاتورة» and saves nothing'`
  - `'«كله · 32,000» fills paid-now and the summary reads 0'`
  - `'a failure shows a snackbar and keeps the sheet'`

  `supplier_payment_sheet_test.dart`, with the fixture:
  - `'the preview pays the opening balance first'`: «10,000» → the opening row has «هتتقفل», the invoice row has «يفضل 22,000 ج.م», and the summary reads 22,000.
  - `'above what is owed shows «أكبر من اللي علينا»'`
  - `'«كل المتبقي · 32,000» fills the amount and closes both'`
  - `'confirm saves and pops true'`
  - `'the subtitle reads the name and «علينا 32,000 ج.م»'`
- [ ] **Step 2:** Run the three files. Expected: FAIL.
- [ ] **Step 3:** Implement. Add the ARB keys, then run `flutter gen-l10n`.
- [ ] **Step 4:** `flutter analyze` → clean, and `flutter test` → all pass.
- [ ] **Step 5:** Commit `Suppliers: the invoice and payment sheets, with the oldest-first preview`.

### Task 9: The void sheets

**Files:**
- Create: `lib/features/suppliers/view/widgets/void_supplier_invoice_sheet.dart`, `void_supplier_payment_sheet.dart`
- Modify: both ARB files (+ gen)
- Test: `test/features/suppliers/view/widgets/void_supplier_invoice_sheet_test.dart`, `void_supplier_payment_sheet_test.dart`

**Interfaces:**
- Consumes: `SupplierAccount.voidOf`, `reopenedBy` and `remainingWithout`, the void Cubits, and `supplier_text.dart`.
- Produces:
  - `Future<bool?> showVoidSupplierInvoiceSheet(BuildContext context, {required SupplierAccount account, required SupplierInvoice invoice, required DateTime today})`
  - `Future<bool?> showVoidSupplierPaymentSheet(BuildContext context, {required SupplierAccount account, required SupplierPayment payment, required DateTime today})`
- Both sheets copy `void_collection_sheet.dart`'s frame:
  - `showAppBottomSheet(enableDrag: false)`;
  - `AppBottomSheet(showHandle: false, tone: AppTone.danger)`;
  - `PopScope(canPop: !isBusy)`;
  - the listener pops `true` on `voided` and shows `CustomSnackBar.showError` on `failed`;
  - `FormFooter`: the primary is danger-toned, then «رجوع» (`goBack`).
- The void-invoice sheet:
  - **Title:** `voidSupplierInvoiceTitle(supplierDay(invoice.createdAt, …, withYear: invoice.isOpening))`.
  - **Card:** a `SectionCard` showing the day, `supplierTotalOf(AppFormat.money(total))` and `supplierPaidOf(paid, total)`.
  - **Sentences:** from `voidOf(invoice)`, one `Text` each, in this order:
    1. `voidSupplierInvoiceKept`;
    2. when `paidNow` is above zero, `voidSupplierPaidNow(money)`;
    3. for each payment, `voidSupplierPaymentWhole(supplierDay(createdAt), money)`;
    4. for each reopened share, `voidSupplierReopensOpening(money)` for an opening balance, else `voidSupplierReopens(supplierDay(invoiceAt), money)`.
  - **Summary:** `SummaryRow(label: supplierAfterVoid, amount: after, tone: AppTone.danger)`.
  - **Footer:** primary `voidSupplierInvoice`.
- The void-payment sheet:
  - **Title:** `voidSupplierPaymentTitle`.
  - **Card:** the payment's day over `MoneyText(amount)`.
  - **List:** a `DividedList` with one `AppListTile` per `reopenedBy(payment)` entry. Its title is `supplierInvoiceName(...)`. Its badge is `CustomBadge(invoiceReopens, tone: AppTone.danger)` when `reopens`, else `CustomBadge(invoiceKeepsOwing(AppFormat.money(owed)), tone: AppTone.neutral)`.
  - **Summary:** `SummaryRow(label: supplierAfterVoid, amount: remainingWithout(payment), tone: AppTone.danger)`.
  - **Footer:** primary `voidSupplierPaymentTitle`.
- ARB. These existing keys are reused: `goBack`, `invoiceReopens`, `invoiceKeepsOwing`. The first two keys below also land here, ahead of Task 10, which reuses them.

  | key | ar | en | placeholders |
  |---|---|---|---|
  | `supplierTotalOf` | الإجمالي {total} ج.م | Total {total} EGP | total String |
  | `supplierPaidOf` | الدفع {paid} من {total} | Paid {paid} of {total} | paid String, total String |
  | `voidSupplierInvoiceTitle` | إلغاء فاتورة {day} | Void the {day} invoice | day String |
  | `voidSupplierInvoiceKept` | الفاتورة هتفضل في الحساب مكتوب عليها ملغاة، ومش هتتحسب علينا. | The invoice stays in the account marked void and is no longer owed. | |
  | `voidSupplierPaidNow` | اللي دفعته مع الفاتورة هيتلغي: {amount} ج.م | What you paid with the invoice is voided: {amount} EGP | amount String |
  | `voidSupplierPaymentWhole` | دفعة {day} هتتلغي كلها: {amount} ج.م | The {day} payment is voided whole: {amount} EGP | day String, amount String |
  | `voidSupplierReopens` | فاتورة {day} هترجع علينا {amount} ج.م | The {day} invoice is owed again: {amount} EGP | day String, amount String |
  | `voidSupplierReopensOpening` | المديونية القديمة هترجع علينا {amount} ج.م | The old debt is owed again: {amount} EGP | amount String |
  | `supplierAfterVoid` | فاضل علينا بعد الإلغاء | Left after voiding | |
  | `voidSupplierInvoice` | إلغاء الفاتورة | Void invoice | |
  | `voidSupplierPaymentTitle` | إلغاء الدفعة | Void payment | |

- [ ] **Step 1: Write the failing tests.**

  `void_supplier_invoice_sheet_test.dart`, over the Task 3 `voidOf` account, with today `DateTime(2026, 12, 13)`:
  - `'says each consequence in its own sentence'` → finds:
    - «الفاتورة هتفضل في الحساب مكتوب عليها ملغاة، ومش هتتحسب علينا.»
    - «اللي دفعته مع الفاتورة هيتلغي: 12,000 ج.م»
    - «دفعة 15 نوفمبر هتتلغي كلها: 31,000 ج.م»
    - «المديونية القديمة هترجع علينا 25,000 ج.م»
    - the summary reads 25,000.
  - `'an invoice with no payments says only that it stays'`
  - `'confirm voids and pops true; back does nothing while it runs'`: a `Completer`-held repository call, then `handlePopRoute` → the sheet is still shown.
  - `'a failure shows a snackbar and keeps the sheet'`

  `void_supplier_payment_sheet_test.dart`:
  - `'names each invoice it paid'`: payment 5 on `paidOffOpening` (Task 3) → «المديونية القديمة» with «هتتفتح تاني», and «فاتورة 10 سبتمبر» with «يبقى عليها 32,000 ج.م».
  - `'the summary is the remaining without it'`: → 50,000.
  - `'confirm voids and pops true'`
- [ ] **Step 2:** Run both files. Expected: FAIL.
- [ ] **Step 3:** Implement. Add the ARB keys, then run `flutter gen-l10n`.
- [ ] **Step 4:** `flutter analyze` → clean, and `flutter test` → all pass.
- [ ] **Step 5:** Commit `Suppliers: void sheets that say each consequence before it happens`.

### Task 10: The supplier page

**Files:**
- Create: `lib/features/suppliers/view/supplier_view.dart`, `lib/features/suppliers/view/widgets/supplier_tiles.dart`
- Modify: `lib/app/routes/app_router.dart` (`/supplier`), both ARB files (+ gen)
- Test: `test/features/suppliers/view/supplier_view_test.dart`, `test/app/routes/app_router_test.dart`

**Interfaces:**
- Consumes: `SupplierCubit`, the four sheet launchers (Tasks 8–9) and `supplier_text.dart`.
- Produces the route: `GoRoute(path: AppRoutes.supplierPath, redirect: (context, state) => state.extra is int ? null : AppRoutes.debtsPath, pageBuilder: …)`, with `BlocProvider(create: (_) => sl<SupplierCubit>()..watch(id), child: SupplierView(id: id))`.
- Produces `SupplierView({super.key, required int id})`.
- Produces `SupplierInvoiceTile({required SupplierInvoice invoice, required DateTime today, VoidCallback? onTap})`:
  - **Title:** `supplierDay(createdAt, …, withYear: isOpening)`.
  - **Open** (`remaining` above zero):
    - subtitle `supplierPaidOf(...)` when `paid` is above zero, else `invoiceNoPayments`;
    - badge `CustomBadge(openingDebt, tone: AppTone.neutral)` on an opening balance;
    - trailing: a `Column` of «فاضل» (`supplierLeft`) over `MoneyText(remaining, tone: AppTone.danger)`.
  - **Paid off:** subtitle `supplierTotalOf(...)`, badge `CustomBadge(saleBadgePaidOff, tone: AppTone.success)`.
- Produces `SupplierPaymentTile({required SupplierPayment payment, required DateTime today, VoidCallback? onTap})`:
  - **Title:** `supplierDay(createdAt, …)`.
  - **Subtitle:** `supplierSharesLine(...)`.
  - **Trailing:** `MoneyText(amount)`, struck through (`TextDecoration.lineThrough` through `inlineStyle`) when voided.
  - **Badge:** `voidedBadge` (danger) when voided, else `supplierWithInvoice` (info) when `withInvoice`.
  - **Tap:** a voided or `withInvoice` payment gets no `onTap` and wraps in `MergeSemantics`, as debts' `_PaymentRow` does.
- The page, per final design §3:
  - **App bar:** `AppScaffold(title: name, subtitle: phone == null ? null : AppFormat.isolate(phone))`, built as `StatementView` builds its loading title. When a phone exists, add `CustomIconButton(icon: AppIcons.phone, tooltip: callSupplier, onTap: () => launchExternalUri(context, Uri(scheme: 'tel', path: phone)))`.
  - **Counter card:** a `SectionCard` holding:
    - «فاضل علينا» over `MoneyText(remaining, size: MoneySize.lg, tone: AppTone.danger)`, or `CustomBadge(supplierSettled, tone: AppTone.success)` when nothing is owed;
    - `supplierOpenCount(open.length)`;
    - a `Row` of `Expanded` buttons. «دفعة» comes first (filled, `showSupplierPaymentSheet`) and is hidden when nothing is owed. «فاتورة جديدة» follows (tonal, `showSupplierInvoiceSheet`).
  - **Sections:** each shows only when it has rows.
    1. `SectionHeader(title: openInvoicesHeader, badge: CustomBadge('${open.length}', tone: AppTone.neutral))`, a `DividedList` of `SupplierInvoiceTile`, then the caption `supplierOldestFirst`.
    2. `SectionHeader(title: paidOffHeader)` and its tiles.
    3. `SectionHeader(title: paymentsHeader)`, its `SupplierPaymentTile`s, then the caption `supplierWithInvoiceNote`.
  - **Taps:** an invoice tile opens `showVoidSupplierInvoiceSheet`. A payment tile that is live and not `withInvoice` opens `showVoidSupplierPaymentSheet`.
  - **Loading / error:** the same as the list.
- ARB. These existing keys are reused: `openingDebt`, `openInvoicesHeader`, `paidOffHeader`, `paymentsHeader`, `invoiceNoPayments`, `saleBadgePaidOff`, `voidedBadge`.

  | key | ar | en | placeholders |
  |---|---|---|---|
  | `callSupplier` | اتصال | Call | |
  | `supplierRemaining` | فاضل علينا | We still owe | |
  | `supplierOpenCount` | `{count, plural, =0{مفيش فواتير مفتوحة} one{فاتورة واحدة مفتوحة} two{فاتورتين مفتوحتين} few{{count} فواتير مفتوحة} many{{count} فاتورة مفتوحة} other{{count} فاتورة مفتوحة}}` | `{count, plural, =0{No open invoices} =1{1 open invoice} other{{count} open invoices}}` | count int |
  | `supplierLeft` | فاضل | Left | |
  | `supplierOldestFirst` | الدفعة بتسدد الأقدم الأول | A payment pays the oldest first | |
  | `supplierWithInvoice` | مع الفاتورة | With the invoice | |
  | `supplierWithInvoiceNote` | اللي اتدفع مع الفاتورة بيتلغي مع فاتورته | A payment made with an invoice is voided with it | |

- [ ] **Step 1: Write the failing tests.**

  `supplier_view_test.dart` uses a fake `SupplierCubit` and today `DateTime(2026, 12, 13)`:
  - `'shows the remaining, the open count, and «دفعة» before «فاتورة جديدة»'`: «32,000», «فاتورتين مفتوحتين», and «دفعة» is right of «فاتورة جديدة» in RTL (first in logical order).
  - `'nothing owed shows «خالص» and hides «دفعة»'`
  - `'an open opening balance reads its year and «مديونية قديمة»; an invoice reads «الدفع 7,000 من 32,000» and «فاضل»'`
  - `'a paid-off invoice reads «الإجمالي 15,500 ج.م» with «خالصة»'`
  - `'a paid-now reads «مع الفاتورة» and opens nothing; a voided payment reads «ملغاة» and is struck through'`
  - `'a payment of two shares reads as two lines'`
  - `'tapping an invoice opens its void sheet; tapping a payment opens the void-payment sheet'`: register both void Cubit factories over a mock.
  - `'«دفعة» and «فاتورة جديدة» open their sheets'`
  - `'the dial button shows only with a phone'`
  - `'an error retries'`
  - `'holds at 320 wide and 1.3x text'`, for each of `testLocales`, plus `expectMeetsGuidelines`.

  `app_router_test.dart`:
  - `'a supplier row opens its page over the bar'`: `sl<SuppliersRepository>().addSupplier(...)`, go to `/suppliers`, tap the row → `SupplierView` shows the name, then back lands on the list.
  - `'/supplier without an int id lands on the debts tab'`: mirror the `/customer-statement` test.
- [ ] **Step 2:** Run both files. Expected: FAIL.
- [ ] **Step 3:** Implement. Add the ARB keys, then run `flutter gen-l10n`.
- [ ] **Step 4:** `flutter analyze` → clean, and `flutter test` → all pass.
- [ ] **Step 5:** Commit `Suppliers: the supplier page, its sections and its taps`.

### Task 11: Documentation

**Files:**
- Modify: `CLAUDE.md`, `.claude/rules/architecture.md`, `.claude/rules/routing-and-navigation.md`

- [ ] **Step 1: `CLAUDE.md`, "Current state".**
  - In the opening paragraph, add "Suppliers keeps what the shop owes each distributor" to the list of features with data.
  - In the database bullet, add the four tables to the table list: `suppliers`, `supplier_invoices`, `supplier_payments`, `supplier_allocations`. Note that schema 3 creates them, and add their `_addedIn` entries at 3.
  - Add a **Built** bullet for `lib/features/suppliers/` that states:
    - it is debts in reverse;
    - `/suppliers` is pushed from 06's store icon (`AppIcons.store`);
    - `/supplier` takes the id in `extra`;
    - the `_ledger()` fold and `SupplierAccount`;
    - an opening balance is `is_opening` at its day's midnight;
    - paid-now is a `source = 'invoice'` payment that is voided with its invoice;
    - voiding an invoice voids every payment on it whole;
    - `allocateOldestFirst` lives in `core/utils/allocation.dart` and is shared with debts;
    - suppliers imports no feature;
    - the spec and the plan paths.
  - In **Not built yet**, add the spec's Out list in one sentence.
- [ ] **Step 2: `architecture.md`.**
  - In "Imports across features": suppliers imports no other feature, and only the router and DI import it. 06 pushes `/suppliers` by path. The oldest-first split is core's `allocateOldestFirst`.
  - In "Schema changes": schema 3's step also creates the four supplier tables.
- [ ] **Step 3: `routing-and-navigation.md`.**
  - Add «الموردين» and the supplier page to the root-flow list.
  - Add `/suppliers` (no `extra`) and `/supplier` (an `int`, redirecting to the debts tab) to the paths section.
- [ ] **Step 4:** `flutter analyze` → clean, and `flutter test` → all pass.
- [ ] **Step 5:** Commit `Docs: supplier accounts in CLAUDE.md and the rules`.
