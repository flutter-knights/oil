# Corrections Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:executing-plans. Steps use checkbox syntax.

**Goal:** Void a sale, void a collection, and direct a collection to a chosen invoice — the designed corrections phase.

**Architecture:** MVVM. Soft-delete via a new nullable `voidedAt` on `sales` and `payments` (schema stays v1, regen `app_database.g.dart`). Void reversals are single transactions in the sales/debts data sources; every aggregate read excludes voided rows. Three danger-confirm surfaces + a collection-sheet picker. Branch off `main`, one PR.

**Spec:** `docs/superpowers/specs/2026-10-20-corrections-design.md`

## Global Constraints
MVVM boundaries; `guard()`/`guardStream()`; `if (isClosed) return;` after awaits; no comments; Arabic-first ARB (`flutter gen-l10n`); kit widgets only (danger `AppBottomSheet` + `FormFooter`); Money piasters; schema codegen via `dart run build_runner build --delete-conflicting-outputs`; `flutter analyze` + `flutter test` clean. Locked decisions D1–D4 (spec).

## Review Focus — a voided row must never count toward a total
Each needs a test with a voided row proving it's excluded:
- **Debts** (`_ledger`): a voided debt sale is not a debtor; a voided collection's invoice re-opens. (Task 2 tests.)
- **Profits/home/export** (`_periodSales`): a voided sale drops out of the period total. (Task 2.)
- **Day metrics** (`watchDay`): a voided sale stays in 02's list marked «ملغاة» but is out of the day total/آجل. (Task 2 + Task 5.)
- **paid** (`_paid`): a voided payment's allocation stops counting. (Task 2.)
- **Stock**: voiding restores exactly what the sale took (sealed + loose, per line unit), and a used-oil line restores nothing. (Task 3.)
- **Double-void**: voiding an already-voided sale is a no-op / blocked. (Task 3.)

---

### Task 1: schema — `voidedAt` on `sales` + `payments`, regen, exclude from reads
**Files:** `sales_table.dart`, `payments_table.dart`, `app_database.g.dart` (regen); `sales_local_data_source.dart`, `debts_local_data_source.dart`; data tests.
- Add `DateTimeColumn get voidedAt => dateTime().nullable()()` to both tables; `dart run build_runner build`.
- Thread `voidedAt.isNull()` into `_ledger` (sales join + payments fold), `_periodSales`, `watchMonthCustomers`, `_paid`. `watchDay` keeps voided rows but maps `isVoided` onto `SaleSummary`; `getInvoice` maps `isVoided` onto `Invoice`; `_fold` carries `isVoided` onto `Payment`.
- Tests: each read-site exclusion with a hand-voided row (set `voidedAt` directly). RED→GREEN, analyze, commit.

### Task 2: model flags + `SaleSummary`/`Invoice`/`Payment.isVoided`
Folded into Task 1's commit where the models are touched — `SaleSummary`, `Invoice`, `Payment` gain `isVoided` (default false); existing constructors/tests updated. (Kept a named step so the model change is reviewed with its reads.)

### Task 3: `SalesLocalDataSource.voidSale` + `SalesRepository.voidSale` + `voidPreview`
**Files:** `sales_local_data_source.dart`, `sales_repository.dart`; data tests.
- `voidSale(int id)` — one transaction: guard already-voided (no-op/throw); set `sales.voidedAt`; for each line, `_restoreStock` (inverse of `_takeStock`, skip used oil); set `voidedAt` on every payment joined to this sale (its `source:'sale'` row and every `collection` payment allocated to it — D1).
- `voidPreview(int id)` — read what will reverse (lines, whether collections are attached) for the confirm sheet, or reuse `getInvoice` + a has-collections flag.
- Repo wraps both in `guard`. Tests: restores stock (sealed + loose + used-oil-skip); marks the sale + its at-sale payment + an allocated collection voided; a cash sale voids with no payment; double-void is a no-op. RED→GREEN, commit.

### Task 4: `DebtsLocalDataSource.voidCollection` + directed `addCollection`
**Files:** `debts_local_data_source.dart`, `debts_repository.dart`, `allocation.dart` (if needed); data tests.
- `voidCollection(int paymentId)` — set `payments.voidedAt`; invoices re-open (covered by Task 1's fold exclusion). Repo `voidCollection`.
- `addCollection(customerId, amount, {int? saleId})` — `saleId` non-null allocates the whole amount to that one open invoice (validate open + `amount <= remaining`); null keeps `allocate()` oldest-first. Tests: void re-opens the paid invoice; directed collection lands on the chosen invoice; over-remaining is rejected. RED→GREEN, commit.

### Task 5: screens — void-sale, void-payment, choose-invoice + entry points + docs
**Files:** `sales/view/widgets/void_sale_sheet.dart` + `VoidSaleCubit`; `debts/view/widgets/void_payment_sheet.dart` + `VoidCollectionCubit`; extend `collection_sheet.dart` + `CollectionCubit` for the picker; wire 02 row + invoice (08) footer + 07 payment row; 02 renders «ملغاة»; DI; ARB; tests; CLAUDE.md + specs note.
- Each confirm is a danger `AppBottomSheet` + `FormFooter(primaryTone: danger)`. Cubit → `confirm | inProgress | done | failed`; view `BlocListener` pops + success snackbar / error.
- Tests: each sheet confirms → calls the repo method; 02 shows «ملغاة» and drops the voided row from the day total; 07 shows a voided collection struck; the picker targets one invoice. Full `analyze` + `test` clean, commit.

## Self-review note
After Task 1 the whole suite must stay green — the read-site changes touch debts/profits/home/export/sales tests; any that constructed a `SaleSummary`/`Invoice`/`Payment` positionally needs the new `isVoided`. Expect to update test fixtures (`test/support/*`).
