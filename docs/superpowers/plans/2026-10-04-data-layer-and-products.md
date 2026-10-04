# Data Layer and Products Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Give oil a Drift database and prove the whole chain — table, data source, repository, Cubit,
screen — with the Products tab (04) and the new-product screen (05).

**Architecture:** MVVM per `.claude/rules/architecture.md`: View → Cubit → Repository →
LocalDataSource → `AppDatabase`. Repositories return `Either<Failure, T>` through `guard()` /
`guardStream()`. Lists are live Drift `watch()` streams; write outcomes are a status field on the state.

**Tech Stack:** Flutter 3.44.6, Dart 3.12.2, flutter_bloc 9, dartz, get_it, go_router 18, drift 2.35.1,
drift_flutter 0.3.1, sqlite3 3.5.2, equatable, mocktail 1.0.5.

**Spec:** `docs/superpowers/specs/2026-10-04-data-layer-and-products-design.md`

## Global Constraints

- No comments and no doc comments in any file you write (global CLAUDE.md). Leave existing comments alone.
- No redundant type annotations; annotate fields, return types and parameters only.
- `build_runner` stays at `^2.15.1` and `sqlite3` at `^3.5.2`: later versions do not resolve on Flutter 3.44.6.
- Do not add `sqlite3_flutter_libs`.
- Code generation only for `lib/core/database/**`; commit the generated `app_database.g.dart`.
- Money is `Money` (integer piasters); stock in millilitres; prices in whole pounds.
- Kit only in features: no raw Material button, field, segmented button, snackbar or sheet.
- Tokens only: `context.colorScheme`/`AppTone`, `TS`, `AppSpacing`, `AppRadii`, `AppIcons`.
- Every user-facing string is in `lib/l10n/arb/app_ar.arb` (with an `@` description) and `app_en.arb`;
  run `flutter gen-l10n` after editing; the generated `lib/l10n/gen/` is committed.
- `if (isClosed) return;` before every `emit` that follows an `await` or sits in a stream listener.
- Every write emits `inProgress` before its result (spec D7).
- Run `dart format` on touched files before each commit. Each commit message ends with
  `Co-Authored-By: Claude Opus 5.5 (1M context) <noreply@anthropic.com>`.

## Review Focus

1. A second tap on «حفظ المنتج» while saving, or after it saved, creates one product, not two — pinned in Task 8.
2. Two identical stop failures in a row both show a snackbar — pinned in Task 5.
3. Search ignores case, spaces and dashes ("5w30" finds "5W-30") — pinned in Task 5.
4. «2.5» loose litres is stored as 2500 ml and «820» pounds as 82000 piasters — pinned in Task 8.
5. Both screens hold at 320 wide and 1.3× text in Arabic and English — pinned in Tasks 9 and 10.

---

## File map

| File | Responsibility |
|---|---|
| `build.yaml` | limits Drift codegen to `lib/core/database/**` |
| `lib/core/database/tables/products_table.dart` | the `products` table |
| `lib/core/database/app_database.dart` (+ `.g.dart`) | `AppDatabase`, schema version, foreign keys |
| `lib/core/di/dependency_injection.dart` | registers the database (injectable for tests) and `initProducts()` |
| `lib/core/utils/guard.dart` | `guardStream()` beside `guard()` |
| `lib/core/error/failures.dart` | `DatabaseFailure` and its branch in `fromException` |
| `lib/core/presentation/utils/enum_localization.dart` | `Failure.localized(l10n)` |
| `lib/core/utils/app_format.dart` | `dayMonth()` |
| `lib/core/widgets/app_list_tile.dart` | `onLongPress` |
| `lib/features/products/model/{sale_mode,product,product_draft}.dart` | plain models |
| `lib/features/products/data/products_local_data_source.dart` | Drift queries → `Product` |
| `lib/features/products/data/products_repository.dart` | `guard`/`guardStream` wrappers |
| `lib/features/products/products_di.dart` | `initProducts()` |
| `lib/features/products/view_model/products_{state,cubit}.dart` | the list's ViewModel |
| `lib/features/products/view_model/new_product_{state,cubit}.dart` | the form's ViewModel |
| `lib/features/products/view/widgets/product_text.dart` | names, stock line, price line |
| `lib/features/products/view/widgets/{product_tile,stopped_products_section,stop_product_sheet}.dart` | Cubit-free pieces of 04 |
| `lib/features/products/view/products_view.dart` | 04 |
| `lib/features/products/view/new_product_view.dart` | 05 |
| `lib/app/routes/{app_routes,app_router}.dart` | the Products branch's Cubit, `/new-product` |
| `test/support/products.dart` | `sampleProduct()` fixture |

---

### Task 1: Drift and the database

**Files:**
- Modify: `pubspec.yaml` (through `flutter pub add`)
- Create: `build.yaml`, `lib/core/database/tables/products_table.dart`, `lib/core/database/app_database.dart`
- Generate and commit: `lib/core/database/app_database.g.dart`
- Modify: `lib/core/di/dependency_injection.dart`
- Modify: `test/widget_test.dart`, `test/app/app_shell_test.dart`, `test/app/locale_switching_test.dart`, `test/app/routes/app_router_test.dart`
- Test: `test/core/database/app_database_test.dart`

**Interfaces:**
- Produces: `AppDatabase([QueryExecutor? executor])`, `db.products`, `ProductsCompanion`, `ProductRow`
  (fields `id, name, brand, grade, sizeMl, saleMode, cost, wholePrice, literPrice, sealedQty, looseMl,
  minSealed, stoppedAt`), `$ProductsTable`; `initializeDependencies({AppDatabase? database})`.

- [ ] **Step 1: Add the packages**

```bash
flutter pub add 'drift:^2.35.1' 'drift_flutter:^0.3.1' 'sqlite3:^3.5.2' equatable
flutter pub add 'dev:drift_dev:^2.35.1' 'dev:build_runner:^2.15.1' 'dev:mocktail:^1.0.5'
```

Expected: resolves drift 2.35.1, drift_flutter 0.3.1, sqlite3 3.5.2, build_runner 2.15.1.

- [ ] **Step 2: Write the failing test** — `test/core/database/app_database_test.dart`

```dart
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:oil/core/database/app_database.dart';

void main() {
  late AppDatabase db;

  setUp(() => db = AppDatabase(NativeDatabase.memory()));
  tearDown(() => db.close());

  test('foreign keys are enforced', () async {
    final row = await db.customSelect('PRAGMA foreign_keys').getSingle();

    expect(row.read<int>('foreign_keys'), 1);
  });

  test('a sale mode outside whole, liter and both is rejected', () async {
    await expectLater(
      db
          .into(db.products)
          .insert(
            ProductsCompanion.insert(
              brand: 'Mobil',
              grade: '5W-30',
              sizeMl: 4000,
              saleMode: 'crate',
              cost: 82000,
              sealedQty: 10,
              looseMl: 0,
              minSealed: 3,
            ),
          ),
      throwsA(isA<SqliteException>()),
    );
  });
}
```

- [ ] **Step 3: Run it to see it fail**

Run: `flutter test test/core/database/app_database_test.dart`
Expected: compilation error, `app_database.dart` does not exist.

- [ ] **Step 4: Write the table, the database and `build.yaml`**

`lib/core/database/tables/products_table.dart`:

```dart
import 'package:drift/drift.dart';

@DataClassName('ProductRow')
class Products extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get name => text().nullable()();
  TextColumn get brand => text()();
  TextColumn get grade => text()();
  IntColumn get sizeMl => integer()();
  TextColumn get saleMode =>
      text().check(saleMode.isIn(const ['whole', 'liter', 'both']))();
  IntColumn get cost => integer()();
  IntColumn get wholePrice => integer().nullable()();
  IntColumn get literPrice => integer().nullable()();
  IntColumn get sealedQty => integer()();
  IntColumn get looseMl => integer()();
  IntColumn get minSealed => integer()();
  DateTimeColumn get stoppedAt => dateTime().nullable()();
}
```

`lib/core/database/app_database.dart`:

```dart
import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';

import 'tables/products_table.dart';

part 'app_database.g.dart';

@DriftDatabase(tables: [Products])
class AppDatabase extends _$AppDatabase {
  AppDatabase([QueryExecutor? executor])
    : super(executor ?? driftDatabase(name: 'oil'));

  @override
  int get schemaVersion => 1;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    beforeOpen: (_) => customStatement('PRAGMA foreign_keys = ON'),
  );
}
```

`build.yaml`:

```yaml
targets:
  $default:
    builders:
      drift_dev:
        generate_for:
          - lib/core/database/**
```

- [ ] **Step 5: Generate**

Run: `dart run build_runner build --delete-conflicting-outputs`
Expected: writes `lib/core/database/app_database.g.dart`, nothing else.

- [ ] **Step 6: Run the test to see it pass**

Run: `flutter test test/core/database/app_database_test.dart`
Expected: 2 passed.

- [ ] **Step 7: Register the database in DI**

`lib/core/di/dependency_injection.dart`:

```dart
import 'package:get_it/get_it.dart';
import 'package:intl/date_symbol_data_local.dart';

import '../database/app_database.dart';
import '../presentation/manager/locale/locale_cubit.dart';

final sl = GetIt.instance;

Future<void> initializeDependencies({AppDatabase? database}) async {
  await initializeDateFormatting();

  sl.registerLazySingleton(() => LocaleCubit());
  sl.registerLazySingleton(
    () => database ?? AppDatabase(),
    dispose: (db) => db.close(),
  );
}
```

In each of `test/widget_test.dart`, `test/app/app_shell_test.dart`,
`test/app/locale_switching_test.dart` and `test/app/routes/app_router_test.dart`, replace
`await initializeDependencies();` with

```dart
    await initializeDependencies(
      database: AppDatabase(NativeDatabase.memory()),
    );
```

and add the imports `import 'package:drift/native.dart';` and
`import 'package:oil/core/database/app_database.dart';`.

Add to `test/app/app_shell_test.dart`, after the locale-cubit test:

```dart
  test('the database is one shared instance', () {
    expect(sl<AppDatabase>(), same(sl<AppDatabase>()));
  });
```

- [ ] **Step 8: Verify**

Run: `flutter analyze && flutter test`
Expected: no issues; all tests pass.

- [ ] **Step 9: Commit**

```bash
git add pubspec.yaml pubspec.lock build.yaml lib/core/database lib/core/di test/core/database test/widget_test.dart test/app
git commit -m "Add Drift and the products table"
```

---

### Task 2: `guardStream`, the database failure, localized failures

**Files:**
- Modify: `lib/core/utils/guard.dart`, `lib/core/error/failures.dart`, `lib/core/presentation/utils/enum_localization.dart`
- Modify: `lib/l10n/arb/app_ar.arb`, `lib/l10n/arb/app_en.arb` (then `flutter gen-l10n`)
- Test: `test/core/utils/guard_test.dart` (new), `test/core/presentation/utils/enum_localization_test.dart`

**Interfaces:**
- Consumes: nothing new.
- Produces: `Stream<Either<Failure, T>> guardStream<T>(Stream<T> Function() source)`;
  `class DatabaseFailure extends Failure`; `extension FailureLocalization on Failure { String localized(AppLocalizations l10n) }`; l10n key `databaseError`.

- [ ] **Step 1: Write the failing tests** — `test/core/utils/guard_test.dart`

```dart
import 'dart:async';

import 'package:dartz/dartz.dart';
import 'package:drift/drift.dart' show DriftWrappedException;
import 'package:flutter_test/flutter_test.dart';
import 'package:oil/core/error/failures.dart';
import 'package:oil/core/utils/guard.dart';
import 'package:sqlite3/common.dart' show SqliteException;

final _sqlite = SqliteException(
  extendedResultCode: 275,
  message: 'CHECK constraint failed',
);

Matcher _leftOf<T>() => isA<Left<Failure, int>>().having(
  (either) => either.fold((failure) => failure, (_) => null),
  'failure',
  isA<T>(),
);

void main() {
  test('database errors become a DatabaseFailure', () {
    expect(Failure.fromException(_sqlite), isA<DatabaseFailure>());
    expect(
      Failure.fromException(DriftWrappedException(message: 'x')),
      isA<DatabaseFailure>(),
    );
  });

  test('anything else stays an UnknownFailure', () {
    expect(Failure.fromException(StateError('x')), isA<UnknownFailure>());
  });

  test('guardStream wraps each event in a Right', () {
    expect(
      guardStream(() => Stream.fromIterable([1, 2])),
      emitsInOrder([
        const Right<Failure, int>(1),
        const Right<Failure, int>(2),
        emitsDone,
      ]),
    );
  });

  test('an error becomes a Left and the stream goes on', () {
    final source = StreamController<int>();
    final guarded = guardStream(() => source.stream);
    source
      ..add(1)
      ..addError(_sqlite)
      ..add(2)
      ..close();

    expect(
      guarded,
      emitsInOrder([
        const Right<Failure, int>(1),
        _leftOf<DatabaseFailure>(),
        const Right<Failure, int>(2),
        emitsDone,
      ]),
    );
  });

  test('a throw while opening the stream is one Left', () {
    expect(
      guardStream<int>(() => throw StateError('x')),
      emitsInOrder([_leftOf<UnknownFailure>(), emitsDone]),
    );
  });
}
```

Append to `test/core/presentation/utils/enum_localization_test.dart` (add
`import 'package:oil/core/error/failures.dart';`):

```dart
  test('failures localize by type', () {
    final ar = lookupAppLocalizations(const Locale('ar'));
    final en = lookupAppLocalizations(const Locale('en'));

    expect(const DatabaseFailure('x').localized(ar), ar.databaseError);
    expect(const DatabaseFailure('x').localized(en), en.databaseError);
    expect(const UnknownFailure('x').localized(ar), ar.genericError);
  });
```

- [ ] **Step 2: Run them to see them fail**

Run: `flutter test test/core/utils/guard_test.dart test/core/presentation/utils/enum_localization_test.dart`
Expected: compilation errors — `guardStream`, `DatabaseFailure` and `databaseError` are undefined.

- [ ] **Step 3: Implement**

Append to `lib/core/utils/guard.dart` (keep the file's existing comment; add `import 'dart:async';` at the top):

```dart
Stream<Either<Failure, T>> guardStream<T>(Stream<T> Function() source) {
  try {
    return source().transform(
      StreamTransformer<T, Either<Failure, T>>.fromHandlers(
        handleData: (data, sink) => sink.add(Right(data)),
        handleError: (error, _, sink) =>
            sink.add(Left(Failure.fromException(error))),
      ),
    );
  } catch (e) {
    return Stream.value(Left(Failure.fromException(e)));
  }
}
```

In `lib/core/error/failures.dart`, add the imports

```dart
import 'package:drift/drift.dart' show DriftWrappedException, InvalidDataException;
import 'package:drift/remote.dart' show DriftRemoteException;
import 'package:sqlite3/common.dart' show SqliteException;
```

replace the factory with

```dart
  factory Failure.fromException(dynamic exception) {
    if (exception is DioException) return DioErrorHandler.handle(exception);
    if (exception is SqliteException ||
        exception is DriftRemoteException ||
        exception is DriftWrappedException ||
        exception is InvalidDataException) {
      return const DatabaseFailure('Database error.');
    }
    return UnknownFailure("Unexpected error occurred.");
  }
```

and add at the end of the file

```dart
class DatabaseFailure extends Failure {
  const DatabaseFailure(super.message);
}
```

Append to `lib/core/presentation/utils/enum_localization.dart` (add `import '../../error/failures.dart';`):

```dart
extension FailureLocalization on Failure {
  String localized(AppLocalizations l10n) => switch (this) {
    DatabaseFailure() => l10n.databaseError,
    _ => l10n.genericError,
  };
}
```

`app_ar.arb`, after `genericError`:

```json
  "databaseError": "حصلت مشكلة في بيانات المحل، حاول تاني",
  "@databaseError": { "description": "Snackbar or error view text when the local database fails" },
```

`app_en.arb`, after `genericError`:

```json
  "databaseError": "Couldn't reach the shop's data. Try again.",
```

Run: `flutter gen-l10n`

- [ ] **Step 4: Run the tests to see them pass**

Run: `flutter test test/core/utils/ test/core/presentation/`
Expected: all pass.

- [ ] **Step 5: Commit**

```bash
git add lib/core/utils/guard.dart lib/core/error/failures.dart lib/core/presentation lib/l10n test/core/utils/guard_test.dart test/core/presentation
git commit -m "Add guardStream and a localized database failure"
```

---

### Task 3: Products model and local data source

**Files:**
- Create: `lib/features/products/model/sale_mode.dart`, `product.dart`, `product_draft.dart`
- Create: `lib/features/products/data/products_local_data_source.dart`
- Create: `test/support/products.dart`
- Test: `test/features/products/data/products_local_data_source_test.dart`

**Interfaces:**
- Consumes: `AppDatabase`, `ProductsCompanion`, `ProductRow`, `$ProductsTable` (Task 1); `Money`.
- Produces: `enum SaleMode { whole, liter, both }`; `Product` (Equatable; `id, name?, brand, grade,
  sizeMl, saleMode, cost, wholePrice?, literPrice?, sealedQty, looseMl, minSealed, stoppedAt?`,
  getters `isStopped`, `isNegative`); `ProductDraft` (Equatable; same fields minus `id` and
  `stoppedAt`); `ProductsLocalDataSource({required AppDatabase db})` with
  `Stream<List<Product>> watchAll()`, `Future<List<Product>> getAll()`, `Future<int> add(ProductDraft)`,
  `Future<void> stop(int id)`, `Future<void> reactivate(int id)`; test helper
  `Product sampleProduct({int id = 1, String? name, String brand = 'Mobil', String grade = '5W-30', int sizeMl = 4000, SaleMode saleMode = SaleMode.both, int sealedQty = 12, int looseMl = 2500, DateTime? stoppedAt})`.

- [ ] **Step 1: Write the models** (plain data, exercised by the data source test)

`lib/features/products/model/sale_mode.dart`:

```dart
enum SaleMode { whole, liter, both }
```

`lib/features/products/model/product.dart`:

```dart
import 'package:equatable/equatable.dart';

import '../../../core/utils/money.dart';
import 'sale_mode.dart';

class Product extends Equatable {
  final int id;
  final String? name;
  final String brand;
  final String grade;
  final int sizeMl;
  final SaleMode saleMode;
  final Money cost;
  final Money? wholePrice;
  final Money? literPrice;
  final int sealedQty;
  final int looseMl;
  final int minSealed;
  final DateTime? stoppedAt;

  const Product({
    required this.id,
    this.name,
    required this.brand,
    required this.grade,
    required this.sizeMl,
    required this.saleMode,
    required this.cost,
    this.wholePrice,
    this.literPrice,
    required this.sealedQty,
    required this.looseMl,
    required this.minSealed,
    this.stoppedAt,
  });

  bool get isStopped => stoppedAt != null;

  bool get isNegative => sealedQty < 0 || looseMl < 0;

  @override
  List<Object?> get props => [
    id,
    name,
    brand,
    grade,
    sizeMl,
    saleMode,
    cost,
    wholePrice,
    literPrice,
    sealedQty,
    looseMl,
    minSealed,
    stoppedAt,
  ];
}
```

`lib/features/products/model/product_draft.dart`:

```dart
import 'package:equatable/equatable.dart';

import '../../../core/utils/money.dart';
import 'sale_mode.dart';

class ProductDraft extends Equatable {
  final String? name;
  final String brand;
  final String grade;
  final int sizeMl;
  final SaleMode saleMode;
  final Money cost;
  final Money? wholePrice;
  final Money? literPrice;
  final int sealedQty;
  final int looseMl;
  final int minSealed;

  const ProductDraft({
    this.name,
    required this.brand,
    required this.grade,
    required this.sizeMl,
    required this.saleMode,
    required this.cost,
    this.wholePrice,
    this.literPrice,
    required this.sealedQty,
    required this.looseMl,
    required this.minSealed,
  });

  @override
  List<Object?> get props => [
    name,
    brand,
    grade,
    sizeMl,
    saleMode,
    cost,
    wholePrice,
    literPrice,
    sealedQty,
    looseMl,
    minSealed,
  ];
}
```

`test/support/products.dart`:

```dart
import 'package:oil/core/utils/money.dart';
import 'package:oil/features/products/model/product.dart';
import 'package:oil/features/products/model/sale_mode.dart';

Product sampleProduct({
  int id = 1,
  String? name,
  String brand = 'Mobil',
  String grade = '5W-30',
  int sizeMl = 4000,
  SaleMode saleMode = SaleMode.both,
  int sealedQty = 12,
  int looseMl = 2500,
  DateTime? stoppedAt,
}) {
  return Product(
    id: id,
    name: name,
    brand: brand,
    grade: grade,
    sizeMl: sizeMl,
    saleMode: saleMode,
    cost: const Money.pounds(820),
    wholePrice: saleMode == SaleMode.liter ? null : const Money.pounds(950),
    literPrice: saleMode == SaleMode.whole ? null : const Money.pounds(260),
    sealedQty: sealedQty,
    looseMl: looseMl,
    minSealed: 3,
    stoppedAt: stoppedAt,
  );
}
```

- [ ] **Step 2: Write the failing test** — `test/features/products/data/products_local_data_source_test.dart`

```dart
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:oil/core/database/app_database.dart';
import 'package:oil/core/utils/money.dart';
import 'package:oil/features/products/data/products_local_data_source.dart';
import 'package:oil/features/products/model/product_draft.dart';
import 'package:oil/features/products/model/sale_mode.dart';

const _mobilSuper = ProductDraft(
  name: 'Mobil Super 5W-30',
  brand: 'Mobil',
  grade: '5W-30',
  sizeMl: 4000,
  saleMode: SaleMode.both,
  cost: Money.pounds(820),
  wholePrice: Money.pounds(950),
  literPrice: Money.pounds(260),
  sealedQty: 12,
  looseMl: 2500,
  minSealed: 3,
);

const _castrol = ProductDraft(
  brand: 'Castrol',
  grade: '20W-50',
  sizeMl: 4000,
  saleMode: SaleMode.both,
  cost: Money.pounds(700),
  wholePrice: Money.pounds(780),
  literPrice: Money.pounds(215),
  sealedQty: 0,
  looseMl: -2000,
  minSealed: 3,
);

const _total = ProductDraft(
  brand: 'Total',
  grade: '10W-40',
  sizeMl: 1000,
  saleMode: SaleMode.whole,
  cost: Money.pounds(200),
  wholePrice: Money.pounds(240),
  sealedQty: 18,
  looseMl: 0,
  minSealed: 3,
);

void main() {
  late AppDatabase db;
  late ProductsLocalDataSource source;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    source = ProductsLocalDataSource(db: db);
  });
  tearDown(() => db.close());

  test('a product reads back as it was added', () async {
    final id = await source.add(_mobilSuper);
    final product = (await source.getAll()).single;

    expect(product.id, id);
    expect(product.name, 'Mobil Super 5W-30');
    expect(product.saleMode, SaleMode.both);
    expect(product.cost, const Money.pounds(820));
    expect(product.literPrice, const Money.pounds(260));
    expect(product.looseMl, 2500);
    expect(product.isStopped, isFalse);
  });

  test('a sealed-only product keeps no litre price and no name', () async {
    await source.add(_total);
    final product = (await source.getAll()).single;

    expect(product.literPrice, isNull);
    expect(product.name, isNull);
  });

  test('negative stock is kept as it is', () async {
    await source.add(_castrol);

    expect((await source.getAll()).single.isNegative, isTrue);
  });

  test('products are listed by brand, grade and size', () async {
    await source.add(_total);
    await source.add(_mobilSuper);
    await source.add(_castrol);

    expect(
      [for (final product in await source.getAll()) product.brand],
      ['Castrol', 'Mobil', 'Total'],
    );
  });

  test('the live list follows every write', () async {
    final lists = expectLater(
      source.watchAll(),
      emitsInOrder([isEmpty, hasLength(1)]),
    );
    await source.add(_castrol);

    await lists;
  });

  test('stopping dates a product and reactivating clears it', () async {
    final id = await source.add(_castrol);

    await source.stop(id);
    expect((await source.getAll()).single.stoppedAt, isNotNull);

    await source.reactivate(id);
    expect((await source.getAll()).single.isStopped, isFalse);
  });
}
```

- [ ] **Step 3: Run it to see it fail**

Run: `flutter test test/features/products/data/products_local_data_source_test.dart`
Expected: compilation error, `products_local_data_source.dart` does not exist.

- [ ] **Step 4: Implement** — `lib/features/products/data/products_local_data_source.dart`

```dart
import 'package:drift/drift.dart';

import '../../../core/database/app_database.dart';
import '../../../core/utils/money.dart';
import '../model/product.dart';
import '../model/product_draft.dart';
import '../model/sale_mode.dart';

class ProductsLocalDataSource {
  final AppDatabase db;

  const ProductsLocalDataSource({required this.db});

  Stream<List<Product>> watchAll() => _ordered().watch().map(_toProducts);

  Future<List<Product>> getAll() => _ordered().get().then(_toProducts);

  Future<int> add(ProductDraft draft) {
    return db
        .into(db.products)
        .insert(
          ProductsCompanion.insert(
            name: Value(draft.name),
            brand: draft.brand,
            grade: draft.grade,
            sizeMl: draft.sizeMl,
            saleMode: draft.saleMode.name,
            cost: draft.cost.piasters,
            wholePrice: Value(draft.wholePrice?.piasters),
            literPrice: Value(draft.literPrice?.piasters),
            sealedQty: draft.sealedQty,
            looseMl: draft.looseMl,
            minSealed: draft.minSealed,
          ),
        );
  }

  Future<void> stop(int id) => _setStoppedAt(id, DateTime.now());

  Future<void> reactivate(int id) => _setStoppedAt(id, null);

  Future<void> _setStoppedAt(int id, DateTime? stoppedAt) {
    return (db.update(db.products)..where((row) => row.id.equals(id))).write(
      ProductsCompanion(stoppedAt: Value(stoppedAt)),
    );
  }

  SimpleSelectStatement<$ProductsTable, ProductRow> _ordered() {
    return db.select(db.products)..orderBy([
      (row) => OrderingTerm.asc(row.brand),
      (row) => OrderingTerm.asc(row.grade),
      (row) => OrderingTerm.asc(row.sizeMl),
    ]);
  }

  List<Product> _toProducts(List<ProductRow> rows) => [
    for (final row in rows) _toProduct(row),
  ];

  Product _toProduct(ProductRow row) {
    final wholePrice = row.wholePrice;
    final literPrice = row.literPrice;
    return Product(
      id: row.id,
      name: row.name,
      brand: row.brand,
      grade: row.grade,
      sizeMl: row.sizeMl,
      saleMode: SaleMode.values.byName(row.saleMode),
      cost: Money(row.cost),
      wholePrice: wholePrice == null ? null : Money(wholePrice),
      literPrice: literPrice == null ? null : Money(literPrice),
      sealedQty: row.sealedQty,
      looseMl: row.looseMl,
      minSealed: row.minSealed,
      stoppedAt: row.stoppedAt,
    );
  }
}
```

- [ ] **Step 5: Run the test to see it pass**

Run: `flutter test test/features/products/data/products_local_data_source_test.dart`
Expected: 6 passed.

- [ ] **Step 6: Commit**

```bash
git add lib/features/products/model lib/features/products/data test/support/products.dart test/features/products/data
git commit -m "Add the products model and local data source"
```

---

### Task 4: Products repository and DI

**Files:**
- Create: `lib/features/products/data/products_repository.dart`, `lib/features/products/products_di.dart`
- Modify: `lib/core/di/dependency_injection.dart`
- Test: `test/features/products/data/products_repository_test.dart`, `test/features/products/products_di_test.dart`

**Interfaces:**
- Consumes: `ProductsLocalDataSource` (Task 3), `guard`, `guardStream` (Task 2).
- Produces: `ProductsRepository({required ProductsLocalDataSource local})` with
  `Stream<Either<Failure, List<Product>>> watchAll()`, `Future<Either<Failure, List<Product>>> getAll()`,
  `Future<Either<Failure, int>> add(ProductDraft)`, `Future<Either<Failure, Unit>> stop(int id)`,
  `Future<Either<Failure, Unit>> reactivate(int id)`; `void initProducts()`.

- [ ] **Step 1: Write the failing tests**

`test/features/products/data/products_repository_test.dart`:

```dart
import 'dart:async';

import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:oil/core/error/failures.dart';
import 'package:oil/core/utils/money.dart';
import 'package:oil/features/products/data/products_local_data_source.dart';
import 'package:oil/features/products/data/products_repository.dart';
import 'package:oil/features/products/model/product.dart';
import 'package:oil/features/products/model/product_draft.dart';
import 'package:oil/features/products/model/sale_mode.dart';
import 'package:sqlite3/common.dart' show SqliteException;

import '../../../support/products.dart';

class _MockSource extends Mock implements ProductsLocalDataSource {}

const _draft = ProductDraft(
  brand: 'Mobil',
  grade: '5W-30',
  sizeMl: 4000,
  saleMode: SaleMode.both,
  cost: Money.pounds(820),
  wholePrice: Money.pounds(950),
  literPrice: Money.pounds(260),
  sealedQty: 12,
  looseMl: 2500,
  minSealed: 3,
);

final _sqlite = SqliteException(extendedResultCode: 1, message: 'boom');

void main() {
  late _MockSource source;
  late ProductsRepository repository;

  setUpAll(() => registerFallbackValue(_draft));

  setUp(() {
    source = _MockSource();
    repository = ProductsRepository(local: source);
  });

  test('watchAll passes lists and turns errors into Lefts', () {
    final lists = StreamController<List<Product>>();
    when(() => source.watchAll()).thenAnswer((_) => lists.stream);
    final guarded = repository.watchAll();
    lists
      ..add([sampleProduct()])
      ..addError(_sqlite)
      ..close();

    expect(
      guarded,
      emitsInOrder([
        isA<Right<Failure, List<Product>>>(),
        isA<Left<Failure, List<Product>>>(),
        emitsDone,
      ]),
    );
  });

  test('add returns the new id', () async {
    when(() => source.add(any())).thenAnswer((_) async => 7);

    expect(await repository.add(_draft), const Right<Failure, int>(7));
  });

  test('a failed add is a DatabaseFailure', () async {
    when(() => source.add(any())).thenThrow(_sqlite);

    final result = await repository.add(_draft);

    expect(result.fold((failure) => failure, (_) => null), isA<DatabaseFailure>());
  });

  test('stop and reactivate return unit', () async {
    when(() => source.stop(3)).thenAnswer((_) async {});
    when(() => source.reactivate(3)).thenAnswer((_) async {});

    expect(await repository.stop(3), const Right<Failure, Unit>(unit));
    expect(await repository.reactivate(3), const Right<Failure, Unit>(unit));
  });
}
```

`test/features/products/products_di_test.dart`:

```dart
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:oil/core/database/app_database.dart';
import 'package:oil/core/di/dependency_injection.dart';
import 'package:oil/features/products/data/products_repository.dart';

void main() {
  setUp(() async {
    await sl.reset();
    await initializeDependencies(database: AppDatabase(NativeDatabase.memory()));
  });

  test('the products repository is one shared instance', () {
    expect(sl<ProductsRepository>(), same(sl<ProductsRepository>()));
  });
}
```

- [ ] **Step 2: Run them to see them fail**

Run: `flutter test test/features/products/data/products_repository_test.dart test/features/products/products_di_test.dart`
Expected: compilation error, `products_repository.dart` does not exist.

- [ ] **Step 3: Implement**

`lib/features/products/data/products_repository.dart`:

```dart
import 'package:dartz/dartz.dart';

import '../../../core/error/failures.dart';
import '../../../core/utils/guard.dart';
import '../model/product.dart';
import '../model/product_draft.dart';
import 'products_local_data_source.dart';

class ProductsRepository {
  final ProductsLocalDataSource local;

  const ProductsRepository({required this.local});

  Stream<Either<Failure, List<Product>>> watchAll() =>
      guardStream(local.watchAll);

  Future<Either<Failure, List<Product>>> getAll() => guard(local.getAll);

  Future<Either<Failure, int>> add(ProductDraft draft) =>
      guard(() => local.add(draft));

  Future<Either<Failure, Unit>> stop(int id) =>
      guard(() => local.stop(id).then((_) => unit));

  Future<Either<Failure, Unit>> reactivate(int id) =>
      guard(() => local.reactivate(id).then((_) => unit));
}
```

`lib/features/products/products_di.dart`:

```dart
import '../../core/di/dependency_injection.dart';
import 'data/products_local_data_source.dart';
import 'data/products_repository.dart';

void initProducts() {
  sl.registerLazySingleton(() => ProductsLocalDataSource(db: sl()));
  sl.registerLazySingleton(() => ProductsRepository(local: sl()));
}
```

In `lib/core/di/dependency_injection.dart`, import `'../../features/products/products_di.dart'` and
call `initProducts();` as the last line of `initializeDependencies`.

- [ ] **Step 4: Run the tests to see them pass**

Run: `flutter test test/features/products/`
Expected: all pass.

- [ ] **Step 5: Commit**

```bash
git add lib/features/products lib/core/di test/features/products
git commit -m "Add the products repository and its DI"
```

---

### Task 5: `ProductsCubit`

**Files:**
- Create: `lib/features/products/view_model/products_state.dart`, `products_cubit.dart`
- Modify: `lib/features/products/products_di.dart`
- Test: `test/features/products/view_model/products_cubit_test.dart`

**Interfaces:**
- Consumes: `ProductsRepository` (Task 4), `SearchText.fold`.
- Produces: `enum ProductWrite { idle, inProgress, stopped, reactivated, failed }`;
  `sealed class ProductsState` with `ProductsLoading()`, `ProductsLoaded({required List<Product> active, required List<Product> stopped, String query = '', ProductWrite write = ProductWrite.idle, Failure? writeFailure})`,
  `ProductsError({required Failure failure})`; `ProductsCubit({required ProductsRepository repository})`
  with `void watch()`, `void search(String query)`, `Future<void> stop(int id)`, `Future<void> reactivate(int id)`.

- [ ] **Step 1: Write the failing test** — `test/features/products/view_model/products_cubit_test.dart`

```dart
import 'dart:async';

import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:oil/core/error/failures.dart';
import 'package:oil/features/products/data/products_repository.dart';
import 'package:oil/features/products/model/product.dart';
import 'package:oil/features/products/view_model/products_cubit.dart';
import 'package:oil/features/products/view_model/products_state.dart';

import '../../../support/products.dart';

class _MockRepository extends Mock implements ProductsRepository {}

void main() {
  late _MockRepository repository;
  late StreamController<Either<Failure, List<Product>>> products;
  late ProductsCubit cubit;
  late List<ProductsState> states;

  final mobil = sampleProduct();
  final valvoline = sampleProduct(
    id: 2,
    brand: 'Valvoline',
    grade: '15W-40',
    stoppedAt: DateTime(2026, 8, 2),
  );

  setUp(() {
    repository = _MockRepository();
    products = StreamController();
    when(() => repository.watchAll()).thenAnswer((_) => products.stream);
    cubit = ProductsCubit(repository: repository);
    states = [];
    cubit.stream.listen(states.add);
  });

  tearDown(() async {
    await cubit.close();
    await products.close();
  });

  Future<void> settle() => Future<void>.delayed(Duration.zero);

  Future<void> load(List<Product> list) async {
    cubit.watch();
    products.add(Right(list));
    await settle();
  }

  Iterable<ProductWrite> writes() =>
      states.whereType<ProductsLoaded>().map((state) => state.write);

  test('starts loading, then splits active and stopped', () async {
    expect(cubit.state, const ProductsLoading());

    await load([mobil, valvoline]);

    expect(states.last, ProductsLoaded(active: [mobil], stopped: [valvoline]));
  });

  test('a failing stream shows the error', () async {
    cubit.watch();
    products.add(const Left(DatabaseFailure('x')));
    await settle();

    expect(states.last, isA<ProductsError>());
  });

  test('search ignores case, spaces and dashes', () async {
    await load([mobil, sampleProduct(id: 3, brand: 'Castrol', grade: '20W-50')]);

    cubit.search(' 5w30 ');

    expect((states.last as ProductsLoaded).active, [mobil]);
  });

  test('a stop passes through inProgress to stopped', () async {
    when(() => repository.stop(1)).thenAnswer((_) async => const Right(unit));
    await load([mobil]);

    await cubit.stop(1);

    expect(writes().skip(1), [ProductWrite.inProgress, ProductWrite.stopped]);
  });

  test('two identical failures each reach the listener', () async {
    when(
      () => repository.stop(1),
    ).thenAnswer((_) async => const Left(DatabaseFailure('x')));
    await load([mobil]);

    await cubit.stop(1);
    await cubit.stop(1);

    expect(writes().where((write) => write == ProductWrite.failed), hasLength(2));
    expect((states.last as ProductsLoaded).writeFailure, isA<DatabaseFailure>());
  });

  test('reactivate passes through inProgress to reactivated', () async {
    when(
      () => repository.reactivate(2),
    ).thenAnswer((_) async => const Right(unit));
    await load([mobil, valvoline]);

    await cubit.reactivate(2);

    expect(writes().last, ProductWrite.reactivated);
  });

  test('close cancels the subscription', () async {
    cubit.watch();
    await cubit.close();

    expect(products.hasListener, isFalse);
  });
}
```

- [ ] **Step 2: Run it to see it fail**

Run: `flutter test test/features/products/view_model/products_cubit_test.dart`
Expected: compilation error, `products_cubit.dart` does not exist.

- [ ] **Step 3: Implement**

`lib/features/products/view_model/products_state.dart`:

```dart
import 'package:equatable/equatable.dart';

import '../../../core/error/failures.dart';
import '../model/product.dart';

enum ProductWrite { idle, inProgress, stopped, reactivated, failed }

sealed class ProductsState extends Equatable {
  const ProductsState();

  @override
  List<Object?> get props => const [];
}

final class ProductsLoading extends ProductsState {
  const ProductsLoading();
}

final class ProductsLoaded extends ProductsState {
  final List<Product> active;
  final List<Product> stopped;
  final String query;
  final ProductWrite write;
  final Failure? writeFailure;

  const ProductsLoaded({
    required this.active,
    required this.stopped,
    this.query = '',
    this.write = ProductWrite.idle,
    this.writeFailure,
  });

  @override
  List<Object?> get props => [active, stopped, query, write, writeFailure];
}

final class ProductsError extends ProductsState {
  final Failure failure;

  const ProductsError({required this.failure});

  @override
  List<Object?> get props => [failure];
}
```

`lib/features/products/view_model/products_cubit.dart`:

```dart
import 'dart:async';

import 'package:dartz/dartz.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/error/failures.dart';
import '../../../core/utils/search_text.dart';
import '../data/products_repository.dart';
import '../model/product.dart';
import 'products_state.dart';

class ProductsCubit extends Cubit<ProductsState> {
  final ProductsRepository repository;
  StreamSubscription<Either<Failure, List<Product>>>? _subscription;
  List<Product> _all = const [];
  String _query = '';
  ProductWrite _write = ProductWrite.idle;
  Failure? _writeFailure;

  ProductsCubit({required this.repository}) : super(const ProductsLoading());

  void watch() {
    final previous = _subscription;
    _subscription = repository.watchAll().listen((result) {
      if (isClosed) return;
      result.fold((failure) => emit(ProductsError(failure: failure)), (
        products,
      ) {
        _all = products;
        _emitLoaded();
      });
    });
    previous?.cancel();
  }

  void search(String query) {
    _query = query;
    if (state is ProductsLoaded) _emitLoaded();
  }

  Future<void> stop(int id) =>
      _change(() => repository.stop(id), ProductWrite.stopped);

  Future<void> reactivate(int id) =>
      _change(() => repository.reactivate(id), ProductWrite.reactivated);

  Future<void> _change(
    Future<Either<Failure, Unit>> Function() write,
    ProductWrite done,
  ) async {
    _setWrite(ProductWrite.inProgress);
    final result = await write();
    if (isClosed) return;
    result.fold(
      (failure) => _setWrite(ProductWrite.failed, failure),
      (_) => _setWrite(done),
    );
  }

  void _setWrite(ProductWrite write, [Failure? failure]) {
    _write = write;
    _writeFailure = failure;
    _emitLoaded();
  }

  void _emitLoaded() {
    final query = SearchText.fold(_query);
    final matches = [
      for (final product in _all)
        if (SearchText.fold(
          '${product.name ?? ''} ${product.brand} ${product.grade}',
        ).contains(query))
          product,
    ];
    emit(
      ProductsLoaded(
        active: [
          for (final product in matches)
            if (!product.isStopped) product,
        ],
        stopped: [
          for (final product in matches)
            if (product.isStopped) product,
        ],
        query: _query,
        write: _write,
        writeFailure: _writeFailure,
      ),
    );
  }

  @override
  Future<void> close() async {
    await _subscription?.cancel();
    return super.close();
  }
}
```

In `lib/features/products/products_di.dart`, import `'view_model/products_cubit.dart'` and add
`sl.registerFactory(() => ProductsCubit(repository: sl()));`.

- [ ] **Step 4: Run the test to see it pass**

Run: `flutter test test/features/products/`
Expected: all pass.

- [ ] **Step 5: Commit**

```bash
git add lib/features/products test/features/products
git commit -m "Add ProductsCubit with search and a write status"
```

---

### Task 6: `AppListTile.onLongPress` and `AppFormat.dayMonth`

**Files:**
- Modify: `lib/core/widgets/app_list_tile.dart`, `lib/core/utils/app_format.dart`, `lib/app/gallery/gallery_view.dart`, `.claude/rules/widgets.md`
- Test: `test/core/widgets/app_list_tile_test.dart`, `test/core/utils/app_format_test.dart`

**Interfaces:**
- Produces: `AppListTile(onLongPress: VoidCallback?)`; `AppFormat.dayMonth(DateTime value, String languageCode)` → «10 سبتمبر» / «10 September».

- [ ] **Step 1: Write the failing tests**

Append inside the locale group of `test/core/widgets/app_list_tile_test.dart`:

```dart
      testWidgets('a long-press fires, shows no chevron and is offered to screen readers', (
        tester,
      ) async {
        final handle = tester.ensureSemantics();
        var presses = 0;
        await tester.pumpWidget(
          testApp(
            SizedBox(
              width: 328,
              child: AppListTile(title: 'Mobil', onLongPress: () => presses++),
            ),
            locale: locale,
          ),
        );

        await tester.longPress(find.text('Mobil'));

        expect(presses, 1);
        expect(find.byIcon(AppIcons.forward), findsNothing);
        expect(
          tester.getSemantics(find.byType(AppListTile)),
          containsSemantics(hasLongPressAction: true),
        );
        handle.dispose();
      });
```

Append to `test/core/utils/app_format_test.dart`:

```dart
  test('dayMonth gives the day and month name', () {
    expect(AppFormat.dayMonth(DateTime(2026, 9, 10), 'ar'), '10 سبتمبر');
    expect(AppFormat.dayMonth(DateTime(2026, 9, 10), 'en'), '10 September');
  });
```

- [ ] **Step 2: Run them to see them fail**

Run: `flutter test test/core/widgets/app_list_tile_test.dart test/core/utils/app_format_test.dart`
Expected: compilation errors, `onLongPress` and `dayMonth` are undefined.

- [ ] **Step 3: Implement**

`lib/core/widgets/app_list_tile.dart`: add `final VoidCallback? onLongPress;` after `onTap`, the
constructor parameter `this.onLongPress,` after `this.onTap,`, and replace the ending

```dart
    if (onTap == null) return row;
    return MergeSemantics(
      child: Semantics(
        button: true,
        child: InkWell(onTap: onTap, child: row),
      ),
    );
```

with

```dart
    if (onTap == null && onLongPress == null) return row;
    return MergeSemantics(
      child: Semantics(
        button: onTap != null,
        child: InkWell(onTap: onTap, onLongPress: onLongPress, child: row),
      ),
    );
```

`lib/core/utils/app_format.dart`: add `static const _dayMonthPattern = 'd MMMM';` beside
`_datePattern`, and

```dart
  static String dayMonth(DateTime value, String languageCode) =>
      DateFormat(_dayMonthPattern, _resolve(languageCode)).format(value);
```

Gallery (`lib/app/gallery/gallery_view.dart`), second `DividedList` in "Cards and lists", add a child:

```dart
                  AppListTile(
                    title: 'Shell Helix 5W-40',
                    subtitle: 'اضغط مطوّل للإيقاف',
                    onLongPress: () {},
                  ),
```

`.claude/rules/widgets.md`, the AppListTile line becomes:

```markdown
- **AppListTile** — `badge` ends the title line, `meta` is a third line the caller composes; `onLongPress` is also a screen-reader action, but a keyboard cannot reach it (`title, subtitle, meta, badge, leading, trailing, onTap, onLongPress`)
```

- [ ] **Step 4: Run the tests to see them pass**

Run: `flutter test test/core/ test/app/gallery/`
Expected: all pass.

- [ ] **Step 5: Commit**

```bash
git add lib/core/widgets/app_list_tile.dart lib/core/utils/app_format.dart lib/app/gallery .claude/rules/widgets.md test/core
git commit -m "Let AppListTile take a long-press and AppFormat give day and month"
```

---

### Task 7: Product strings, text and the 04 pieces

**Files:**
- Modify: `lib/l10n/arb/app_ar.arb`, `lib/l10n/arb/app_en.arb` (then `flutter gen-l10n`)
- Create: `lib/features/products/view/widgets/product_text.dart`, `product_tile.dart`, `stopped_products_section.dart`, `stop_product_sheet.dart`
- Test: `test/features/products/view/widgets/product_text_test.dart`, `product_tile_test.dart`, `stopped_products_section_test.dart`, `stop_product_sheet_test.dart`

**Interfaces:**
- Consumes: `Product`, `SaleMode` (Task 3); `AppListTile.onLongPress`, `AppFormat.dayMonth` (Task 6).
- Produces: `extension ProductText on Product` with `title(l10n)`, `identity(l10n)`,
  `saleModeBadge(l10n)`, `stockLine(l10n)`, `priceLine(l10n)`; `ProductTile({required Product product, required VoidCallback onLongPress})`;
  `StoppedProductsSection({required List<Product> stopped, required ValueChanged<Product> onReactivate})`;
  `Future<bool?> showStopProductSheet(BuildContext context, Product product)`; the l10n keys below.

- [ ] **Step 1: Add the strings**

`app_ar.arb` (append before the closing brace):

```json
  "productsSearchHint": "ابحث بالاسم أو الماركة أو اللزوجة",
  "@productsSearchHint": { "description": "Search field hint on the products tab" },
  "newProduct": "منتج جديد",
  "@newProduct": { "description": "Products tab action and the new-product screen title" },
  "productsEmpty": "لسه مفيش منتجات",
  "@productsEmpty": { "description": "Products tab when the shop has no products" },
  "noResults": "مفيش نتايج",
  "@noResults": { "description": "A search that matches nothing" },
  "saleModeWhole": "جركن بس",
  "@saleModeWhole": { "description": "Sale mode: sold only as sealed containers" },
  "saleModeLiter": "لتر بس",
  "@saleModeLiter": { "description": "Sale mode: sold only by the litre" },
  "saleModeBothBadge": "جركن + لتر",
  "@saleModeBothBadge": { "description": "Product-row badge for a product sold both ways" },
  "productAutoName": "{brandGrade} — {litres} لتر",
  "@productAutoName": {
    "description": "A product's name when none was typed",
    "placeholders": { "brandGrade": { "type": "String", "example": "Castrol GTX 20W-50" }, "litres": { "type": "String", "example": "4" } }
  },
  "productIdentity": "{brand} · {grade} · {litres} لتر",
  "@productIdentity": {
    "description": "Brand, grade and size under a product's name",
    "placeholders": { "brand": { "type": "String", "example": "Mobil" }, "grade": { "type": "String", "example": "5W-30" }, "litres": { "type": "String", "example": "4" } }
  },
  "stockJerrycans": "{count, plural, =0{0 جركن} =1{جركن واحد} =2{جركنين} few{{count} جراكن} many{{count} جركن} other{{count} جركن}}",
  "@stockJerrycans": {
    "description": "Sealed stock of a product larger than 1 L",
    "placeholders": { "count": { "type": "int" } }
  },
  "stockBottles": "{count, plural, =0{0 عبوة} =1{عبوة واحدة} =2{عبوتين} few{{count} عبوات} many{{count} عبوة} other{{count} عبوة}}",
  "@stockBottles": {
    "description": "Sealed stock of a product of 1 L or less",
    "placeholders": { "count": { "type": "int" } }
  },
  "stockLoose": "{litres} لتر سايب",
  "@stockLoose": {
    "description": "Loose stock in litres",
    "placeholders": { "litres": { "type": "String", "example": "2.5" } }
  },
  "stockNegative": "سالب {stock}",
  "@stockNegative": {
    "description": "Sealed stock below zero",
    "placeholders": { "stock": { "type": "String", "example": "2 جركن" } }
  },
  "stockNegativeLitres": "سالب {litres} لتر",
  "@stockNegativeLitres": {
    "description": "Loose stock below zero",
    "placeholders": { "litres": { "type": "String", "example": "2" } }
  },
  "stockRecount": "راجع العدّ",
  "@stockRecount": { "description": "Appended to a negative stock line" },
  "priceJerrycan": "جركن {price}",
  "@priceJerrycan": { "description": "Price of a sealed container over 1 L", "placeholders": { "price": { "type": "String", "example": "950" } } },
  "priceBottle": "عبوة {price}",
  "@priceBottle": { "description": "Price of a sealed bottle of 1 L or less", "placeholders": { "price": { "type": "String", "example": "240" } } },
  "priceLitre": "لتر {price}",
  "@priceLitre": { "description": "Price of one loose litre", "placeholders": { "price": { "type": "String", "example": "260" } } },
  "stoppedProducts": "منتجات موقوفة",
  "@stoppedProducts": { "description": "Title of the collapsed stopped-products card" },
  "stoppedProductsHint": "مخفية من البيع والنقص · تاريخها محفوظ",
  "@stoppedProductsHint": { "description": "Line under the stopped-products title" },
  "stoppedOn": "اتوقف {date}",
  "@stoppedOn": { "description": "When a product was stopped", "placeholders": { "date": { "type": "String", "example": "10 سبتمبر" } } },
  "reactivate": "تفعيل",
  "@reactivate": { "description": "Button that brings a stopped product back" },
  "stopProductTitle": "إيقاف المنتج؟",
  "@stopProductTitle": { "description": "Title of the stop-product confirmation sheet" },
  "stopProductBody": "هيتخفى من البيع والنقص، وتاريخه محفوظ.",
  "@stopProductBody": { "description": "What stopping a product does" },
  "stopProduct": "إيقاف",
  "@stopProduct": { "description": "Confirms stopping a product" },
  "cancel": "إلغاء",
  "@cancel": { "description": "Dismisses a sheet without acting" },
  "productStopped": "اتوقف المنتج",
  "@productStopped": { "description": "Snackbar after stopping a product" },
  "productReactivated": "اتفعّل المنتج",
  "@productReactivated": { "description": "Snackbar after reactivating a product" }
```

`app_en.arb` (append before the closing brace):

```json
  "productsSearchHint": "Search by name, brand or grade",
  "newProduct": "New product",
  "productsEmpty": "No products yet",
  "noResults": "No results",
  "saleModeWhole": "Sealed only",
  "saleModeLiter": "By the litre",
  "saleModeBothBadge": "Sealed + litre",
  "productAutoName": "{brandGrade} — {litres} L",
  "productIdentity": "{brand} · {grade} · {litres} L",
  "stockJerrycans": "{count, plural, =1{1 jerrycan} other{{count} jerrycans}}",
  "stockBottles": "{count, plural, =1{1 bottle} other{{count} bottles}}",
  "stockLoose": "{litres} L loose",
  "stockNegative": "minus {stock}",
  "stockNegativeLitres": "minus {litres} L",
  "stockRecount": "recount",
  "priceJerrycan": "jerrycan {price}",
  "priceBottle": "bottle {price}",
  "priceLitre": "litre {price}",
  "stoppedProducts": "Stopped products",
  "stoppedProductsHint": "Hidden from sales and shortages · history kept",
  "stoppedOn": "Stopped {date}",
  "reactivate": "Reactivate",
  "stopProductTitle": "Stop this product?",
  "stopProductBody": "It leaves sales and shortages; its history stays.",
  "stopProduct": "Stop",
  "cancel": "Cancel",
  "productStopped": "Product stopped",
  "productReactivated": "Product reactivated"
```

Run: `flutter gen-l10n`

- [ ] **Step 2: Write the failing tests**

`test/features/products/view/widgets/product_text_test.dart`:

```dart
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:oil/features/products/model/sale_mode.dart';
import 'package:oil/features/products/view/widgets/product_text.dart';
import 'package:oil/l10n/gen/app_localizations.dart';

import '../../../../support/products.dart';

void main() {
  final ar = lookupAppLocalizations(const Locale('ar'));
  final en = lookupAppLocalizations(const Locale('en'));

  test('a product sold both ways shows sealed and loose stock', () {
    expect(sampleProduct().stockLine(ar), '12 جركن · 2.5 لتر سايب');
    expect(sampleProduct().stockLine(en), '12 jerrycans · 2.5 L loose');
  });

  test('a 1 L product counts bottles, and sealed-only hides loose stock', () {
    final total = sampleProduct(
      sizeMl: 1000,
      saleMode: SaleMode.whole,
      sealedQty: 18,
      looseMl: 0,
    );

    expect(total.stockLine(ar), '18 عبوة');
    expect(total.priceLine(ar), 'عبوة 950');
  });

  test('counts take the Arabic plural forms', () {
    String sealed(int count) => sampleProduct(
      saleMode: SaleMode.whole,
      sealedQty: count,
      looseMl: 0,
    ).stockLine(ar);

    expect(sealed(1), 'جركن واحد');
    expect(sealed(2), 'جركنين');
    expect(sealed(6), '6 جراكن');
    expect(sealed(12), '12 جركن');
  });

  test('negative stock says so and asks for a recount', () {
    final castrol = sampleProduct(sealedQty: 0, looseMl: -2000);

    expect(castrol.stockLine(ar), '0 جركن · سالب 2 لتر · راجع العدّ');
  });

  test('prices follow the sale mode', () {
    expect(sampleProduct().priceLine(ar), 'جركن 950 · لتر 260');
    expect(sampleProduct(saleMode: SaleMode.liter).priceLine(ar), 'لتر 260');
  });

  test('an unnamed product gets a name from brand, grade and size', () {
    expect(sampleProduct().title(ar), '⁨Mobil 5W-30⁩ — 4 لتر');
    expect(sampleProduct(name: 'Mobil Super 5W-30').title(ar), 'Mobil Super 5W-30');
    expect(sampleProduct().identity(en), '⁨Mobil⁩ · ⁨5W-30⁩ · 4 L');
  });
}
```

`test/features/products/view/widgets/product_tile_test.dart`:

```dart
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:oil/app/theme/app_colors.dart';
import 'package:oil/features/products/view/widgets/product_tile.dart';

import '../../../../support/products.dart';
import '../../../../support/pump_app.dart';

void main() {
  setUpAll(loadAppFonts);

  for (final locale in testLocales) {
    group(locale.languageCode, () {
      testWidgets('holds at 320 wide and 1.3x text', (tester) async {
        await tester.pumpWidget(
          testApp(
            SizedBox(
              width: 288,
              child: ProductTile(
                product: sampleProduct(name: 'Mobil Super 5W-30'),
                onLongPress: () {},
              ),
            ),
            locale: locale,
            textScale: 1.3,
          ),
        );

        expect(tester.takeException(), isNull);
      });
    });
  }

  testWidgets('negative stock is red and a long-press fires', (tester) async {
    var presses = 0;
    await tester.pumpWidget(
      testApp(
        SizedBox(
          width: 328,
          child: ProductTile(
            product: sampleProduct(sealedQty: 0, looseMl: -2000),
            onLongPress: () => presses++,
          ),
        ),
      ),
    );

    final stock = tester.widget<Text>(find.text('0 جركن · سالب 2 لتر · راجع العدّ'));
    expect(stock.style!.color, AppColors.red700);
    await tester.longPress(find.text('0 جركن · سالب 2 لتر · راجع العدّ'));
    expect(presses, 1);
  });
}
```

`test/features/products/view/widgets/stopped_products_section_test.dart`:

```dart
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:oil/features/products/model/product.dart';
import 'package:oil/features/products/view/widgets/stopped_products_section.dart';

import '../../../../support/products.dart';
import '../../../../support/pump_app.dart';

void main() {
  setUpAll(() => initializeDateFormatting());

  final valvoline = sampleProduct(
    id: 2,
    name: 'Valvoline 15W-40',
    stoppedAt: DateTime(2026, 8, 2),
  );

  testWidgets('starts collapsed and opens on a tap of its header', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    final reactivated = <Product>[];
    await tester.pumpWidget(
      testApp(
        SizedBox(
          width: 328,
          child: StoppedProductsSection(
            stopped: [valvoline],
            onReactivate: reactivated.add,
          ),
        ),
      ),
    );

    expect(find.text('Valvoline 15W-40'), findsNothing);
    expect(
      tester.getSemantics(find.text('منتجات موقوفة')),
      containsSemantics(hasExpandedState: true, isExpanded: false),
    );

    await tester.tap(find.text('منتجات موقوفة'));
    await tester.pumpAndSettle();

    expect(find.text('Valvoline 15W-40'), findsOneWidget);
    expect(find.text('اتوقف 2 أغسطس'), findsOneWidget);
    await tester.tap(find.text('تفعيل'));
    expect(reactivated, [valvoline]);
    handle.dispose();
  });
}
```

`test/features/products/view/widgets/stop_product_sheet_test.dart`:

```dart
import 'package:flutter_test/flutter_test.dart';
import 'package:oil/features/products/view/widgets/stop_product_sheet.dart';

import '../../../../support/products.dart';
import '../../../../support/pump_app.dart';

void main() {
  for (final (button, expected) in [('إيقاف', true), ('إلغاء', false)]) {
    testWidgets('«$button» closes the sheet with $expected', (tester) async {
      bool? result;
      await tester.pumpWidget(
        launcherApp(
          (context) async =>
              result = await showStopProductSheet(context, sampleProduct()),
        ),
      );

      await tester.tap(find.text('افتح'));
      await tester.pumpAndSettle();
      expect(find.text('إيقاف المنتج؟'), findsOneWidget);

      await tester.tap(find.text(button));
      await tester.pumpAndSettle();
      expect(result, expected);
    });
  }
}
```

- [ ] **Step 3: Run them to see them fail**

Run: `flutter test test/features/products/view/widgets/`
Expected: compilation errors, the four files do not exist.

- [ ] **Step 4: Implement**

`lib/features/products/view/widgets/product_text.dart`:

```dart
import '../../../../core/utils/app_format.dart';
import '../../../../l10n/gen/app_localizations.dart';
import '../../model/product.dart';
import '../../model/sale_mode.dart';

extension ProductText on Product {
  bool get _countsBottles => sizeMl <= 1000;

  String _litres(int ml) => AppFormat.decimal(ml / 1000);

  String title(AppLocalizations l10n) =>
      name ??
      l10n.productAutoName(AppFormat.isolate('$brand $grade'), _litres(sizeMl));

  String identity(AppLocalizations l10n) => l10n.productIdentity(
    AppFormat.isolate(brand),
    AppFormat.isolate(grade),
    _litres(sizeMl),
  );

  String saleModeBadge(AppLocalizations l10n) => switch (saleMode) {
    SaleMode.whole => l10n.saleModeWhole,
    SaleMode.liter => l10n.saleModeLiter,
    SaleMode.both => l10n.saleModeBothBadge,
  };

  String stockLine(AppLocalizations l10n) {
    String count(int n) =>
        _countsBottles ? l10n.stockBottles(n) : l10n.stockJerrycans(n);
    return [
      if (sealedQty < 0) l10n.stockNegative(count(-sealedQty)) else count(sealedQty),
      if (looseMl < 0)
        l10n.stockNegativeLitres(_litres(-looseMl))
      else if (saleMode != SaleMode.whole || looseMl > 0)
        l10n.stockLoose(_litres(looseMl)),
      if (isNegative) l10n.stockRecount,
    ].join(' · ');
  }

  String priceLine(AppLocalizations l10n) {
    final whole = wholePrice;
    final liter = literPrice;
    return [
      if (whole != null)
        _countsBottles
            ? l10n.priceBottle(AppFormat.money(whole))
            : l10n.priceJerrycan(AppFormat.money(whole)),
      if (liter != null) l10n.priceLitre(AppFormat.money(liter)),
    ].join(' · ');
  }
}
```

`lib/features/products/view/widgets/product_tile.dart`:

```dart
import 'package:flutter/material.dart';

import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_tone.dart';
import '../../../../app/theme/color_scheme.dart';
import '../../../../app/theme/typography_styles.dart';
import '../../../../core/constants/locale_info.dart';
import '../../../../core/widgets/app_list_tile.dart';
import '../../../../core/widgets/custom_badge.dart';
import '../../model/product.dart';
import 'product_text.dart';

class ProductTile extends StatelessWidget {
  final Product product;
  final VoidCallback onLongPress;

  const ProductTile({
    super.key,
    required this.product,
    required this.onLongPress,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final scheme = context.colorScheme;
    return AppListTile(
      title: product.title(l10n),
      badge: CustomBadge(text: product.saleModeBadge(l10n), tone: AppTone.info),
      subtitle: product.identity(l10n),
      meta: SizedBox(
        width: double.infinity,
        child: Wrap(
          alignment: WrapAlignment.spaceBetween,
          spacing: AppSpacing.s8,
          runSpacing: AppSpacing.s2,
          children: [
            Text(
              product.stockLine(l10n),
              style: TS.medium12.copyWith(
                color: product.isNegative
                    ? AppTone.danger.colors.color
                    : scheme.onSurface,
              ),
            ),
            Text(
              product.priceLine(l10n),
              style: TS.regular12.copyWith(color: scheme.onSurfaceVariant),
            ),
          ],
        ),
      ),
      onLongPress: onLongPress,
    );
  }
}
```

`lib/features/products/view/widgets/stopped_products_section.dart`:

```dart
import 'package:flutter/material.dart';

import '../../../../app/theme/app_icons.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_tone.dart';
import '../../../../app/theme/color_scheme.dart';
import '../../../../app/theme/typography_styles.dart';
import '../../../../core/constants/locale_info.dart';
import '../../../../core/utils/app_format.dart';
import '../../../../core/widgets/app_list_tile.dart';
import '../../../../core/widgets/custom_badge.dart';
import '../../../../core/widgets/custom_elevated_button.dart';
import '../../../../core/widgets/divided_list.dart';
import '../../../../core/widgets/section_header.dart';
import '../../model/product.dart';
import 'product_text.dart';

class StoppedProductsSection extends StatefulWidget {
  final List<Product> stopped;
  final ValueChanged<Product> onReactivate;

  const StoppedProductsSection({
    super.key,
    required this.stopped,
    required this.onReactivate,
  });

  @override
  State<StoppedProductsSection> createState() => _StoppedProductsSectionState();
}

class _StoppedProductsSectionState extends State<StoppedProductsSection> {
  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final scheme = context.colorScheme;
    final languageCode = Localizations.localeOf(context).languageCode;
    return AnimatedSize(
      duration: Durations.short4,
      alignment: AlignmentDirectional.topStart,
      child: DividedList(
        header: MergeSemantics(
          child: Semantics(
            button: true,
            expanded: _expanded,
            child: InkWell(
              onTap: () => setState(() => _expanded = !_expanded),
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 48),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: AppSpacing.s2,
                  children: [
                    SectionHeader(
                      title: l10n.stoppedProducts,
                      badge: CustomBadge(
                        text: '${widget.stopped.length}',
                        tone: AppTone.neutral,
                      ),
                      trailing: Icon(
                        _expanded ? AppIcons.collapse : AppIcons.expand,
                        size: 18,
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                    Text(
                      l10n.stoppedProductsHint,
                      style: TS.regular12.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
        children: [
          if (_expanded)
            for (final product in widget.stopped)
              AppListTile(
                title: product.title(l10n),
                subtitle: l10n.stoppedOn(
                  AppFormat.dayMonth(product.stoppedAt!, languageCode),
                ),
                trailing: CustomElevatedButton(
                  variant: ButtonVariant.tonal,
                  size: ButtonSize.compact,
                  onPressed: () => widget.onReactivate(product),
                  child: Text(l10n.reactivate),
                ),
              ),
        ],
      ),
    );
  }
}
```

`lib/features/products/view/widgets/stop_product_sheet.dart`:

```dart
import 'package:flutter/material.dart';

import '../../../../app/theme/app_icons.dart';
import '../../../../app/theme/app_tone.dart';
import '../../../../core/constants/locale_info.dart';
import '../../../../core/widgets/app_bottom_sheet.dart';
import '../../../../core/widgets/form_footer.dart';
import '../../model/product.dart';
import 'product_text.dart';

Future<bool?> showStopProductSheet(BuildContext context, Product product) {
  final l10n = context.l10n;
  return showAppBottomSheet<bool>(
    context: context,
    builder: (sheetContext) => AppBottomSheet(
      title: l10n.stopProductTitle,
      subtitle: product.title(l10n),
      icon: AppIcons.warning,
      tone: AppTone.warning,
      footer: FormFooter(
        decorated: false,
        onPrimary: () => Navigator.of(sheetContext).pop(true),
        primaryLabel: l10n.stopProduct,
        onSecondary: () => Navigator.of(sheetContext).pop(false),
        secondaryLabel: l10n.cancel,
      ),
      child: Text(l10n.stopProductBody),
    ),
  );
}
```

If `containsSemantics(hasExpandedState: true, isExpanded: false)` is not found on the title's node,
assert on `find.byType(StoppedProductsSection)` instead; the `MergeSemantics` makes the header one
node.

- [ ] **Step 5: Run the tests to see them pass**

Run: `flutter test test/features/products/view/widgets/`
Expected: all pass.

- [ ] **Step 6: Commit**

```bash
git add lib/l10n lib/features/products/view/widgets test/features/products/view/widgets
git commit -m "Add the product row, stopped card, stop sheet and their strings"
```

---

### Task 8: `NewProductCubit`

**Files:**
- Create: `lib/features/products/view_model/new_product_state.dart`, `new_product_cubit.dart`
- Modify: `lib/features/products/products_di.dart`
- Test: `test/features/products/view_model/new_product_cubit_test.dart`

**Interfaces:**
- Consumes: `ProductsRepository` (Task 4), `ProductDraft`, `Product` (Task 3), `FieldError`, `SearchText`.
- Produces: `enum ProductField { name, brand, grade, size, cost, wholePrice, literPrice, sealed, loose, minSealed }`;
  `enum NewProductStatus { editing, inProgress, saved, reactivated, failed }`;
  `final class NewProductState` (`input`, `saleMode`, `errors`, `brands`, `match`, `status`, `failure`);
  `NewProductCubit({required ProductsRepository repository})` with `Future<void> start()`,
  `void fieldChanged(ProductField field, String text)`, `void saleModeChanged(SaleMode mode)`,
  `Future<void> submit()`, `Future<void> reactivateMatch()`, `void dismissMatch()`.

- [ ] **Step 1: Write the failing test** — `test/features/products/view_model/new_product_cubit_test.dart`

```dart
import 'dart:async';

import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:oil/core/error/failures.dart';
import 'package:oil/core/error/field_error.dart';
import 'package:oil/core/utils/money.dart';
import 'package:oil/features/products/data/products_repository.dart';
import 'package:oil/features/products/model/product_draft.dart';
import 'package:oil/features/products/model/sale_mode.dart';
import 'package:oil/features/products/view_model/new_product_cubit.dart';
import 'package:oil/features/products/view_model/new_product_state.dart';

import '../../../support/products.dart';

class _MockRepository extends Mock implements ProductsRepository {}

const _mobil = ProductDraft(
  brand: 'Mobil',
  grade: '5W-30',
  sizeMl: 4000,
  saleMode: SaleMode.both,
  cost: Money.pounds(820),
  wholePrice: Money.pounds(950),
  literPrice: Money.pounds(260),
  sealedQty: 10,
  looseMl: 2500,
  minSealed: 3,
);

void main() {
  late _MockRepository repository;
  late NewProductCubit cubit;
  late List<NewProductStatus> statuses;

  setUpAll(() => registerFallbackValue(_mobil));

  setUp(() {
    repository = _MockRepository();
    when(() => repository.getAll()).thenAnswer(
      (_) async => Right([
        sampleProduct(id: 7, stoppedAt: DateTime(2026, 9, 10)),
        sampleProduct(id: 8, brand: 'Castrol', grade: '20W-50'),
      ]),
    );
    cubit = NewProductCubit(repository: repository);
    statuses = [];
    cubit.stream.listen((state) => statuses.add(state.status));
  });

  tearDown(() => cubit.close());

  void fill(Map<ProductField, String> values) => values.forEach(cubit.fieldChanged);

  void fillMobil() => fill({
    ProductField.brand: 'Mobil',
    ProductField.grade: '5W-30',
    ProductField.size: '4',
    ProductField.cost: '820',
    ProductField.wholePrice: '950',
    ProductField.literPrice: '260',
    ProductField.sealed: '10',
    ProductField.loose: '2.5',
  });

  test('an empty form flags every required field and saves nothing', () async {
    await cubit.submit();

    expect(cubit.state.errors, {
      ProductField.brand: FieldError.required,
      ProductField.grade: FieldError.required,
      ProductField.size: FieldError.required,
      ProductField.cost: FieldError.required,
      ProductField.wholePrice: FieldError.required,
      ProductField.literPrice: FieldError.required,
      ProductField.sealed: FieldError.required,
    });
    verifyNever(() => repository.add(any()));
  });

  test('a sealed-only product needs no litre price', () async {
    cubit.saleModeChanged(SaleMode.whole);
    await cubit.submit();

    expect(cubit.state.errors.keys, isNot(contains(ProductField.literPrice)));
  });

  test('a size of zero is not a number the form accepts', () async {
    cubit.fieldChanged(ProductField.size, '0');
    await cubit.submit();

    expect(cubit.state.errors[ProductField.size], FieldError.invalidNumber);
  });

  test('typing clears that field\'s error', () async {
    await cubit.submit();
    cubit.fieldChanged(ProductField.brand, 'M');

    expect(cubit.state.errors.keys, isNot(contains(ProductField.brand)));
  });

  test('a valid form saves litres as millilitres and pounds as piasters', () async {
    when(() => repository.add(any())).thenAnswer((_) async => const Right(1));
    fillMobil();

    await cubit.submit();

    verify(() => repository.add(_mobil)).called(1);
    expect(statuses, containsAllInOrder([NewProductStatus.inProgress, NewProductStatus.saved]));
  });

  test('a second tap while saving, or after, saves once', () async {
    final saving = Completer<Either<Failure, int>>();
    when(() => repository.add(any())).thenAnswer((_) => saving.future);
    fillMobil();

    final first = cubit.submit();
    await cubit.submit();
    saving.complete(const Right(1));
    await first;
    await cubit.submit();

    verify(() => repository.add(any())).called(1);
  });

  test('a failed save keeps the input, and a second failure fires again', () async {
    when(
      () => repository.add(any()),
    ).thenAnswer((_) async => const Left(DatabaseFailure('x')));
    fillMobil();

    await cubit.submit();
    await cubit.submit();

    expect(statuses.where((status) => status == NewProductStatus.failed), hasLength(2));
    expect(cubit.state.input[ProductField.brand], 'Mobil');
    expect(cubit.state.failure, isA<DatabaseFailure>());
  });

  test('brands come from every product, once each, sorted', () async {
    await cubit.start();

    expect(cubit.state.brands, ['Castrol', 'Mobil']);
  });

  test('a stopped product with the same identity is offered, whatever the spelling', () async {
    await cubit.start();
    fill({
      ProductField.brand: 'mobil ',
      ProductField.grade: '5w30',
      ProductField.size: '4',
    });

    expect(cubit.state.match?.id, 7);

    cubit.fieldChanged(ProductField.size, '1');
    expect(cubit.state.match, isNull);
  });

  test('dismissing hides that match for good', () async {
    await cubit.start();
    fill({
      ProductField.brand: 'Mobil',
      ProductField.grade: '5W-30',
      ProductField.size: '4',
    });

    cubit.dismissMatch();
    cubit.fieldChanged(ProductField.size, '1');
    cubit.fieldChanged(ProductField.size, '4');

    expect(cubit.state.match, isNull);
  });

  test('reactivating the match brings it back', () async {
    when(() => repository.reactivate(7)).thenAnswer((_) async => const Right(unit));
    await cubit.start();
    fill({
      ProductField.brand: 'Mobil',
      ProductField.grade: '5W-30',
      ProductField.size: '4',
    });

    await cubit.reactivateMatch();

    verify(() => repository.reactivate(7)).called(1);
    expect(cubit.state.status, NewProductStatus.reactivated);
  });
}
```

- [ ] **Step 2: Run it to see it fail**

Run: `flutter test test/features/products/view_model/new_product_cubit_test.dart`
Expected: compilation error, `new_product_cubit.dart` does not exist.

- [ ] **Step 3: Implement**

`lib/features/products/view_model/new_product_state.dart`:

```dart
import 'package:equatable/equatable.dart';

import '../../../core/error/failures.dart';
import '../../../core/error/field_error.dart';
import '../model/product.dart';
import '../model/sale_mode.dart';

enum ProductField {
  name,
  brand,
  grade,
  size,
  cost,
  wholePrice,
  literPrice,
  sealed,
  loose,
  minSealed,
}

enum NewProductStatus { editing, inProgress, saved, reactivated, failed }

final class NewProductState extends Equatable {
  final Map<ProductField, String> input;
  final SaleMode saleMode;
  final Map<ProductField, FieldError> errors;
  final List<String> brands;
  final Product? match;
  final NewProductStatus status;
  final Failure? failure;

  const NewProductState({
    this.input = const {ProductField.minSealed: '3'},
    this.saleMode = SaleMode.both,
    this.errors = const {},
    this.brands = const [],
    this.match,
    this.status = NewProductStatus.editing,
    this.failure,
  });

  bool get isBusy => switch (status) {
    NewProductStatus.inProgress ||
    NewProductStatus.saved ||
    NewProductStatus.reactivated => true,
    NewProductStatus.editing || NewProductStatus.failed => false,
  };

  NewProductState copyWith({
    Map<ProductField, String>? input,
    SaleMode? saleMode,
    Map<ProductField, FieldError>? errors,
    List<String>? brands,
    Product? Function()? match,
    NewProductStatus? status,
    Failure? Function()? failure,
  }) {
    return NewProductState(
      input: input ?? this.input,
      saleMode: saleMode ?? this.saleMode,
      errors: errors ?? this.errors,
      brands: brands ?? this.brands,
      match: match == null ? this.match : match(),
      status: status ?? this.status,
      failure: failure == null ? this.failure : failure(),
    );
  }

  @override
  List<Object?> get props => [
    input,
    saleMode,
    errors,
    brands,
    match,
    status,
    failure,
  ];
}
```

`lib/features/products/view_model/new_product_cubit.dart`:

```dart
import 'package:dartz/dartz.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/error/failures.dart';
import '../../../core/error/field_error.dart';
import '../../../core/utils/money.dart';
import '../../../core/utils/search_text.dart';
import '../data/products_repository.dart';
import '../model/product.dart';
import '../model/product_draft.dart';
import '../model/sale_mode.dart';
import 'new_product_state.dart';

class NewProductCubit extends Cubit<NewProductState> {
  final ProductsRepository repository;
  List<Product> _stopped = const [];
  int? _dismissedId;

  NewProductCubit({required this.repository}) : super(const NewProductState());

  Future<void> start() async {
    final result = await repository.getAll();
    if (isClosed) return;
    result.fold((_) {}, (products) {
      _stopped = [
        for (final product in products)
          if (product.isStopped) product,
      ];
      emit(
        state.copyWith(
          brands: {for (final product in products) product.brand}.toList()
            ..sort(),
          match: () => _matchFor(state.input),
        ),
      );
    });
  }

  void fieldChanged(ProductField field, String text) {
    if ((state.input[field] ?? '') == text) return;
    final input = {...state.input, field: text};
    emit(
      state.copyWith(
        input: input,
        errors: {...state.errors}..remove(field),
        match: () => _matchFor(input),
      ),
    );
  }

  void saleModeChanged(SaleMode saleMode) {
    emit(
      state.copyWith(
        saleMode: saleMode,
        errors: {...state.errors}
          ..remove(ProductField.wholePrice)
          ..remove(ProductField.literPrice)
          ..remove(ProductField.loose),
      ),
    );
  }

  void dismissMatch() {
    _dismissedId = state.match?.id;
    emit(state.copyWith(match: () => null));
  }

  Future<void> submit() async {
    if (state.isBusy) return;
    final errors = <ProductField, FieldError>{};
    final draft = _validate(errors);
    if (draft == null) {
      emit(state.copyWith(errors: errors, status: NewProductStatus.editing));
      return;
    }
    await _save(() => repository.add(draft), NewProductStatus.saved);
  }

  Future<void> reactivateMatch() async {
    final match = state.match;
    if (match == null || state.isBusy) return;
    await _save(
      () => repository.reactivate(match.id),
      NewProductStatus.reactivated,
    );
  }

  Future<void> _save(
    Future<Either<Failure, Object>> Function() write,
    NewProductStatus done,
  ) async {
    emit(state.copyWith(errors: const {}, status: NewProductStatus.inProgress));
    final result = await write();
    if (isClosed) return;
    emit(
      result.fold(
        (failure) => state.copyWith(
          status: NewProductStatus.failed,
          failure: () => failure,
        ),
        (_) => state.copyWith(status: done),
      ),
    );
  }

  Product? _matchFor(Map<ProductField, String> input) {
    final brand = SearchText.fold(input[ProductField.brand] ?? '');
    final grade = SearchText.fold(input[ProductField.grade] ?? '');
    final litres = double.tryParse((input[ProductField.size] ?? '').trim());
    if (brand.isEmpty || grade.isEmpty || litres == null) return null;
    final sizeMl = (litres * 1000).round();
    for (final product in _stopped) {
      if (product.id != _dismissedId &&
          product.sizeMl == sizeMl &&
          SearchText.fold(product.brand) == brand &&
          SearchText.fold(product.grade) == grade) {
        return product;
      }
    }
    return null;
  }

  ProductDraft? _validate(Map<ProductField, FieldError> errors) {
    String text(ProductField field) => (state.input[field] ?? '').trim();

    String? word(ProductField field) {
      final value = text(field);
      if (value.isEmpty) errors[field] = FieldError.required;
      return value.isEmpty ? null : value;
    }

    int? whole(ProductField field, {bool needed = true}) {
      final value = text(field);
      if (value.isEmpty) {
        if (needed) errors[field] = FieldError.required;
        return null;
      }
      final number = int.tryParse(value);
      if (number == null || number < 0) {
        errors[field] = FieldError.invalidNumber;
        return null;
      }
      return number;
    }

    int? millilitres(
      ProductField field, {
      bool needed = true,
      bool positive = false,
    }) {
      final value = text(field);
      if (value.isEmpty) {
        if (needed) errors[field] = FieldError.required;
        return null;
      }
      final litres = double.tryParse(value);
      if (litres == null || litres < 0 || (positive && litres == 0)) {
        errors[field] = FieldError.invalidNumber;
        return null;
      }
      return (litres * 1000).round();
    }

    final mode = state.saleMode;
    final brand = word(ProductField.brand);
    final grade = word(ProductField.grade);
    final sizeMl = millilitres(ProductField.size, positive: true);
    final cost = whole(ProductField.cost);
    final wholePrice = mode == SaleMode.liter
        ? null
        : whole(ProductField.wholePrice);
    final literPrice = mode == SaleMode.whole
        ? null
        : whole(ProductField.literPrice);
    final sealed = whole(ProductField.sealed);
    final looseMl = mode == SaleMode.whole
        ? 0
        : millilitres(ProductField.loose, needed: false) ?? 0;
    final minSealed = whole(ProductField.minSealed, needed: false) ?? 0;
    if (errors.isNotEmpty) return null;
    final name = text(ProductField.name);
    return ProductDraft(
      name: name.isEmpty ? null : name,
      brand: brand!,
      grade: grade!,
      sizeMl: sizeMl!,
      saleMode: mode,
      cost: Money.pounds(cost!),
      wholePrice: wholePrice == null ? null : Money.pounds(wholePrice),
      literPrice: literPrice == null ? null : Money.pounds(literPrice),
      sealedQty: sealed!,
      looseMl: looseMl,
      minSealed: minSealed,
    );
  }
}
```

In `lib/features/products/products_di.dart`, import `'view_model/new_product_cubit.dart'` and add
`sl.registerFactory(() => NewProductCubit(repository: sl()));`.

- [ ] **Step 4: Run the test to see it pass**

Run: `flutter test test/features/products/view_model/`
Expected: all pass.

- [ ] **Step 5: Commit**

```bash
git add lib/features/products test/features/products/view_model
git commit -m "Add NewProductCubit with validation and the stopped-product match"
```

---

### Task 9: The Products tab (04)

**Files:**
- Modify: `lib/features/products/view/products_view.dart`, `lib/app/routes/app_router.dart`
- Test: `test/features/products/view/products_view_test.dart`, `test/app/routes/app_router_test.dart`

**Interfaces:**
- Consumes: `ProductsCubit`, `ProductsState`, `ProductWrite` (Task 5); the Task 7 widgets;
  `Failure.localized` (Task 2); `AppRoutes.newProductPath` (added in Task 10 — until then the
  button pushes nothing; add the constant now: `static const newProductPath = '/new-product';` in
  `lib/app/routes/app_routes.dart`).
- Produces: `ProductsView` reading `ProductsCubit` from context.

- [ ] **Step 1: Write the failing test** — `test/features/products/view/products_view_test.dart`

```dart
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:oil/core/error/failures.dart';
import 'package:oil/features/products/data/products_repository.dart';
import 'package:oil/features/products/view/products_view.dart';
import 'package:oil/features/products/view_model/products_cubit.dart';
import 'package:oil/features/products/view_model/products_state.dart';

import '../../../support/products.dart';
import '../../../support/pump_app.dart';

class _FakeProductsCubit extends Cubit<ProductsState> implements ProductsCubit {
  _FakeProductsCubit(super.initialState);

  final stops = <int>[];
  final reactivations = <int>[];

  @override
  ProductsRepository get repository => throw UnimplementedError();

  @override
  void watch() {}

  @override
  void search(String query) {}

  @override
  Future<void> stop(int id) async => stops.add(id);

  @override
  Future<void> reactivate(int id) async => reactivations.add(id);

  void push(ProductsState state) => emit(state);
}

final _mobil = sampleProduct(name: 'Mobil Super 5W-30');
final _valvoline = sampleProduct(
  id: 2,
  name: 'Valvoline 15W-40',
  stoppedAt: DateTime(2026, 8, 2),
);

void main() {
  setUpAll(loadAppFonts);

  Future<_FakeProductsCubit> pump(
    WidgetTester tester,
    ProductsState state, {
    Locale locale = const Locale('ar'),
    double textScale = 1,
  }) async {
    final cubit = _FakeProductsCubit(state);
    addTearDown(cubit.close);
    await tester.pumpWidget(
      testApp(
        BlocProvider<ProductsCubit>.value(
          value: cubit,
          child: const ProductsView(),
        ),
        framed: false,
        locale: locale,
        textScale: textScale,
      ),
    );
    return cubit;
  }

  testWidgets('loading shows a spinner', (tester) async {
    await pump(tester, const ProductsLoading());

    expect(find.byType(CircularProgressIndicator), findsOneWidget);
  });

  testWidgets('an error shows the localized message', (tester) async {
    await pump(tester, const ProductsError(failure: DatabaseFailure('x')));

    expect(find.text('حصلت مشكلة في بيانات المحل، حاول تاني'), findsOneWidget);
  });

  testWidgets('no products and no search shows the empty view', (tester) async {
    await pump(tester, const ProductsLoaded(active: [], stopped: []));

    expect(find.text('لسه مفيش منتجات'), findsOneWidget);
  });

  testWidgets('a search with no match says so', (tester) async {
    await pump(
      tester,
      const ProductsLoaded(active: [], stopped: [], query: 'zzz'),
    );

    expect(find.text('مفيش نتايج'), findsOneWidget);
  });

  testWidgets('lists active products, with stopped ones folded away', (
    tester,
  ) async {
    await pump(tester, ProductsLoaded(active: [_mobil], stopped: [_valvoline]));

    expect(find.text('Mobil Super 5W-30'), findsOneWidget);
    expect(find.text('منتجات موقوفة'), findsOneWidget);
    expect(find.text('Valvoline 15W-40'), findsNothing);
  });

  testWidgets('a long-press asks, then stops the product', (tester) async {
    final cubit = await pump(tester, ProductsLoaded(active: [_mobil], stopped: const []));

    await tester.longPress(find.text('Mobil Super 5W-30'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('إيقاف'));
    await tester.pumpAndSettle();

    expect(cubit.stops, [1]);
  });

  testWidgets('a write that lands shows its snackbar', (tester) async {
    final cubit = await pump(tester, ProductsLoaded(active: [_mobil], stopped: const []));

    cubit.push(
      ProductsLoaded(active: const [], stopped: [_mobil], write: ProductWrite.stopped),
    );
    await tester.pump();

    expect(find.text('اتوقف المنتج'), findsOneWidget);
    await tester.pump(const Duration(seconds: 4));
  });

  for (final locale in testLocales) {
    testWidgets('holds at 320 wide and 1.3x text, ${locale.languageCode}', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      await pump(
        tester,
        ProductsLoaded(active: [_mobil], stopped: [_valvoline]),
        locale: locale,
        textScale: 1.3,
      );

      expect(tester.takeException(), isNull);
    });
  }
}
```

Add to `test/app/routes/app_router_test.dart`:

```dart
  testWidgets('the products tab reads the database', (tester) async {
    await pumpRouter(tester);

    await tester.tap(navLabel('المنتجات'));
    await tester.pumpAndSettle();

    expect(find.text('لسه مفيش منتجات'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
    await tester.pump();
  });
```

- [ ] **Step 2: Run them to see them fail**

Run: `flutter test test/features/products/view/products_view_test.dart test/app/routes/app_router_test.dart`
Expected: FAIL — the placeholder `ProductsView` shows «لسه مفيش حاجة هنا» and reads no Cubit.

- [ ] **Step 3: Implement** — `lib/features/products/view/products_view.dart`

```dart
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../app/routes/app_routes.dart';
import '../../../app/theme/app_icons.dart';
import '../../../app/theme/app_spacing.dart';
import '../../../core/constants/locale_info.dart';
import '../../../core/presentation/utils/enum_localization.dart';
import '../../../core/widgets/app_scaffold.dart';
import '../../../core/widgets/app_search_bar.dart';
import '../../../core/widgets/custom_elevated_button.dart';
import '../../../core/widgets/custom_empty_view.dart';
import '../../../core/widgets/custom_error_view.dart';
import '../../../core/widgets/custom_snackbar.dart';
import '../../../core/widgets/divided_list.dart';
import '../../../core/widgets/scrollable_center.dart';
import '../model/product.dart';
import '../view_model/products_cubit.dart';
import '../view_model/products_state.dart';
import 'widgets/product_tile.dart';
import 'widgets/stop_product_sheet.dart';
import 'widgets/stopped_products_section.dart';

class ProductsView extends StatelessWidget {
  const ProductsView({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final cubit = context.read<ProductsCubit>();
    return BlocListener<ProductsCubit, ProductsState>(
      listenWhen: (previous, current) =>
          current is ProductsLoaded &&
          current.write !=
              (previous is ProductsLoaded ? previous.write : ProductWrite.idle),
      listener: (context, state) {
        if (state is! ProductsLoaded) return;
        switch (state.write) {
          case ProductWrite.stopped:
            CustomSnackBar.showSuccess(context, message: l10n.productStopped);
          case ProductWrite.reactivated:
            CustomSnackBar.showSuccess(
              context,
              message: l10n.productReactivated,
            );
          case ProductWrite.failed:
            CustomSnackBar.showError(
              context,
              message: state.writeFailure?.localized(l10n) ?? l10n.genericError,
            );
          case ProductWrite.idle || ProductWrite.inProgress:
            break;
        }
      },
      child: AppScaffold(
        title: l10n.navProducts,
        actions: [
          CustomElevatedButton(
            size: ButtonSize.compact,
            icon: AppIcons.add,
            onPressed: () => context.push(AppRoutes.newProductPath),
            child: Text(l10n.newProduct),
          ),
        ],
        body: Column(
          children: [
            Padding(
              padding: const EdgeInsetsDirectional.fromSTEB(
                AppSpacing.s16,
                AppSpacing.s12,
                AppSpacing.s16,
                AppSpacing.s4,
              ),
              child: AppSearchBar(
                hintText: l10n.productsSearchHint,
                onChanged: cubit.search,
              ),
            ),
            Expanded(
              child: BlocBuilder<ProductsCubit, ProductsState>(
                buildWhen: (previous, current) =>
                    previous is! ProductsLoaded ||
                    current is! ProductsLoaded ||
                    previous.active != current.active ||
                    previous.stopped != current.stopped ||
                    previous.query != current.query,
                builder: (context, state) => switch (state) {
                  ProductsLoading() => const Center(
                    child: CircularProgressIndicator(),
                  ),
                  ProductsError(:final failure) => ScrollableCenter(
                    child: CustomErrorView(
                      message: failure.localized(l10n),
                      onRetry: cubit.watch,
                    ),
                  ),
                  ProductsLoaded() => _ProductsList(state: state),
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ProductsList extends StatelessWidget {
  final ProductsLoaded state;

  const _ProductsList({required this.state});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final cubit = context.read<ProductsCubit>();
    if (state.active.isEmpty && state.stopped.isEmpty) {
      return ScrollableCenter(
        child: state.query.isEmpty
            ? CustomEmptyView(
                title: l10n.productsEmpty,
                icon: AppIcons.products,
                action: CustomElevatedButton(
                  icon: AppIcons.add,
                  onPressed: () => context.push(AppRoutes.newProductPath),
                  child: Text(l10n.newProduct),
                ),
              )
            : CustomEmptyView(title: l10n.noResults, icon: AppIcons.search),
      );
    }
    return SingleChildScrollView(
      padding: const EdgeInsetsDirectional.all(AppSpacing.s16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpacing.s12,
        children: [
          if (state.active.isNotEmpty)
            DividedList(
              children: [
                for (final product in state.active)
                  ProductTile(
                    product: product,
                    onLongPress: () => _confirmStop(context, product),
                  ),
              ],
            ),
          if (state.stopped.isNotEmpty)
            StoppedProductsSection(
              stopped: state.stopped,
              onReactivate: (product) => cubit.reactivate(product.id),
            ),
        ],
      ),
    );
  }

  Future<void> _confirmStop(BuildContext context, Product product) async {
    final stop = await showStopProductSheet(context, product);
    if (stop == true && context.mounted) {
      context.read<ProductsCubit>().stop(product.id);
    }
  }
}
```

`lib/app/routes/app_router.dart`: the products branch becomes

```dart
          _branch(
            'products',
            AppRoutes.productsPath,
            BlocProvider(
              create: (_) => sl<ProductsCubit>()..watch(),
              child: const ProductsView(),
            ),
          ),
```

with the imports `package:flutter_bloc/flutter_bloc.dart`, `../../core/di/dependency_injection.dart`
and `../../features/products/view_model/products_cubit.dart`.

- [ ] **Step 4: Run the tests to see them pass**

Run: `flutter test test/features/products/ test/app/`
Expected: all pass. If the router test reports "A Timer is still pending", keep its last two lines
(unmount and pump) — they flush Drift's stream cleanup timer.

- [ ] **Step 5: Commit**

```bash
git add lib/features/products/view/products_view.dart lib/app/routes test/features/products/view/products_view_test.dart test/app/routes
git commit -m "Build the Products tab on the live list"
```

---

### Task 10: The new-product screen (05)

**Files:**
- Create: `lib/features/products/view/new_product_view.dart`
- Modify: `lib/app/routes/app_router.dart`, `lib/l10n/arb/app_ar.arb`, `lib/l10n/arb/app_en.arb`
- Test: `test/features/products/view/new_product_view_test.dart`, `test/app/routes/app_router_test.dart`

**Interfaces:**
- Consumes: `NewProductCubit`, `NewProductState`, `ProductField`, `NewProductStatus` (Task 8);
  `ProductText.identity` (Task 7); `AppRoutes.newProductPath` (Task 9).
- Produces: `NewProductView`; the route `/new-product`.

- [ ] **Step 1: Add the strings**

`app_ar.arb`:

```json
  "productName": "اسم المنتج",
  "@productName": { "description": "Optional name field on the new-product screen" },
  "autoNameHint": "تلقائي: {name}",
  "@autoNameHint": { "description": "Hint showing the name used when none is typed", "placeholders": { "name": { "type": "String", "example": "Mobil 5W-30 — 4 لتر" } } },
  "autoNameEmpty": "تلقائي من الماركة واللزوجة والحجم",
  "@autoNameEmpty": { "description": "Name hint before brand, grade and size are typed" },
  "brand": "الماركة",
  "@brand": { "description": "Brand field label" },
  "grade": "اللزوجة",
  "@grade": { "description": "Oil grade (viscosity) field label" },
  "size": "الحجم",
  "@size": { "description": "Container size field label" },
  "litreUnit": "لتر",
  "@litreUnit": { "description": "Unit shown inside litre fields" },
  "saleMode": "طريقة البيع",
  "@saleMode": { "description": "Sale mode control label" },
  "saleModeBoth": "الاتنين",
  "@saleModeBoth": { "description": "Sale mode: sold both sealed and by the litre" },
  "cost": "التكلفة",
  "@cost": { "description": "Cost of one sealed container" },
  "wholePrice": "سعر الجركن",
  "@wholePrice": { "description": "Price of one sealed container" },
  "literPrice": "سعر اللتر",
  "@literPrice": { "description": "Price of one loose litre" },
  "sealedQty": "جراكن مقفولة",
  "@sealedQty": { "description": "Sealed containers in stock" },
  "looseLitres": "لتر سايب",
  "@looseLitres": { "description": "Loose litres in stock" },
  "minSealed": "حد النقص",
  "@minSealed": { "description": "Shortage threshold in sealed containers" },
  "saveProduct": "حفظ المنتج",
  "@saveProduct": { "description": "Saves the new product" },
  "productSaved": "اتحفظ المنتج",
  "@productSaved": { "description": "Snackbar after saving a new product" },
  "matchTitle": "في منتج موقوف بنفس البيانات",
  "@matchTitle": { "description": "Banner title when a stopped product matches the form" },
  "matchBody": "{identity} — تفعّله بدل ما تضيف منتج جديد؟",
  "@matchBody": { "description": "Banner body offering the stopped product", "placeholders": { "identity": { "type": "String", "example": "Mobil · 5W-30 · 4 لتر" } } },
  "reactivateProduct": "تفعيل المنتج",
  "@reactivateProduct": { "description": "Reactivates the matching stopped product" },
  "notThisOne": "لا، منتج جديد",
  "@notThisOne": { "description": "Dismisses the match banner" }
```

`app_en.arb`:

```json
  "productName": "Product name",
  "autoNameHint": "Automatic: {name}",
  "autoNameEmpty": "Automatic from brand, grade and size",
  "brand": "Brand",
  "grade": "Grade",
  "size": "Size",
  "litreUnit": "L",
  "saleMode": "Sold as",
  "saleModeBoth": "Both",
  "cost": "Cost",
  "wholePrice": "Jerrycan price",
  "literPrice": "Litre price",
  "sealedQty": "Sealed jerrycans",
  "looseLitres": "Loose litres",
  "minSealed": "Shortage at",
  "saveProduct": "Save product",
  "productSaved": "Product saved",
  "matchTitle": "A stopped product has the same details",
  "matchBody": "{identity} — reactivate it instead of adding a new one?",
  "reactivateProduct": "Reactivate it",
  "notThisOne": "No, a new product"
```

Run: `flutter gen-l10n`

- [ ] **Step 2: Write the failing test** — `test/features/products/view/new_product_view_test.dart`

```dart
import 'package:dartz/dartz.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';
import 'package:oil/core/utils/money.dart';
import 'package:oil/features/products/data/products_repository.dart';
import 'package:oil/features/products/model/product_draft.dart';
import 'package:oil/features/products/model/sale_mode.dart';
import 'package:oil/features/products/view/new_product_view.dart';
import 'package:oil/features/products/view_model/new_product_cubit.dart';

import '../../../support/products.dart';
import '../../../support/pump_app.dart';

class _MockRepository extends Mock implements ProductsRepository {}

void main() {
  late _MockRepository repository;

  setUpAll(() async {
    await loadAppFonts();
    registerFallbackValue(
      const ProductDraft(
        brand: 'b',
        grade: 'g',
        sizeMl: 1,
        saleMode: SaleMode.both,
        cost: Money.zero,
        sealedQty: 0,
        looseMl: 0,
        minSealed: 0,
      ),
    );
  });

  setUp(() {
    repository = _MockRepository();
    when(() => repository.getAll()).thenAnswer(
      (_) async => Right([sampleProduct(id: 7, stoppedAt: DateTime(2026, 9, 10))]),
    );
  });

  Future<GoRouter> pump(
    WidgetTester tester, {
    Locale locale = const Locale('ar'),
    double textScale = 1,
  }) async {
    final router = GoRouter(
      routes: [
        GoRoute(path: '/', builder: (context, state) => const Text('home')),
        GoRoute(
          path: '/new',
          builder: (context, state) => BlocProvider(
            create: (_) => NewProductCubit(repository: repository)..start(),
            child: const NewProductView(),
          ),
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      testRouterApp(router, locale: locale, textScale: textScale),
    );
    router.push('/new');
    await tester.pumpAndSettle();
    return router;
  }

  Future<void> type(WidgetTester tester, String label, String text) =>
      tester.enterText(
        find.descendant(
          of: find.ancestor(of: find.text(label), matching: find.byType(Column)).first,
          matching: find.byType(TextField),
        ),
        text,
      );

  testWidgets('an empty save marks the required fields', (tester) async {
    await pump(tester);

    await tester.tap(find.text('حفظ المنتج'));
    await tester.pump();

    expect(find.text('مطلوب'), findsNWidgets(7));
  });

  testWidgets('sealed-only hides the litre price and loose litres', (tester) async {
    await pump(tester);

    await tester.tap(find.text('جركن بس'));
    await tester.pump();

    expect(find.text('سعر اللتر'), findsNothing);
    expect(find.text('لتر سايب'), findsNothing);
    expect(find.text('سعر الجركن'), findsOneWidget);
  });

  testWidgets('a matching stopped product offers itself and reactivates', (
    tester,
  ) async {
    when(() => repository.reactivate(7)).thenAnswer((_) async => const Right(unit));
    await pump(tester);

    await type(tester, 'الماركة', 'Mobil');
    await type(tester, 'اللزوجة', '5W-30');
    await type(tester, 'الحجم', '4');
    await tester.pump();
    expect(find.text('في منتج موقوف بنفس البيانات'), findsOneWidget);

    await tester.tap(find.text('تفعيل المنتج'));
    await tester.pumpAndSettle();

    expect(find.text('home'), findsOneWidget);
    await tester.pump(const Duration(seconds: 4));
  });

  testWidgets('a valid product saves and closes the screen', (tester) async {
    when(() => repository.add(any())).thenAnswer((_) async => const Right(1));
    await pump(tester);

    await type(tester, 'الماركة', 'Shell');
    await type(tester, 'اللزوجة', '5W-40');
    await type(tester, 'الحجم', '4');
    await type(tester, 'التكلفة', '700');
    await type(tester, 'سعر الجركن', '900');
    await type(tester, 'سعر اللتر', '260');
    await type(tester, 'جراكن مقفولة', '6');
    await tester.tap(find.text('حفظ المنتج'));
    await tester.pumpAndSettle();

    expect(find.text('home'), findsOneWidget);
    expect(find.text('اتحفظ المنتج'), findsOneWidget);
    await tester.pump(const Duration(seconds: 4));
  });

  for (final locale in testLocales) {
    testWidgets('holds at 320 wide and 1.3x text, ${locale.languageCode}', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      await pump(tester, locale: locale, textScale: 1.3);

      expect(tester.takeException(), isNull);
    });
  }
}
```

`testRouterApp` has no `textScale`; for the 1.3× case wrap the router app the same way `testApp`
does. Add `double textScale = 1` to `testRouterApp` in `test/support/pump_app.dart` with the same
`builder:` `MediaQuery` override `testApp` uses.

Add to `test/app/routes/app_router_test.dart` (import
`package:oil/features/products/view/new_product_view.dart`):

```dart
  testWidgets('new product covers the bar', (tester) async {
    final router = await pumpRouter(tester);

    router.push(AppRoutes.newProductPath);
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));

    expect(find.byType(NewProductView), findsOneWidget);
    expect(find.byType(NavigationBar).hitTestable(), findsNothing);
    await tester.pumpWidget(const SizedBox());
    await tester.pump();
  });
```

- [ ] **Step 3: Run them to see them fail**

Run: `flutter test test/features/products/view/new_product_view_test.dart test/app/routes/app_router_test.dart`
Expected: compilation error, `new_product_view.dart` does not exist.

- [ ] **Step 4: Implement** — `lib/features/products/view/new_product_view.dart`

```dart
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../app/theme/app_icons.dart';
import '../../../app/theme/app_spacing.dart';
import '../../../app/theme/app_tone.dart';
import '../../../core/constants/locale_info.dart';
import '../../../core/presentation/utils/enum_localization.dart';
import '../../../core/utils/app_format.dart';
import '../../../core/widgets/app_autocomplete_field.dart';
import '../../../core/widgets/app_scaffold.dart';
import '../../../core/widgets/callout_panel.dart';
import '../../../core/widgets/custom_elevated_button.dart';
import '../../../core/widgets/custom_numeric_input.dart';
import '../../../core/widgets/custom_segmented_control.dart';
import '../../../core/widgets/custom_snackbar.dart';
import '../../../core/widgets/custom_text_input.dart';
import '../../../core/widgets/field_label.dart';
import '../../../core/widgets/form_footer.dart';
import '../../../core/widgets/section_card.dart';
import '../../../l10n/gen/app_localizations.dart';
import '../model/sale_mode.dart';
import '../view_model/new_product_cubit.dart';
import '../view_model/new_product_state.dart';
import 'widgets/product_text.dart';

class NewProductView extends StatefulWidget {
  const NewProductView({super.key});

  @override
  State<NewProductView> createState() => _NewProductViewState();
}

class _NewProductViewState extends State<NewProductView> {
  late final Map<ProductField, TextEditingController> _controllers;

  @override
  void initState() {
    super.initState();
    final cubit = context.read<NewProductCubit>();
    _controllers = {
      for (final field in ProductField.values)
        field: TextEditingController(text: cubit.state.input[field]),
    };
    for (final MapEntry(key: field, value: controller) in _controllers.entries) {
      controller.addListener(() => cubit.fieldChanged(field, controller.text));
    }
  }

  @override
  void dispose() {
    for (final controller in _controllers.values) {
      controller.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final cubit = context.read<NewProductCubit>();
    return BlocListener<NewProductCubit, NewProductState>(
      listenWhen: (previous, current) => previous.status != current.status,
      listener: (context, state) {
        switch (state.status) {
          case NewProductStatus.saved:
            CustomSnackBar.showSuccess(context, message: l10n.productSaved);
            context.pop();
          case NewProductStatus.reactivated:
            CustomSnackBar.showSuccess(
              context,
              message: l10n.productReactivated,
            );
            context.pop();
          case NewProductStatus.failed:
            CustomSnackBar.showError(
              context,
              message: state.failure?.localized(l10n) ?? l10n.genericError,
            );
          case NewProductStatus.editing || NewProductStatus.inProgress:
            break;
        }
      },
      child: AppScaffold(
        title: l10n.newProduct,
        body: BlocBuilder<NewProductCubit, NewProductState>(
          buildWhen: (previous, current) =>
              previous.input != current.input ||
              previous.saleMode != current.saleMode ||
              previous.errors != current.errors ||
              previous.brands != current.brands ||
              previous.match != current.match,
          builder: (context, state) => SingleChildScrollView(
            padding: const EdgeInsetsDirectional.all(AppSpacing.s16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: AppSpacing.s12,
              children: [
                if (state.match case final match?)
                  CalloutPanel(
                    tone: AppTone.warning,
                    icon: AppIcons.warning,
                    title: l10n.matchTitle,
                    body: l10n.matchBody(match.identity(l10n)),
                    actions: [
                      CustomElevatedButton(
                        size: ButtonSize.compact,
                        onPressed: cubit.reactivateMatch,
                        child: Text(l10n.reactivateProduct),
                      ),
                      CustomElevatedButton(
                        size: ButtonSize.compact,
                        variant: ButtonVariant.ghost,
                        onPressed: cubit.dismissMatch,
                        child: Text(l10n.notThisOne),
                      ),
                    ],
                  ),
                SectionCard(child: _identity(state, l10n, cubit)),
                SectionCard(child: _stock(state, l10n)),
              ],
            ),
          ),
        ),
        bottomBar: BlocSelector<NewProductCubit, NewProductState, bool>(
          selector: (state) => state.isBusy,
          builder: (context, busy) => FormFooter(
            onPrimary: cubit.submit,
            primaryLabel: l10n.saveProduct,
            isLoading: busy,
          ),
        ),
      ),
    );
  }

  Widget _identity(
    NewProductState state,
    AppLocalizations l10n,
    NewProductCubit cubit,
  ) {
    final brand = (state.input[ProductField.brand] ?? '').trim();
    final grade = (state.input[ProductField.grade] ?? '').trim();
    final litres = double.tryParse(
      (state.input[ProductField.size] ?? '').trim(),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpacing.s12,
      children: [
        CustomTextInput(
          label: l10n.productName,
          controller: _controllers[ProductField.name]!,
          isOptional: true,
          hint: brand.isEmpty || grade.isEmpty || litres == null
              ? l10n.autoNameEmpty
              : l10n.autoNameHint(
                  l10n.productAutoName(
                    AppFormat.isolate('$brand $grade'),
                    AppFormat.decimal(litres),
                  ),
                ),
        ),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: AppSpacing.s10,
          children: [
            Expanded(
              child: AppAutocompleteField(
                label: l10n.brand,
                controller: _controllers[ProductField.brand]!,
                isRequired: true,
                optionsBuilder: (query) => state.brands.where(
                  (brand) => AppAutocompleteField.matches(brand, query),
                ),
                displayString: (brand) => brand,
                onSelected: (brand) =>
                    cubit.fieldChanged(ProductField.brand, brand),
                errorText: _error(state, ProductField.brand, l10n),
              ),
            ),
            Expanded(
              child: CustomTextInput(
                label: l10n.grade,
                controller: _controllers[ProductField.grade]!,
                isRequired: true,
                textDirection: TextDirection.ltr,
                errorText: _error(state, ProductField.grade, l10n),
              ),
            ),
            Expanded(
              child: _number(
                state,
                l10n,
                ProductField.size,
                isRequired: true,
                decimal: true,
                suffix: l10n.litreUnit,
              ),
            ),
          ],
        ),
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: AppSpacing.s4,
          children: [
            FieldLabel(label: l10n.saleMode, isRequired: true),
            CustomSegmentedControl(
              selected: state.saleMode,
              segments: [
                (SaleMode.whole, l10n.saleModeWhole),
                (SaleMode.liter, l10n.saleModeLiter),
                (SaleMode.both, l10n.saleModeBoth),
              ],
              onSegmentChanged: cubit.saleModeChanged,
            ),
          ],
        ),
      ],
    );
  }

  Widget _stock(NewProductState state, AppLocalizations l10n) {
    final mode = state.saleMode;
    Widget row(List<Widget> fields) => Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: AppSpacing.s10,
      children: [for (final field in fields) Expanded(child: field)],
    );
    return Column(
      spacing: AppSpacing.s12,
      children: [
        row([
          _number(state, l10n, ProductField.cost, isRequired: true),
          if (mode != SaleMode.liter)
            _number(state, l10n, ProductField.wholePrice, isRequired: true),
          if (mode != SaleMode.whole)
            _number(state, l10n, ProductField.literPrice, isRequired: true),
        ]),
        row([
          _number(state, l10n, ProductField.sealed, isRequired: true),
          if (mode != SaleMode.whole)
            _number(state, l10n, ProductField.loose, decimal: true),
          _number(state, l10n, ProductField.minSealed),
        ]),
      ],
    );
  }

  Widget _number(
    NewProductState state,
    AppLocalizations l10n,
    ProductField field, {
    bool isRequired = false,
    bool decimal = false,
    String? suffix,
  }) {
    return CustomNumericInput(
      label: switch (field) {
        ProductField.size => l10n.size,
        ProductField.cost => l10n.cost,
        ProductField.wholePrice => l10n.wholePrice,
        ProductField.literPrice => l10n.literPrice,
        ProductField.sealed => l10n.sealedQty,
        ProductField.loose => l10n.looseLitres,
        ProductField.minSealed => l10n.minSealed,
        ProductField.name || ProductField.brand || ProductField.grade =>
          throw ArgumentError.value(field),
      },
      controller: _controllers[field]!,
      isRequired: isRequired,
      allowDecimal: decimal,
      suffix: suffix,
      errorText: _error(state, field, l10n),
    );
  }

  String? _error(
    NewProductState state,
    ProductField field,
    AppLocalizations l10n,
  ) => state.errors[field]?.localized(l10n);
}
```

`lib/app/routes/app_router.dart`, beside the gallery route (outside the shell):

```dart
      GoRoute(
        path: AppRoutes.newProductPath,
        pageBuilder: (context, state) => _page(
          state,
          BlocProvider(
            create: (_) => sl<NewProductCubit>()..start(),
            child: const NewProductView(),
          ),
        ),
      ),
```

with the imports `../../features/products/view/new_product_view.dart` and
`../../features/products/view_model/new_product_cubit.dart`.

- [ ] **Step 5: Run the tests to see them pass**

Run: `flutter test test/features/products/ test/app/`
Expected: all pass. If the field-finder helper `type()` picks the wrong field, find the field by its
`CustomTextInput`/`CustomNumericInput` label instead:
`find.ancestor(of: find.text(label), matching: find.byType(CustomNumericInput))`.

- [ ] **Step 6: Commit**

```bash
git add lib/features/products/view/new_product_view.dart lib/app/routes lib/l10n test/features/products/view/new_product_view_test.dart test/app/routes test/support/pump_app.dart
git commit -m "Build the new-product screen with the stopped-product offer"
```

---

### Task 11: Rules, docs and the device run

**Files:**
- Modify: `CLAUDE.md`, `.claude/rules/architecture.md`, `.claude/rules/state-management-patterns.md`,
  `docs/review/2026-10-03-row-7-widget-audit.md`

- [ ] **Step 1: `CLAUDE.md`**
  - Key Patterns, Models bullet: "Models: plain classes with `Equatable`; no `fromJson`/`toJson` until a
    remote data source needs them. The Drift schema in `lib/core/database/` is the one generated layer."
  - Current state, Built: add "`lib/core/database/` — `AppDatabase` (Drift, schema 1) with the
    `products` table; `guardStream()`; `DatabaseFailure` and `Failure.localized`." and
    "`lib/features/products/` — the Products tab (04) and new product (05) end to end."
  - Current state, Not built: replace "No feature has data yet" with "Sales, debts, home and settings
    have no data yet; each adds its tables to `AppDatabase`."

- [ ] **Step 2: `.claude/rules/architecture.md`**
  - Under the Repository bullet, change "`guardStream()`, which lands with the data layer" to
    "`guardStream()` in `core/utils/guard.dart`".
  - Under Dependency injection, add: "`initializeDependencies({AppDatabase? database})` registers the
    database; tests that mount the app pass `AppDatabase(NativeDatabase.memory())`."

- [ ] **Step 3: `.claude/rules/state-management-patterns.md`**
  - Replace the "standard pattern after a successful action" sample with:

````markdown
A state a write can change carries a `status` (`idle`/`editing`, `inProgress`, the outcomes, `failed`)
and the `Failure`. Every write emits `inProgress` first, so a repeated failure is still a change:

```dart
BlocListener<NewProductCubit, NewProductState>(
  listenWhen: (previous, current) => previous.status != current.status,
  listener: (context, state) {
    switch (state.status) {
      case NewProductStatus.saved:
        CustomSnackBar.showSuccess(context, message: context.l10n.productSaved);
        context.pop();
      case NewProductStatus.failed:
        CustomSnackBar.showError(
          context,
          message: state.failure?.localized(context.l10n) ?? context.l10n.genericError,
        );
      default:
        break;
    }
  },
  child: ...,
)
```

A form state is one `final class` with `copyWith` and a status; a list state is sealed, and its
`Loaded` variant carries the write status (`ProductsLoaded.write`).
````

  - Replace the paragraph after it ("`Failure.localized(AppLocalizations)` lands with the data layer …")
    with "`Failure.localized(AppLocalizations)` lives in `core/presentation/utils/enum_localization.dart`."
  - In "Stream-subscribing Cubits", rename `watchActive()` to `watchAll()` and change the constructor
    to `ProductsCubit({required this.repository})` (and `_repository` to `repository`).
  - In "What `flutter analyze` won't catch", add "- A write that does not emit `inProgress` before its
    result".

- [ ] **Step 4: `docs/review/2026-10-03-row-7-widget-audit.md`**
  In "Feature-local, not yet in the spec's table", mark `StoppedProductsSection` built (issue #6);
  in "Deferred", mark the stock line built for products.

- [ ] **Step 5: Verify everything**

```bash
dart format lib test
flutter analyze
flutter test
flutter build apk --debug
flutter build web --release
```

Expected: no analyzer issues; all tests pass; both builds succeed (web compiles; the database is not
expected to work there).

- [ ] **Step 6: Commit and push**

```bash
git add CLAUDE.md .claude/rules docs/review
git commit -m "Document the data layer and the write-status pattern"
git push
```

- [ ] **Step 7: Device run** (the user)
  On an Android phone, in Arabic and English: add a product, search it, long-press to stop it, open
  the stopped card, reactivate it; add a product matching a stopped one and take the offer.
