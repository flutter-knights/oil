# Excel Export Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Give 09 its «تصدير Excel» card: five buttons that each build one right-to-left `.xlsx` from the database
(this month's profit as frame 12 draws it, this month's sales, today's stock and shortages, every customer's balance)
and open Android's share sheet.

**Architecture:** MVVM per `.claude/rules/architecture.md`. A new feature `lib/features/export/` that nothing imports:
plain models (the profit arithmetic on `ProfitsExport`), one local data source and one repository for the month reads,
`ExportCubit` over three repositories, and a View that builds the bytes with pure functions over `excel_plus` and
shares them through `share_plus`. Settings stays a leaf: `SettingsView` gains a slot that the router fills.

**Tech Stack:** Flutter 3.44.6, Dart 3.12.2, flutter_bloc 9, dartz, get_it 9.2.1, go_router 18, drift 2.35.1, intl,
excel_plus 2.27.1, share_plus 13.3.1, mocktail 1.0.5.

**Spec:** `docs/superpowers/specs/2026-10-09-excel-export-design.md`

## Global Constraints

- No comments and no doc comments in any file you write (global CLAUDE.md). Leave existing comments alone.
- No redundant type annotations; annotate fields, return types and parameters only.
- Exactly two new packages, `excel_plus: ^2.27.1` and `share_plus: ^13.3.1`, added in Task 1 only; no locked package
  changes version; no change to the Android manifest or Gradle files; no schema change.
- Imports run one way: export → products, sales and debts (models, repositories, text helpers); nothing imports
  `lib/features/export/` except `lib/app/routes/app_router.dart` and `lib/core/di/dependency_injection.dart`;
  `lib/features/settings/` imports no other feature.
- `package:excel_plus/excel_plus.dart` is imported `as xl`, only in `lib/features/export/view/xlsx/xlsx_writer.dart`
  and tests; `package:share_plus/share_plus.dart` only in `lib/features/export/view/widgets/export_card.dart` and
  tests.
- The files are always Arabic: built with `lookupAppLocalizations(const Locale('ar'))`, whatever the app's language.
- `AppColors` is the only file with a hex literal; the writer converts with `xl.ExcelColor.fromInt(color.toARGB32())`.
- Kit only in features; tokens only (`context.colorScheme`/`AppTone`, `TS`, `AppSpacing`, `AppIcons`).
- Every user-facing string is in `lib/l10n/arb/app_ar.arb` (with an `@` description) and `app_en.arb`; run
  `flutter gen-l10n`; the generated `lib/l10n/gen/` is committed. Only Task 4 edits the ARB files.
- `if (isClosed) return;` after every `await` in a Cubit.
- A share inside `testWidgets` waits with `settleShare`, which alternates real time in `tester.runAsync` with `pump`
  (share_plus writes the temp file with real I/O, and `runAsync` alone never reaches the share channel).
- Run `dart format` on touched files before each commit; commit messages end with "Refs #22" and the Co-Authored-By
  trailer for the model that wrote the code.
- Do not copy the repo. Task 11 is the only task that builds an APK.

## Review Focus

1. Month edges: a sale at 23:59:59 on the month's last day counts on that day and month; one at 00:00:00 on the 1st
   belongs to the next month; December → January; an expense-only day shows a negative الصافي; an empty month exports
   headers and a 0 · 0 · 0 «الإجمالي», not an error — pinned in Tasks 5 and 8.
2. Litre and discounted lines: 3 L at a per-litre `cost_snapshot` of 205.00 costs 615.00; a price below cost gives a
   negative profit; piaster amounts keep two decimals — pinned in Tasks 5, 7 and 8.
3. كاش versus آجل in «المبيعات»: a كاش sale reads fully paid (no payment rows), a part-paid آجل shows its
   collections, «النوع» follows `is_debt` — pinned in Tasks 5 and 8.
4. Taps during an export: a second `export` while busy does nothing; all five buttons stay disabled from the tap until
   `done()`; a refused share shows «حصلت مشكلة، حاول تاني» and re-enables them — pinned in Tasks 6 and 9.
5. The grid: every label on one line at 390 and 412 dp in ar and en, and at 2× text, with equal widths — pinned in
   Task 9.

---

## File map

| File | Responsibility |
|---|---|
| `pubspec.yaml`, `pubspec.lock`, `lib/core/utils/app_format.dart` | the packages; `fileMonth`, `fileDate` |
| `lib/features/products/model/product.dart`, `lib/features/home/view_model/home_cubit.dart`, `lib/features/debts/data/debts_{local_data_source,repository}.dart` | `runningLow`; `getStatements()` |
| `lib/core/widgets/custom_elevated_button.dart` | the tonal icon colour; `iconSize` |
| `lib/l10n/arb/app_{ar,en}.arb`, `lib/l10n/gen/` | the 14 export strings |
| `lib/features/export/model/{export_kind,export_sale,day_profit,export_data}.dart`, `data/export_{local_data_source,repository}.dart` | the models and the month reads |
| `lib/features/export/view_model/export_{state,cubit}.dart`, `export_di.dart`, `lib/core/di/dependency_injection.dart` | the ViewModel and DI |
| `lib/features/export/view/xlsx/xlsx_writer.dart` | one writer driven by column specs |
| `lib/features/export/view/widgets/export_text.dart`, `view/xlsx/export_sheets.dart` | the labels; the five files |
| `lib/features/export/view/widgets/export_card.dart` | 09's card, the grid and the share |
| `lib/features/settings/view/settings_view.dart`, `lib/app/routes/app_router.dart` | the slot and the router filling it |
| `test/support/export.dart` | `sampleExportSale`, `MockExportRepository`, `FakeExportCubit`, `decodeXlsx`, `mockShare`, `settleShare` |

---

### Task 1: Packages and the file-name formats

**Files:**
- Modify: `pubspec.yaml`, `pubspec.lock` (both through `flutter pub add`, never by hand),
  `lib/core/utils/app_format.dart`
- Test: `test/core/utils/app_format_test.dart` (extend)

No strings change in Task 1, and the ARB files are not touched. No file imports either package until Task 7
(`excel_plus`) and Task 9 (`share_plus`).

**Interfaces:**
- Consumes: `pubspec.yaml` as it is (`equatable: ^3.0.0` then `flutter:` in `dependencies`, `printing: ^5.15.1` then
  `sqlite3: ^3.5.2`); `pubspec.lock` with `archive` 4.3.0, `xml` 7.0.1, `mime` 2.1.0 and `path_provider` 2.1.6;
  `AppFormat` as it is: every pattern a `static const _…Pattern`, `numericDate` the last public method before
  `_resolve`; in the test, `setUpAll(initializeDateFormatting)`, which loads the Arabic month names, and the
  `numericDate` test last.
- Produces:
  - `excel_plus: ^2.27.1` and `share_plus: ^13.3.1` in `dependencies`, locked at 2.27.1 and 13.3.1.
  - `static String fileMonth(DateTime value)` → «سبتمبر_2026» and `static String fileDate(DateTime value)` →
    «05-09-2026» on `AppFormat`. Task 8 names the files with them: `{stem}_{fileMonth}` for profits and sales,
    `{stem}_{fileDate}` for stock, shortages and customers (spec D5).

How it behaves (spec D2, D5, "Packages"):
- **`excel_plus`, not `excel`.** `excel` cannot resolve beside `pdf` 3.13 (`xml <7` against `xml ^7.0.1`).
  `excel_plus` 2.27.1 and `share_plus` 13.3.1 resolve together, and the lock only gains eight packages: the two,
  `csv_plus` 1.12.0 (excel_plus's), and `share_plus_platform_interface` 7.2.0, `cross_file` 0.3.5+5, `uuid` 4.6.0,
  `win32` 6.4.0 and `ffi_leak_tracker` 0.1.2 (share_plus's). No locked package changes version: `archive`, `xml`,
  `mime` and `path_provider` stay. A lock diff with any `-` line is a stop.
- **`fileMonth`** formats in Arabic whatever the app's language, since the files are always Arabic; intl's `ar`
  already uses Latin digits, and `_` is not a pattern letter, so it stays a literal.
- **`fileDate`** is day-month-year with hyphens in `en`: a file name cannot hold «/», so it is not
  `numericDate`.
- Both patterns sit with the others as `_fileMonthPattern` and `_fileDatePattern`, as the file keeps every pattern;
  the spec's snippet inlines them.

- [ ] **Step 1: Add the packages**

Run: `flutter pub add excel_plus:^2.27.1 share_plus:^13.3.1`
Expected: eight `+` lines (`+ cross_file 0.3.5+5 (0.4.0 available)`, `+ csv_plus 1.12.0`, `+ excel_plus 2.27.1`,
`+ ffi_leak_tracker 0.1.2`, `+ share_plus 13.3.1`, `+ share_plus_platform_interface 7.2.0`, `+ uuid 4.6.0`,
`+ win32 6.4.0`), then `Changed 8 dependencies!`. `pubspec.yaml`'s `dependencies` now read

```yaml
dependencies:
  dartz: ^0.10.1
  dio: ^5.11.0
  drift: ^2.35.1
  drift_flutter: ^0.3.1
  equatable: ^3.0.0
  excel_plus: ^2.27.1
  flutter:
    sdk: flutter
  flutter_bloc: ^9.1.1
  flutter_localizations:
    sdk: flutter
  get_it: ^9.2.1
  go_router: ^18.0.0
  hydrated_bloc: ^11.0.0
  intl: ^0.20.2
  path_provider: ^2.1.6
  pdf: ^3.13.1
  printing: ^5.15.1
  share_plus: ^13.3.1
  sqlite3: ^3.5.2
  url_launcher: ^6.3.2
```

Run: `git diff --stat pubspec.lock`
Expected: `1 file changed, 64 insertions(+)`.

Run: `git diff pubspec.lock | grep -E '^\+  [a-z0-9_]+:$'`
Expected: exactly `+  cross_file:`, `+  csv_plus:`, `+  excel_plus:`, `+  ffi_leak_tracker:`, `+  share_plus:`,
`+  share_plus_platform_interface:`, `+  uuid:` and `+  win32:`.

Run: `git diff pubspec.lock | grep '^-' | grep -v '^---'`
Expected: no output: nothing already locked moved.

- [ ] **Step 2: Write the failing tests**

`test/core/utils/app_format_test.dart`: replace

```dart
  test('numericDate gives a zero-padded day, month and year', () {
    expect(AppFormat.numericDate(DateTime(2026, 9, 25, 15, 40)), '25/09/2026');
    expect(AppFormat.numericDate(DateTime(2026, 1, 5)), '05/01/2026');
  });
}
```

with

```dart
  test('numericDate gives a zero-padded day, month and year', () {
    expect(AppFormat.numericDate(DateTime(2026, 9, 25, 15, 40)), '25/09/2026');
    expect(AppFormat.numericDate(DateTime(2026, 1, 5)), '05/01/2026');
  });

  test('fileMonth names the month in Arabic with a Latin year', () {
    expect(AppFormat.fileMonth(DateTime(2026, 9, 25, 15, 40)), 'سبتمبر_2026');
    expect(AppFormat.fileMonth(DateTime(2027, 1, 1)), 'يناير_2027');
  });

  test('fileDate joins a zero-padded day, month and year with hyphens', () {
    expect(AppFormat.fileDate(DateTime(2026, 9, 5, 23, 59)), '05-09-2026');
    expect(AppFormat.fileDate(DateTime(2026, 12, 31)), '31-12-2026');
  });
}
```

- [ ] **Step 3: Run them to see them fail**

Run: `flutter test test/core/utils/app_format_test.dart`
Expected: the file fails to load with `Error: Member not found: 'AppFormat.fileMonth'.` at its two uses and
`Error: Member not found: 'AppFormat.fileDate'.` at its two, then `Some tests failed.`

- [ ] **Step 4: The two formats** — `lib/core/utils/app_format.dart`

Replace

```dart
  static const _numericDatePattern = 'dd/MM/yyyy';
```

with

```dart
  static const _numericDatePattern = 'dd/MM/yyyy';
  static const _fileMonthPattern = 'MMMM_y';
  static const _fileDatePattern = 'dd-MM-yyyy';
```

and replace

```dart
  static String numericDate(DateTime value) =>
      DateFormat(_numericDatePattern, 'en').format(value);
```

with

```dart
  static String numericDate(DateTime value) =>
      DateFormat(_numericDatePattern, 'en').format(value);

  static String fileMonth(DateTime value) =>
      DateFormat(_fileMonthPattern, 'ar').format(value);

  static String fileDate(DateTime value) =>
      DateFormat(_fileDatePattern, 'en').format(value);
```

- [ ] **Step 5: Run the tests to see them pass**

Run: `flutter test test/core/utils/app_format_test.dart`
Expected: `+21: All tests passed!` (19 before, and the 2 new).

- [ ] **Step 6: Verify**

Run: `flutter analyze`
Expected: `No issues found!`

Run: `flutter test`
Expected: `+1044: All tests passed!` (1042 before this task, and its 2).

- [ ] **Step 7: Format and commit**

```bash
dart format lib/core/utils/app_format.dart test/core/utils/app_format_test.dart
git add pubspec.yaml pubspec.lock lib/core/utils/app_format.dart test/core/utils/app_format_test.dart
git commit -m "Add excel_plus, share_plus and the file-name formats" -m "excel_plus 2.27.1 writes the spreadsheets and share_plus 13.3.1 hands them to Android's share sheet; the lock only gains their eight packages. AppFormat.fileMonth («سبتمبر_2026») and fileDate («05-09-2026») name the files: Arabic month names, Latin digits, and no «/», which a file name cannot hold." -m "Refs #22" -m "Co-Authored-By: Claude Opus 5.5 (1M context) <noreply@anthropic.com>"
```

---

### Task 2: `runningLow` and `getStatements()`

**Files:**
- Modify: `lib/features/products/model/product.dart`, `lib/features/home/view_model/home_cubit.dart`,
  `lib/features/debts/data/debts_local_data_source.dart`, `lib/features/debts/data/debts_repository.dart`
- Test: `test/features/products/model/product_test.dart`,
  `test/features/debts/data/debts_local_data_source_test.dart`, `test/features/debts/data/debts_repository_test.dart`
  (extend)

No strings change in Task 2, and the ARB files are not touched.

**Interfaces:**
- Consumes: `Product.isRunningLow` and `isNegative`; `HomeCubit._runningLow` as it is; `DebtsLocalDataSource`'s
  private `_ledger()`, `_fold(rows)` and `_byDebtThenName`; `guard`; `sampleProduct` (`test/support/products.dart`),
  `sampleStatement` (`test/support/debts.dart`) and `sampleCustomer` (`test/support/sales.dart`); the data source
  test's local `addAhmed`, `addCustomer`, `addSale` and `pay`; the repository test's `_MockSource`, `_sqlite` and
  `_failed<T, F extends Failure>()`.
- Produces:
  - Top-level `List<Product> runningLow(List<Product> products)` in `lib/features/products/model/product.dart`,
    after the `Product` class. Task 6's `ExportCubit` lists the shortages with it.
  - `Future<List<Statement>> getStatements()` on `DebtsLocalDataSource`, between `watchDebtors()` and
    `watchStatement()`: every customer, debt first, then name, then id.
  - `Future<Either<Failure, List<Statement>>> getStatements()` on `DebtsRepository`, through `guard`. Task 6's
    `ExportCubit` reads the customers file with it.

How it behaves (spec "Data outside export"):
- **`runningLow`** is `HomeCubit._runningLow`'s body, verbatim: the negative products first, then the rest, each
  group in input order; `isRunningLow` drops the healthy and the stopped. Nothing may import home, and export needs
  the same list, so the order moves beside `isRunningLow`, top-level after the class as `_byDebtThenName` sits after
  `_Ledger`. `HomeCubit` calls it and still imports `product.dart` for `Product`.
- **Home is unchanged.** `home_cubit_test.dart`'s 'low stock puts the negative first, then the rest in the stream
  order', 'low stock keeps the stream order within both groups past 32 products' and 'a sale, a stop and the last
  debtor paying off update home live', `home_view_test.dart`, `low_stock_card_test.dart` and the router's home
  tests pass untouched.
- **`getStatements`** is one read of the ledger 06 and 07 fold. `_ledger()` left-joins only آجل sales to every
  customer, so a كاش-only customer and a paid-off one each fold to a `Statement` with no open invoice and 0
  remaining (debts D3). `_byDebtThenName` orders by debt descending, then `String.compareTo` on the name (so «سامي»
  before «كريم»), then id. It is a `Future`, not a stream: the export reads once.
- The repository guards it as it guards `addCollection`: a thrown `SqliteException` is a `Left(DatabaseFailure)`.

- [ ] **Step 1: Write the failing tests**

`test/features/products/model/product_test.dart`: replace

```dart
import 'package:flutter_test/flutter_test.dart';

import '../../../support/products.dart';
```

with

```dart
import 'package:flutter_test/flutter_test.dart';
import 'package:oil/features/products/model/product.dart';

import '../../../support/products.dart';
```

and append the `runningLow` test after the `isRunningLow` group. Replace

```dart
        ).isRunningLow,
        isFalse,
      );
    });
  });
}
```

with

```dart
        ).isRunningLow,
        isFalse,
      );
    });
  });

  test(
    'runningLow puts the negative first, then the rest, each in input order',
    () {
      final low = sampleProduct(id: 1, sealedQty: 2, looseMl: 0);
      final healthy = sampleProduct(id: 2);
      final negative = sampleProduct(id: 3, sealedQty: 0, looseMl: -1000);
      final atThreshold = sampleProduct(id: 4, sealedQty: 3, looseMl: 0);
      final stopped = sampleProduct(
        id: 5,
        sealedQty: -1,
        stoppedAt: DateTime(2026, 9, 20),
      );
      final belowZero = sampleProduct(id: 6, sealedQty: -2, looseMl: 0);

      expect(
        runningLow([low, healthy, negative, atThreshold, stopped, belowZero]),
        [negative, belowZero, low, atThreshold],
      );
      expect(runningLow([healthy, stopped]), isEmpty);
    },
  );
}
```

`test/features/debts/data/debts_local_data_source_test.dart`: add the `getStatements` test before the same-name
debtors test. Replace

```dart
  test('debtors who owe the same under the same name list by id', () async {
```

with

```dart
  test(
    'statements list every customer, debtors first by debt, then by name',
    () async {
      await addAhmed();
      final mahmoud = await addCustomer('محمود');
      final mohamed = await addCustomer('محمد فتحي');
      final karim = await addCustomer('كريم');
      final sami = await addCustomer('سامي');
      await addSale(
        mohamed,
        DateTime(2026, 9, 14, 9),
        pounds: 300,
        plate: 'ن ص ق 7310',
      );
      await addSale(
        mahmoud,
        DateTime(2026, 8, 31, 9),
        pounds: 300,
        plate: 'م ص ر 55',
      );
      await addSale(karim, DateTime(2026, 9, 17, 9), isDebt: false);
      final paidOff = await addSale(sami, DateTime(2026, 9, 18, 9));
      await pay(sami, DateTime(2026, 9, 18, 9), {paidOff: 500}, atSale: true);

      final statements = await source.getStatements();

      expect(
        [
          for (final statement in statements)
            (
              statement.customer.name,
              statement.remaining,
              statement.open.length,
            ),
        ],
        [
          ('أحمد سعيد', const Money.pounds(1300), 2),
          ('محمد فتحي', const Money.pounds(300), 1),
          ('محمود', const Money.pounds(300), 1),
          ('سامي', Money.zero, 0),
          ('كريم', Money.zero, 0),
        ],
      );
      expect(statements.first, sampleStatement());
      expect(
        statements.last,
        sampleStatement(
          customer: sampleCustomer(id: karim, name: 'كريم'),
          open: const [],
          payments: const [],
        ),
      );
    },
  );

  test('debtors who owe the same under the same name list by id', () async {
```

The file already imports `Money`, `sampleStatement` (`../../../support/debts.dart`) and `sampleCustomer`
(`../../../support/sales.dart`).

`test/features/debts/data/debts_repository_test.dart`: replace

```dart
  test('addCollection returns the closed ids or a failure', () async {
```

with

```dart
  test('getStatements returns every statement or a failure', () async {
    final statements = [sampleStatement()];
    when(() => source.getStatements()).thenAnswer((_) async => statements);

    expect(
      await repository.getStatements(),
      Right<Failure, List<Statement>>(statements),
    );

    when(() => source.getStatements()).thenThrow(_sqlite);

    expect(
      await repository.getStatements(),
      _failed<List<Statement>, DatabaseFailure>(),
    );
  });

  test('addCollection returns the closed ids or a failure', () async {
```

- [ ] **Step 2: Run them to see them fail**

Run: `flutter test test/features/products/model/product_test.dart test/features/debts/data`
Expected: the three files fail to load: `Error: Method not found: 'runningLow'.` at its two calls,
`Error: The method 'getStatements' isn't defined for the type 'DebtsLocalDataSource'.`, and in the repository test
`Error: The method 'getStatements' isn't defined for the type '_MockSource'.` and `… for the type
'DebtsRepository'.` at two calls each; then `Some tests failed.`

- [ ] **Step 3: Move `runningLow`**

`lib/features/products/model/product.dart`: replace

```dart
    minSealed,
    stoppedAt,
  ];
}
```

with

```dart
    minSealed,
    stoppedAt,
  ];
}

List<Product> runningLow(List<Product> products) => [
  for (final product in products)
    if (product.isRunningLow && product.isNegative) product,
  for (final product in products)
    if (product.isRunningLow && !product.isNegative) product,
];
```

`lib/features/home/view_model/home_cubit.dart`: replace

```dart
        _lowStock = _runningLow(products);
```

with

```dart
        _lowStock = runningLow(products);
```

and delete

```dart
  List<Product> _runningLow(List<Product> products) => [
    for (final product in products)
      if (product.isRunningLow && product.isNegative) product,
    for (final product in products)
      if (product.isRunningLow && !product.isNegative) product,
  ];

```

so `_emitLoaded()`'s closing brace and a blank line are followed by `DateTime _today() => _dateOf(now());`.

- [ ] **Step 4: `getStatements`**

`lib/features/debts/data/debts_local_data_source.dart`: replace

```dart
  Stream<Statement> watchStatement(int customerId) {
```

with

```dart
  Future<List<Statement>> getStatements() async =>
      _fold(await _ledger().get())..sort(_byDebtThenName);

  Stream<Statement> watchStatement(int customerId) {
```

`lib/features/debts/data/debts_repository.dart`: replace

```dart
  Stream<Either<Failure, Statement>> watchStatement(int customerId) =>
```

with

```dart
  Future<Either<Failure, List<Statement>>> getStatements() =>
      guard(local.getStatements);

  Stream<Either<Failure, Statement>> watchStatement(int customerId) =>
```

- [ ] **Step 5: Run the tests to see them pass**

Run: `flutter test test/features/products/model/product_test.dart test/features/debts/data`
Expected: `+30: All tests passed!` (6 product tests, 20 data source tests, 4 repository tests).

Run: `flutter test test/features/home test/features/products test/features/debts`
Expected: `+260: All tests passed!` (257 before, and the 3 new): home's low-stock order holds.

- [ ] **Step 6: Verify**

Run: `flutter analyze`
Expected: `No issues found!`

Run: `flutter test`
Expected: `+1047: All tests passed!`

- [ ] **Step 7: Format and commit**

```bash
dart format lib/features/products/model/product.dart lib/features/home/view_model/home_cubit.dart lib/features/debts/data test/features/products/model/product_test.dart test/features/debts/data
git add lib/features/products/model/product.dart lib/features/home/view_model/home_cubit.dart lib/features/debts/data test/features/products/model/product_test.dart test/features/debts/data
git commit -m "Move runningLow to products and add getStatements to debts" -m "Home's shortage order, negatives first and then the rest in stock order, becomes the top-level runningLow beside isRunningLow, so the export can list the same shortages without importing home. DebtsLocalDataSource.getStatements reads every customer's statement once through the ledger 06 and 07 fold, debt first, then name, then id, and DebtsRepository guards it." -m "Refs #22" -m "Co-Authored-By: Claude Opus 5.5 (1M context) <noreply@anthropic.com>"
```

---

### Task 3: The tonal icon colour

**Files:**
- Modify: `lib/core/widgets/custom_elevated_button.dart`
- Test: `test/core/widgets/custom_elevated_button_test.dart`, `test/app/theme/app_tone_test.dart` (extend)

No strings change in Task 3, and the ARB files are not touched. The gallery is not touched either: its Buttons
section already holds the compact tonal success «المخزون» sample with `AppIcons.spreadsheet`
(`lib/app/gallery/gallery_view.dart:161–168`), which now shows the green icon.

**Interfaces:**
- Consumes: `AppTone.colors` (`color`, `container`, `onContainer`); `contrastRatio` (`test/support/contrast.dart`);
  `testApp` and `testLocales`; the button test's `_surface()`, and its text-button test's local `colorOf` closure,
  which becomes the file's `_colorOf`.
- Produces: `static const iconSize = 18.0` on `CustomElevatedButton`, the size of its icon and its spinner. Task 9's
  `ExportCard` measures a button's least width with it. A tonal button with a tone draws its icon in the tone's
  `color` and its label in `onContainer`.

How it behaves (spec "Kit changes", D9):
- **The colour chain.** `ButtonStyleButton` takes an icon's colour from the widget's `iconColor`, then the theme's
  `iconColor`, then the widget's `foregroundColor`, then the theme's, then the defaults
  (`button_style_button.dart:396–402` in Flutter 3.44.6). `lightTheme`'s `filledButtonTheme` sets no colour, so
  today the tonal branch's `foregroundColor: colors.onContainer` paints the icon too; `iconColor: colors.color` now
  comes first. Success changes (a `green700` icon over a `grey950` label, as 09 draws it), and neutral (a `grey500`
  icon; no tonal neutral caller exists). Info, warning and danger already use one colour for both. Products'
  untoned «تفعيل» button has no tone, so `_style` returns `base` and nothing changes.
- **Disabled.** `FilledButton.styleFrom` builds `iconColor` with `ButtonStyleButton.defaultColor(iconColor, null)`,
  which maps `disabled` to null, so a disabled toned button falls through to the tonal default (`onSurface` at 38%),
  the same as an untoned one. The test compares the two instead of spelling the default.
- **`iconSize`** replaces the two bare `18`s: the `iconSize` style and the spinner's `dimension`. It sits first in the
  class, as `SettingsCubit.maxDefaultMinSealed` does.
- **A graphic on its container.** Every tone's `color` on its `container` clears 3:1, the graphic threshold
  theming.md holds controls to: success 4.47, neutral 4.50, warning 4.71, info 4.96, danger 5.14.
- Probed: with `iconSize` added and no `iconColor`, only the success test fails, `Expected` `green700`'s
  `Color(… red: 0.0824, green: 0.5020, blue: 0.2392 …)` against `Actual` `grey950`'s `Color(… red: 0.0667,
  green: 0.0941, blue: 0.1529 …)`; the danger, untoned and disabled tests already pass, which is what they pin.

- [ ] **Step 1: Write the failing tests**

`test/core/widgets/custom_elevated_button_test.dart`: lift the colour reader to the file. Replace

```dart
    .first;

void main() {
```

with

```dart
    .first;

Color? _colorOf(WidgetTester tester, Finder finder) => tester
    .widget<RichText>(
      find.descendant(of: finder, matching: find.byType(RichText)),
    )
    .text
    .style!
    .color;

void main() {
```

replace the success test

```dart
  testWidgets('a success tone recolours a tonal button', (tester) async {
    await tester.pumpWidget(
      testApp(
        CustomElevatedButton(
          variant: ButtonVariant.tonal,
          tone: AppTone.success,
          onPressed: () {},
          child: const Text('المخزون'),
        ),
      ),
    );

    expect(tester.widget<Material>(_surface()).color, AppColors.green050);
  });
```

with

```dart
  testWidgets('the icon and the spinner are iconSize square', (tester) async {
    await tester.pumpWidget(
      testApp(
        Column(
          children: [
            CustomElevatedButton(
              icon: AppIcons.add,
              onPressed: () {},
              child: const Text('منتج جديد'),
            ),
            CustomElevatedButton(
              isLoading: true,
              onPressed: () {},
              child: const Text('حفظ'),
            ),
          ],
        ),
      ),
    );

    const square = Size.square(CustomElevatedButton.iconSize);
    expect(CustomElevatedButton.iconSize, 18);
    expect(tester.getSize(find.byIcon(AppIcons.add)), square);
    expect(tester.getSize(find.byType(CircularProgressIndicator)), square);
  });

  testWidgets(
    'a success tone gives a tonal button a green icon over a dark label',
    (tester) async {
      await tester.pumpWidget(
        testApp(
          CustomElevatedButton(
            variant: ButtonVariant.tonal,
            tone: AppTone.success,
            icon: AppIcons.spreadsheet,
            onPressed: () {},
            child: const Text('المخزون'),
          ),
        ),
      );

      expect(tester.widget<Material>(_surface()).color, AppColors.green050);
      expect(
        _colorOf(tester, find.byIcon(AppIcons.spreadsheet)),
        AppColors.green700,
      );
      expect(_colorOf(tester, find.text('المخزون')), AppColors.grey950);
    },
  );

  testWidgets(
    'a danger tonal button and an untoned one draw icon and label alike',
    (tester) async {
      await tester.pumpWidget(
        testApp(
          Column(
            children: [
              CustomElevatedButton(
                variant: ButtonVariant.tonal,
                tone: AppTone.danger,
                icon: AppIcons.close,
                onPressed: () {},
                child: const Text('حذف'),
              ),
              CustomElevatedButton(
                variant: ButtonVariant.tonal,
                icon: AppIcons.add,
                onPressed: () {},
                child: const Text('إضافة'),
              ),
            ],
          ),
        ),
      );

      expect(_colorOf(tester, find.byIcon(AppIcons.close)), AppColors.red700);
      expect(_colorOf(tester, find.text('حذف')), AppColors.red700);
      expect(
        _colorOf(tester, find.byIcon(AppIcons.add)),
        _colorOf(tester, find.text('إضافة')),
      );
    },
  );

  testWidgets(
    'a disabled success tonal button keeps the theme\'s disabled colours',
    (tester) async {
      await tester.pumpWidget(
        testApp(
          const Column(
            children: [
              CustomElevatedButton(
                variant: ButtonVariant.tonal,
                tone: AppTone.success,
                icon: AppIcons.spreadsheet,
                onPressed: null,
                child: Text('المخزون'),
              ),
              CustomElevatedButton(
                variant: ButtonVariant.tonal,
                icon: AppIcons.add,
                onPressed: null,
                child: Text('النواقص'),
              ),
            ],
          ),
        ),
      );

      final icon = _colorOf(tester, find.byIcon(AppIcons.spreadsheet));
      expect(icon, isNot(AppColors.green700));
      expect(icon, _colorOf(tester, find.byIcon(AppIcons.add)));
      expect(
        _colorOf(tester, find.text('المخزون')),
        _colorOf(tester, find.text('النواقص')),
      );
    },
  );
```

and in 'a tone recolours a text button and leaves ghost alone' replace

```dart
    Color? colorOf(Finder finder) => tester
        .widget<RichText>(
          find.descendant(of: finder, matching: find.byType(RichText)),
        )
        .text
        .style!
        .color;
    expect(colorOf(find.text('إلغاء')), AppColors.grey500);
    expect(colorOf(find.byIcon(AppIcons.close)), AppColors.grey500);
    expect(colorOf(find.text('إضافة صنف')), AppColors.blue700);
    expect(colorOf(find.text('حذف')), AppColors.grey950);
```

with

```dart
    expect(_colorOf(tester, find.text('إلغاء')), AppColors.grey500);
    expect(_colorOf(tester, find.byIcon(AppIcons.close)), AppColors.grey500);
    expect(_colorOf(tester, find.text('إضافة صنف')), AppColors.blue700);
    expect(_colorOf(tester, find.text('حذف')), AppColors.grey950);
```

`test/app/theme/app_tone_test.dart`: add the graphic check to each tone's group. Replace

```dart
      test('onSolid reads on its solid fill', () {
        expect(
          contrastRatio(colors.onSolid, colors.solid),
          greaterThanOrEqualTo(4.5),
        );
      });
```

with

```dart
      test('onSolid reads on its solid fill', () {
        expect(
          contrastRatio(colors.onSolid, colors.solid),
          greaterThanOrEqualTo(4.5),
        );
      });

      test('its colour shows as a graphic on its container', () {
        expect(
          contrastRatio(colors.color, colors.container),
          greaterThanOrEqualTo(3),
        );
      });
```

- [ ] **Step 2: Run them to see them fail**

Run: `flutter test test/core/widgets/custom_elevated_button_test.dart test/app/theme/app_tone_test.dart`
Expected: the button test fails to load with `Error: Member not found: 'iconSize'.` at its two uses; the tone test's
21 pass (its five new checks pin colours that already clear 3:1); `+21 -1: Some tests failed.`

- [ ] **Step 3: The icon colour and `iconSize`** — `lib/core/widgets/custom_elevated_button.dart`

Replace

```dart
class CustomElevatedButton extends StatelessWidget {
  final VoidCallback? onPressed;
```

with

```dart
class CustomElevatedButton extends StatelessWidget {
  static const iconSize = 18.0;

  final VoidCallback? onPressed;
```

replace

```dart
      iconSize: const WidgetStatePropertyAll(18),
```

with

```dart
      iconSize: const WidgetStatePropertyAll(iconSize),
```

replace

```dart
          backgroundColor: colors.container,
          foregroundColor: colors.onContainer,
        ),
```

with

```dart
          backgroundColor: colors.container,
          foregroundColor: colors.onContainer,
          iconColor: colors.color,
        ),
```

and replace

```dart
            dimension: 18,
```

with

```dart
            dimension: iconSize,
```

- [ ] **Step 4: Run the tests to see them pass**

Run: `flutter test test/core/widgets/custom_elevated_button_test.dart test/app/theme/app_tone_test.dart`
Expected: `+35: All tests passed!` (14 button tests, 21 tone tests).

Run: `flutter test test/app/gallery`
Expected: `+10: All tests passed!`: the gallery's green-icon sample renders at every size, scale and language.

- [ ] **Step 5: Verify**

Run: `flutter analyze`
Expected: `No issues found!`

Run: `flutter test`
Expected: `+1055: All tests passed!` (3 more button tests, 5 more tone tests).

- [ ] **Step 6: Format and commit**

```bash
dart format lib/core/widgets/custom_elevated_button.dart test/core/widgets/custom_elevated_button_test.dart test/app/theme/app_tone_test.dart
git add lib/core/widgets/custom_elevated_button.dart test/core/widgets/custom_elevated_button_test.dart test/app/theme/app_tone_test.dart
git commit -m "Draw a toned tonal button's icon in the tone's colour" -m "A tonal button with a tone now draws its icon in the tone's colour and its label in onContainer, as 09 draws a green icon over a dark label; info, warning and danger already used one colour for both, and a disabled button keeps the theme's disabled colours. CustomElevatedButton.iconSize names the 18 the icon and the spinner share. Every tone's colour on its container clears 3:1 for a graphic." -m "Refs #22" -m "Co-Authored-By: Claude Opus 5.5 (1M context) <noreply@anthropic.com>"
```

---

### Task 4: Export strings

**Files:**
- Modify: `lib/l10n/arb/app_ar.arb`, `lib/l10n/arb/app_en.arb` (then `flutter gen-l10n`; the generated `lib/l10n/gen/`
  is committed)
- Test: `test/features/export/export_strings_test.dart` (new)

No widget or file reads the new keys until Task 8 (the files) and Task 9 (the card).

**Interfaces:**
- Consumes: the ARB files as they are: `shopSaved` is the last entry of both, and no key starts with `export`.
- Produces:
  - 14 getters, in the spec's "Strings" order: `exportTitle`, `exportStock`, `exportShortages`, `exportProfits`,
    `exportDaily`, `exportProfitByInvoice`, `exportExpenses`, `exportSalesProfit`, `exportNet`, `exportTime`,
    `exportInvoice`, `exportSaleType`, `exportSealed`, `exportUnitPrice`. After this task `exportUnitPrice` is the
    last entry of both ARB files; no later task edits them.
  - `test/features/export/export_strings_test.dart` with three tests. Task 8 adds its `ExportKindText.label` test
    right after `final en = …` in `main`, and its two imports right before `app_localizations.dart`'s.

What the strings carry (spec "Strings", D4, D6):
- `exportStock` and `exportShortages` name a button, its file's stem and the file's one sheet; `exportProfits` a
  button and its stem, since the profit file's three sheets are `exportDaily`, `exportProfitByInvoice` and
  `exportExpenses`. Customers and sales reuse `homeCustomers` («العملاء») and `navSales` («المبيعات»), and every
  other header reuses a key the app already shows, so these 14 are the whole set.
- `exportExpenses` («المصروفات») is both the third sheet and «ملخص يومي»'s column; `expensesMetric` («مصروفات»)
  has no article, so it is not reused. `exportUnitPrice` («سعر الجركن/العبوة») exists because `wholePrice` («سعر
  الجركن») would mislabel a bottle.
- The files are always Arabic (`lookupAppLocalizations(const Locale('ar'))`), so the description of every key a file
  prints says "always Arabic in the file"; `exportTitle` is the card's alone.
- No key takes a placeholder or counts.

- [ ] **Step 1: Write the failing test** — `test/features/export/export_strings_test.dart`

```dart
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:oil/l10n/gen/app_localizations.dart';

void main() {
  final ar = lookupAppLocalizations(const Locale('ar'));
  final en = lookupAppLocalizations(const Locale('en'));

  test('the card, the files and their sheets read as 09 and 12 draw them', () {
    expect(ar.exportTitle, 'تصدير Excel');
    expect(ar.exportStock, 'المخزون');
    expect(ar.exportShortages, 'النواقص');
    expect(ar.exportProfits, 'الأرباح');
    expect(ar.exportDaily, 'ملخص يومي');
    expect(ar.exportProfitByInvoice, 'الأرباح بالفاتورة');
    expect(ar.exportExpenses, 'المصروفات');
  });

  test('the columns read as 12 draws them', () {
    expect(ar.exportSalesProfit, 'ربح المبيعات');
    expect(ar.exportNet, 'الصافي');
    expect(ar.exportTime, 'الوقت');
    expect(ar.exportInvoice, 'فاتورة');
    expect(ar.exportSaleType, 'النوع');
    expect(ar.exportSealed, 'المقفول');
    expect(ar.exportUnitPrice, 'سعر الجركن/العبوة');
  });

  test('every export string has English', () {
    expect(en.exportTitle, 'Export to Excel');
    expect(en.exportStock, 'Stock');
    expect(en.exportShortages, 'Shortages');
    expect(en.exportProfits, 'Profits');
    expect(en.exportDaily, 'Daily summary');
    expect(en.exportProfitByInvoice, 'Profit by invoice');
    expect(en.exportExpenses, 'Expenses');
    expect(en.exportSalesProfit, 'Sales profit');
    expect(en.exportNet, 'Net');
    expect(en.exportTime, 'Time');
    expect(en.exportInvoice, 'Invoice');
    expect(en.exportSaleType, 'Type');
    expect(en.exportSealed, 'Sealed');
    expect(en.exportUnitPrice, 'Jerrycan/bottle price');
  });
}
```

- [ ] **Step 2: Run it to see it fail**

Run: `flutter test test/features/export/export_strings_test.dart`
Expected: the file fails to load with `Error: The getter 'exportTitle' isn't defined for the type
'AppLocalizations'` and the same for the other 13 getters, at each of their 28 uses, then `Some tests failed.`

- [ ] **Step 3: Add the strings**

`lib/l10n/arb/app_ar.arb`: append the export keys after the last entry. Replace

```json
  "shopSaved": "اتحفظت بيانات المحل",
  "@shopSaved": { "description": "Snackbar after the shop details are saved" }
}
```

with

```json
  "shopSaved": "اتحفظت بيانات المحل",
  "@shopSaved": { "description": "Snackbar after the shop details are saved" },
  "exportTitle": "تصدير Excel",
  "@exportTitle": { "description": "Settings card title over the five buttons that share the shop's data as Excel files" },
  "exportStock": "المخزون",
  "@exportStock": { "description": "Export button for today's stock, and its file name and sheet name, always Arabic in the file" },
  "exportShortages": "النواقص",
  "@exportShortages": { "description": "Export button for the products running low, and its file name and sheet name, always Arabic in the file" },
  "exportProfits": "الأرباح",
  "@exportProfits": { "description": "Export button for this month's profit, and its file name, always Arabic in the file" },
  "exportDaily": "ملخص يومي",
  "@exportDaily": { "description": "Profit file sheet name: one row per day with its sales profit, expenses and net, always Arabic in the file" },
  "exportProfitByInvoice": "الأرباح بالفاتورة",
  "@exportProfitByInvoice": { "description": "Profit file sheet name: one row per sale with its cost and price, always Arabic in the file" },
  "exportExpenses": "المصروفات",
  "@exportExpenses": { "description": "Profit file sheet name and the daily summary's expenses column header, always Arabic in the file" },
  "exportSalesProfit": "ربح المبيعات",
  "@exportSalesProfit": { "description": "Daily summary column header: the day's sales price minus their cost, always Arabic in the file" },
  "exportNet": "الصافي",
  "@exportNet": { "description": "Daily summary column header: sales profit minus expenses, always Arabic in the file" },
  "exportTime": "الوقت",
  "@exportTime": { "description": "Sales file column header: the time of the sale, always Arabic in the file" },
  "exportInvoice": "فاتورة",
  "@exportInvoice": { "description": "Sales and profit files column header: the invoice number, always Arabic in the file" },
  "exportSaleType": "النوع",
  "@exportSaleType": { "description": "Sales file column header: cash or deferred, always Arabic in the file" },
  "exportSealed": "المقفول",
  "@exportSealed": { "description": "Stock and shortages files column header: sealed containers in stock, always Arabic in the file" },
  "exportUnitPrice": "سعر الجركن/العبوة",
  "@exportUnitPrice": { "description": "Stock and shortages files column header: the price of one jerrycan or bottle, always Arabic in the file" }
}
```

`lib/l10n/arb/app_en.arb`: replace

```json
  "shopSaved": "Shop details saved"
}
```

with

```json
  "shopSaved": "Shop details saved",
  "exportTitle": "Export to Excel",
  "exportStock": "Stock",
  "exportShortages": "Shortages",
  "exportProfits": "Profits",
  "exportDaily": "Daily summary",
  "exportProfitByInvoice": "Profit by invoice",
  "exportExpenses": "Expenses",
  "exportSalesProfit": "Sales profit",
  "exportNet": "Net",
  "exportTime": "Time",
  "exportInvoice": "Invoice",
  "exportSaleType": "Type",
  "exportSealed": "Sealed",
  "exportUnitPrice": "Jerrycan/bottle price"
}
```

Run: `grep -c '^  "export' lib/l10n/arb/app_ar.arb lib/l10n/arb/app_en.arb`
Expected: `lib/l10n/arb/app_ar.arb:14` and `lib/l10n/arb/app_en.arb:14`.

Run: `grep -c '^  "@export' lib/l10n/arb/app_ar.arb`
Expected: `14`: every key has its description.

Run: `flutter gen-l10n`
Expected: regenerates `lib/l10n/gen/app_localizations.dart`, `app_localizations_ar.dart` and
`app_localizations_en.dart` with the 14 getters; it prints only the usual note that `l10n.yaml` supplies the
options, and no warning.

Run: `git status --short`
Expected: `M` for the two ARB files and the three generated files, and `?? test/features/export/`.

- [ ] **Step 4: Run the test to see it pass**

Run: `flutter test test/features/export/export_strings_test.dart`
Expected: `+3: All tests passed!`

- [ ] **Step 5: Verify**

Run: `flutter analyze`
Expected: `No issues found!`

Run: `flutter test`
Expected: `+1058: All tests passed!`

- [ ] **Step 6: Format and commit**

```bash
dart format test/features/export/export_strings_test.dart
git add lib/l10n test/features/export/export_strings_test.dart
git commit -m "Add the export strings" -m "Fourteen keys in Arabic and English: 09's «تصدير Excel» card and its stock, shortages and profit buttons, and 12's sheet names and column headers. The files are always Arabic, so each header's description says so; customers, sales and the other columns reuse keys the app already shows." -m "Refs #22" -m "Co-Authored-By: Claude Opus 5.5 (1M context) <noreply@anthropic.com>"
```

---

### Task 5: Export models and the month reads

**Files:**
- Create: `lib/features/export/model/export_kind.dart`, `lib/features/export/model/export_sale.dart`,
  `lib/features/export/model/day_profit.dart`, `lib/features/export/model/export_data.dart`,
  `lib/features/export/data/export_local_data_source.dart`, `lib/features/export/data/export_repository.dart`,
  `test/support/export.dart`
- Test: `test/features/export/model/export_data_test.dart`,
  `test/features/export/data/export_local_data_source_test.dart`,
  `test/features/export/data/export_repository_test.dart` (new)

No strings change in Task 5, and the ARB files are not touched. Nothing registers the new classes yet: Task 6 adds
`initExport()`.

**Interfaces:**
- Consumes: `Product` (`isStopped`) (products); `Statement` (debts); `Expense` (`id`, `spentAt`, `amount`, `title`)
  and `LineUnit.times(Money price, int qty)` (sales); `Money`; `guard` (`lib/core/utils/guard.dart`); `Failure` and
  `DatabaseFailure`; `db.sales`, `db.customers`, `db.saleLines`, `db.paymentAllocations`, `db.payments`,
  `db.expenses` and their companions; `testDatabase()` (`test/support/dependencies.dart`);
  `ProductsLocalDataSource.add` and `sampleDraft` (`test/support/products.dart`); `sampleExpense`
  (`test/support/sales.dart`).
- Produces:
  - `enum ExportKind { stock, shortages, customers, sales, profits }`, 09's order.
  - `class ExportSale extends Equatable` with `final int id;`, `final DateTime createdAt;`,
    `final String customerName;`, `final bool isDebt;`, `final Money total;`, `final Money paid;`,
    `final Money cost;`, `const ExportSale({required this.id, required this.createdAt, required this.customerName,
    required this.isDebt, required this.total, required this.paid, required this.cost})`, all seven in `props`;
    `Money get remaining`, `Money get collected`, `Money get profit`.
  - `class DayProfit extends Equatable` with `final DateTime day;`, `final Money salesProfit;`,
    `final Money expenses;`, `const DayProfit({required this.day, required this.salesProfit, required
    this.expenses})`, all three in `props`; `Money get net`.
  - `sealed class ExportData extends Equatable` (`const ExportData()`, `ExportKind get kind`) and five
    `final class` variants, every field in `props`: `StockExport({required this.day, required this.products})` and
    `ShortagesExport({required this.day, required this.products})` (`DateTime day`, `List<Product> products`),
    `CustomersExport({required this.day, required this.customers})` (`List<Statement> customers`),
    `SalesExport({required this.month, required this.sales})` (`DateTime month`, `List<ExportSale> sales`) and
    `ProfitsExport({required this.month, required this.sales, required this.expenses})` (`List<Expense> expenses`)
    with `List<DayProfit> get days`, `Money get salesProfit`, `Money get expenseTotal` and `Money get net`.
  - `class ExportLocalDataSource` with `final AppDatabase db;`, `const ExportLocalDataSource({required this.db})`,
    `Future<List<ExportSale>> getSales(DateTime month)` and `Future<List<Expense>> getExpenses(DateTime month)`.
  - `class ExportRepository` with `final ExportLocalDataSource local;`,
    `const ExportRepository({required this.local})`, `Future<Either<Failure, SalesExport>> getSales(DateTime month)`
    and `Future<Either<Failure, ProfitsExport>> getProfits(DateTime month)`.
  - In `test/support/export.dart`: `ExportSale sampleExportSale({int id = 1, DateTime? createdAt, String
    customerName = 'محمد', bool isDebt = false, Money total = const Money.pounds(400), Money paid = Money.zero, Money
    cost = const Money.pounds(300)})`, `createdAt` defaulting to `DateTime(2026, 9, 25, 10)` (a كاش sale, profit
    100), and `class MockExportRepository extends Mock implements ExportRepository {}`. Task 6 adds `FakeExportCubit`,
    Task 7 `decodeXlsx` and Task 9 `mockShare` to this file.

How it behaves (spec D4, D5, D6, "Export data"):
- `ExportSale.paid` is Σ the sale's allocations. A كاش sale writes no payment rows, so its `paid` is 0 and its
  `remaining` 0, as `SaleSummary` and `Invoice` read it; `collected` (total − remaining) is what «المدفوع» shows: the
  whole total for كاش, the collections so far for آجل (Review Focus 3). `profit` is total − cost and never reads
  `paid` (D4).
- `ProfitsExport.days` is the spec's fold: each sale and expense lands on its local calendar day, so a sale at
  23:59:59 stays on its own day; the days are the union of sale days and expense days, newest first; a day with
  only expenses has a 0 `salesProfit` and a negative `net`. `salesProfit`, `expenseTotal` and `net` sum the whole
  month, and an empty month has no days and 0 · 0 · 0 (Review Focus 1). Task 8 lays these values out and adds no sum
  of its own.
- The variants hold whatever `day` or `month` the caller passes; Task 6 passes today's midnight and the first of the
  month at midnight.
- `getSales(month)` runs both reads inside one `db.transaction`, so they read one snapshot, as
  `DebtsLocalDataSource.addCollection` does. The first is sales' `watchDay` query over the month, without the line
  count: each sale joined to its customer with `_paid()`'s Σ allocations, newest first by `created_at`, then `id`.
  The second reads the month's lines through an `innerJoin` on sales that adds no columns (`useColumns: false`) and
  folds them into a cost per sale id with
  `LineUnit.values.byName(line.unit).times(Money(line.costSnapshot), line.qty)`. A litre line keeps millilitres in
  `qty` and a per-litre snapshot, so 3 L at 205.00 costs 615.00 (Review Focus 2). Every `ExportSale` comes from the
  first read; a sale with no lines, which only a test writes, costs `Money.zero`.
- `_inMonth` and `_paid()` are private copies of sales' (spec "Export data"): the window runs from the first of the
  month at midnight to the first of the next, and `DateTime(2026, 12 + 1)` normalises to January 2027.
- `getExpenses(month)` lists the month's expenses newest first, by `spent_at`, then `id`: the reverse of
  `watchExpenses`, as 12 lists «المصروفات». A null title stays null; Task 8 words it «مصروف».
- The repository guards each method once. `getProfits` awaits `getSales`, then `getExpenses`, inside one `guard`, so
  either one throwing is a `Left`. Products and balances already have owners (`ProductsRepository.getAll()`,
  `DebtsRepository.getStatements()`), so this repository owns only the month reads (D6).

How the tests work:
- The data source test runs over `testDatabase()`, as the debts data source test does. `setUp` adds one product
  through `ProductsLocalDataSource.add(sampleDraft())`, since `sale_lines.product_id` is a foreign key and the
  database turns `foreign_keys` on. The helpers insert rows directly, so each test sets exact times, totals,
  snapshots and allocations; the window tests write sales without lines.
- The list tests compare whole `ExportSale`s and `Expense`s, so one assertion pins the order, the customer, `paid`
  and `cost` together.
- `export_data_test` builds every `ProfitsExport` through `_profits`, for September 2026, from `sampleExportSale`
  (400 at a cost of 300) and `sampleExpense` (50). The month test mixes a piaster total, 1090.50 at a cost of 820,
  so its day's profit is 270.50.
- The repository test mocks the data source as `sales_repository_test.dart` does; mocktail's `thenThrow` throws
  synchronously inside `guard`'s `try`.

- [ ] **Step 1: Write the fixtures** — `test/support/export.dart`

```dart
import 'package:mocktail/mocktail.dart';
import 'package:oil/core/utils/money.dart';
import 'package:oil/features/export/data/export_repository.dart';
import 'package:oil/features/export/model/export_sale.dart';

ExportSale sampleExportSale({
  int id = 1,
  DateTime? createdAt,
  String customerName = 'محمد',
  bool isDebt = false,
  Money total = const Money.pounds(400),
  Money paid = Money.zero,
  Money cost = const Money.pounds(300),
}) => ExportSale(
  id: id,
  createdAt: createdAt ?? DateTime(2026, 9, 25, 10),
  customerName: customerName,
  isDebt: isDebt,
  total: total,
  paid: paid,
  cost: cost,
);

class MockExportRepository extends Mock implements ExportRepository {}
```

- [ ] **Step 2: Write the failing tests**

`test/features/export/model/export_data_test.dart`:

```dart
import 'package:flutter_test/flutter_test.dart';
import 'package:oil/core/utils/money.dart';
import 'package:oil/features/export/model/day_profit.dart';
import 'package:oil/features/export/model/export_data.dart';
import 'package:oil/features/export/model/export_kind.dart';
import 'package:oil/features/export/model/export_sale.dart';
import 'package:oil/features/sales/model/expense.dart';

import '../../../support/export.dart';
import '../../../support/sales.dart';

final _september = DateTime(2026, 9);

ProfitsExport _profits({
  List<ExportSale> sales = const [],
  List<Expense> expenses = const [],
}) => ProfitsExport(month: _september, sales: sales, expenses: expenses);

void main() {
  group('ExportSale', () {
    test('a cash sale writes no payment and reads fully collected', () {
      final sale = sampleExportSale();

      expect(
        (sale.paid, sale.remaining, sale.collected),
        (Money.zero, Money.zero, const Money.pounds(400)),
      );
    });

    test('a part-paid debt sale owes the rest of its total', () {
      final sale = sampleExportSale(
        isDebt: true,
        total: const Money.pounds(1000),
        paid: const Money.pounds(400),
      );

      expect(
        (sale.remaining, sale.collected),
        (const Money.pounds(600), const Money.pounds(400)),
      );
    });

    test('a paid-off debt sale owes nothing', () {
      final sale = sampleExportSale(
        isDebt: true,
        total: const Money.pounds(1000),
        paid: const Money.pounds(1000),
      );

      expect(
        (sale.remaining, sale.collected),
        (Money.zero, const Money.pounds(1000)),
      );
    });

    test('profit is the total less the cost, negative below cost', () {
      expect(sampleExportSale().profit, const Money.pounds(100));
      expect(
        sampleExportSale(
          total: const Money.pounds(700),
          cost: const Money.pounds(820),
        ).profit,
        const Money.pounds(-120),
      );
    });
  });

  group('ProfitsExport', () {
    test(
      'a day counts every sale on it in full, cash or debt, paid or not',
      () {
        final profits = _profits(
          sales: [
            sampleExportSale(id: 1, createdAt: DateTime(2026, 9, 25, 9)),
            sampleExportSale(
              id: 2,
              createdAt: DateTime(2026, 9, 25, 18),
              isDebt: true,
              total: const Money.pounds(1000),
              cost: const Money.pounds(820),
            ),
          ],
        );

        expect(profits.days, [
          DayProfit(
            day: DateTime(2026, 9, 25),
            salesProfit: const Money.pounds(280),
            expenses: Money.zero,
          ),
        ]);
      },
    );

    test('a sale at 23:59:59 counts on its own day', () {
      final profits = _profits(
        sales: [
          sampleExportSale(id: 1, createdAt: DateTime(2026, 9, 24, 23, 59, 59)),
          sampleExportSale(
            id: 2,
            createdAt: DateTime(2026, 9, 25),
            total: const Money.pounds(500),
          ),
        ],
      );

      expect(profits.days, [
        DayProfit(
          day: DateTime(2026, 9, 25),
          salesProfit: const Money.pounds(200),
          expenses: Money.zero,
        ),
        DayProfit(
          day: DateTime(2026, 9, 24),
          salesProfit: const Money.pounds(100),
          expenses: Money.zero,
        ),
      ]);
    });

    test('a day with only expenses nets below zero', () {
      final profits = _profits(
        expenses: [
          sampleExpense(id: 1, spentAt: DateTime(2026, 9, 26, 9)),
          sampleExpense(
            id: 2,
            spentAt: DateTime(2026, 9, 26, 18),
            amount: const Money.pounds(200),
          ),
        ],
      );

      final day = profits.days.single;
      expect(
        day,
        DayProfit(
          day: DateTime(2026, 9, 26),
          salesProfit: Money.zero,
          expenses: const Money.pounds(250),
        ),
      );
      expect(day.net, const Money.pounds(-250));
    });

    test('a sale below its cost takes its day below zero', () {
      final profits = _profits(
        sales: [
          sampleExportSale(
            total: const Money.pounds(700),
            cost: const Money.pounds(820),
          ),
        ],
      );

      expect(profits.days.single.salesProfit, const Money.pounds(-120));
      expect(profits.days.single.net, const Money.pounds(-120));
    });

    test('days run newest first over every day with a sale or an expense', () {
      final profits = _profits(
        sales: [
          sampleExportSale(id: 2, createdAt: DateTime(2026, 9, 25, 15, 40)),
          sampleExportSale(
            id: 1,
            createdAt: DateTime(2026, 9, 3, 10),
            total: const Money(109050),
            cost: const Money.pounds(820),
          ),
        ],
        expenses: [
          sampleExpense(id: 2, spentAt: DateTime(2026, 9, 25, 11, 20)),
          sampleExpense(
            id: 1,
            spentAt: DateTime(2026, 9, 10, 9),
            amount: const Money.pounds(200),
          ),
        ],
      );

      expect(profits.days, [
        DayProfit(
          day: DateTime(2026, 9, 25),
          salesProfit: const Money.pounds(100),
          expenses: const Money.pounds(50),
        ),
        DayProfit(
          day: DateTime(2026, 9, 10),
          salesProfit: Money.zero,
          expenses: const Money.pounds(200),
        ),
        DayProfit(
          day: DateTime(2026, 9, 3),
          salesProfit: const Money(27050),
          expenses: Money.zero,
        ),
      ]);
      expect(
        [for (final day in profits.days) day.net],
        [const Money.pounds(50), const Money.pounds(-200), const Money(27050)],
      );
      expect(
        (profits.salesProfit, profits.expenseTotal, profits.net),
        (const Money(37050), const Money.pounds(250), const Money(12050)),
      );
    });

    test('an empty month has no days and sums to 0 · 0 · 0', () {
      final profits = _profits();

      expect(profits.days, isEmpty);
      expect(
        (profits.salesProfit, profits.expenseTotal, profits.net),
        (Money.zero, Money.zero, Money.zero),
      );
    });
  });

  test('each export names its kind, in 09\'s order', () {
    final day = DateTime(2026, 9, 25);

    expect([
      StockExport(day: day, products: const []).kind,
      ShortagesExport(day: day, products: const []).kind,
      CustomersExport(day: day, customers: const []).kind,
      SalesExport(month: _september, sales: const []).kind,
      _profits().kind,
    ], ExportKind.values);
  });
}
```

`test/features/export/data/export_local_data_source_test.dart`:

```dart
import 'package:drift/drift.dart' show Value;
import 'package:flutter_test/flutter_test.dart';
import 'package:oil/core/database/app_database.dart';
import 'package:oil/core/utils/money.dart';
import 'package:oil/features/export/data/export_local_data_source.dart';
import 'package:oil/features/export/model/export_sale.dart';
import 'package:oil/features/products/data/products_local_data_source.dart';
import 'package:oil/features/sales/model/expense.dart';
import 'package:oil/features/sales/model/line_unit.dart';

import '../../../support/dependencies.dart';
import '../../../support/products.dart';

final _september = DateTime(2026, 9);

void main() {
  late AppDatabase db;
  late ExportLocalDataSource source;
  late int productId;

  setUp(() async {
    db = testDatabase();
    source = ExportLocalDataSource(db: db);
    productId = await ProductsLocalDataSource(db: db).add(sampleDraft());
  });
  tearDown(() => db.close());

  Future<int> addCustomer(String name) {
    return db.into(db.customers).insert(CustomersCompanion.insert(name: name));
  }

  Future<int> addSale(
    int customerId,
    DateTime createdAt, {
    Money total = const Money.pounds(950),
    bool isDebt = false,
  }) {
    return db
        .into(db.sales)
        .insert(
          SalesCompanion.insert(
            customerId: customerId,
            createdAt: createdAt,
            total: total.piasters,
            isDebt: isDebt,
            plate: Value(isDebt ? 'ق ط ر 1234' : null),
          ),
        );
  }

  Future<void> addLine(
    int saleId, {
    LineUnit unit = LineUnit.whole,
    int qty = 1,
    Money cost = const Money.pounds(820),
  }) {
    return db
        .into(db.saleLines)
        .insert(
          SaleLinesCompanion.insert(
            saleId: saleId,
            productId: productId,
            unit: unit.name,
            qty: qty,
            listPrice: 95000,
            unitPrice: 95000,
            costSnapshot: cost.piasters,
          ),
        );
  }

  Future<void> allocate(int customerId, int saleId, Money amount) async {
    final paymentId = await db
        .into(db.payments)
        .insert(
          PaymentsCompanion.insert(
            customerId: customerId,
            amount: amount.piasters,
            createdAt: DateTime(2026, 10, 9),
            source: 'collection',
          ),
        );
    await db
        .into(db.paymentAllocations)
        .insert(
          PaymentAllocationsCompanion.insert(
            paymentId: paymentId,
            saleId: saleId,
            amount: amount.piasters,
          ),
        );
  }

  Future<int> spend(
    DateTime spentAt, {
    Money amount = const Money.pounds(50),
    String? title,
  }) {
    return db
        .into(db.expenses)
        .insert(
          ExpensesCompanion.insert(
            spentAt: spentAt,
            amount: amount.piasters,
            title: Value(title),
          ),
        );
  }

  Future<List<int>> salesIn(DateTime month) async => [
    for (final sale in await source.getSales(month)) sale.id,
  ];

  Future<List<int>> expensesIn(DateTime month) async => [
    for (final expense in await source.getExpenses(month)) expense.id,
  ];

  test(
    'a month runs from its first midnight to the second before the next',
    () async {
      final customer = await addCustomer('محمود حسن');
      final eve = await addSale(customer, DateTime(2026, 8, 31, 23, 59, 59));
      final first = await addSale(customer, DateTime(2026, 9));
      final last = await addSale(customer, DateTime(2026, 9, 30, 23, 59, 59));
      final next = await addSale(customer, DateTime(2026, 10));
      final spentEve = await spend(DateTime(2026, 8, 31, 23, 59, 59));
      final spentFirst = await spend(DateTime(2026, 9));
      final spentLast = await spend(DateTime(2026, 9, 30, 23, 59, 59));
      final spentNext = await spend(DateTime(2026, 10));

      expect(await salesIn(DateTime(2026, 8)), [eve]);
      expect(await salesIn(_september), [last, first]);
      expect(await salesIn(DateTime(2026, 10)), [next]);
      expect(await expensesIn(DateTime(2026, 8)), [spentEve]);
      expect(await expensesIn(_september), [spentLast, spentFirst]);
      expect(await expensesIn(DateTime(2026, 10)), [spentNext]);
    },
  );

  test('December runs to the first of January', () async {
    final customer = await addCustomer('محمود حسن');
    final december = await addSale(
      customer,
      DateTime(2026, 12, 31, 23, 59, 59),
    );
    final january = await addSale(customer, DateTime(2027));
    final spentDecember = await spend(DateTime(2026, 12, 31, 23, 59, 59));
    final spentJanuary = await spend(DateTime(2027));

    expect(await salesIn(DateTime(2026, 12)), [december]);
    expect(await salesIn(DateTime(2027)), [january]);
    expect(await expensesIn(DateTime(2026, 12)), [spentDecember]);
    expect(await expensesIn(DateTime(2027)), [spentJanuary]);
  });

  test(
    'a litre line costs its litres, a container line its containers',
    () async {
      final customer = await addCustomer('محمود حسن');
      final litres = await addSale(customer, DateTime(2026, 9, 25, 10));
      await addLine(
        litres,
        unit: LineUnit.liter,
        qty: 3000,
        cost: const Money.pounds(205),
      );
      final jerrycans = await addSale(customer, DateTime(2026, 9, 25, 9));
      await addLine(jerrycans, qty: 2, cost: const Money(82050));

      final costs = {
        for (final sale in await source.getSales(_september))
          sale.id: sale.cost,
      };

      expect(costs, {
        litres: const Money.pounds(615),
        jerrycans: const Money.pounds(1641),
      });
    },
  );

  test(
    'sales list newest first, equal times by id, with customer, paid and cost',
    () async {
      final mahmoud = await addCustomer('محمود حسن');
      final karim = await addCustomer('كريم');
      final morning = await addSale(karim, DateTime(2026, 9, 8, 9));
      await addLine(morning);
      final partial = await addSale(
        mahmoud,
        DateTime(2026, 9, 8, 15, 40),
        total: const Money.pounds(3090),
        isDebt: true,
      );
      await addLine(partial, qty: 2);
      await addLine(
        partial,
        unit: LineUnit.liter,
        qty: 3000,
        cost: const Money.pounds(205),
      );
      final sameSecond = await addSale(karim, DateTime(2026, 9, 8, 15, 40));
      final unpaid = await addSale(
        mahmoud,
        DateTime(2026, 9, 2, 12),
        total: const Money.pounds(500),
        isDebt: true,
      );
      await allocate(mahmoud, partial, const Money.pounds(600));
      await allocate(mahmoud, partial, const Money.pounds(400));

      expect(await source.getSales(_september), [
        ExportSale(
          id: sameSecond,
          createdAt: DateTime(2026, 9, 8, 15, 40),
          customerName: 'كريم',
          isDebt: false,
          total: const Money.pounds(950),
          paid: Money.zero,
          cost: Money.zero,
        ),
        ExportSale(
          id: partial,
          createdAt: DateTime(2026, 9, 8, 15, 40),
          customerName: 'محمود حسن',
          isDebt: true,
          total: const Money.pounds(3090),
          paid: const Money.pounds(1000),
          cost: const Money.pounds(2255),
        ),
        ExportSale(
          id: morning,
          createdAt: DateTime(2026, 9, 8, 9),
          customerName: 'كريم',
          isDebt: false,
          total: const Money.pounds(950),
          paid: Money.zero,
          cost: const Money.pounds(820),
        ),
        ExportSale(
          id: unpaid,
          createdAt: DateTime(2026, 9, 2, 12),
          customerName: 'محمود حسن',
          isDebt: true,
          total: const Money.pounds(500),
          paid: Money.zero,
          cost: Money.zero,
        ),
      ]);
    },
  );

  test(
    'expenses list newest first, equal times by id, a missing title kept null',
    () async {
      final tea = await spend(DateTime(2026, 9), title: 'شاي');
      final power = await spend(
        DateTime(2026, 9, 25, 11, 20),
        amount: const Money(20050),
        title: 'كهربا',
      );
      final untitled = await spend(DateTime(2026, 9, 25, 11, 20));

      expect(await source.getExpenses(_september), [
        Expense(
          id: untitled,
          spentAt: DateTime(2026, 9, 25, 11, 20),
          amount: const Money.pounds(50),
        ),
        Expense(
          id: power,
          spentAt: DateTime(2026, 9, 25, 11, 20),
          amount: const Money(20050),
          title: 'كهربا',
        ),
        Expense(
          id: tea,
          spentAt: DateTime(2026, 9),
          amount: const Money.pounds(50),
          title: 'شاي',
        ),
      ]);
    },
  );

  test('an empty month reads no sales and no expenses', () async {
    expect(await source.getSales(_september), isEmpty);
    expect(await source.getExpenses(_september), isEmpty);
  });
}
```

`test/features/export/data/export_repository_test.dart`:

```dart
import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:oil/core/error/failures.dart';
import 'package:oil/core/utils/money.dart';
import 'package:oil/features/export/data/export_local_data_source.dart';
import 'package:oil/features/export/data/export_repository.dart';
import 'package:oil/features/export/model/export_data.dart';
import 'package:sqlite3/common.dart' show SqliteException;

import '../../../support/export.dart';
import '../../../support/sales.dart';

class _MockSource extends Mock implements ExportLocalDataSource {}

final _september = DateTime(2026, 9);

final _sales = [
  sampleExportSale(id: 2, createdAt: DateTime(2026, 9, 25, 15, 40)),
  sampleExportSale(isDebt: true, paid: const Money.pounds(100)),
];

final _expenses = [sampleExpense()];

final _sqlite = SqliteException(
  extendedResultCode: 11,
  message: 'database disk image is malformed',
);

Matcher _failed<T>() => isA<Left<Failure, T>>().having(
  (left) => left.fold((failure) => failure, (_) => null),
  'failure',
  isA<DatabaseFailure>(),
);

void main() {
  late _MockSource source;
  late ExportRepository repository;

  setUp(() {
    source = _MockSource();
    repository = ExportRepository(local: source);
  });

  test('getSales wraps the month\'s sales or returns a failure', () async {
    when(() => source.getSales(_september)).thenAnswer((_) async => _sales);

    expect(
      await repository.getSales(_september),
      Right<Failure, SalesExport>(
        SalesExport(month: _september, sales: _sales),
      ),
    );

    when(() => source.getSales(_september)).thenThrow(_sqlite);

    expect(await repository.getSales(_september), _failed<SalesExport>());
  });

  test('getProfits joins the month\'s sales and expenses', () async {
    when(() => source.getSales(_september)).thenAnswer((_) async => _sales);
    when(
      () => source.getExpenses(_september),
    ).thenAnswer((_) async => _expenses);

    expect(
      await repository.getProfits(_september),
      Right<Failure, ProfitsExport>(
        ProfitsExport(month: _september, sales: _sales, expenses: _expenses),
      ),
    );
  });

  test('getProfits fails when either read fails', () async {
    when(() => source.getSales(_september)).thenThrow(_sqlite);
    when(
      () => source.getExpenses(_september),
    ).thenAnswer((_) async => _expenses);

    expect(await repository.getProfits(_september), _failed<ProfitsExport>());

    when(() => source.getSales(_september)).thenAnswer((_) async => _sales);
    when(() => source.getExpenses(_september)).thenThrow(_sqlite);

    expect(await repository.getProfits(_september), _failed<ProfitsExport>());
  });
}
```

- [ ] **Step 3: Run them to see them fail**

Run: `flutter test test/features/export`
Expected: all three files fail to load with `Error: Error when reading 'lib/features/export/…': No such file or
directory` for every `lib/features/export/` file each imports (the model test first names `day_profit.dart`, the two
data tests `export_local_data_source.dart`), and `test/support/export.dart` fails the same way for
`export_repository.dart` and `export_sale.dart`, while Task 4's three strings tests pass: `+3 -3: Some tests failed.`

- [ ] **Step 4: The models**

`lib/features/export/model/export_kind.dart`:

```dart
enum ExportKind { stock, shortages, customers, sales, profits }
```

`lib/features/export/model/export_sale.dart`:

```dart
import 'package:equatable/equatable.dart';

import '../../../core/utils/money.dart';

class ExportSale extends Equatable {
  final int id;
  final DateTime createdAt;
  final String customerName;
  final bool isDebt;
  final Money total;
  final Money paid;
  final Money cost;

  const ExportSale({
    required this.id,
    required this.createdAt,
    required this.customerName,
    required this.isDebt,
    required this.total,
    required this.paid,
    required this.cost,
  });

  Money get remaining => isDebt ? total - paid : Money.zero;

  Money get collected => total - remaining;

  Money get profit => total - cost;

  @override
  List<Object?> get props => [
    id,
    createdAt,
    customerName,
    isDebt,
    total,
    paid,
    cost,
  ];
}
```

`lib/features/export/model/day_profit.dart`:

```dart
import 'package:equatable/equatable.dart';

import '../../../core/utils/money.dart';

class DayProfit extends Equatable {
  final DateTime day;
  final Money salesProfit;
  final Money expenses;

  const DayProfit({
    required this.day,
    required this.salesProfit,
    required this.expenses,
  });

  Money get net => salesProfit - expenses;

  @override
  List<Object?> get props => [day, salesProfit, expenses];
}
```

`lib/features/export/model/export_data.dart`:

```dart
import 'package:equatable/equatable.dart';

import '../../../core/utils/money.dart';
import '../../debts/model/statement.dart';
import '../../products/model/product.dart';
import '../../sales/model/expense.dart';
import 'day_profit.dart';
import 'export_kind.dart';
import 'export_sale.dart';

sealed class ExportData extends Equatable {
  const ExportData();

  ExportKind get kind;
}

final class StockExport extends ExportData {
  final DateTime day;
  final List<Product> products;

  const StockExport({required this.day, required this.products});

  @override
  ExportKind get kind => ExportKind.stock;

  @override
  List<Object?> get props => [day, products];
}

final class ShortagesExport extends ExportData {
  final DateTime day;
  final List<Product> products;

  const ShortagesExport({required this.day, required this.products});

  @override
  ExportKind get kind => ExportKind.shortages;

  @override
  List<Object?> get props => [day, products];
}

final class CustomersExport extends ExportData {
  final DateTime day;
  final List<Statement> customers;

  const CustomersExport({required this.day, required this.customers});

  @override
  ExportKind get kind => ExportKind.customers;

  @override
  List<Object?> get props => [day, customers];
}

final class SalesExport extends ExportData {
  final DateTime month;
  final List<ExportSale> sales;

  const SalesExport({required this.month, required this.sales});

  @override
  ExportKind get kind => ExportKind.sales;

  @override
  List<Object?> get props => [month, sales];
}

final class ProfitsExport extends ExportData {
  final DateTime month;
  final List<ExportSale> sales;
  final List<Expense> expenses;

  const ProfitsExport({
    required this.month,
    required this.sales,
    required this.expenses,
  });

  @override
  ExportKind get kind => ExportKind.profits;

  List<DayProfit> get days {
    final profit = <DateTime, Money>{};
    final spent = <DateTime, Money>{};
    for (final sale in sales) {
      final day = _day(sale.createdAt);
      profit[day] = (profit[day] ?? Money.zero) + sale.profit;
    }
    for (final expense in expenses) {
      final day = _day(expense.spentAt);
      spent[day] = (spent[day] ?? Money.zero) + expense.amount;
    }
    final newestFirst = {...profit.keys, ...spent.keys}.toList()
      ..sort((a, b) => b.compareTo(a));
    return [
      for (final day in newestFirst)
        DayProfit(
          day: day,
          salesProfit: profit[day] ?? Money.zero,
          expenses: spent[day] ?? Money.zero,
        ),
    ];
  }

  Money get salesProfit =>
      sales.fold(Money.zero, (sum, sale) => sum + sale.profit);

  Money get expenseTotal =>
      expenses.fold(Money.zero, (sum, expense) => sum + expense.amount);

  Money get net => salesProfit - expenseTotal;

  @override
  List<Object?> get props => [month, sales, expenses];

  static DateTime _day(DateTime value) =>
      DateTime(value.year, value.month, value.day);
}
```

- [ ] **Step 5: The data source and the repository**

`lib/features/export/data/export_local_data_source.dart`:

```dart
import 'package:drift/drift.dart';

import '../../../core/database/app_database.dart';
import '../../../core/utils/money.dart';
import '../../sales/model/expense.dart';
import '../../sales/model/line_unit.dart';
import '../model/export_sale.dart';

class ExportLocalDataSource {
  final AppDatabase db;

  const ExportLocalDataSource({required this.db});

  Future<List<ExportSale>> getSales(DateTime month) {
    return db.transaction(() async {
      final sales = db.sales;
      final customers = db.customers;
      final lines = db.saleLines;
      final paid = _paid();
      final saleQuery =
          db.select(sales).join([
              innerJoin(customers, customers.id.equalsExp(sales.customerId)),
            ])
            ..addColumns([paid])
            ..where(_inMonth(sales.createdAt, month))
            ..orderBy([
              OrderingTerm.desc(sales.createdAt),
              OrderingTerm.desc(sales.id),
            ]);
      final lineQuery = db.select(lines).join([
        innerJoin(sales, sales.id.equalsExp(lines.saleId), useColumns: false),
      ])..where(_inMonth(sales.createdAt, month));
      final saleRows = await saleQuery.get();
      final costs = <int, Money>{};
      for (final row in await lineQuery.get()) {
        final line = row.readTable(lines);
        final cost = LineUnit.values
            .byName(line.unit)
            .times(Money(line.costSnapshot), line.qty);
        costs.update(line.saleId, (sum) => sum + cost, ifAbsent: () => cost);
      }
      return saleRows.map((row) {
        final sale = row.readTable(sales);
        return ExportSale(
          id: sale.id,
          createdAt: sale.createdAt,
          customerName: row.readTable(customers).name,
          isDebt: sale.isDebt,
          total: Money(sale.total),
          paid: Money(row.read(paid) ?? 0),
          cost: costs[sale.id] ?? Money.zero,
        );
      }).toList();
    });
  }

  Future<List<Expense>> getExpenses(DateTime month) {
    final query = db.select(db.expenses)
      ..where((row) => _inMonth(row.spentAt, month))
      ..orderBy([
        (row) => OrderingTerm.desc(row.spentAt),
        (row) => OrderingTerm.desc(row.id),
      ]);
    return query
        .map(
          (row) => Expense(
            id: row.id,
            spentAt: row.spentAt,
            amount: Money(row.amount),
            title: row.title,
          ),
        )
        .get();
  }

  Expression<int> _paid() {
    final allocations = db.paymentAllocations;
    return subqueryExpression<int>(
      db.selectOnly(allocations)
        ..addColumns([allocations.amount.sum()])
        ..where(allocations.saleId.equalsExp(db.sales.id)),
    );
  }

  Expression<bool> _inMonth(Expression<DateTime> column, DateTime month) {
    final start = DateTime(month.year, month.month);
    final end = DateTime(month.year, month.month + 1);
    return column.isBiggerOrEqualValue(start) & column.isSmallerThanValue(end);
  }
}
```

`lib/features/export/data/export_repository.dart`:

```dart
import 'package:dartz/dartz.dart';

import '../../../core/error/failures.dart';
import '../../../core/utils/guard.dart';
import '../model/export_data.dart';
import 'export_local_data_source.dart';

class ExportRepository {
  final ExportLocalDataSource local;

  const ExportRepository({required this.local});

  Future<Either<Failure, SalesExport>> getSales(DateTime month) => guard(
    () async => SalesExport(month: month, sales: await local.getSales(month)),
  );

  Future<Either<Failure, ProfitsExport>> getProfits(DateTime month) => guard(
    () async => ProfitsExport(
      month: month,
      sales: await local.getSales(month),
      expenses: await local.getExpenses(month),
    ),
  );
}
```

- [ ] **Step 6: Run the tests to see them pass**

Run: `flutter test test/features/export`
Expected: `+23: All tests passed!` (Task 4's 3 strings tests, and 11 model tests, 6 data source tests, 3 repository
tests).

- [ ] **Step 7: Verify**

Run: `flutter analyze`
Expected: `No issues found!`

Run: `flutter test`
Expected: `+1078: All tests passed!` (1058 after Task 4, and these 20).

- [ ] **Step 8: Format and commit**

```bash
dart format lib/features/export/model lib/features/export/data test/support/export.dart test/features/export/model test/features/export/data
git add lib/features/export/model lib/features/export/data test/support/export.dart test/features/export/model test/features/export/data
git commit -m "Add the export models and the month reads" -m "ExportKind in 09's order; ExportSale with remaining, collected and profit; DayProfit; and the sealed ExportData, whose ProfitsExport folds 12's «الحساب» into days, newest first, with the month's three sums. ExportLocalDataSource reads a month's sales, each with its customer, its allocations and the cost of its lines' snapshots (a litre line by the litre), in one transaction, and the month's expenses, newest first. ExportRepository guards both reads into SalesExport and ProfitsExport. test/support/export.dart gives sampleExportSale and MockExportRepository." -m "Refs #22" -m "Co-Authored-By: Claude Opus 5.5 (1M context) <noreply@anthropic.com>"
```

---

### Task 6: `ExportCubit` and DI

**Files:**
- Create: `lib/features/export/view_model/export_state.dart`, `lib/features/export/view_model/export_cubit.dart`,
  `lib/features/export/export_di.dart`
- Modify: `lib/core/di/dependency_injection.dart`, `test/support/export.dart`
- Test: `test/features/export/view_model/export_cubit_test.dart`, `test/features/export/export_di_test.dart` (new)

No strings change in Task 6, and the ARB files are not touched: a Cubit renders no text.

**Interfaces:**
- Consumes: `ExportKind`, `ExportData` and its five variants, `ExportRepository` (`getSales`, `getProfits`),
  `ExportLocalDataSource`, `sampleExportSale` and `MockExportRepository` (Task 5); `runningLow` (products' model) and
  `DebtsRepository.getStatements()` (Task 2); `ProductsRepository.getAll()`, which lists stopped products too;
  `Product.isStopped`; `MockProductsRepository` and `sampleProduct` (`test/support/products.dart`);
  `MockDebtsRepository`, `sampleStatement` (`test/support/debts.dart`); `sampleCustomer` and `sampleExpense`
  (`test/support/sales.dart`); `initTestDependencies()` (`test/support/dependencies.dart`).
- Produces:
  - `enum ExportStatus { idle, inProgress, ready, failed }`; `final class ExportState extends Equatable` with
    `final ExportStatus status;`, `final ExportKind? kind;`, `final ExportData? data;`, `final Failure? failure;`,
    `const ExportState({this.status = ExportStatus.idle, this.kind, this.data, this.failure})`, all four in `props`,
    and `bool get isBusy` (`inProgress` or `ready`).
  - `class ExportCubit extends Cubit<ExportState>` with `final ExportRepository repository;`,
    `final ProductsRepository productsRepository;`, `final DebtsRepository debtsRepository;`,
    `final DateTime Function() now;`, `ExportCubit({required this.repository, required this.productsRepository,
    required this.debtsRepository, this.now = DateTime.now})` (first state `const ExportState()`),
    `Future<void> export(ExportKind kind)` and `void done()`.
  - `void initExport()` in `lib/features/export/export_di.dart`: the data source and repository as lazy singletons,
    `ExportCubit` as a factory; `initializeDependencies()` calls it after `initHome()`.
  - In `test/support/export.dart`: `class FakeExportCubit extends Cubit<ExportState> implements ExportCubit` with
    `FakeExportCubit()` (first state `const ExportState()`), `final exported = <ExportKind>[]` (each `export(kind)`
    adds the kind and emits nothing), `var doneCalls = 0` (each `done()` adds one and emits `const ExportState()`,
    as the real one does), the four fields throwing `UnimplementedError`, and `void push(ExportState state)`, which
    emits. Task 9's card test uses it.

How it behaves (spec D3, D5, "ViewModel"):
- `export(kind)` returns at once while `isBusy`, so a second tap while one export loads, or while its file is being
  shared, reads nothing (Review Focus 4). Otherwise it emits `inProgress` with the kind, awaits the read, returns if
  the Cubit closed, then emits `failed` with the failure or `ready` with the data.
- `ready` stays busy until the View calls `done()`, which emits the idle state: Task 9's card calls it once the share
  sheet returns or the share fails, so all five buttons stay disabled from the tap until then. `failed` is not busy:
  the next tap retries, and every attempt passes through `inProgress`, so the card's listener hears a repeated
  failure.
- `_load` reads `now()` once. Stock, shortages and customers carry today's midnight; sales and profits read the
  clock's calendar month, `DateTime(year, month)`, so on the 1st at 00:00 the new, empty month exports and on
  31 December at 23:59:59 December does (D5).
- Stock is `getAll()` without stopped products, in `getAll()`'s order. Shortages are `runningLow(getAll())`: home's
  list, negatives first, which already leaves stopped products out. Customers are `getStatements()`: every customer,
  debt first. A `Left` from any read passes through as the failure.
- The Cubit imports no `AppLocalizations` and builds no bytes: the View writes the file in Arabic (D3).
- `initExport()` registers no app-scoped Cubit: every card gets a fresh `ExportCubit` from the settings branch
  (Task 10).

How the tests work:
- `clock` drives `now`; `setUp` stubs every read with the exact September month, never `any()`. A Cubit asking for
  another month misses the stub, mocktail returns null, and the await throws, so the month is asserted by the stub
  itself; the month-edge test also verifies the exact October and December calls.
- The shelf holds a running-low product, a healthy one, a stopped one with one jerrycan left and a negative one, in
  that order: stock keeps three in shelf order, shortages put the negative one first and drop the stopped one.
- `settle()` lets the Cubit's stream deliver its last state before `states` is read. A `Completer` holds a read
  open for the busy and close tests.
- `Failure` has no value equality; the states' `props` compare it by identity, which holds for the top-level
  `const _failure`, as in `home_cubit_test.dart`.
- `export_di_test` mirrors `settings_di_test.dart`'s data-layer test and `home_di_test.dart`'s factory test.

- [ ] **Step 1: Add the fake Cubit** — `test/support/export.dart`

Replace

```dart
import 'package:mocktail/mocktail.dart';
import 'package:oil/core/utils/money.dart';
import 'package:oil/features/export/data/export_repository.dart';
import 'package:oil/features/export/model/export_sale.dart';
```

with

```dart
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:mocktail/mocktail.dart';
import 'package:oil/core/utils/money.dart';
import 'package:oil/features/debts/data/debts_repository.dart';
import 'package:oil/features/export/data/export_repository.dart';
import 'package:oil/features/export/model/export_kind.dart';
import 'package:oil/features/export/model/export_sale.dart';
import 'package:oil/features/export/view_model/export_cubit.dart';
import 'package:oil/features/export/view_model/export_state.dart';
import 'package:oil/features/products/data/products_repository.dart';
```

and replace

```dart
class MockExportRepository extends Mock implements ExportRepository {}
```

with

```dart
class MockExportRepository extends Mock implements ExportRepository {}

class FakeExportCubit extends Cubit<ExportState> implements ExportCubit {
  FakeExportCubit() : super(const ExportState());

  final exported = <ExportKind>[];
  var doneCalls = 0;

  @override
  ExportRepository get repository => throw UnimplementedError();

  @override
  ProductsRepository get productsRepository => throw UnimplementedError();

  @override
  DebtsRepository get debtsRepository => throw UnimplementedError();

  @override
  DateTime Function() get now => throw UnimplementedError();

  @override
  Future<void> export(ExportKind kind) async => exported.add(kind);

  @override
  void done() {
    doneCalls++;
    emit(const ExportState());
  }

  void push(ExportState state) => emit(state);
}
```

- [ ] **Step 2: Write the failing tests**

`test/features/export/view_model/export_cubit_test.dart`:

```dart
import 'dart:async';

import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:oil/core/error/failures.dart';
import 'package:oil/features/debts/model/statement.dart';
import 'package:oil/features/export/model/export_data.dart';
import 'package:oil/features/export/model/export_kind.dart';
import 'package:oil/features/export/view_model/export_cubit.dart';
import 'package:oil/features/export/view_model/export_state.dart';
import 'package:oil/features/products/model/product.dart';

import '../../../support/debts.dart';
import '../../../support/export.dart';
import '../../../support/products.dart';
import '../../../support/sales.dart';

const _failure = DatabaseFailure('x');
final _today = DateTime(2026, 9, 25);
final _september = DateTime(2026, 9);

final _low = sampleProduct(
  id: 1,
  brand: 'Valvoline',
  grade: '10W-40',
  sealedQty: 2,
  looseMl: 1500,
);
final _healthy = sampleProduct(id: 2);
final _stopped = sampleProduct(
  id: 3,
  brand: 'Total',
  sealedQty: 1,
  stoppedAt: DateTime(2026, 9, 1),
);
final _negative = sampleProduct(
  id: 4,
  brand: 'Castrol',
  grade: 'GTX 20W-50',
  sealedQty: 0,
  looseMl: -2000,
);
final _shelf = [_low, _healthy, _stopped, _negative];

final _statements = [
  sampleStatement(),
  sampleStatement(
    customer: sampleCustomer(id: 3, name: 'كريم'),
    open: const [],
    payments: const [],
  ),
];

final _sales = SalesExport(month: _september, sales: [sampleExportSale()]);
final _profits = ProfitsExport(
  month: _september,
  sales: [sampleExportSale()],
  expenses: [sampleExpense()],
);

ExportState _inProgress(ExportKind kind) =>
    ExportState(status: ExportStatus.inProgress, kind: kind);

ExportState _ready(ExportKind kind, ExportData data) =>
    ExportState(status: ExportStatus.ready, kind: kind, data: data);

ExportState _failed(ExportKind kind) =>
    ExportState(status: ExportStatus.failed, kind: kind, failure: _failure);

void main() {
  late MockExportRepository repository;
  late MockProductsRepository productsRepository;
  late MockDebtsRepository debtsRepository;
  late DateTime clock;
  late ExportCubit cubit;
  late List<ExportState> states;

  setUp(() {
    repository = MockExportRepository();
    productsRepository = MockProductsRepository();
    debtsRepository = MockDebtsRepository();
    when(
      () => productsRepository.getAll(),
    ).thenAnswer((_) async => Right(_shelf));
    when(
      () => debtsRepository.getStatements(),
    ).thenAnswer((_) async => Right(_statements));
    when(
      () => repository.getSales(_september),
    ).thenAnswer((_) async => Right(_sales));
    when(
      () => repository.getProfits(_september),
    ).thenAnswer((_) async => Right(_profits));
    clock = DateTime(2026, 9, 25, 15, 40);
    cubit = ExportCubit(
      repository: repository,
      productsRepository: productsRepository,
      debtsRepository: debtsRepository,
      now: () => clock,
    );
    states = [];
    cubit.stream.listen(states.add);
  });

  tearDown(() => cubit.close());

  Future<void> settle() => Future<void>.delayed(Duration.zero);

  void failAll() {
    when(
      () => productsRepository.getAll(),
    ).thenAnswer((_) async => const Left(_failure));
    when(
      () => debtsRepository.getStatements(),
    ).thenAnswer((_) async => const Left(_failure));
    when(
      () => repository.getSales(_september),
    ).thenAnswer((_) async => const Left(_failure));
    when(
      () => repository.getProfits(_september),
    ).thenAnswer((_) async => const Left(_failure));
  }

  test('starts idle; inProgress and ready are busy, idle and failed not', () {
    expect(cubit.state, const ExportState());
    expect(
      [
        for (final status in ExportStatus.values)
          ExportState(status: status).isBusy,
      ],
      [false, true, true, false],
    );
  });

  test('stock exports today\'s products without the stopped one', () async {
    await cubit.export(ExportKind.stock);
    await settle();

    expect(states, [
      _inProgress(ExportKind.stock),
      _ready(
        ExportKind.stock,
        StockExport(day: _today, products: [_low, _healthy, _negative]),
      ),
    ]);
  });

  test('shortages export the running-low products, negatives first', () async {
    await cubit.export(ExportKind.shortages);
    await settle();

    expect(states, [
      _inProgress(ExportKind.shortages),
      _ready(
        ExportKind.shortages,
        ShortagesExport(day: _today, products: [_negative, _low]),
      ),
    ]);
  });

  test('customers export every statement', () async {
    await cubit.export(ExportKind.customers);
    await settle();

    expect(states, [
      _inProgress(ExportKind.customers),
      _ready(
        ExportKind.customers,
        CustomersExport(day: _today, customers: _statements),
      ),
    ]);
  });

  test('sales and profits read the clock\'s month', () async {
    await cubit.export(ExportKind.sales);
    cubit.done();
    await cubit.export(ExportKind.profits);
    await settle();

    verify(() => repository.getSales(_september)).called(1);
    verify(() => repository.getProfits(_september)).called(1);
    expect(states, [
      _inProgress(ExportKind.sales),
      _ready(ExportKind.sales, _sales),
      const ExportState(),
      _inProgress(ExportKind.profits),
      _ready(ExportKind.profits, _profits),
    ]);
  });

  test('the 1st reads the new month, the 31st of December its own', () async {
    final october = DateTime(2026, 10);
    final december = DateTime(2026, 12);
    when(
      () => repository.getProfits(october),
    ).thenAnswer((_) async => const Left(_failure));
    when(
      () => repository.getSales(december),
    ).thenAnswer((_) async => const Left(_failure));

    clock = DateTime(2026, 10, 1);
    await cubit.export(ExportKind.profits);
    clock = DateTime(2026, 12, 31, 23, 59, 59);
    await cubit.export(ExportKind.sales);

    verify(() => repository.getProfits(october)).called(1);
    verify(() => repository.getSales(december)).called(1);
  });

  test('a failed read fails with its failure, whatever the kind', () async {
    failAll();

    for (final kind in ExportKind.values) {
      await cubit.export(kind);

      expect(cubit.state, _failed(kind), reason: kind.name);
    }
  });

  test('a second export while busy reads nothing', () async {
    final reading = Completer<Either<Failure, List<Product>>>();
    when(() => productsRepository.getAll()).thenAnswer((_) => reading.future);

    final first = cubit.export(ExportKind.stock);
    await cubit.export(ExportKind.shortages);
    reading.complete(Right(_shelf));
    await first;
    await cubit.export(ExportKind.customers);
    await settle();

    verify(() => productsRepository.getAll()).called(1);
    verifyNever(() => debtsRepository.getStatements());
    expect(states, [
      _inProgress(ExportKind.stock),
      _ready(
        ExportKind.stock,
        StockExport(day: _today, products: [_low, _healthy, _negative]),
      ),
    ]);
  });

  test('done returns to idle, and the next export runs', () async {
    await cubit.export(ExportKind.stock);
    cubit.done();

    expect(cubit.state, const ExportState());
    expect(cubit.state.isBusy, isFalse);

    await cubit.export(ExportKind.stock);

    verify(() => productsRepository.getAll()).called(2);
    expect(cubit.state.status, ExportStatus.ready);
  });

  test('a repeated failure passes through inProgress again', () async {
    failAll();

    await cubit.export(ExportKind.stock);
    await cubit.export(ExportKind.stock);
    await settle();

    expect(states, [
      _inProgress(ExportKind.stock),
      _failed(ExportKind.stock),
      _inProgress(ExportKind.stock),
      _failed(ExportKind.stock),
    ]);
  });

  test('a read that lands after close emits nothing', () async {
    final reading = Completer<Either<Failure, List<Statement>>>();
    when(
      () => debtsRepository.getStatements(),
    ).thenAnswer((_) => reading.future);

    final exporting = cubit.export(ExportKind.customers);
    await cubit.close();
    reading.complete(Right(_statements));
    await exporting;

    expect(states, [_inProgress(ExportKind.customers)]);
    expect(cubit.state, _inProgress(ExportKind.customers));
  });
}
```

`test/features/export/export_di_test.dart`:

```dart
import 'package:flutter_test/flutter_test.dart';
import 'package:oil/core/database/app_database.dart';
import 'package:oil/core/di/dependency_injection.dart';
import 'package:oil/features/debts/data/debts_repository.dart';
import 'package:oil/features/export/data/export_local_data_source.dart';
import 'package:oil/features/export/data/export_repository.dart';
import 'package:oil/features/export/view_model/export_cubit.dart';
import 'package:oil/features/export/view_model/export_state.dart';
import 'package:oil/features/products/data/products_repository.dart';

import '../../support/dependencies.dart';

void main() {
  setUp(() async {
    await initTestDependencies();
  });

  test('one export repository and data source share the app database', () {
    expect(sl<ExportRepository>(), same(sl<ExportRepository>()));
    expect(sl<ExportRepository>().local, same(sl<ExportLocalDataSource>()));
    expect(sl<ExportLocalDataSource>().db, same(sl<AppDatabase>()));
  });

  test(
    'every export card gets its own idle ExportCubit on the shared repositories',
    () {
      final first = sl<ExportCubit>();
      final second = sl<ExportCubit>();
      addTearDown(first.close);
      addTearDown(second.close);

      expect(first, isNot(same(second)));
      expect(first.state, const ExportState());
      expect(first.repository, same(sl<ExportRepository>()));
      expect(first.productsRepository, same(sl<ProductsRepository>()));
      expect(first.debtsRepository, same(sl<DebtsRepository>()));
    },
  );
}
```

- [ ] **Step 3: Run them to see them fail**

Run: `flutter test test/features/export/view_model/export_cubit_test.dart test/features/export/export_di_test.dart`
Expected: neither file compiles — `Error: Error when reading 'lib/features/export/view_model/export_cubit.dart': No
such file or directory` and the same for `export_state.dart`, in both files and in `test/support/export.dart`, then
`Some tests failed.`

- [ ] **Step 4: The state and the Cubit**

`lib/features/export/view_model/export_state.dart`:

```dart
import 'package:equatable/equatable.dart';

import '../../../core/error/failures.dart';
import '../model/export_data.dart';
import '../model/export_kind.dart';

enum ExportStatus { idle, inProgress, ready, failed }

final class ExportState extends Equatable {
  final ExportStatus status;
  final ExportKind? kind;
  final ExportData? data;
  final Failure? failure;

  const ExportState({
    this.status = ExportStatus.idle,
    this.kind,
    this.data,
    this.failure,
  });

  bool get isBusy =>
      status == ExportStatus.inProgress || status == ExportStatus.ready;

  @override
  List<Object?> get props => [status, kind, data, failure];
}
```

`lib/features/export/view_model/export_cubit.dart`:

```dart
import 'package:dartz/dartz.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/error/failures.dart';
import '../../debts/data/debts_repository.dart';
import '../../products/data/products_repository.dart';
import '../../products/model/product.dart';
import '../data/export_repository.dart';
import '../model/export_data.dart';
import '../model/export_kind.dart';
import 'export_state.dart';

class ExportCubit extends Cubit<ExportState> {
  final ExportRepository repository;
  final ProductsRepository productsRepository;
  final DebtsRepository debtsRepository;
  final DateTime Function() now;

  ExportCubit({
    required this.repository,
    required this.productsRepository,
    required this.debtsRepository,
    this.now = DateTime.now,
  }) : super(const ExportState());

  Future<void> export(ExportKind kind) async {
    if (state.isBusy) return;
    emit(ExportState(status: ExportStatus.inProgress, kind: kind));
    final result = await _load(kind);
    if (isClosed) return;
    emit(
      result.fold(
        (failure) => ExportState(
          status: ExportStatus.failed,
          kind: kind,
          failure: failure,
        ),
        (data) =>
            ExportState(status: ExportStatus.ready, kind: kind, data: data),
      ),
    );
  }

  void done() => emit(const ExportState());

  Future<Either<Failure, ExportData>> _load(ExportKind kind) async {
    final clock = now();
    final today = DateTime(clock.year, clock.month, clock.day);
    final month = DateTime(clock.year, clock.month);
    return switch (kind) {
      ExportKind.stock => (await productsRepository.getAll()).map(
        (products) => StockExport(
          day: today,
          products: [
            for (final product in products)
              if (!product.isStopped) product,
          ],
        ),
      ),
      ExportKind.shortages => (await productsRepository.getAll()).map(
        (products) =>
            ShortagesExport(day: today, products: runningLow(products)),
      ),
      ExportKind.customers => (await debtsRepository.getStatements()).map(
        (customers) => CustomersExport(day: today, customers: customers),
      ),
      ExportKind.sales => await repository.getSales(month),
      ExportKind.profits => await repository.getProfits(month),
    };
  }
}
```

- [ ] **Step 5: Register them**

`lib/features/export/export_di.dart`:

```dart
import '../../core/di/dependency_injection.dart';
import 'data/export_local_data_source.dart';
import 'data/export_repository.dart';
import 'view_model/export_cubit.dart';

void initExport() {
  sl.registerLazySingleton(() => ExportLocalDataSource(db: sl()));
  sl.registerLazySingleton(() => ExportRepository(local: sl()));
  sl.registerFactory(
    () => ExportCubit(
      repository: sl(),
      productsRepository: sl(),
      debtsRepository: sl(),
    ),
  );
}
```

`lib/core/di/dependency_injection.dart`: replace

```dart
import '../../features/debts/debts_di.dart';
```

with

```dart
import '../../features/debts/debts_di.dart';
import '../../features/export/export_di.dart';
```

and replace

```dart
  initHome();
```

with

```dart
  initHome();
  initExport();
```

- [ ] **Step 6: Run the tests to see them pass**

Run: `flutter test test/features/export/view_model/export_cubit_test.dart test/features/export/export_di_test.dart`
Expected: `+13: All tests passed!` (11 Cubit tests, 2 DI tests).

Run: `flutter test test/features/export`
Expected: `+36: All tests passed!` (Task 4's 3, Task 5's 20 and these 13).

- [ ] **Step 7: Verify**

Run: `flutter analyze`
Expected: `No issues found!`

Run: `flutter test`
Expected: `+1091: All tests passed!`

- [ ] **Step 8: Format and commit**

```bash
dart format lib/features/export/view_model lib/features/export/export_di.dart lib/core/di/dependency_injection.dart test/support/export.dart test/features/export/view_model test/features/export/export_di_test.dart
git add lib/features/export/view_model lib/features/export/export_di.dart lib/core/di/dependency_injection.dart test/support/export.dart test/features/export/view_model test/features/export/export_di_test.dart
git commit -m "Add ExportCubit and register the export feature" -m "ExportCubit reads one export's data from the clock, today for stock, shortages and customers and the calendar month for sales and profits, and emits ready with it. Ready stays busy until the View calls done(), so a second tap while an export loads or shares reads nothing, and a repeated failure passes through inProgress again. Stock leaves stopped products out; shortages are runningLow, home's list. initExport() registers the data source and the repository as lazy singletons and the Cubit as a factory, after initHome(). test/support/export.dart gains FakeExportCubit." -m "Refs #22" -m "Co-Authored-By: Claude Opus 5.5 (1M context) <noreply@anthropic.com>"
```

---

### Task 7: The xlsx writer

**Files:**
- Create: `lib/features/export/view/xlsx/xlsx_writer.dart`
- Modify: `test/support/export.dart` (adds `decodeXlsx`)
- Test: `test/features/export/view/xlsx/xlsx_writer_test.dart` (new)

No strings change in Task 7, and the ARB files are not touched: the writer takes its headers and sheet names as plain
strings, and its tests use Arabic literals.

**Interfaces:**
- Consumes: `excel_plus` 2.27.1 (Task 1), imported `as xl`; `Money` (`piasters`); `AppColors.green700`, `green050`,
  `red700` and `grey050`; `test/support/export.dart` as Task 6 leaves it, which imports
  `package:flutter_bloc/flutter_bloc.dart` and ends with `FakeExportCubit`'s `void push(ExportState state) =>
  emit(state);`.
- Produces:
  - `class XlsxColumn` with `final String header;`, `final double width;`, `final bool red;`, `final bool bold;` and
    `const XlsxColumn(this.header, {this.width = 12, this.red = false, this.bold = false})`.
  - `class XlsxSheet` with `final String name;`, `final List<XlsxColumn> columns;`, `final List<List<Object?>> rows;`,
    `final List<Object?>? total;` and `const XlsxSheet(this.name, {required this.columns, required this.rows,
    this.total})`.
  - `Uint8List buildXlsx(List<XlsxSheet> sheets)` in `lib/features/export/view/xlsx/xlsx_writer.dart`, the only file
    in `lib/` that imports `package:excel_plus/excel_plus.dart`. Task 8 lays out the five files with these three.
  - In `test/support/export.dart`: `xl.Excel decodeXlsx(Uint8List bytes)`. Tasks 8 and 9 read files back with it.

How it behaves (spec D7, D9 and "Packages"; the line numbers are excel_plus 2.27.1's):
- **The book.** `xl.Excel.createExcel()` opens with one sheet, «Sheet1». `rename` (`core/excel.dart:548`) copies it
  under the first spec's name and deletes it, so no «Sheet1» is left; `book[name]` adds each further sheet at the end
  of the book's map, so the sheets keep the order given. Each sheet sets `isRTL` (`sheet/sheet_base.dart:201–209`),
  which writes `<sheetView rightToLeft="1">`, and `setColumnWidth` for each column.
- **The rows.** Row 1 holds the headers, then one row per entry of `rows`, then `total` when it is given. A row lists
  one cell per column, `null` for an empty one.
- **A cell's Dart type picks its value and its format** (`_cell`):

  | Dart value | Cell | Format |
  |---|---|---|
  | `String` | `TextCellValue`, as written (U+2068/2069 kept) | `General` (`standard_0`) |
  | `Money`, whole pounds | `IntCellValue(piasters ~/ 100)` | `#,##0` (`standard_3`) |
  | `Money` with piasters | `DoubleCellValue(piasters / 100)` | `#,##0.00` (`standard_4`) |
  | `int`, a count | `IntCellValue` | `General` |
  | `double`, litres | `DoubleCellValue` | `General` |
  | `DateTime` | `DateCellValue.fromDateTime`, the day only | `dd/mm/yyyy` (`NumFormat.custom`, which returns a `CustomDateTimeNumFormat`) |
  | `null` | an empty cell, still styled | `General` |

  A negative amount keeps its sign: Dart's `%` is never negative, so −200 pounds counts as whole and −30.50 does not.
  Any other type throws an `ArgumentError`, so a wrong getter cannot slip a `bool` into a file. The format rides on the
  cell's style (`copyWith(numberFormat:)`); `updateCell` would swap a format the value cannot take for its type's
  default (`sheet/sheet.dart:213–219`), and every pair above is one it takes.
- **Styles** (D9). Every style is centred (`HorizontalAlign.Center`). The header is bold `green700` on `green050`; a
  body cell is bold when its column is and `red700` when its column is red, with no fill; the total row is bold on
  `grey050`, and a red column stays red in it. Every other font keeps Excel's black: no other colour. Each colour is
  `xl.ExcelColor.fromInt(color.toARGB32())` (`models/color.dart:63`), so `AppColors` keeps the only hex literals.
- `encode()` returns `List<int>?`, null only for a book with no sheet, which `createExcel` never is.

How the tests work:
- Each test builds a workbook, decodes its bytes with `decodeXlsx` (`xl.Excel.decodeBytes`, pure Dart under
  `flutter test`) and reads a cell back by its address with `sheet.cell(xl.CellIndex.indexByString('C2'))`. A
  right-to-left sheet still names its first column A.
- Decoded colours, formats and values compare with `==` (probed): the read font equals
  `xl.ExcelColor.fromInt(AppColors.green700.toARGB32())`, a default font `xl.ExcelColor.black`, an unfilled cell's
  background `xl.ExcelColor.none`, and the date's format `xl.NumFormat.custom(formatCode: 'dd/mm/yyyy')`. No hex
  literal enters a test.
- The file stores a number as its digits, so a whole `double` reads back as an `IntCellValue` (6.0 as 6); the litres
  these tests write are 2.5 and 0.75.
- A `null` cell is written, so it reads back as a `Data` whose `value` is null.
- Dropping `isRTL`, the rename, the centring, a colour or a format each fails a test.

- [ ] **Step 1: The decoder** — `test/support/export.dart`

Replace

```dart
import 'package:flutter_bloc/flutter_bloc.dart';
```

with

```dart
import 'dart:typed_data';

import 'package:excel_plus/excel_plus.dart' as xl;
import 'package:flutter_bloc/flutter_bloc.dart';
```

and replace

```dart
  void push(ExportState state) => emit(state);
}
```

with

```dart
  void push(ExportState state) => emit(state);
}

xl.Excel decodeXlsx(Uint8List bytes) => xl.Excel.decodeBytes(bytes);
```

- [ ] **Step 2: Write the failing tests** — `test/features/export/view/xlsx/xlsx_writer_test.dart`

```dart
import 'dart:ui';

import 'package:excel_plus/excel_plus.dart' as xl;
import 'package:flutter_test/flutter_test.dart';
import 'package:oil/app/theme/app_colors.dart';
import 'package:oil/core/utils/money.dart';
import 'package:oil/features/export/view/xlsx/xlsx_writer.dart';

import '../../../../support/export.dart';

const _columns = [
  XlsxColumn('التاريخ'),
  XlsxColumn('الصنف', width: 28),
  XlsxColumn('المصروفات', red: true),
  XlsxColumn('الصافي', bold: true),
  XlsxColumn('فاتورة'),
  XlsxColumn('لتر سايب'),
];

final _rows = [
  [
    DateTime(2026, 9, 25, 23, 59, 59),
    '\u2068Mobil Super 5W-30\u2069 — 4 لتر',
    const Money.pounds(1240),
    const Money(109050),
    1042,
    2.5,
  ],
  [
    DateTime(2026, 9, 24, 10),
    null,
    const Money.pounds(-200),
    const Money(-3050),
    1041,
    0.75,
  ],
];

final _total = [
  'الإجمالي',
  null,
  const Money.pounds(1040),
  const Money(106000),
  null,
  null,
];

xl.Sheet _summary() => decodeXlsx(
  buildXlsx([
    XlsxSheet('ملخص يومي', columns: _columns, rows: _rows, total: _total),
  ]),
)['ملخص يومي'];

xl.Data _cell(xl.Sheet sheet, String id) =>
    sheet.cell(xl.CellIndex.indexByString(id));

xl.CellStyle _style(xl.Sheet sheet, String id) => _cell(sheet, id).cellStyle!;

xl.ExcelColor _excel(Color color) => xl.ExcelColor.fromInt(color.toARGB32());

void main() {
  test(
    'every sheet is right to left, in the order given, and no Sheet1 is left',
    () {
      final book = decodeXlsx(
        buildXlsx(const [
          XlsxSheet('ملخص يومي', columns: _columns, rows: []),
          XlsxSheet('الأرباح بالفاتورة', columns: _columns, rows: []),
          XlsxSheet('المصروفات', columns: _columns, rows: []),
        ]),
      );

      expect(book.tables.keys, ['ملخص يومي', 'الأرباح بالفاتورة', 'المصروفات']);
      for (final sheet in book.tables.values) {
        expect(sheet.isRTL, isTrue, reason: sheet.sheetName);
      }
    },
  );

  test('the header row is bold green on green, with the column widths', () {
    final sheet = _summary();

    expect(
      [for (final cell in sheet.rows.first) cell?.value],
      [for (final column in _columns) xl.TextCellValue(column.header)],
    );
    for (final cell in sheet.rows.first) {
      final style = cell!.cellStyle!;
      expect(style.isBold, isTrue);
      expect(style.fontColor, _excel(AppColors.green700));
      expect(style.backgroundColor, _excel(AppColors.green050));
    }
    expect(sheet.getColumnWidths, {
      0: 12.0,
      1: 28.0,
      2: 12.0,
      3: 12.0,
      4: 12.0,
      5: 12.0,
    });
  });

  test('money is in pounds, whole as #,##0 and with piasters as #,##0.00', () {
    final sheet = _summary();

    expect(_cell(sheet, 'C2').value, const xl.IntCellValue(1240));
    expect(_style(sheet, 'C2').numberFormat, xl.NumFormat.standard_3);
    expect(_cell(sheet, 'D2').value, const xl.DoubleCellValue(1090.5));
    expect(_style(sheet, 'D2').numberFormat, xl.NumFormat.standard_4);
    expect(_cell(sheet, 'C3').value, const xl.IntCellValue(-200));
    expect(_style(sheet, 'C3').numberFormat, xl.NumFormat.standard_3);
    expect(_cell(sheet, 'D3').value, const xl.DoubleCellValue(-30.5));
    expect(_style(sheet, 'D3').numberFormat, xl.NumFormat.standard_4);
  });

  test('a date is a date cell shown as dd/mm/yyyy, without its time', () {
    final sheet = _summary();

    expect(
      _cell(sheet, 'A2').value,
      xl.DateCellValue(year: 2026, month: 9, day: 25),
    );
    expect(
      _style(sheet, 'A2').numberFormat,
      xl.NumFormat.custom(formatCode: 'dd/mm/yyyy'),
    );
  });

  test('counts and litres are plain numbers in General', () {
    final sheet = _summary();

    expect(_cell(sheet, 'E2').value, const xl.IntCellValue(1042));
    expect(_style(sheet, 'E2').numberFormat, xl.NumFormat.standard_0);
    expect(_cell(sheet, 'F2').value, const xl.DoubleCellValue(2.5));
    expect(_style(sheet, 'F2').numberFormat, xl.NumFormat.standard_0);
    expect(_cell(sheet, 'F3').value, const xl.DoubleCellValue(0.75));
  });

  test('text keeps its isolation marks', () {
    expect(
      _cell(_summary(), 'B2').value,
      xl.TextCellValue('\u2068Mobil Super 5W-30\u2069 — 4 لتر'),
    );
  });

  test('a null leaves its cell empty', () {
    final sheet = _summary();

    expect(_cell(sheet, 'B3').value, isNull);
    expect(_cell(sheet, 'B4').value, isNull);
  });

  test('a red column is red700 and a bold column bold, with no fill', () {
    final sheet = _summary();

    for (final id in ['C2', 'C3']) {
      expect(_style(sheet, id).fontColor, _excel(AppColors.red700));
      expect(_style(sheet, id).isBold, isFalse);
    }
    for (final id in ['D2', 'D3']) {
      expect(_style(sheet, id).fontColor, xl.ExcelColor.black);
      expect(_style(sheet, id).isBold, isTrue);
    }
    for (final id in ['A2', 'B2', 'E2', 'F2']) {
      expect(_style(sheet, id).fontColor, xl.ExcelColor.black);
      expect(_style(sheet, id).isBold, isFalse);
    }
    for (final id in ['A2', 'C2', 'D3']) {
      expect(_style(sheet, id).backgroundColor, xl.ExcelColor.none);
    }
  });

  test('the total row follows the rows, bold on grey050', () {
    final sheet = _summary();

    expect(sheet.maxRows, 4);
    expect(_cell(sheet, 'A4').value, xl.TextCellValue('الإجمالي'));
    expect(_cell(sheet, 'C4').value, const xl.IntCellValue(1040));
    expect(_cell(sheet, 'D4').value, const xl.IntCellValue(1060));
    for (final cell in sheet.rows[3]) {
      expect(cell!.cellStyle!.isBold, isTrue);
      expect(cell.cellStyle!.backgroundColor, _excel(AppColors.grey050));
    }
    expect(_style(sheet, 'C4').fontColor, _excel(AppColors.red700));
    expect(_style(sheet, 'A4').fontColor, xl.ExcelColor.black);
  });

  test('every cell is centred', () {
    for (final row in _summary().rows) {
      for (final cell in row) {
        expect(
          cell!.cellStyle!.horizontalAlignment,
          xl.HorizontalAlign.Center,
          reason: cell.cellIndex.cellId,
        );
      }
    }
  });

  test('a value of any other type is refused', () {
    expect(
      () => buildXlsx([
        const XlsxSheet(
          'ملخص يومي',
          columns: [XlsxColumn('الصافي')],
          rows: [
            [true],
          ],
        ),
      ]),
      throwsArgumentError,
    );
  });
}
```

- [ ] **Step 3: Run them to see them fail**

Run: `flutter test test/features/export/view/xlsx/xlsx_writer_test.dart`
Expected: the file fails to load with `Error: Error when reading 'lib/features/export/view/xlsx/xlsx_writer.dart': No
such file or directory`, `Error: Method not found: 'XlsxColumn'.`, `Error: Method not found: 'buildXlsx'.` and
`Error: Couldn't find constructor 'XlsxSheet'.`, then `Some tests failed.`

- [ ] **Step 4: The writer** — `lib/features/export/view/xlsx/xlsx_writer.dart`

```dart
import 'dart:typed_data';
import 'dart:ui';

import 'package:excel_plus/excel_plus.dart' as xl;

import '../../../../app/theme/app_colors.dart';
import '../../../../core/utils/money.dart';

class XlsxColumn {
  final String header;
  final double width;
  final bool red;
  final bool bold;

  const XlsxColumn(
    this.header, {
    this.width = 12,
    this.red = false,
    this.bold = false,
  });
}

class XlsxSheet {
  final String name;
  final List<XlsxColumn> columns;
  final List<List<Object?>> rows;
  final List<Object?>? total;

  const XlsxSheet(
    this.name, {
    required this.columns,
    required this.rows,
    this.total,
  });
}

final _dateFormat = xl.NumFormat.custom(formatCode: 'dd/mm/yyyy');

final _heading = _style(
  bold: true,
  color: AppColors.green700,
  fill: AppColors.green050,
);

Uint8List buildXlsx(List<XlsxSheet> sheets) {
  final book = xl.Excel.createExcel();
  book.rename(book.getDefaultSheet()!, sheets.first.name);
  for (final spec in sheets) {
    final sheet = book[spec.name]..isRTL = true;
    final columns = spec.columns;
    for (final (index, column) in columns.indexed) {
      sheet.setColumnWidth(index, column.width);
    }
    final headers = [for (final column in columns) column.header];
    _writeRow(sheet, 0, headers, List.filled(columns.length, _heading));
    final body = [
      for (final column in columns)
        _style(bold: column.bold, color: _ink(column)),
    ];
    for (final (index, row) in spec.rows.indexed) {
      _writeRow(sheet, index + 1, row, body);
    }
    final total = spec.total;
    if (total != null) {
      _writeRow(sheet, spec.rows.length + 1, total, [
        for (final column in columns)
          _style(bold: true, color: _ink(column), fill: AppColors.grey050),
      ]);
    }
  }
  return Uint8List.fromList(book.encode()!);
}

void _writeRow(
  xl.Sheet sheet,
  int row,
  List<Object?> cells,
  List<xl.CellStyle> styles,
) {
  for (final (column, cell) in cells.indexed) {
    final (value, format) = _cell(cell);
    sheet.updateCell(
      xl.CellIndex.indexByColumnRow(columnIndex: column, rowIndex: row),
      value,
      cellStyle: styles[column].copyWith(numberFormat: format),
    );
  }
}

(xl.CellValue?, xl.NumFormat) _cell(Object? value) => switch (value) {
  null => (null, xl.NumFormat.standard_0),
  String text => (xl.TextCellValue(text), xl.NumFormat.standard_0),
  Money(:final piasters) when piasters % 100 == 0 => (
    xl.IntCellValue(piasters ~/ 100),
    xl.NumFormat.standard_3,
  ),
  Money(:final piasters) => (
    xl.DoubleCellValue(piasters / 100),
    xl.NumFormat.standard_4,
  ),
  int count => (xl.IntCellValue(count), xl.NumFormat.standard_0),
  double litres => (xl.DoubleCellValue(litres), xl.NumFormat.standard_0),
  DateTime date => (xl.DateCellValue.fromDateTime(date), _dateFormat),
  _ => throw ArgumentError.value(value, 'value', 'not a cell'),
};

Color? _ink(XlsxColumn column) => column.red ? AppColors.red700 : null;

xl.CellStyle _style({required bool bold, Color? color, Color? fill}) =>
    xl.CellStyle(
      bold: bold,
      fontColorHex: color == null ? xl.ExcelColor.black : _excel(color),
      backgroundColorHex: fill == null ? xl.ExcelColor.none : _excel(fill),
      horizontalAlign: xl.HorizontalAlign.Center,
    );

xl.ExcelColor _excel(Color color) => xl.ExcelColor.fromInt(color.toARGB32());
```

- [ ] **Step 5: Run the tests to see them pass**

Run: `flutter test test/features/export/view/xlsx/xlsx_writer_test.dart`
Expected: `+11: All tests passed!`

- [ ] **Step 6: Verify**

Run: `flutter analyze`
Expected: `No issues found!`

Run: `flutter test`
Expected: `+1102: All tests passed!` (1091 after Task 6, and these 11).

- [ ] **Step 7: Format and commit**

```bash
dart format lib/features/export/view/xlsx test/support/export.dart test/features/export/view/xlsx
git add lib/features/export/view/xlsx test/support/export.dart test/features/export/view/xlsx
git commit -m "Add the xlsx writer" -m "buildXlsx turns column specs and rows into one right-to-left workbook: a sheet per spec in the order given, the default Sheet1 renamed to the first, the header bold green700 on green050, a total row bold on grey050, red and bold columns, and every cell centred. A cell's Dart type picks its value and its format: Money in pounds (#,##0 when whole, #,##0.00 with piasters, the sign kept), DateTime a date cell shown dd/mm/yyyy, int and double in General, text as written with its isolation marks, null an empty cell. Colours come from AppColors through ExcelColor.fromInt. test/support/export.dart gains decodeXlsx." -m "Refs #22" -m "Co-Authored-By: Claude Opus 5.5 (1M context) <noreply@anthropic.com>"
```

---

### Task 8: The five files

**Files:**
- Create: `lib/features/export/view/widgets/export_text.dart`, `lib/features/export/view/xlsx/export_sheets.dart`
- Test: `test/features/export/view/xlsx/export_sheets_test.dart` (new), `test/features/export/export_strings_test.dart`
  (extend)

No strings change in Task 8: Task 4 added the fourteen keys, and `homeCustomers`, `navSales`, `invoiceDate`, `cost`,
`invoicePrice`, `expenseTitle`, `amount`, `expenseUntitled`, `total`, `saleLineProduct`, `looseLitres`, `minSealed`,
`literPrice`, `invoiceCustomer`, `invoicePaid`, `invoiceRemaining`, `saleBadgeCash`, `saleBadgeDebt`,
`newSaleCustomer`, `shopPhone`, `statementOwes` and `openInvoicesHeader` already hold the Arabic the files need.

**Interfaces:**
- Consumes: `ExportKind`; `ExportData` (`kind`) and its variants `StockExport` and `ShortagesExport` (`day`,
  `products`), `CustomersExport` (`day`, `customers`), `SalesExport` (`month`, `sales`) and `ProfitsExport` (`month`,
  `sales`, `expenses`, `days`, `salesProfit`, `expenseTotal`, `net`); `DayProfit` (`day`, `salesProfit`, `expenses`,
  `net`); `ExportSale` (`id`, `createdAt`, `customerName`, `isDebt`, `total`, `cost`, `collected`, `remaining`) and
  `sampleExportSale` (Task 5); `AppFormat.fileMonth` and `fileDate` (Task 1) and `AppFormat.time`; `exportStock`,
  `exportShortages`, `exportProfits`, `exportDaily`, `exportProfitByInvoice`, `exportExpenses`, `exportSalesProfit`,
  `exportNet`, `exportTime`, `exportInvoice`, `exportSaleType`, `exportSealed` and `exportUnitPrice` (Task 4);
  `XlsxColumn`, `XlsxSheet`, `buildXlsx` and `decodeXlsx` (Task 7); `Product` with `ProductText.sizedTitle` and
  `stockLine`; `Statement` (`customer`, `remaining`, `open`); `Expense`; `sampleProduct`, `sampleStatement` and
  `sampleCustomer`; `test/features/export/export_strings_test.dart` as Task 4 leaves it, opening as every strings test
  in the repo does (`import 'package:oil/l10n/gen/app_localizations.dart';` last among its imports, and `final en =
  lookupAppLocalizations(const Locale('en'));` in `main`).
- Produces:
  - `extension ExportKindText on ExportKind` with `String label(AppLocalizations l10n)` in
    `lib/features/export/view/widgets/export_text.dart`: one key per kind serves the button, the file's stem and a
    one-sheet file's sheet name.
  - `typedef ExportFile = ({String name, Uint8List bytes});` and `ExportFile exportFile(ExportData data,
    AppLocalizations ar)` in `lib/features/export/view/xlsx/export_sheets.dart`. Task 9's card labels its buttons
    with `label` and shares `exportFile(data, lookupAppLocalizations(const Locale('ar')))`.

How it behaves (spec D4, D5, D6 and "The files"):
- **Names.** `{stem}_{period}.xlsx`: the stem is `kind.label(ar)`, the period `AppFormat.fileDate(day)` for the three
  snapshots and `AppFormat.fileMonth(month)` for sales and profits. Both run `DateFormat` with a locale, so the date
  symbols must be loaded: the app loads them in `initializeDependencies()`, and a test calls
  `initializeDateFormatting()`.
- **The sheets**, the header row first:

  | File | Sheet | Columns (width when not 12) | A row |
  |---|---|---|---|
  | المخزون | المخزون | الصنف (28) · المقفول · لتر سايب · حد النقص · سعر الجركن/العبوة · سعر اللتر | `sizedTitle`, `sealedQty`, `looseMl / 1000`, `minSealed`, `wholePrice`, `literPrice` |
  | النواقص | النواقص | the same six · المخزون (34) | the same six, then `stockLine` |
  | العملاء | العملاء | اسم العميل (28) · التليفون · المتبقي عليه · الفواتير المفتوحة | `customer.name`, `customer.phone`, `remaining`, `open.length` |
  | المبيعات | المبيعات | التاريخ · الوقت · فاتورة · العميل (28) · النوع · الإجمالي · المدفوع · المتبقي | `createdAt`, `AppFormat.time(createdAt, ar.localeName)`, `id`, `customerName`, «آجل» when `isDebt` else «كاش», `total`, `collected`, `remaining` |
  | الأرباح | ملخص يومي | التاريخ · ربح المبيعات · المصروفات (red) · الصافي (bold) | per `days`: `day`, `salesProfit`, `expenses`, `net`; then «الإجمالي», `salesProfit`, `expenseTotal`, `net` |
  | | الأرباح بالفاتورة | التاريخ · فاتورة · التكلفة · السعر | per sale: `createdAt`, `id`, `cost`, `total` |
  | | المصروفات | التاريخ · الوصف (28) · المبلغ | `spentAt`, `title ?? expenseUntitled`, `amount` |

  Rows keep the models' order: the data source reads sales and expenses newest first, `days` sorts newest first, and
  the shortages list arrives as `runningLow` orders it.
- **No sums of its own.** Every number is a model's value or getter; the writer picks each cell's format from its type
  (Task 7), so an absent price or phone, `null`, is an empty cell, and a count stays ungrouped.
- `ar.localeName` is `'ar'`, so the time reads «2:14 م», in the same language as the rest of the file.
- `ExportKindText` sits in `view/widgets/`, as `ProductText` does in products, beside the card that labels its
  buttons with it.

How the tests work:
- `_plain` turns a decoded cell into a plain value (its text, an `int`, a `double`, a date at midnight or `null`), and
  `_rows` a sheet into a list of rows, so one `expect` pins a whole sheet, headers included. A whole amount reads back
  as an `int` and one with piasters as a `double`; Dart's `==` holds `0` and `0.0` equal, so a loose stock of 0 litres
  reads as `0`.
- The profit month: sale 1050 at 23:59:59 on 30 September (400 − 300 = 100) lands on the 30th; sale 1042 is the
  litre line, 3 L at 260 for 780, against the 615 that a per-litre `cost_snapshot` of 205 costs (Task 5's data source
  computes that `cost`), so 165; sale 1041 sold below cost, 250 against 280.50, so −30.50. An untitled expense of 150
  on the 28th makes an expense-only day, and «كهربا» costs 40 on the 25th. So «ملخص يومي» reads 30th 100 · 0 · 100,
  28th 0 · 150 · −150 and 25th 134.50 · 40 · 94.50, then «الإجمالي» 234.50 · 190 · 44.50.
- The sales file holds a part-paid آجل (1,000, 400 collected), a كاش sale (no payment rows, so `paid` is zero and it
  reads fully paid) and a paid-off آجل that still reads «آجل».
- The labels test goes in right after the strings test's `en`, and its two imports right before
  `app_localizations.dart`'s, so the edit leans only on the lines every strings test in the repo opens with.

- [ ] **Step 1: Write the failing tests**

`test/features/export/view/xlsx/export_sheets_test.dart`:

```dart
import 'package:excel_plus/excel_plus.dart' as xl;
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:oil/app/theme/app_colors.dart';
import 'package:oil/core/utils/money.dart';
import 'package:oil/features/export/model/export_data.dart';
import 'package:oil/features/export/view/xlsx/export_sheets.dart';
import 'package:oil/features/products/model/sale_mode.dart';
import 'package:oil/features/sales/model/expense.dart';
import 'package:oil/l10n/gen/app_localizations.dart';

import '../../../../support/debts.dart';
import '../../../../support/export.dart';
import '../../../../support/products.dart';
import '../../../../support/sales.dart';

final _ar = lookupAppLocalizations(const Locale('ar'));
final _today = DateTime(2026, 9, 25);
final _month = DateTime(2026, 9);

final _profits = ProfitsExport(
  month: _month,
  sales: [
    sampleExportSale(id: 1050, createdAt: DateTime(2026, 9, 30, 23, 59, 59)),
    sampleExportSale(
      id: 1042,
      createdAt: DateTime(2026, 9, 25, 14, 14),
      total: const Money.pounds(780),
      cost: const Money.pounds(615),
    ),
    sampleExportSale(
      id: 1041,
      createdAt: DateTime(2026, 9, 25, 10),
      isDebt: true,
      total: const Money.pounds(250),
      cost: const Money(28050),
    ),
  ],
  expenses: [
    Expense(
      id: 3,
      spentAt: DateTime(2026, 9, 28, 18),
      amount: const Money.pounds(150),
    ),
    Expense(
      id: 2,
      spentAt: DateTime(2026, 9, 25, 12),
      amount: const Money.pounds(40),
      title: 'كهربا',
    ),
  ],
);

Object? _plain(xl.Data? cell) => switch (cell?.value) {
  xl.TextCellValue(:final value) => value.text,
  xl.IntCellValue(:final value) => value,
  xl.DoubleCellValue(:final value) => value,
  final xl.DateCellValue date => date.asDateTimeLocal(),
  final other => other,
};

List<List<Object?>> _rows(ExportFile file, String sheet) => [
  for (final row in decodeXlsx(file.bytes)[sheet].rows)
    [for (final cell in row) _plain(cell)],
];

void main() {
  setUpAll(() async {
    await initializeDateFormatting();
  });

  test('each file is named for its button and its day or month', () {
    final files = [
      StockExport(day: _today, products: const []),
      ShortagesExport(day: _today, products: const []),
      CustomersExport(day: _today, customers: const []),
      SalesExport(month: _month, sales: const []),
      ProfitsExport(month: _month, sales: const [], expenses: const []),
    ];

    expect(
      [for (final data in files) exportFile(data, _ar).name],
      [
        'المخزون_25-09-2026.xlsx',
        'النواقص_25-09-2026.xlsx',
        'العملاء_25-09-2026.xlsx',
        'المبيعات_سبتمبر_2026.xlsx',
        'الأرباح_سبتمبر_2026.xlsx',
      ],
    );
  });

  test('the profit file holds 12\'s three sheets in order', () {
    final book = decodeXlsx(exportFile(_profits, _ar).bytes);

    expect(book.tables.keys, ['ملخص يومي', 'الأرباح بالفاتورة', 'المصروفات']);
  });

  test('the daily summary has a row per day, newest first, and the total', () {
    expect(_rows(exportFile(_profits, _ar), 'ملخص يومي'), [
      ['التاريخ', 'ربح المبيعات', 'المصروفات', 'الصافي'],
      [DateTime(2026, 9, 30), 100, 0, 100],
      [DateTime(2026, 9, 28), 0, 150, -150],
      [DateTime(2026, 9, 25), 134.5, 40, 94.5],
      ['الإجمالي', 234.5, 190, 44.5],
    ]);
  });

  test('the daily summary draws the expenses red and the net bold', () {
    final sheet = decodeXlsx(exportFile(_profits, _ar).bytes)['ملخص يومي'];
    xl.CellStyle style(String id) =>
        sheet.cell(xl.CellIndex.indexByString(id)).cellStyle!;

    expect(
      style('C2').fontColor,
      xl.ExcelColor.fromInt(AppColors.red700.toARGB32()),
    );
    expect(style('C2').isBold, isFalse);
    expect(style('D2').fontColor, xl.ExcelColor.black);
    expect(style('D2').isBold, isTrue);
    expect(style('B2').isBold, isFalse);
  });

  test('profit by invoice lists each sale\'s cost and price', () {
    expect(_rows(exportFile(_profits, _ar), 'الأرباح بالفاتورة'), [
      ['التاريخ', 'فاتورة', 'التكلفة', 'السعر'],
      [DateTime(2026, 9, 30), 1050, 300, 400],
      [DateTime(2026, 9, 25), 1042, 615, 780],
      [DateTime(2026, 9, 25), 1041, 280.5, 250],
    ]);
  });

  test('the expenses sheet words an untitled expense «مصروف»', () {
    expect(_rows(exportFile(_profits, _ar), 'المصروفات'), [
      ['التاريخ', 'الوصف', 'المبلغ'],
      [DateTime(2026, 9, 28), 'مصروف', 150],
      [DateTime(2026, 9, 25), 'كهربا', 40],
    ]);
  });

  test('an empty month keeps its headers and totals zero', () {
    final file = exportFile(
      ProfitsExport(
        month: DateTime(2026, 10),
        sales: const [],
        expenses: const [],
      ),
      _ar,
    );

    expect(file.name, 'الأرباح_أكتوبر_2026.xlsx');
    expect(_rows(file, 'ملخص يومي'), [
      ['التاريخ', 'ربح المبيعات', 'المصروفات', 'الصافي'],
      ['الإجمالي', 0, 0, 0],
    ]);
    expect(_rows(file, 'الأرباح بالفاتورة'), [
      ['التاريخ', 'فاتورة', 'التكلفة', 'السعر'],
    ]);
    expect(_rows(file, 'المصروفات'), [
      ['التاريخ', 'الوصف', 'المبلغ'],
    ]);
  });

  test('the sales file shows كاش fully paid and آجل with its collections', () {
    final file = exportFile(
      SalesExport(
        month: _month,
        sales: [
          sampleExportSale(
            id: 1043,
            createdAt: DateTime(2026, 9, 25, 14, 14),
            customerName: 'أحمد سعيد',
            isDebt: true,
            total: const Money.pounds(1000),
            paid: const Money.pounds(400),
          ),
          sampleExportSale(id: 1042),
          sampleExportSale(
            id: 1040,
            createdAt: DateTime(2026, 9, 24, 9, 5),
            customerName: 'محمود',
            isDebt: true,
            total: const Money(50050),
            paid: const Money(50050),
          ),
        ],
      ),
      _ar,
    );

    expect(_rows(file, 'المبيعات'), [
      [
        'التاريخ',
        'الوقت',
        'فاتورة',
        'العميل',
        'النوع',
        'الإجمالي',
        'المدفوع',
        'المتبقي',
      ],
      [
        DateTime(2026, 9, 25),
        '2:14 م',
        1043,
        'أحمد سعيد',
        'آجل',
        1000,
        400,
        600,
      ],
      [DateTime(2026, 9, 25), '10:00 ص', 1042, 'محمد', 'كاش', 400, 400, 0],
      [DateTime(2026, 9, 24), '9:05 ص', 1040, 'محمود', 'آجل', 500.5, 500.5, 0],
    ]);
  });

  test('the stock file leaves an absent price empty', () {
    final file = exportFile(
      StockExport(
        day: _today,
        products: [
          sampleProduct(name: 'Mobil Super 5W-30'),
          sampleProduct(
            id: 2,
            brand: 'Castrol',
            grade: 'GTX 20W-50',
            sizeMl: 1000,
            saleMode: SaleMode.whole,
            sealedQty: 18,
            looseMl: 0,
            minSealed: 0,
          ),
          sampleProduct(
            id: 3,
            brand: 'Shell',
            grade: 'Helix HX7',
            sizeMl: 20000,
            saleMode: SaleMode.liter,
            sealedQty: 1,
            looseMl: 7500,
          ),
        ],
      ),
      _ar,
    );

    expect(_rows(file, 'المخزون'), [
      [
        'الصنف',
        'المقفول',
        'لتر سايب',
        'حد النقص',
        'سعر الجركن/العبوة',
        'سعر اللتر',
      ],
      ['\u2068Mobil Super 5W-30\u2069 — 4 لتر', 12, 2.5, 3, 950, 260],
      ['\u2068Castrol GTX 20W-50\u2069 — 1 لتر', 18, 0, 0, 950, null],
      ['\u2068Shell Helix HX7\u2069 — 20 لتر', 1, 7.5, 3, null, 260],
    ]);
    expect(decodeXlsx(file.bytes)['المخزون'].getColumnWidths, {
      0: 28.0,
      1: 12.0,
      2: 12.0,
      3: 12.0,
      4: 12.0,
      5: 12.0,
    });
  });

  test('the shortages file adds the stock line', () {
    final file = exportFile(
      ShortagesExport(
        day: _today,
        products: [
          sampleProduct(sealedQty: -2, looseMl: 0),
          sampleProduct(id: 2, sealedQty: 2),
        ],
      ),
      _ar,
    );

    expect(_rows(file, 'النواقص'), [
      [
        'الصنف',
        'المقفول',
        'لتر سايب',
        'حد النقص',
        'سعر الجركن/العبوة',
        'سعر اللتر',
        'المخزون',
      ],
      [
        '\u2068Mobil 5W-30\u2069 — 4 لتر',
        -2,
        0,
        3,
        950,
        260,
        'سالب جركنين · 0 لتر سايب · راجع العدّ',
      ],
      [
        '\u2068Mobil 5W-30\u2069 — 4 لتر',
        2,
        2.5,
        3,
        950,
        260,
        'جركنين · 2.5 لتر سايب',
      ],
    ]);
    expect(decodeXlsx(file.bytes)['النواقص'].getColumnWidth(6), 34.0);
  });

  test('the customers file leaves an absent phone empty', () {
    final file = exportFile(
      CustomersExport(
        day: _today,
        customers: [
          sampleStatement(),
          sampleStatement(
            customer: sampleCustomer(id: 3, name: 'محمد'),
            open: const [],
            payments: const [],
          ),
        ],
      ),
      _ar,
    );

    expect(_rows(file, 'العملاء'), [
      ['اسم العميل', 'التليفون', 'المتبقي عليه', 'الفواتير المفتوحة'],
      ['أحمد سعيد', '01012345678', 1300, 2],
      ['محمد', null, 0, 0],
    ]);
  });
}
```

`test/features/export/export_strings_test.dart`: replace

```dart
import 'package:oil/l10n/gen/app_localizations.dart';
```

with

```dart
import 'package:oil/features/export/model/export_kind.dart';
import 'package:oil/features/export/view/widgets/export_text.dart';
import 'package:oil/l10n/gen/app_localizations.dart';
```

and replace

```dart
  final en = lookupAppLocalizations(const Locale('en'));
```

with

```dart
  final en = lookupAppLocalizations(const Locale('en'));

  test('the five buttons are labelled in 09\'s order', () {
    expect(
      [for (final kind in ExportKind.values) kind.label(ar)],
      ['المخزون', 'النواقص', 'العملاء', 'المبيعات', 'الأرباح'],
    );
    expect(
      [for (final kind in ExportKind.values) kind.label(en)],
      ['Stock', 'Shortages', 'Customers', 'Sales', 'Profits'],
    );
  });
```

- [ ] **Step 2: Run them to see them fail**

Run: `flutter test test/features/export/view/xlsx/export_sheets_test.dart test/features/export/export_strings_test.dart`
Expected: both files fail to load: the first with `Error: Error when reading
'lib/features/export/view/xlsx/export_sheets.dart': No such file or directory`, `Error: Type 'ExportFile' not
found.` and `Error: Method not found: 'exportFile'.`, the second with `Error: Error when reading
'lib/features/export/view/widgets/export_text.dart': No such file or directory` and `Error: The method 'label' isn't
defined for the type 'ExportKind'.`; then `Some tests failed.`

- [ ] **Step 3: The labels** — `lib/features/export/view/widgets/export_text.dart`

```dart
import '../../../../l10n/gen/app_localizations.dart';
import '../../model/export_kind.dart';

extension ExportKindText on ExportKind {
  String label(AppLocalizations l10n) => switch (this) {
    ExportKind.stock => l10n.exportStock,
    ExportKind.shortages => l10n.exportShortages,
    ExportKind.customers => l10n.homeCustomers,
    ExportKind.sales => l10n.navSales,
    ExportKind.profits => l10n.exportProfits,
  };
}
```

- [ ] **Step 4: The five files** — `lib/features/export/view/xlsx/export_sheets.dart`

```dart
import 'dart:typed_data';

import '../../../../core/utils/app_format.dart';
import '../../../../l10n/gen/app_localizations.dart';
import '../../../debts/model/statement.dart';
import '../../../products/model/product.dart';
import '../../../products/view/widgets/product_text.dart';
import '../../model/export_data.dart';
import '../../model/export_sale.dart';
import '../widgets/export_text.dart';
import 'xlsx_writer.dart';

typedef ExportFile = ({String name, Uint8List bytes});

const _nameWidth = 28.0;
const _stockLineWidth = 34.0;

ExportFile exportFile(ExportData data, AppLocalizations ar) {
  final stem = data.kind.label(ar);
  final (period, sheets) = switch (data) {
    StockExport(:final day, :final products) => (
      AppFormat.fileDate(day),
      [_products(stem, products, ar)],
    ),
    ShortagesExport(:final day, :final products) => (
      AppFormat.fileDate(day),
      [_products(stem, products, ar, withStock: true)],
    ),
    CustomersExport(:final day, :final customers) => (
      AppFormat.fileDate(day),
      [_customers(stem, customers, ar)],
    ),
    SalesExport(:final month, :final sales) => (
      AppFormat.fileMonth(month),
      [_sales(stem, sales, ar)],
    ),
    ProfitsExport profits => (
      AppFormat.fileMonth(profits.month),
      _profits(profits, ar),
    ),
  };
  return (name: '${stem}_$period.xlsx', bytes: buildXlsx(sheets));
}

XlsxSheet _products(
  String name,
  List<Product> products,
  AppLocalizations ar, {
  bool withStock = false,
}) => XlsxSheet(
  name,
  columns: [
    XlsxColumn(ar.saleLineProduct, width: _nameWidth),
    XlsxColumn(ar.exportSealed),
    XlsxColumn(ar.looseLitres),
    XlsxColumn(ar.minSealed),
    XlsxColumn(ar.exportUnitPrice),
    XlsxColumn(ar.literPrice),
    if (withStock) XlsxColumn(ar.exportStock, width: _stockLineWidth),
  ],
  rows: [
    for (final product in products)
      [
        product.sizedTitle(ar),
        product.sealedQty,
        product.looseMl / 1000,
        product.minSealed,
        product.wholePrice,
        product.literPrice,
        if (withStock) product.stockLine(ar),
      ],
  ],
);

XlsxSheet _customers(
  String name,
  List<Statement> customers,
  AppLocalizations ar,
) => XlsxSheet(
  name,
  columns: [
    XlsxColumn(ar.newSaleCustomer, width: _nameWidth),
    XlsxColumn(ar.shopPhone),
    XlsxColumn(ar.statementOwes),
    XlsxColumn(ar.openInvoicesHeader),
  ],
  rows: [
    for (final statement in customers)
      [
        statement.customer.name,
        statement.customer.phone,
        statement.remaining,
        statement.open.length,
      ],
  ],
);

XlsxSheet _sales(String name, List<ExportSale> sales, AppLocalizations ar) =>
    XlsxSheet(
      name,
      columns: [
        XlsxColumn(ar.invoiceDate),
        XlsxColumn(ar.exportTime),
        XlsxColumn(ar.exportInvoice),
        XlsxColumn(ar.invoiceCustomer, width: _nameWidth),
        XlsxColumn(ar.exportSaleType),
        XlsxColumn(ar.total),
        XlsxColumn(ar.invoicePaid),
        XlsxColumn(ar.invoiceRemaining),
      ],
      rows: [
        for (final sale in sales)
          [
            sale.createdAt,
            AppFormat.time(sale.createdAt, ar.localeName),
            sale.id,
            sale.customerName,
            sale.isDebt ? ar.saleBadgeDebt : ar.saleBadgeCash,
            sale.total,
            sale.collected,
            sale.remaining,
          ],
      ],
    );

List<XlsxSheet> _profits(ProfitsExport profits, AppLocalizations ar) => [
  XlsxSheet(
    ar.exportDaily,
    columns: [
      XlsxColumn(ar.invoiceDate),
      XlsxColumn(ar.exportSalesProfit),
      XlsxColumn(ar.exportExpenses, red: true),
      XlsxColumn(ar.exportNet, bold: true),
    ],
    rows: [
      for (final day in profits.days)
        [day.day, day.salesProfit, day.expenses, day.net],
    ],
    total: [ar.total, profits.salesProfit, profits.expenseTotal, profits.net],
  ),
  XlsxSheet(
    ar.exportProfitByInvoice,
    columns: [
      XlsxColumn(ar.invoiceDate),
      XlsxColumn(ar.exportInvoice),
      XlsxColumn(ar.cost),
      XlsxColumn(ar.invoicePrice),
    ],
    rows: [
      for (final sale in profits.sales)
        [sale.createdAt, sale.id, sale.cost, sale.total],
    ],
  ),
  XlsxSheet(
    ar.exportExpenses,
    columns: [
      XlsxColumn(ar.invoiceDate),
      XlsxColumn(ar.expenseTitle, width: _nameWidth),
      XlsxColumn(ar.amount),
    ],
    rows: [
      for (final expense in profits.expenses)
        [expense.spentAt, expense.title ?? ar.expenseUntitled, expense.amount],
    ],
  ),
];
```

- [ ] **Step 5: Run the tests to see them pass**

Run: `flutter test test/features/export/view/xlsx/export_sheets_test.dart`
Expected: `+11: All tests passed!`

Run: `flutter test test/features/export/export_strings_test.dart`
Expected: `+4: All tests passed!` (Task 4's three, and the labels).

- [ ] **Step 6: Verify**

Run: `flutter analyze`
Expected: `No issues found!`

Run: `flutter test`
Expected: `+1114: All tests passed!` (11 sheet tests and the labels test).

- [ ] **Step 7: Format and commit**

```bash
dart format lib/features/export/view test/features/export/view/xlsx test/features/export/export_strings_test.dart
git add lib/features/export/view test/features/export/view/xlsx test/features/export/export_strings_test.dart
git commit -m "Lay out the five export files" -m "exportFile names each file after its button and its period (المخزون_25-09-2026.xlsx, الأرباح_سبتمبر_2026.xlsx) and lays its sheets out from the models: the profit file's «ملخص يومي» (one row per day, newest first, then «الإجمالي»), «الأرباح بالفاتورة» and «المصروفات», and one sheet each for stock, shortages, customers and sales. Every number is a model's value: the sheets add no sums of their own. An absent price or phone is an empty cell, an untitled expense reads «مصروف», and «النوع» reads آجل or كاش by is_debt. ExportKindText labels the five buttons and names the files." -m "Refs #22" -m "Co-Authored-By: Claude Opus 5.5 (1M context) <noreply@anthropic.com>"
```

---

### Task 9: The export card

**Files:**
- Create: `lib/features/export/view/widgets/export_card.dart`
- Modify: `test/support/export.dart` (adds `mockShare` and `settleShare`)
- Test: `test/features/export/view/widgets/export_card_test.dart` (new)

No strings change in Task 9: Task 4 added `exportTitle`, Task 8's `ExportKindText.label` names the five buttons
(`exportStock`, `exportShortages`, `homeCustomers`, `navSales`, `exportProfits`), and `genericError` and
`databaseError` already exist. `package:share_plus/share_plus.dart` is imported here and nowhere else in `lib/`.

**Interfaces:**
- Consumes: `ExportKind`, `ExportData` and `ProfitsExport(month:, sales:, expenses:)` (Task 5); `ExportCubit`
  (`export(kind)`, `done()`), `ExportState` (`status`, `kind`, `data`, `failure`, `isBusy`) and `ExportStatus`
  (Task 6); `ExportKindText.label(l10n)` and `ExportFile exportFile(ExportData data, AppLocalizations ar)`, whose
  `name` is «الأرباح_سبتمبر_2026.xlsx» for September 2026's profits (Task 8); `CustomElevatedButton.iconSize` and the
  tonal button's icon in the tone's colour (Task 3); `l10n.exportTitle` (Task 4); `SharePlus`, `ShareParams` and
  `XFile` from share_plus 13.3.1 (Task 1); in `test/support/export.dart`, `sampleExportSale()` (Task 5),
  `FakeExportCubit()` with `exported`, `doneCalls` and `push(state)` (Task 6) and `decodeXlsx(bytes)` (Task 7); the
  kit's `SectionCard`, `SectionHeader`, `CustomElevatedButton` and `CustomSnackBar`; `AppIcons.spreadsheet`,
  `AppTone.success`, `AppSpacing`, `TS.bold13`; `Failure.localized`; `testApp`, `testLocales`, `loadAppFonts`,
  `expectMeetsGuidelines` and `settleSnackBar`.
- Produces:
  - `class ExportCard extends StatelessWidget` with `const ExportCard({super.key})`. It reads `ExportCubit` from
    context; Task 10's settings branch provides it with `BlocProvider(create: (_) => sl<ExportCubit>(), child: const
    ExportCard())`.
  - `const xlsxMimeType = 'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet'`, top-level in the
    same file.
  - In `test/support/export.dart`: `List<MethodCall> mockShare({PlatformException? error})` and
    `Future<void> settleShare(WidgetTester tester, List<MethodCall> calls)`. Task 10's router test uses both.

Layout (spec "The card (09)", D3, D8, D9):
- A `BlocListener` on status changes: `ready` shares `state.data!`; `failed` shows `failure.localized(l10n)` in
  `CustomSnackBar.showError`. Success says nothing: the share sheet is the confirmation.
- `SectionCard` around a stretched `Column` spaced `s12`: `SectionHeader(title: exportTitle)`, then the private
  `_ExportButtons`, the reactive leaf (state-management-patterns.md, "Rebuild scoping"). Its `BlocBuilder` rebuilds
  only when `isBusy` or `kind` changes, so `inProgress` → `ready` redraws nothing.
- The grid: a `LayoutBuilder` measures the widest of the five labels in `TS.bold13` at the ambient text scale, adds
  the icon (`CustomElevatedButton.iconSize`), Flutter's icon gap (`s8`; 4 at 2× text, so the sum errs wide) and the
  theme's padding (`s16 * 2`), and fits as many equal columns as that allows, at most three. Each button is
  `width: each`, so a spinner replacing a label moves nothing; a button narrower than its label would wrap the label
  inside the kit's `Flexible` and report no overflow, which the measure prevents.
- Every button is `tonal`, `success`, `compact` with `AppIcons.spreadsheet`. While busy all five are disabled and the
  tapped one (`state.kind`) shows the kit's spinner. `ready` counts as busy, so they stay disabled until `_share`
  calls `done()`.
- `_share` reads the Cubit and `l10n` before its first `await`, builds the file with
  `lookupAppLocalizations(const Locale('ar'))` (always Arabic), and shares `XFile.fromData(bytes, mimeType:
  xlsxMimeType)` with `fileNameOverrides: [name]`. share_plus writes the bytes to
  `getTemporaryDirectory()/<uuid>/<name>`, and on Android sends the mime that `mime` 2.1.0 gives `.xlsx`, which
  equals `xlsxMimeType`. The share's result is ignored, as the invoice's is; an untyped `catch` shows
  `genericError` while mounted; `done()` follows either way while mounted.

How the tests work:
- `pump` sets the surface to `width` × 900 at 1 dp per pixel and provides a `FakeExportCubit` above `testApp`,
  whose framed page pads 16 on each side; with `SectionCard`'s 14, the `Wrap` is `width − 60` wide, which every grid
  case pins first.
- `mockShare` answers `getTemporaryDirectory` on `plugins.flutter.io/path_provider` with a fresh
  `Directory.systemTemp.createTempSync()`, records every `share` call on `dev.fluttercommunity.plus/share` (its
  arguments are `paths` and `mimeTypes`), throws `error` when given one, and in `addTearDown` clears both handlers
  and deletes the directory. `SharePlatform.instance` and `PathProviderPlatform.instance` default to their method
  channels under `flutter test`, because no plugin registrant runs.
- `settleShare` alternates 10 ms of real time in `tester.runAsync` with `tester.pump()` until the share channel has a
  call (at most 100 rounds), then pumps once more for `done()` and the snackbar. Both halves are needed: share_plus's
  `Directory.create` and `File.writeAsBytes` complete only on the real event loop, but the `BlocListener` subscribed
  inside the test's fake-async zone, so `_share` and every continuation it schedules wait in that zone's microtask
  queue until a pump. Probed: a push then `pump()` → 0 calls; a push inside `runAsync` with a 200 ms real delay, then
  `pump()` → 0 calls; the alternation → the call and `done()` after 7 rounds.
- The share test pins Review Focus 4 at the card: one `pump()` after the pushed `ready` shows all five buttons
  disabled while the share is under way, and after `done()` all five are enabled again. It reads the file back from
  the path the channel received and decodes it with `decodeXlsx`: 12's three sheets, in order.
- `FakeExportCubit.done()` counts the call and emits the idle state, as the real one does (Task 6), so after the
  refused share the five buttons are enabled again and the spinner is gone before `settleSnackBar`. The real
  `done()` returning to idle is Task 6's test.
- `_expectOneLine` asks the label's `RenderParagraph` for its boxes over the whole label: one line gives one box,
  and «المبيعات» squeezed into an 80-wide compact button gives three (probed). The paragraph's height is not
  compared with a line's: layout snaps it to 20.0 where the caret's line is 20.02.
- Rows, measured with Cairo: in Arabic three per row from 406 dp (412: 3-2; 390 and 320: 2-2-1; 360 at 2×: one per
  row), in English from 433 dp (412 and 390: 2-2-1; 360 at 2×: one per row), as spec D9 predicts. The English 2×
  case is one more than the spec's list, so Review Focus 5's 2× text is pinned in both languages.
- `expectMeetsGuidelines` runs at 390 dp in both languages: the compact buttons are 36 tall inside the theme's padded
  48 tap targets, and the `Wrap`'s 8 dp run spacing keeps them apart.

- [ ] **Step 1: Add the share mocks to `test/support/export.dart`**

`flutter/services.dart` exports `Uint8List`, so `dart:typed_data` would become an `unnecessary_import`; `dart:io`
takes its place.

Replace:

```dart
import 'dart:typed_data';

import 'package:excel_plus/excel_plus.dart' as xl;
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:mocktail/mocktail.dart';
```

with:

```dart
import 'dart:io';

import 'package:excel_plus/excel_plus.dart' as xl;
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
```

Replace:

```dart
xl.Excel decodeXlsx(Uint8List bytes) => xl.Excel.decodeBytes(bytes);
```

with:

```dart
xl.Excel decodeXlsx(Uint8List bytes) => xl.Excel.decodeBytes(bytes);

const _pathProvider = MethodChannel('plugins.flutter.io/path_provider');
const _share = MethodChannel('dev.fluttercommunity.plus/share');

List<MethodCall> mockShare({PlatformException? error}) {
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  final temp = Directory.systemTemp.createTempSync();
  final calls = <MethodCall>[];
  messenger
    ..setMockMethodCallHandler(
      _pathProvider,
      (call) async => call.method == 'getTemporaryDirectory' ? temp.path : null,
    )
    ..setMockMethodCallHandler(_share, (call) async {
      calls.add(call);
      if (error != null) throw error;
      return null;
    });
  addTearDown(() {
    messenger
      ..setMockMethodCallHandler(_pathProvider, null)
      ..setMockMethodCallHandler(_share, null);
    temp.deleteSync(recursive: true);
  });
  return calls;
}

Future<void> settleShare(WidgetTester tester, List<MethodCall> calls) async {
  for (var round = 0; round < 100 && calls.isEmpty; round++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 10)),
    );
    await tester.pump();
  }
  await tester.pump();
}
```

- [ ] **Step 2: Write the failing tests**

`test/features/export/view/widgets/export_card_test.dart`:

```dart
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:oil/app/theme/app_icons.dart';
import 'package:oil/app/theme/app_tone.dart';
import 'package:oil/core/constants/app_locales.dart';
import 'package:oil/core/error/failures.dart';
import 'package:oil/core/widgets/custom_elevated_button.dart';
import 'package:oil/features/export/model/export_data.dart';
import 'package:oil/features/export/model/export_kind.dart';
import 'package:oil/features/export/view/widgets/export_card.dart';
import 'package:oil/features/export/view_model/export_cubit.dart';
import 'package:oil/features/export/view_model/export_state.dart';

import '../../../../support/export.dart';
import '../../../../support/pump_app.dart';

const _arabic = ['المخزون', 'النواقص', 'العملاء', 'المبيعات', 'الأرباح'];
const _english = ['Stock', 'Shortages', 'Customers', 'Sales', 'Profits'];

final _buttons = find.byType(CustomElevatedButton);

final _ready = ExportState(
  status: ExportStatus.ready,
  kind: ExportKind.profits,
  data: ProfitsExport(
    month: DateTime(2026, 9),
    sales: [sampleExportSale()],
    expenses: const [],
  ),
);

List<int> _perRow(WidgetTester tester) {
  final rows = <double, int>{};
  for (var index = 0; index < ExportKind.values.length; index++) {
    final top = tester.getTopLeft(_buttons.at(index)).dy;
    rows[top] = (rows[top] ?? 0) + 1;
  }
  return rows.values.toList();
}

void _expectOneLine(WidgetTester tester, String label) {
  final paragraph = tester.renderObject<RenderParagraph>(find.text(label));
  expect(
    paragraph.getBoxesForSelection(
      TextSelection(baseOffset: 0, extentOffset: label.length),
    ),
    hasLength(1),
    reason: label,
  );
}

void main() {
  setUpAll(loadAppFonts);

  Future<FakeExportCubit> pump(
    WidgetTester tester, {
    double width = 412,
    Locale locale = AppLocales.arabic,
    double textScale = 1,
  }) async {
    tester.view.physicalSize = Size(width, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final cubit = FakeExportCubit();
    addTearDown(cubit.close);
    await tester.pumpWidget(
      BlocProvider<ExportCubit>.value(
        value: cubit,
        child: testApp(
          const ExportCard(),
          locale: locale,
          textScale: textScale,
        ),
      ),
    );
    return cubit;
  }

  for (final locale in testLocales) {
    final arabic = locale.languageCode == 'ar';
    final labels = arabic ? _arabic : _english;

    testWidgets(
      'shows the title and the five labels in order, ${locale.languageCode}',
      (tester) async {
        await pump(tester, locale: locale);

        expect(
          find.text(arabic ? 'تصدير Excel' : 'Export to Excel'),
          findsOneWidget,
        );
        final buttons = tester.widgetList<CustomElevatedButton>(_buttons);
        expect([
          for (final button in buttons) (button.child as Text).data,
        ], labels);
        for (final button in buttons) {
          expect(button.icon, AppIcons.spreadsheet);
          expect(button.variant, ButtonVariant.tonal);
          expect(button.tone, AppTone.success);
          expect(button.size, ButtonSize.compact);
        }
      },
    );

    testWidgets('meets the guidelines at 390 wide, ${locale.languageCode}', (
      tester,
    ) async {
      await pump(tester, width: 390, locale: locale);

      expect(tester.takeException(), isNull);
      await expectMeetsGuidelines(tester);
    });
  }

  testWidgets('a tap exports its kind', (tester) async {
    final cubit = await pump(tester);

    for (final label in _arabic) {
      await tester.tap(find.text(label));
    }

    expect(cubit.exported, ExportKind.values);
  });

  testWidgets('busy disables all five and spins the tapped one', (
    tester,
  ) async {
    final cubit = await pump(tester);

    cubit.push(
      const ExportState(
        status: ExportStatus.inProgress,
        kind: ExportKind.sales,
      ),
    );
    await tester.pump();

    final buttons = tester.widgetList<CustomElevatedButton>(_buttons);
    expect([
      for (final button in buttons) button.onPressed,
    ], everyElement(isNull));
    expect(
      [for (final button in buttons) button.isLoading],
      [false, false, false, true, false],
    );
    expect(
      find.descendant(
        of: _buttons.at(3),
        matching: find.byType(CircularProgressIndicator),
      ),
      findsOneWidget,
    );
    expect(find.text('المبيعات'), findsNothing);

    await tester.tap(find.text('المخزون'));
    expect(cubit.exported, isEmpty);
  });

  testWidgets('ready shares the file, then calls done', (tester) async {
    final calls = mockShare();
    final cubit = await pump(tester);

    cubit.push(_ready);
    await tester.pump();

    expect([
      for (final button in tester.widgetList<CustomElevatedButton>(_buttons))
        button.onPressed,
    ], everyElement(isNull));

    await settleShare(tester, calls);

    expect(calls, hasLength(1));
    expect(calls.single.method, 'share');
    final paths = calls.single.arguments['paths'] as List;
    final path = paths.single as String;
    expect(path, endsWith('/الأرباح_سبتمبر_2026.xlsx'));
    expect(calls.single.arguments['mimeTypes'], [xlsxMimeType]);
    expect(decodeXlsx(File(path).readAsBytesSync()).tables.keys, [
      'ملخص يومي',
      'الأرباح بالفاتورة',
      'المصروفات',
    ]);
    expect(cubit.doneCalls, 1);
    expect(find.text('حصلت مشكلة، حاول تاني'), findsNothing);
    expect([
      for (final button in tester.widgetList<CustomElevatedButton>(_buttons))
        button.onPressed,
    ], everyElement(isNotNull));
  });

  testWidgets('a refused share shows the generic error and calls done', (
    tester,
  ) async {
    final calls = mockShare(error: PlatformException(code: 'refused'));
    final cubit = await pump(tester);

    cubit.push(_ready);
    await settleShare(tester, calls);

    expect(calls, hasLength(1));
    expect(find.text('حصلت مشكلة، حاول تاني'), findsOneWidget);
    expect(cubit.doneCalls, 1);
    expect([
      for (final button in tester.widgetList<CustomElevatedButton>(_buttons))
        button.onPressed,
    ], everyElement(isNotNull));
    await settleSnackBar(tester);
  });

  testWidgets('a failed export shows the localized failure', (tester) async {
    final cubit = await pump(tester);

    cubit.push(
      const ExportState(
        status: ExportStatus.failed,
        kind: ExportKind.stock,
        failure: DatabaseFailure('x'),
      ),
    );
    await tester.pump();

    expect(find.text('حصلت مشكلة في بيانات المحل، حاول تاني'), findsOneWidget);
    expect([
      for (final button in tester.widgetList<CustomElevatedButton>(_buttons))
        button.onPressed,
    ], everyElement(isNotNull));
    await settleSnackBar(tester);
  });

  for (final (locale, width, textScale, rows) in [
    (AppLocales.arabic, 412.0, 1.0, [3, 2]),
    (AppLocales.arabic, 390.0, 1.0, [2, 2, 1]),
    (AppLocales.arabic, 320.0, 1.0, [2, 2, 1]),
    (AppLocales.arabic, 360.0, 2.0, [1, 1, 1, 1, 1]),
    (AppLocales.english, 412.0, 1.0, [2, 2, 1]),
    (AppLocales.english, 390.0, 1.0, [2, 2, 1]),
    (AppLocales.english, 360.0, 2.0, [1, 1, 1, 1, 1]),
  ]) {
    testWidgets(
      '${locale.languageCode} at $width wide and ${textScale}x: $rows, equal widths, one line each',
      (tester) async {
        await pump(tester, width: width, locale: locale, textScale: textScale);

        expect(tester.getSize(find.byType(Wrap)).width, width - 60);
        expect(_perRow(tester), rows);
        final widths = {
          for (var index = 0; index < ExportKind.values.length; index++)
            tester.getSize(_buttons.at(index)).width,
        };
        expect(widths, hasLength(1));
        for (final label in locale.languageCode == 'ar' ? _arabic : _english) {
          _expectOneLine(tester, label);
        }
        expect(tester.takeException(), isNull);
      },
    );
  }
}
```

- [ ] **Step 3: Run the tests to see them fail**

Run: `flutter test test/features/export/view/widgets/export_card_test.dart`
Expected: compilation fails with `Error when reading 'lib/features/export/view/widgets/export_card.dart': No such
file or directory`, `Couldn't find constructor 'ExportCard'` and `Undefined name 'xlsxMimeType'`.

- [ ] **Step 4: Write the card**

`lib/features/export/view/widgets/export_card.dart`:

```dart
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:share_plus/share_plus.dart';

import '../../../../app/theme/app_icons.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_tone.dart';
import '../../../../app/theme/typography_styles.dart';
import '../../../../core/constants/locale_info.dart';
import '../../../../core/presentation/utils/enum_localization.dart';
import '../../../../core/widgets/custom_elevated_button.dart';
import '../../../../core/widgets/custom_snackbar.dart';
import '../../../../core/widgets/section_card.dart';
import '../../../../core/widgets/section_header.dart';
import '../../../../l10n/gen/app_localizations.dart';
import '../../model/export_data.dart';
import '../../model/export_kind.dart';
import '../../view_model/export_cubit.dart';
import '../../view_model/export_state.dart';
import '../xlsx/export_sheets.dart';
import 'export_text.dart';

const xlsxMimeType =
    'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet';

class ExportCard extends StatelessWidget {
  const ExportCard({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocListener<ExportCubit, ExportState>(
      listenWhen: (previous, current) => previous.status != current.status,
      listener: (context, state) {
        switch (state.status) {
          case ExportStatus.ready:
            _share(context, state.data!);
          case ExportStatus.failed:
            CustomSnackBar.showError(
              context,
              message:
                  state.failure?.localized(context.l10n) ??
                  context.l10n.genericError,
            );
          default:
            break;
        }
      },
      child: SectionCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: AppSpacing.s12,
          children: [
            SectionHeader(title: context.l10n.exportTitle),
            const _ExportButtons(),
          ],
        ),
      ),
    );
  }

  Future<void> _share(BuildContext context, ExportData data) async {
    final cubit = context.read<ExportCubit>();
    final l10n = context.l10n;
    try {
      final file = exportFile(data, lookupAppLocalizations(const Locale('ar')));
      await SharePlus.instance.share(
        ShareParams(
          files: [XFile.fromData(file.bytes, mimeType: xlsxMimeType)],
          fileNameOverrides: [file.name],
        ),
      );
    } catch (_) {
      if (context.mounted) {
        CustomSnackBar.showError(context, message: l10n.genericError);
      }
    }
    if (context.mounted) cubit.done();
  }
}

class _ExportButtons extends StatelessWidget {
  const _ExportButtons();

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return BlocBuilder<ExportCubit, ExportState>(
      buildWhen: (previous, current) =>
          previous.isBusy != current.isBusy || previous.kind != current.kind,
      builder: (context, state) => LayoutBuilder(
        builder: (context, constraints) {
          final width = constraints.maxWidth;
          final least = _leastButtonWidth(context);
          final columns = ((width + AppSpacing.s8) ~/ (least + AppSpacing.s8))
              .clamp(1, 3);
          final each = ((width - AppSpacing.s8 * (columns - 1)) / columns)
              .floorToDouble();
          return Wrap(
            spacing: AppSpacing.s8,
            runSpacing: AppSpacing.s8,
            children: [
              for (final kind in ExportKind.values)
                CustomElevatedButton(
                  width: each,
                  variant: ButtonVariant.tonal,
                  tone: AppTone.success,
                  size: ButtonSize.compact,
                  icon: AppIcons.spreadsheet,
                  isLoading: state.isBusy && state.kind == kind,
                  onPressed: state.isBusy
                      ? null
                      : () => context.read<ExportCubit>().export(kind),
                  child: Text(kind.label(l10n)),
                ),
            ],
          );
        },
      ),
    );
  }

  double _leastButtonWidth(BuildContext context) {
    final l10n = context.l10n;
    final painter = TextPainter(
      textDirection: Directionality.of(context),
      textScaler: MediaQuery.textScalerOf(context),
    );
    var widest = 0.0;
    for (final kind in ExportKind.values) {
      painter
        ..text = TextSpan(text: kind.label(l10n), style: TS.bold13)
        ..layout();
      widest = max(widest, painter.width);
    }
    painter.dispose();
    return (widest +
            CustomElevatedButton.iconSize +
            AppSpacing.s8 +
            AppSpacing.s16 * 2)
        .ceilToDouble();
  }
}
```

- [ ] **Step 5: Run the tests to see them pass**

Run: `flutter test test/features/export/view/widgets/export_card_test.dart`
Expected: `+16: All tests passed!` (two per language for the labels and the guidelines, the tap, busy, the share,
the refused share, the failure, and seven grid cases).

Run: `flutter analyze`
Expected: `No issues found!`

Run: `flutter test`
Expected: `+1130: All tests passed!` (1114 after Task 8, and these 16). `ExportCard` is not on any screen yet, so no
other test changes.

- [ ] **Step 6: Format and commit**

```bash
dart format lib/features/export/view/widgets test/support/export.dart test/features/export/view/widgets
git add lib/features/export/view/widgets/export_card.dart test/support/export.dart test/features/export/view/widgets
git commit -m "Add 09's export card: five buttons that each share one xlsx" -m "ExportCard draws «تصدير Excel» and the five buttons, «المخزون، النواقص، العملاء، المبيعات، الأرباح», as tonal success buttons of equal width, as many per row as fit the widest label on one line, at most three. A tap exports that kind; while ExportCubit is busy, including ready, all five are disabled and the tapped one spins. Ready builds the Arabic file and shares it through share_plus with its name and the xlsx mime, then calls done(); a refused share shows the generic error, and a failed load the localized failure. The tests mock path_provider and the share channel, and settleShare alternates runAsync with pump, since the listener's work waits in the fake zone while share_plus writes the file with real I/O." -m "Refs #22" -m "Co-Authored-By: Claude Opus 5.5 (1M context) <noreply@anthropic.com>"
```

---

### Task 10: 09's slot and the router

**Files:**
- Modify: `lib/features/settings/view/settings_view.dart`, `lib/app/routes/app_router.dart`
- Test: `test/features/settings/view/settings_view_test.dart`, `test/app/routes/app_router_test.dart` (both updated)

No strings change in Task 10: the card's «تصدير Excel» and «المخزون» are Task 4's, and the gallery row's «معرض
المكونات» exists. No earlier task edits these four files, so every "replace" below matches them as they are at the
start of the branch.

**Interfaces:**
- Consumes: `ExportCard` and `xlsxMimeType` (`lib/features/export/view/widgets/export_card.dart`, Task 9);
  `ExportCubit`, registered as a factory by `initExport()` after `initHome()` (Task 6), so `initTestDependencies()`
  provides it; `ExportKindText.label` naming the stock button and its file «المخزون», and the stock file's one sheet
  «المخزون» with الصنف (`sizedTitle`) as its first column (Task 8); `AppFormat.fileDate` (Task 1); `mockShare()` and
  `settleShare(tester, calls)` (Task 9) and `decodeXlsx(Uint8List)` (Task 7) from `test/support/export.dart`;
  `sampleDraft()`
  (`test/support/products.dart`); `FakeSettingsCubit` with `push(state)` (`test/support/settings.dart`);
  `app_router_test.dart`'s `pumpRouter`, which provides `sl<LocaleCubit>()` and `sl<SettingsCubit>()`; `testApp`,
  `navLabel` and `initTestDependencies`.
- Produces: `class SettingsView extends StatelessWidget` with `final Widget? extraCard;` and
  `const SettingsView({super.key, this.extraCard})`; the settings branch builds
  `SettingsView(extraCard: BlocProvider(create: (_) => sl<ExportCubit>(), child: const ExportCard()))`. Task 11
  documents both.

How it behaves (spec D1, "Base"):
- `SettingsView` hands `extraCard` to `_SettingsBody`, which draws it after the preferences card, `AppSpacing.s12`
  below it (kit D7), and before the debug gallery row. `_SettingsBody` is built only for `SettingsLoaded`, so the card
  shows only while settings are loaded; a null `extraCard` adds nothing. The collection `if` matches
  `extraCard case final card?`, because a public field does not promote.
- Settings stays a leaf: it imports no other feature, and the router is the one place that names the card. The branch
  view is built once by `AppRouter.create()`, as the other four are; its `BlocProvider` creates `ExportCubit` when the
  card first reads it and closes it when the card leaves the tree (spec Risks: a card scrolled out of the
  `ListView`'s cache is disposed with its Cubit). `SettingsView` is no longer `const` at the router.

How the tests work:
- `settings_view_test`'s `pump` takes `extraCard` and passes it through. The new tests give it a keyed 40 dp
  `SizedBox`, not `ExportCard`, so settings' tests never mount export. The first pins "only while loaded" (nothing
  under `SettingsLoading`, then the card after a push) and the order: the card's top is the preferences card's bottom
  plus `s12`, and the gallery row's top is the card's bottom plus `s12`. The second pins that null adds nothing:
  three `DividedList`s, the gallery row `s12` under the preferences card. `_preferences` is the second `DividedList`
  (the shop card is the first); `_gallery` is the `DividedList` around «معرض المكونات». `flutter test` runs in debug
  mode, so the gallery row is there.
- In `app_router_test`, 'the settings tab reads the database' also finds the card and «تصدير Excel» on 09.
- The card pushes the gallery row below the default 800 × 600 surface, and finders skip a `ListView` child outside
  the viewport, so 'settings opens the gallery in debug builds' scrolls to it first: `ensureVisible` takes
  `find.text('معرض المكونات', skipOffstage: false)` and is followed by `pumpAndSettle()`, since `ensureVisible`
  does not pump. Without it the tap fails with `Found 0 widgets with text "معرض المكونات"`.
- The new share test adds one product (`sampleDraft()`) over the in-memory database, mocks both channels with
  `mockShare()` and reads `today` before the tap. It scrolls «المخزون» into view, taps it, and waits with Task 9's
  `settleShare`, as the card test does: the export's database read finishes under the pumps, and share_plus's
  temp folder and file write need the real time `settleShare` gives them in `tester.runAsync` between pumps. It stops
  at the first share call or after about a second, so a broken share fails on `shares.single` instead of hanging.
- The share carries one path ending «/المخزون_{`AppFormat.fileDate(today)`}.xlsx» and the xlsx mime. The file
  decodes with `decodeXlsx`; its «المخزون» sheet holds the header and the database's one product, whose الصنف is
  `sizedTitle` with U+2068/2069 kept (spec D7). After the last `pumpAndSettle()`, `done()` has run, so «المخزون»'s
  button is enabled again.

- [ ] **Step 1: Write the failing tests**

`test/features/settings/view/settings_view_test.dart`: replace

```dart
import 'package:oil/app/theme/app_icons.dart';
import 'package:oil/app/theme/app_tone.dart';
```

with

```dart
import 'package:oil/app/theme/app_icons.dart';
import 'package:oil/app/theme/app_spacing.dart';
import 'package:oil/app/theme/app_tone.dart';
```

and replace

```dart
import 'package:oil/core/widgets/custom_badge.dart';
import 'package:oil/core/widgets/quantity_stepper.dart';
```

with

```dart
import 'package:oil/core/widgets/custom_badge.dart';
import 'package:oil/core/widgets/divided_list.dart';
import 'package:oil/core/widgets/quantity_stepper.dart';
```

and replace

```dart
const _failureText = 'حصلت مشكلة في بيانات المحل، حاول تاني';
```

with

```dart
const _failureText = 'حصلت مشكلة في بيانات المحل، حاول تاني';
const _extraKey = Key('extra');
```

and replace

```dart
Finder _chevronOf(String title) => find.descendant(
```

with

```dart
Finder get _preferences => find.byType(DividedList).at(1);

Finder get _gallery => find.widgetWithText(DividedList, 'معرض المكونات');

Finder _chevronOf(String title) => find.descendant(
```

and replace

```dart
    SettingsState state, {
    Locale locale = AppLocales.arabic,
    double textScale = 1,
  }) async {
```

with

```dart
    SettingsState state, {
    Widget? extraCard,
    Locale locale = AppLocales.arabic,
    double textScale = 1,
  }) async {
```

and replace

```dart
        child: testApp(
          const SettingsView(),
```

with

```dart
        child: testApp(
          SettingsView(extraCard: extraCard),
```

and replace

```dart
  testWidgets('dismissing the shop sheet says nothing', (tester) async {
```

with

```dart
  testWidgets(
    'the extra card shows once settings load, between the preferences and the gallery row',
    (tester) async {
      final cubit = await pump(
        tester,
        const SettingsLoading(),
        extraCard: const SizedBox(key: _extraKey, height: 40),
      );

      expect(find.byKey(_extraKey), findsNothing);

      cubit.push(_loaded());
      await tester.pumpAndSettle();

      final card = tester.getRect(find.byKey(_extraKey));
      expect(card.top, tester.getRect(_preferences).bottom + AppSpacing.s12);
      expect(tester.getRect(_gallery).top, card.bottom + AppSpacing.s12);
    },
  );

  testWidgets('without an extra card the gallery row follows the preferences', (
    tester,
  ) async {
    await pump(tester, _loaded());

    expect(find.byType(DividedList), findsNWidgets(3));
    expect(
      tester.getRect(_gallery).top,
      tester.getRect(_preferences).bottom + AppSpacing.s12,
    );
  });

  testWidgets('dismissing the shop sheet says nothing', (tester) async {
```

`test/app/routes/app_router_test.dart`: replace

```dart
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
```

with

```dart
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
```

and replace

```dart
import 'package:oil/core/utils/money.dart';
import 'package:oil/core/widgets/custom_numeric_input.dart';
```

with

```dart
import 'package:oil/core/utils/app_format.dart';
import 'package:oil/core/utils/money.dart';
import 'package:oil/core/widgets/custom_elevated_button.dart';
import 'package:oil/core/widgets/custom_numeric_input.dart';
```

and replace

```dart
import 'package:oil/features/debts/view/statement_view.dart';
import 'package:oil/features/home/view/home_view.dart';
```

with

```dart
import 'package:oil/features/debts/view/statement_view.dart';
import 'package:oil/features/export/view/widgets/export_card.dart';
import 'package:oil/features/home/view/home_view.dart';
```

and replace

```dart
import '../../support/dependencies.dart';
import '../../support/products.dart';
```

with

```dart
import '../../support/dependencies.dart';
import '../../support/export.dart';
import '../../support/products.dart';
```

and replace

```dart
    await tester.tap(navLabel('الإعدادات'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('معرض المكونات'));
```

with

```dart
    await tester.tap(navLabel('الإعدادات'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('معرض المكونات', skipOffstage: false));
    await tester.pumpAndSettle();
    await tester.tap(find.text('معرض المكونات'));
```

and replace

```dart
    expect(find.text('جنيه مصري · ج.م'), findsOneWidget);
    expect(find.text('3'), findsOneWidget);
  });
```

with

```dart
    expect(find.text('جنيه مصري · ج.م'), findsOneWidget);
    expect(find.text('3'), findsOneWidget);
    expect(find.byType(ExportCard), findsOneWidget);
    expect(find.text('تصدير Excel'), findsOneWidget);
  });

  testWidgets('«المخزون» on the settings tab shares today\'s stock file', (
    tester,
  ) async {
    final shares = mockShare();
    final today = DateTime.now();
    await sl<ProductsLocalDataSource>().add(sampleDraft());
    await pumpRouter(tester);

    await tester.tap(navLabel('الإعدادات'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('المخزون'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('المخزون'));
    await settleShare(tester, shares);
    await tester.pumpAndSettle();

    final arguments = shares.single.arguments as Map;
    final path = (arguments['paths'] as List).single as String;
    expect(path, endsWith('/المخزون_${AppFormat.fileDate(today)}.xlsx'));
    expect(arguments['mimeTypes'], [xlsxMimeType]);
    final sheet = decodeXlsx(File(path).readAsBytesSync()).tables['المخزون']!;
    expect(sheet.maxRows, 2);
    expect(
      sheet.rows[1].first?.value.toString(),
      '\u2068Mobil 5W-30\u2069 — 4 لتر',
    );
    expect(
      tester
          .widget<CustomElevatedButton>(
            find.widgetWithText(CustomElevatedButton, 'المخزون'),
          )
          .onPressed,
      isNotNull,
    );
  });
```

The file already imports `sl`, `ProductsLocalDataSource`, `sampleDraft` (`support/products.dart`) and `navLabel`
(`support/pump_app.dart`). The `'المخزون'` sheet key and the `\u2068`/`\u2069` escapes are typed as written: the
sheet is named by the label, and `sizedTitle` isolates «Mobil 5W-30».

- [ ] **Step 2: Run them to see them fail**

Run: `flutter test test/features/settings/view/settings_view_test.dart test/app/routes/app_router_test.dart`
Expected:
- `settings_view_test.dart` fails to compile: `Error: No named parameter with the name 'extraCard'.`
- `app_router_test.dart`: 25 pass and 2 fail. 'the settings tab reads the database' fails with
  `Found 0 widgets with type "ExportCard"`, and '«المخزون» on the settings tab shares today's stock file' with
  `Bad state: No element` from `ensureVisible`: 09 has no «المخزون» yet. 'settings opens the gallery in debug builds'
  passes: without the card the row is on screen.
- The run ends with `+25 -3: Some tests failed.` (the settings view file's load failure counts as one).

- [ ] **Step 3: The slot** — `lib/features/settings/view/settings_view.dart`

Replace

```dart
class SettingsView extends StatelessWidget {
  const SettingsView({super.key});
```

with

```dart
class SettingsView extends StatelessWidget {
  final Widget? extraCard;

  const SettingsView({super.key, this.extraCard});
```

and replace

```dart
            SettingsLoaded(:final settings) => _SettingsBody(
              settings: settings,
            ),
```

with

```dart
            SettingsLoaded(:final settings) => _SettingsBody(
              settings: settings,
              extraCard: extraCard,
            ),
```

and replace

```dart
class _SettingsBody extends StatelessWidget {
  final ShopSettings settings;

  const _SettingsBody({required this.settings});
```

with

```dart
class _SettingsBody extends StatelessWidget {
  final ShopSettings settings;
  final Widget? extraCard;

  const _SettingsBody({required this.settings, this.extraCard});
```

and replace

```dart
          ],
        ),
        if (kDebugMode) ...[
```

with

```dart
          ],
        ),
        if (extraCard case final card?) ...[
          const SizedBox(height: AppSpacing.s12),
          card,
        ],
        if (kDebugMode) ...[
```

`AppSpacing` is already imported. Settings still imports no other feature.

- [ ] **Step 4: The router fills it** — `lib/app/routes/app_router.dart`

Replace

```dart
import '../../features/debts/view_model/statement_cubit.dart';
import '../../features/home/view/home_view.dart';
```

with

```dart
import '../../features/debts/view_model/statement_cubit.dart';
import '../../features/export/view/widgets/export_card.dart';
import '../../features/export/view_model/export_cubit.dart';
import '../../features/home/view/home_view.dart';
```

and replace

```dart
          _branch('settings', AppRoutes.settingsPath, const SettingsView()),
```

with

```dart
          _branch(
            'settings',
            AppRoutes.settingsPath,
            SettingsView(
              extraCard: BlocProvider(
                create: (_) => sl<ExportCubit>(),
                child: const ExportCard(),
              ),
            ),
          ),
```

The router and `dependency_injection.dart` are the only files outside `lib/features/export/` that import it.

- [ ] **Step 5: Run the tests to see them pass**

Run: `flutter test test/features/settings/view/settings_view_test.dart test/app/routes/app_router_test.dart`
Expected: `+47: All tests passed!` (20 settings view tests, 2 of them new; 27 router tests, 1 of them new).

Run: `flutter analyze`
Expected: `No issues found!`

Run: `flutter test`
Expected: `+1133: All tests passed!` (1130 after Task 9, two more in `settings_view_test.dart` and one in
`app_router_test.dart`).

- [ ] **Step 6: Format and commit**

```bash
dart format lib/features/settings/view/settings_view.dart lib/app/routes/app_router.dart test/features/settings/view/settings_view_test.dart test/app/routes/app_router_test.dart
git add lib/features/settings/view/settings_view.dart lib/app/routes/app_router.dart test/features/settings/view/settings_view_test.dart test/app/routes/app_router_test.dart
git commit -m "Put the export card on the settings tab" -m "SettingsView takes an optional extraCard, drawn 12 dp after the preferences card and before the gallery row, and only while settings are loaded, so settings still names no other feature. The router's settings branch fills it with ExportCard under a BlocProvider of sl<ExportCubit>(). The router tests find the card on 09, share today's stock file over the database through settleShare, and scroll to the gallery row the card pushes below the fold." -m "Refs #22" -m "Co-Authored-By: Claude Opus 5.5 (1M context) <noreply@anthropic.com>"
```

---

### Task 11: Docs, the APK build and the device run

**Files:**
- Modify: `CLAUDE.md`, `.claude/rules/architecture.md`, `.claude/rules/state-management-patterns.md`,
  `.claude/rules/localization.md`, `.claude/rules/theming.md`, `.claude/rules/widgets.md`,
  `docs/review/2026-10-03-row-7-widget-audit.md`,
  `docs/superpowers/specs/2026-09-26-design-system-and-app-patterns-design.md`

**Interfaces:**
- Consumes: the names Tasks 1–10 built, as the docs name them: `excel_plus` 2.27.1 and `share_plus` 13.3.1,
  `AppFormat.fileMonth` and `fileDate`, `runningLow` (`product.dart`), `DebtsRepository.getStatements()`,
  `CustomElevatedButton.iconSize` and the tonal icon colour, `ExportRepository`, `ExportCubit` (`export`, `done`,
  `isBusy`), `ExportSale.profit`, `ProfitsExport.days`, `buildXlsx` (`xlsx_writer.dart`), `exportFile`
  (`view/xlsx/`), `ExportCard`, `mockShare` and `settleShare` (`test/support/export.dart`), `SettingsView.extraCard`
  and the settings branch; the existing `ExportButtonGrid` name in the kit spec and the audit's line 43.
- Produces: documentation only (the spec's "Rules and docs" table), then the verified branch and a debug APK.
  Nothing in `lib/` or `test/` changes.

No earlier task edits these eight files, so every "replace" below matches them as they are at the start of the
branch.

- [ ] **Step 1: `CLAUDE.md`**

The intro and "Current state" add the export; the Built list gains `lib/features/export/` and its two packages, the
settings bullet its slot, the debts bullet `getStatements()` and the home bullet `runningLow()`; "Not built yet" makes
backup next, records the missing period picker (spec D5), and the issue list gains #22.

Replace

```markdown
localization and the local database are built; Products, Sales and Debts are the features with
data, Home shows the day across all three, and Settings holds the shop's details. The
architecture below is partly built and partly the **target** — see "Current state" for which is
which before assuming anything is there.
```

with

```markdown
localization and the local database are built; Products, Sales and Debts are the features with
data, Home shows the day across all three, Settings holds the shop's details, and Export hands
the numbers out as spreadsheets. The architecture below is partly built and partly the
**target** — see "Current state" for which is which before assuming anything is there.
```

and replace

```markdown
The app shell, theme, localization, the Drift database, Products, Sales, Debts, Home and Settings
are built. `flutter analyze` is clean and the suite passes. The app is Android only: the id is
`com.flutterknights.oil`, the launcher label «الجنزوري», and release builds sign with
`android/key.properties` when it exists (the README has the steps).
```

with

```markdown
The app shell, theme, localization, the Drift database, Products, Sales, Debts, Home, Settings
and the Excel export are built. `flutter analyze` is clean and the suite passes. The app is
Android only: the id is `com.flutterknights.oil`, the launcher label «الجنزوري», and release
builds sign with `android/key.properties` when it exists (the README has the steps).
```

and replace

```markdown
  source whose one join (`_ledger()`) feeds both `watchDebtors()` and `watchStatement()` and whose
  `addCollection()` is one transaction, one repository, `DebtsCubit`, `StatementCubit`,
```

with

```markdown
  source whose one join (`_ledger()`) feeds `watchDebtors()`, `watchStatement()` and the
  export's one-shot `getStatements()` (every customer, in 06's order) and whose
  `addCollection()` is one transaction, one repository, `DebtsCubit`, `StatementCubit`,
```

and replace

```markdown
  `refreshDay()` re-reads today on resume. `Product.isRunningLow` decides who is running low.
```

with

```markdown
  `refreshDay()` re-reads today on resume. `Product.isRunningLow` decides who is running low,
  and `runningLow()` beside it in `product.dart` lists them, negatives first.
```

and replace

```markdown
  untouched. Settings imports no other feature. Spec and plan:
  `docs/superpowers/specs/2026-10-09-settings-design.md` and the matching plan.
```

with

```markdown
  untouched. Settings imports no other feature: `SettingsView(extraCard:)` is a slot after the
  preferences card, which the router's settings branch fills with export's card. Spec and plan:
  `docs/superpowers/specs/2026-10-09-settings-design.md` and the matching plan.
- `lib/features/export/` — 09's «تصدير Excel» card and the five files (12): «المخزون»,
  «النواقص» and «العملاء» snapshot today; «المبيعات» and «الأرباح» (12's sheets «ملخص يومي»,
  «الأرباح بالفاتورة» and «المصروفات») cover the current calendar month. `ExportCubit` takes
  `ExportRepository` (the month's sales with their cost and collections, and its expenses),
  `ProductsRepository` and `DebtsRepository`, and emits `ready` with plain models; the card's
  `BlocListener` builds the `.xlsx` with `exportFile` (`view/xlsx/`, always Arabic), shares it and
  calls `done()`, so `ready` keeps all five buttons disabled until the share returns. Profit is
  `ExportSale.profit` and `ProfitsExport.days`; the sheet builders only lay rows out. Export
  imports products, sales and debts; only the router and DI import export. Spec and plan:
  `docs/superpowers/specs/2026-10-09-excel-export-design.md` and the matching plan.
- `excel_plus` 2.27.1 (imported `as xl`, only in `xlsx_writer.dart` and tests; `excel` conflicts
  with `pdf` over `xml`) and `share_plus` 13.3.1 (only in `export_card.dart`) are dependencies.
  share_plus writes the file through `path_provider`, so tests mock
  `plugins.flutter.io/path_provider` and `dev.fluttercommunity.plus/share` (`mockShare` in
  `test/support/export.dart`) and wait for a share with `settleShare`, which alternates real time
  in `tester.runAsync` with `pump`: the card's listener runs in the fake zone, the file write in
  the real one.
```

and replace

```markdown
use that the code has not defined. The Excel export (09's «تصدير Excel» card and 12) is next,
then backup, which brings 09's backup card and home's backup pill (`BackupStatusChip`). Thermal
printing stays deferred. Picking which invoice a payment goes to («اختيار فاتورة معينة») and
voiding or editing a payment wait for a frame (debts spec D10). Issue #3 built the kit and the
shell, issue #6 the database and Products, issue #12 Sales, issue #14 the invoice, issue #16
Debts, issue #18 Home and issue #20 Settings.
```

with

```markdown
use that the code has not defined. Backup is next: it brings 09's backup card and home's backup
pill (`BackupStatusChip`). The export has no period picker, so a month exports only while it is
current (export spec D5). Thermal printing stays deferred. Picking which invoice a payment goes
to («اختيار فاتورة معينة») and voiding or editing a payment wait for a frame (debts spec D10).
Issue #3 built the kit and the shell, issue #6 the database and Products, issue #12 Sales, issue
#14 the invoice, issue #16 Debts, issue #18 Home, issue #20 Settings and issue #22 the Excel
export.
```

- [ ] **Step 2: `.claude/rules/architecture.md`**

Export reads three features one way and nothing imports it; `ExportCubit` takes three repositories; the router puts
the card in settings' slot (spec D1).

Replace

```markdown
(`view/widgets/<name>_text.dart`), never its screens, sheets or ViewModels, and only one way:
home → debts → sales → products → settings. Products never imports sales, sales never imports
debts, nothing imports home, and settings imports no other feature.
```

with

```markdown
(`view/widgets/<name>_text.dart`), never its screens, sheets or ViewModels, and only one way:
home → debts → sales → products → settings, and export → debts, sales and products. Products
never imports sales, sales never imports debts, nothing imports home or export, and settings
imports no other feature.
```

and replace

```markdown
repositories, as `NewSaleCubit` takes two and `HomeCubit` three. Wording a second feature needs
goes into the owner's text helper. The layer rules still hold across the line: a sales view never
imports `ProductsRepository`.
```

with

```markdown
repositories, as `NewSaleCubit` takes two and `HomeCubit` and `ExportCubit` three. Wording a
second feature needs goes into the owner's text helper. The layer rules still hold across the
line: a sales view never imports `ProductsRepository`.

Export reads products, sales and debts the same way, and nothing imports it but the router and
DI: `ExportCubit` takes `ExportRepository` (its own month reads over the sales tables),
`ProductsRepository` and `DebtsRepository`; its files use `Product`, `runningLow` and
`ProductText`, sales' `Expense` and `LineUnit`, and debts' `Statement`.
```

and replace

```markdown
`SettingsCubit` (in `InvoiceView`); home imports only `SettingsCubit` and `SettingsState`. Any
view may read an app-scoped Cubit from context, the one exception to "never its ViewModels".
```

with

```markdown
`SettingsCubit` (in `InvoiceView`); home imports only `SettingsCubit` and `SettingsState`. Any
view may read an app-scoped Cubit from context, the one exception to "never its ViewModels".
Settings names no feature that reads it: `SettingsView` takes one optional `extraCard`, drawn
after the preferences card, and the router's settings branch fills it with
`BlocProvider(create: (_) => sl<ExportCubit>(), child: const ExportCard())`.
```

- [ ] **Step 3: `.claude/rules/state-management-patterns.md`**

A result that ends in a View side effect keeps `ready` busy until `done()` (spec D3).

Replace

```markdown
A form state is one `final class` with `copyWith` and a status; a list state is sealed, and its
`Loaded` variant carries the write status (`ProductsLoaded.write`). This replaces wakil's signal
states (`FooSaved`, then a restore), which need every builder to exclude them.
```

with

```markdown
A form state is one `final class` with `copyWith` and a status; a list state is sealed, and its
`Loaded` variant carries the write status (`ProductsLoaded.write`). This replaces wakil's signal
states (`FooSaved`, then a restore), which need every builder to exclude them.

A result that ends in a View side effect which itself takes time (a share) keeps the Cubit busy
until the View says it is done. `ExportCubit.export` emits `inProgress`, then `ready` with the
loaded data or `failed`; `isBusy` is `inProgress` or `ready`, so a second `export` returns at once
and the card's five buttons stay disabled. The card's `BlocListener` builds the file from
`ready`'s data, shares it, and then calls `done()`, which returns to `idle` whether the share
returned or threw. A double tap shares once.
```

- [ ] **Step 4: `.claude/rules/localization.md`**

A section for the spreadsheets after "The invoice PDF": always Arabic, the file names, and the isolation marks the
PDF drops but a cell keeps (spec D5, D7).

Replace

```markdown
- No test sees a dropped glyph. When the invoice gains text, render a sample with `pdftoppm` and
  look at it.
```

with

```markdown
- No test sees a dropped glyph. When the invoice gains text, render a sample with `pdftoppm` and
  look at it.

## The spreadsheets

The export's `.xlsx` files are always Arabic too: `ExportCard` hands `exportFile` the result of
`lookupAppLocalizations(const Locale('ar'))`, so headers, sheet names and file names stay Arabic
in the English UI. A file name is the button's label and a period in Latin digits:
`AppFormat.fileMonth` for the month files («الأرباح_سبتمبر_2026.xlsx») and `AppFormat.fileDate`
for the snapshots («المخزون_25-09-2026.xlsx»; a file name cannot hold «/»).

- Unlike the PDF, text cells keep `AppFormat.isolate`'s U+2068/2069: excel_plus has no per-cell
  reading order, and a right-to-left cell shows «Mobil Super 5W-30 — 4 لتر» as «لتر Mobil Super
  5W-30 — 4» without them.
- Dates are date cells formatted `dd/mm/yyyy`, so a sheet sorts and filters by them; «الوقت» is
  text from `AppFormat.time`. Money is a number in pounds, `#,##0`, or `#,##0.00` when it has
  piasters.
- Every sheet is right to left (`isRTL`).
```

- [ ] **Step 5: `.claude/rules/theming.md`**

The colour exception names the xlsx writer beside the invoice PDF.

Replace

```markdown
Status colours go through `AppTone`, never a direct `AppColors` pick. The one exception is the
invoice PDF builder, `lib/features/sales/view/invoice/invoice_pdf.dart`: a PDF has no
`BuildContext` and prints on paper, so it converts `AppColors` values (`green700`, `red700`, the
greys) to `PdfColor` directly. It also lays out in paper points, so its insets, gaps, column widths
and font sizes are its own constants, not `AppSpacing` or `TS` (`TS` styles are Flutter
`TextStyle`s, which `pdf` cannot use). There is still no hex literal outside `AppColors`.
```

with

```markdown
Status colours go through `AppTone`, never a direct `AppColors` pick. The exceptions are the two
document builders, which have no `BuildContext`. The invoice PDF builder,
`lib/features/sales/view/invoice/invoice_pdf.dart`, prints on paper, so it converts `AppColors`
values (`green700`, `red700`, the greys) to `PdfColor` directly. It also lays out in paper points,
so its insets, gaps, column widths and font sizes are its own constants, not `AppSpacing` or `TS`
(`TS` styles are Flutter `TextStyle`s, which `pdf` cannot use). The xlsx writer,
`lib/features/export/view/xlsx/xlsx_writer.dart`, converts `AppColors` values (`green700`,
`green050`, `red700`, `grey050`) to excel_plus's colour with
`xl.ExcelColor.fromInt(color.toARGB32())`, and its column widths are spreadsheet character
units. There is still no hex literal outside `AppColors`.
```

- [ ] **Step 6: `.claude/rules/widgets.md`**

The catalogue entry gains the tonal icon colour and `iconSize` (spec "Kit changes").

Replace

```markdown
- **CustomElevatedButton** — every text button; `tone` recolours filled, tonal and text, never ghost (`onPressed, child, icon, variant: filled|tonal|ghost|text, size: compact 36|regular 40|xl 48, tone, width, isLoading`)
```

with

```markdown
- **CustomElevatedButton** — every text button; `tone` recolours filled, tonal and text, never ghost; a tonal button with a tone draws its icon in the tone's `color` and its label in `onContainer` (09's green icon over a dark label); `CustomElevatedButton.iconSize` (18) sizes the icon and the spinner, for a caller that measures a button (`onPressed, child, icon, variant: filled|tonal|ghost|text, size: compact 36|regular 40|xl 48, tone, width, isLoading`)
```

- [ ] **Step 7: `docs/review/2026-10-03-row-7-widget-audit.md`**

Line 43 is built, and `ExportButtonGrid` is `ExportCard`, feature-local.

Replace

```markdown
| `CustomElevatedButton` tonal icon colour (green icon, dark label) | settings (09) | Waits for the Excel export: 09's «تصدير Excel» buttons are its only caller, and issue #20 built 09 without that card |
```

with

```markdown
| `CustomElevatedButton` tonal icon colour (green icon, dark label) | settings (09) | Built in issue #22: a tonal button with a tone draws its icon in the tone's `color` and its label in `onContainer`; 09's «تصدير Excel» buttons are its only caller |
```

and replace

```markdown
| `PaymentAllocationPreview` (built, issue #16) | debts (07b) | Borderless grey panel: a `SectionHeader` and allocation rows. Built without "اختيار فاتورة معينة": no frame draws where picking an invoice goes (debts spec D10) |
```

with

```markdown
| `PaymentAllocationPreview` (built, issue #16) | debts (07b) | Borderless grey panel: a `SectionHeader` and allocation rows. Built without "اختيار فاتورة معينة": no frame draws where picking an invoice goes (debts spec D10) |
| `ExportCard` (built, issue #22) | export (09) | The kit spec's `ExportButtonGrid`: a `SectionCard` with «تصدير Excel» and five equal-width tonal success buttons, at most three per row, as many as fit the widest label on one line. It lives in `lib/features/export/view/widgets/`, and the router puts it in `SettingsView.extraCard`, since settings imports no other feature |
```

- [ ] **Step 8: `docs/superpowers/specs/2026-09-26-design-system-and-app-patterns-design.md`**

The feature table builds `ExportButtonGrid` as `ExportCard`; "Documents" moves to `excel_plus` 2.27.1 and adds
`share_plus` 13.3.1.

Replace

```markdown
| settings | `ExportButtonGrid` (`CustomElevatedButton(tonal, tone: success, compact)`) waits for the Excel export and the backup card for backup; issue #20 built 09's first two cards from the kit (`DividedList`, `AppListTile`, `CustomBadge`, `CustomSegmentedControl`, `QuantityStepper`) |
```

with

```markdown
| settings | Issue #20 built 09's first two cards from the kit (`DividedList`, `AppListTile`, `CustomBadge`, `CustomSegmentedControl`, `QuantityStepper`). Issue #22 built `ExportButtonGrid` as export's `ExportCard` (`CustomElevatedButton(tonal, tone: success, compact)`), which the router puts in `SettingsView.extraCard`. The backup card waits for backup |
```

and replace

```markdown
  them). Excel via `excel_plus` 2.23 with `isRTL` — the `excel` package conflicts with `pdf` 3.13
  over `xml`. One exporter driven by column specs serves all five exports. Thermal printing stays
  deferred, as the notes frame says.
```

with

```markdown
  them). Excel via `excel_plus` 2.27.1 with `isRTL` — the `excel` package conflicts with `pdf`
  3.13 over `xml` — shared through `share_plus` 13.3.1 (issue #22). One writer driven by column
  specs (`buildXlsx`) serves all five exports. Thermal printing stays deferred, as the notes frame
  says.
```

- [ ] **Step 9: Verify everything**

```bash
dart format --output=none --set-exit-if-changed lib test
git status --short
flutter analyze
flutter test
```

Expected:
- `dart format` prints `Formatted <n> files (0 changed)` and exits 0. If it changes anything, an earlier task skipped
  its format step: run `dart format lib test` and commit the result with this task.
- `git status --short` lists the eight files from Steps 1–8 and nothing else.
- `flutter analyze` prints `No issues found!`
- `flutter test` ends with `+1133: All tests passed!`, Task 10's count: the docs add no test.

Then check the import rules by hand:

```bash
grep -rln "features/export/" lib | grep -v "^lib/features/export/"
grep -rln "package:excel_plus" lib test
grep -rln "package:share_plus" lib test
grep -rnE "^import .*/(products|sales|debts|home|export)/" lib/features/settings
```

Expected: the first prints `lib/app/routes/app_router.dart` and `lib/core/di/dependency_injection.dart`; the second
`lib/features/export/view/xlsx/xlsx_writer.dart` and test files only (`xlsx_writer_test.dart`,
`export_sheets_test.dart` and `test/support/export.dart`); the third `lib/features/export/view/widgets/export_card.dart`
alone, since the tests mock share_plus's channel instead of importing it; the fourth prints nothing and exits 1
(settings imports no other feature).

- [ ] **Step 10: Build the debug APK**

CI builds no APK. `share_plus` is the branch's one new plugin with Android code (spec Packages: its own manifest
declares its `FileProvider`; under the app's `android.builtInKotlin=false` it applies
`org.jetbrains.kotlin.android` 2.3.20 itself, on AGP 9.0.1), so this build is what proves it compiles with no manifest
or Gradle change in the app. This is the only task that builds an APK, and `flutter clean` is not needed.

```bash
flutter build apk --debug --target-platform android-arm64
ls -l build/app/outputs/flutter-apk/app-debug.apk
```

Expected: the build ends with `✓ Built build/app/outputs/flutter-apk/app-debug.apk`, and `ls -l` prints its size in
bytes. Record the path and the size for the PR description; with one small plugin it should stay close to earlier
builds (126.9 MB for #18). If Gradle fails, stop and report the error; do not edit Gradle files or the manifest in this
task.

- [ ] **Step 11: Commit**

```bash
git add CLAUDE.md .claude/rules/architecture.md .claude/rules/state-management-patterns.md .claude/rules/localization.md .claude/rules/theming.md .claude/rules/widgets.md docs/review/2026-10-03-row-7-widget-audit.md docs/superpowers/specs/2026-09-26-design-system-and-app-patterns-design.md
git commit -m "Document the Excel export" -m "CLAUDE.md lists the export feature, its two packages, settings' slot, getStatements and runningLow, and makes backup next; architecture.md makes export a feature that reads products, sales and debts and that only the router and DI import; state-management-patterns.md keeps ready busy until the View's done(); localization.md keeps the spreadsheets Arabic with the isolation marks a cell needs; theming.md names the xlsx writer's colour conversion; widgets.md gives the tonal button its icon colour and iconSize; the row 7 audit and the design-system spec mark ExportButtonGrid built as ExportCard." -m "Refs #22" -m "Co-Authored-By: Claude Opus 5.5 (1M context) <noreply@anthropic.com>"
```

- [ ] **Step 12: Review reports (with the user)**

Once the branch is green, run `/code-review` and then `/simplify` on the branch. Save both reports under
`docs/review/`, named for the day they run and the issue: `<date>-issue-22-code-review.md` and
`<date>-issue-22-simplify.md`. Commit them with the fixes the user accepts. Then push, open the PR against `main` with
the user, and squash-merge it only when the user says so. The PR description records the APK size from Step 10, the
device run below, and what was flagged to the design owner (spec Risks): the undrawn four files and their columns
(D6), the invoice number and no profit column on «الأرباح بالفاتورة» (D4), the current month only (D5), 2-2-1 buttons
at 09's 390 dp (D9), `red700` where 12 draws `red600` (D9), text «الوقت», centred cells and no total rows outside
«ملخص يومي», and the ready state carrying data instead of bytes (D3).

- [ ] **Step 13: Device run (the user)**

No schema change, so no data needs clearing. Attach the phone and run `flutter run` (or install the APK from Step
10). Use a month with real data: at least two days with sales, one of them with a litre line, a part-paid آجل sale,
a كاش sale, a day with only an expense, a Latin-first product («Mobil Super 5W-30») and a product at or below its
threshold. Open each file in Excel, Google Sheets and WPS Office.

1. **The card:** «الإعدادات» shows «تصدير Excel» under the preferences card and above the gallery row (debug build),
   with «المخزون، النواقص، العملاء، المبيعات، الأرباح» in that order, each with a green spreadsheet icon over a dark
   label, all the same width; on a 390 dp phone two per row (2-2-1), every label on one line.
2. **«الأرباح»:** the share sheet opens with «الأرباح_<this month>_<year>.xlsx». In each viewer: three sheets in order,
   «ملخص يومي», «الأرباح بالفاتورة», «المصروفات», right to left. «ملخص يومي» lists days newest first, «الإجمالي» last
   over the three sums; the expense-only day's «الصافي» is negative; «المصروفات» is red and «الصافي» bold; headers
   are bold green on light green; every cell is centred. The litre line's cost is litres × the per-litre cost. Dates
   read «25/09/2026» and sort as dates; amounts sort as numbers, with two decimals only where there are piasters.
3. **«المبيعات»:** «المبيعات_<month>_<year>.xlsx», one sheet: the كاش sale reads fully paid with «كاش» under «النوع»;
   the part-paid آجل sale shows what was collected and what remains; «الوقت» reads like «2:14 م».
4. **«المخزون», «النواقص», «العملاء»:** each named with today («المخزون_25-09-2026.xlsx»). In «المخزون» the Latin-first
   product reads «Mobil Super 5W-30 — 4 لتر» in the right order with no visible mark, in all three viewers;
   loose litres read «2.5». «النواقص» lists the negative products first and adds «المخزون». «العملاء» lists every
   customer, debtors first, with an empty cell where a phone is missing and 0 · 0 for a كاش-only customer.
5. **Sharing:** send one file through WhatsApp: the recipient sees the Arabic file name and the file opens.
6. **Taps:** double-tap «المبيعات»: one share sheet. While the sheet is open all five buttons are disabled and the
   tapped one spins; dismiss the sheet: nothing is shown and the buttons come back.
7. **English:** Settings → English. The card reads «Export to Excel» and «Stock, Shortages, Customers, Sales,
   Profits», two per row; each file's name, sheet names and headers stay Arabic. Switch back to Arabic.
8. **Large text:** at the largest system font the buttons fall to one or two per row, every label on one line, and no
   overflow stripes show in the debug build.

Note anything that differs in the PR description.
