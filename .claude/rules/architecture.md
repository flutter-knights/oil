---
description: MVVM enforcement — layer boundaries and dependency direction (no domain layer, no use cases)
paths: ["lib/**/*.dart"]
---

# Architecture Rules — MVVM

This project uses **MVVM, not Clean Architecture**. There is no `domain/` layer and there are
no use cases. A ViewModel calls a Repository directly.

```
View  ←→  ViewModel (Cubit)  →  Repository  →  LocalDataSource   →  AppDatabase (Drift)
                                            ↘  RemoteDataSource  →  Google Drive (googleapis)
```

## Layer boundaries (STRICT)

- **View** (`features/<f>/view/`) — may import its ViewModel and models.
  - ❌ Never imports `data/` — no repository, no data source, no `ApiClient`.
  - ❌ No business logic, no JSON parsing, no HTTP.
  - ✅ Renders state; dispatches intent via `context.read<FooCubit>().doThing()`.
  - ✅ Builds from `core/widgets/` (see `widgets.md`) and owns `TextEditingController`s, focus
    nodes and the localization of `FieldError` and `Failure`.
- **ViewModel** (`features/<f>/view_model/`) — may import `data/` and `model/`.
  - ❌ No `package:flutter/material.dart`, no `BuildContext`, no widgets, no `Color`,
    no `Navigator`/`context.go`. A ViewModel that imports a widget is a bug.
  - ✅ `package:flutter_bloc`, models, repositories, `Failure`.
  - Navigation and snackbars are the View's job — the ViewModel emits a state, the View
    reacts to it in a `BlocListener`.
- **Repository** (`features/<f>/data/<f>_repository.dart`) — may import `model/` and its
  data source.
  - ❌ Never imports `view/` or `view_model/`.
  - ✅ Returns `Either<Failure, T>`; every method body is a `guard()` call.
  - ✅ List methods named `watch…` return `Stream<Either<Failure, T>>` through
    `guardStream()` in `core/utils/guard.dart`.
- **LocalDataSource** (`features/<f>/data/<f>_local_data_source.dart`) — `AppDatabase` +
  models only. Maps Drift rows to plain models; throws on failure, never catches. One query may
  feed several streams: `DebtsLocalDataSource` reads one join (`_ledger()`) and folds its rows in
  Dart into both `watchDebtors()` and `watchStatement(id)`, so 06 and 07 cannot disagree.
  `SalesLocalDataSource` reads a period's sales the same way: one join of sales, customers and
  their lines (`_periodSales`), folded in Dart into one `CostedSale` per sale, feeds both
  `getPeriodSales` (the export) and `watchPeriodSales` (profits and home).
  A voided sale or payment (`voidedAt` set) is flagged, never deleted, so every aggregate read
  filters it: `_paid()`, `_periodSales`, `watchMonthCustomers` and debts' `_fold` (which keeps a voided
  sale out of the invoices but still reads its allocations for 07's history). A new read of `sales` or
  `payments` that sums or counts must filter it too, as must a Dart-side total over a list that keeps
  voided rows (`SalesLoaded.total`/`debtCount`); a list that shows rows (02's day, 07's history) keeps
  them and maps `isVoided`.
  An old debt is a debt `sales` row with no lines: a read that counts sales (02's day, `_periodSales`,
  `watchMonthCustomers`) skips it through `_hasLines` or an inner join on the lines; debts' ledger keeps it.
  `BackupLocalDataSource` also holds `File`s in `path_provider`'s temporary directory: a
  `VACUUM INTO` snapshot to upload, and a download to restore. A killed process never runs the
  repository's `finally`, so each new file first deletes every `oil_snapshot_*` and
  `oil_restore_*` left there; backup and restore never overlap, so none is in use.
- **RemoteDataSource** (`features/<f>/data/<f>_remote_data_source.dart`) — a concrete class
  composed by the same repository, no interface. Throws on failure; `guard()` in the repository
  does the catching. The one built is `BackupRemoteDataSource`: Google Drive v3 through
  `googleapis`, over its own bearer `http.Client` that times out each request and its response
  body (`requestTimeout`) and is closed after each call, authorized through `google_sign_in`'s
  authorization client. `googleapis` owns its URLs, so the `api_constants.dart` rule below is
  for an `ApiClient` API, and `core/network/` stays unbuilt. Its one catch is
  `on DetailedApiRequestError`: Play services may hand back a token Drive has revoked, so a 401
  clears the token, authorizes again and retries once; anything else rethrows.
- A data source may throw a `Failure` it detects, and `Failure.fromException` passes it through:
  `NetworkFailure` when `checkConnectivity()` reports `[none]`, `InvalidBackupFailure` for a short
  download or a bad copy, `IncompatibleBackupFailure` for another schema version.

Dependencies point one direction only: `view → view_model → data → model`. Nothing below
ever imports something above it.

## Imports across features

A feature may import another feature's `model/`, its repository and its view text helpers
(`view/widgets/<name>_text.dart`), never its screens, sheets or ViewModels — the one exception is
debts importing the invoice's `view/invoice/pdf_parts.dart` for the statement PDF (WhatsApp D18).
Imports go one way: home → debts → sales → products → settings, export → debts, sales and
products, profits → sales, and home → profits (`ProfitPeriod` only); home also reads backup's
app-scoped `BackupCubit`, as it reads `SettingsCubit`. Products never imports sales, sales never
imports debts, nothing imports home or export, and settings and backup import no other feature.
`NewSaleCubit` takes `ProductsRepository` and reads `getAll()`; the sales views use `Product`,
`SaleMode` and `ProductText` (`sizedTitle`, `noun`, `stockLine`), so no product wording
is copied into sales. Debts imports sales' `Customer` and `Invoice`, and `StatementCubit` takes
`SalesRepository` and reads `getInvoice` for 07's statement PDF; `statement_pdf.dart` imports the
invoice's `pdf_parts.dart` (the view-code exception above). Home imports all three, and
`ProfitPeriod` from profits, and nothing imports home: `HomeCubit` takes `ProductsRepository`,
`DebtsRepository` and `SalesRepository`, watches seven streams, and its «قرب يخلص» card draws
`ProductText`'s `sizedTitle` and `stockLine`. A ViewModel may take several features'
repositories, as `NewSaleCubit` and `StatementCubit` take two and `HomeCubit` and `ExportCubit`
three. Wording a
second feature needs goes into the owner's text helper. The layer rules still hold across the
line: a sales view never imports `ProductsRepository`. Products and sales both open the barcode
scanner from core (`core/presentation/utils/barcode_scanning.dart`), so it adds no edge between
them.

Export reads products, sales and debts the same way, and nothing imports it but the router and
DI: `ExportCubit` takes `SalesRepository` (the month's `getPeriodSales` and `getProfit`),
`ProductsRepository` and `DebtsRepository`; its files use `Product`, `runningLow` and
`ProductText`, sales' `CostedSale` and `Profit`, and debts' `Statement`.

Profits reads sales the same way; the router and DI import its views, and home imports its
`ProfitPeriod`: `ProfitsCubit`
takes `SalesRepository` and folds `watchPeriodSales` and `watchPeriodExpenses` into a `Profit`,
the model the «الأرباح» file and home's row use too. Home pushes `/profits` by its path and
imports its `ProfitPeriod.month` for the month comparison.

Settings is the leaf the others read. Products imports `SettingsRepository` (`NewProductCubit`
reads `get()` once); sales imports its model (in `invoice_pdf.dart`) and the app-scoped
`SettingsCubit` (in `InvoiceView`); debts imports `SettingsCubit` (07's caption and PDF header)
and `ShopSettings` (`statement_pdf.dart`); home imports only `SettingsCubit` and `SettingsState`. Any
view may read an app-scoped Cubit from context, the one exception to "never its ViewModels".
Settings names no feature that reads it: `SettingsView` takes `extraCards`, drawn in order after
the preferences card, and the router's settings branch passes `[const BackupCard(),
BlocProvider(create: (_) => sl<ExportCubit>(), child: const ExportCard())]`.

Oil-change reminders live inside sales: a reminder is written in its sale's transaction (or alone, for
own oil, with its own customer, car and kind), and 08's sheet is the list's sheet, so a separate feature would import sales and be imported
back. `SalesLocalDataSource`, `SalesRepository`, `RemindersCubit`, `RemindersView`, `RemindersCard` and
`showReminderSheet` are sales'. Home does not import a sales view: `HomeView` takes the card through its
constructor (`remindersCard`) and the router's home branch passes `RemindersCard()`, as
`SettingsView(extraCards:)` takes backup's and export's. Outside sales, only the router (`RemindersView`,
`RemindersCard`), `OilApp` (which provides the app-scoped `RemindersCubit`) and DI (`initSales()`) reach the
reminder screens and Cubit. `SalesRepository` carries the reminder reads and writes beside the rest of sales',
and the home, debts, profits and export Cubits still import it for their own reads; none calls a reminder
method. The rules that say what an oil change is stay in `products/model/oil_change.dart`.

Suppliers is debts in reverse and imports no other feature: nothing is shared by importing, so it never
reads `Customer`, `Invoice` or a debts model. Only the router (`SuppliersView`, `SupplierView` and their
Cubits) and DI (`initSuppliers()`) import it; 06 pushes `/suppliers` by `AppRoutes.suppliersPath`, never by
importing a supplier view. The oldest-first split is core's `allocateOldestFirst`
(`core/utils/allocation.dart`), which debts' `allocate()` and `SupplierAccount.split` both call, so neither
feature imports the other for it.

Backup is read the same way: only the router (`BackupCard`), DI, `OilApp` (the provider, the
lifecycle listener and `BackupKeepAlive` in `MaterialApp.router`'s builder) and home import it,
and home imports only `BackupCubit` and `BackupState`, for its pill. `BackupKeepAlive` is the view
that tells Android, on `com.flutterknights.oil/backup`, when an upload is due or running, as 07
and 08 reach WhatsApp through `MainActivity`'s channel.

## Concrete classes, not interface + Impl

Repositories and data sources are **concrete**. Do not create a
`FooRepository` / `FooRepositoryImpl` pair — the abstraction exists in Clean Architecture so
`domain/` can depend on it, and we have no `domain/`. mocktail mocks concrete classes, with no
code generation.

## Dependency injection

- Data sources & repositories: **`registerLazySingleton`**
- Cubits (ViewModels): **`registerFactory`** — a fresh instance per screen
- Register in `features/<f>/<f>_di.dart`, call it from `core/di/dependency_injection.dart`
- `initializeDependencies({AppDatabase? database})` registers the database; tests that mount the
  app pass `AppDatabase(NativeDatabase.memory())`, which `sl.reset()` closes
- A ViewModel receives its repository through its constructor. Never call `sl<T>()` from
  inside a ViewModel or a widget's `build()` — resolve at the `BlocProvider` boundary.
- App-scoped Cubits shared above the router (`LocaleCubit`, `SettingsCubit`, `BackupCubit`,
  `RemindersCubit`) are `registerLazySingleton` and provided once in `OilApp` with `BlocProvider.value`.
  `SettingsCubit` is started by its registration (`..watch()`) and closed by its `dispose`;
  get_it disposes the last registered first, so `sl.reset()` closes it before the database.
  `BackupCubit`, a `HydratedCubit`, is started the same way (`..start()`) by `initBackup()`, which
  runs last, so `sl.reset()` closes it first. A test that mounts a reader without `OilApp`
  provides `FakeSettingsCubit` (`test/support/settings.dart`) and `FakeBackupCubit`
  (`test/support/backup.dart`) or, over the database, `sl<SettingsCubit>()` and
  `sl<BackupCubit>()`. `RemindersCubit` is started the same way (`..watch()`, in `initSales()`); a test
  that mounts a reader provides `FakeRemindersCubit` (`test/support/reminders.dart`).
- Route builders, shell branch builders and sheet launchers are the `BlocProvider` boundary where
  `sl<T>()` may be called. A sheet launcher (`showExpenseSheet`, `showSaleLineSheet`,
  `showReminderSheet`) creates its sheet's Cubit from `sl` in a `BlocProvider` and returns what the sheet
  pops with; the caller acts on that result. Its test registers the factory itself
  (`sl.registerFactory`) or calls `initTestDependencies()`.
- A platform surface a view opens is a parameter defaulting to the real function, as
  `BackupLocalDataSource` takes `directory` and `BackupRemoteDataSource` `httpClient`: the barcode
  scanner reaches 05 as `NewProductView({this.scan = scanBarcode})` and 03b as
  `showSaleLineSheet(…, scan:)`, typed `BarcodeScan`; the contacts picker reaches 03 as
  `NewSaleView({this.pickPhone = pickContactPhone})`, 08's reminder sheet as
  `showReminderSheet(…, pickPhone:)` and 09's sheet as `showShopSheet(…, pickPhone:)`, typed
  `PhonePick`. Tests pass a fake; nothing registers it in `sl`.

## Schema changes

The shop is live, so no schema change may lose its data or ask it to clear the app. A change bumps
`schemaVersion` in `AppDatabase` and adds:

- an `onUpgrade` step in `AppDatabase.migration`, guarded by `from < n`; schema 2's only step creates
  `reminders`, and schema 3's rebuilds it with `alterTable` and also creates the four supplier tables
  (`suppliers`, `supplier_invoices`, `supplier_payments`, `supplier_allocations`);
- a migration test in `test/core/database/migration_test.dart`, which builds a schema 1 database from
  `test/fixtures/schema_v1.sql` and a schema 2 one from `schema_v2.sql`, fills them, opens each with the new
  schema and asserts every row survives;
- for a new table, an entry in `BackupLocalDataSource._addedIn` (table name to the version that added it),
  so restore accepts a copy older than the table and leaves it empty (`reminders` at 2, the four supplier
  tables at 3). A copy newer than the app is still
  `IncompatibleBackupFailure`.

A new column on an existing table also changes restore's column check, which compares each table's column
names with the copy's, so a changed table's restore maps an older copy's columns before it ships, as
`reminders` at 2 does: a version-2 copy, whose `reminders` has `_remindersV2`'s columns, is inserted through
one `INSERT … SELECT` that joins `backup.sales` for the columns it lacks. Any other column mismatch stays
`InvalidBackupFailure`. A value an older schema could not hold is derived in Dart by one `AppDatabase` method
that both the `onUpgrade` step and the restore call, as `dateReminderChanges()` and `kindReminders()` do for
`reminders` at 2. `kindReminders()` reads `visitOf` from `products/model/oil_change.dart`, the one feature model
`core/database/` imports, so the migration and the app never disagree on what an oil change is.

## Naming conventions

| Thing | Convention | Example |
|---|---|---|
| ViewModel | noun + `Cubit` | `WellsCubit`, `WellDetailsCubit` |
| State | ViewModel name + `State` | `WellsState` (sealed base) |
| Repository | `<Feature>Repository` | `WellsRepository` |
| Data source | `<Feature>LocalDataSource`, `<Feature>RemoteDataSource` | `ProductsLocalDataSource`, `BackupRemoteDataSource` |
| Model | plain noun, no suffix | `Well`, `WellReading` |
| View | noun + `View` | `WellsView`, `WellDetailsView` |
| Sheet launcher | `show` + noun + `Sheet`, returns the outcome | `showExpenseSheet`, `showSaleLineSheet` |

Models carry no `Model` suffix — there is no entity to disambiguate them from.

## Error handling

- ALL repository methods use `guard()` (or `guardStream()` for a `watch…`) — never write
  `try`/`catch` by hand in a repository
- With an `ApiClient` remote data source, every endpoint lives in
  `core/network/api_constants.dart` — never a hardcoded URL. `BackupRemoteDataSource` names
  none: `googleapis` builds Drive's URLs

## Code generation

Only two generators run: `flutter gen-l10n` and, with the data layer, Drift for the schema under
`lib/core/database/` (restricted by `build.yaml`'s `generate_for`). Generated files are
committed. No json_serializable, freezed or mockito codegen.
