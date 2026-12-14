# CLAUDE.md

Guidance for Claude Code (claude.ai/code) when working in this repository.

`oil` is an Arabic-first Flutter application for an Egyptian oil shop. The app shell, theme,
localization and the local database are built; Products, Sales and Debts are the features with
data, Home shows the day across all three, Profits shows what a day, a week or a month earned,
Settings holds the shop's details, Export hands the numbers out as spreadsheets, Backup keeps
copies of the database in the shop's Google Drive, Sales holds the oil-change reminders the
seller sets, and Suppliers keeps what the shop owes each distributor. The architecture below is partly built and partly the **target** — see "Current
state" for which is which before assuming anything is there.

## Build & Run Commands

```bash
flutter pub get                      # Fetch dependencies
flutter run                          # Run the app
flutter analyze                      # Static analysis (flutter_lints ^6.0.0)
flutter test                         # Run all tests
flutter test test/widget_test.dart   # Run a single test file
flutter build apk --debug --target-platform android-arm64   # A debug APK for one phone
```

The app is Android only. Flutter is pinned to 3.44.6 (Dart 3.12.2), the version CI and the
README use.

CI (`.github/workflows/ci.yml`) runs `pub get`, `analyze` and `test` on every pull request and
every push to `main`; it builds no APK. Run `flutter analyze` and `flutter test` locally
before pushing; both must be clean.

## Architecture — MVVM

**MVVM, not Clean Architecture.** There is no domain layer and there are no use cases. A
ViewModel talks to a Repository directly.

```
View  ←→  ViewModel (Cubit)  →  Repository  →  LocalDataSource   →  AppDatabase (Drift)
                                            ↘  RemoteDataSource  →  Google Drive (googleapis)
```

- **View** — screens and widgets. Renders state, dispatches user intent to the ViewModel.
  Never reaches past the ViewModel.
- **ViewModel** — a `Cubit`. Holds screen state, exposes intent methods (`load()`,
  `submit()`, `delete(id)`), calls the repository. Knows nothing about widgets.
- **Repository** — the data-layer entry point for one feature. Wraps every call in `guard()`
  and returns `Either<Failure, T>`.
- **LocalDataSource** — Drift queries against `AppDatabase`, mapped to plain models. Throws;
  never catches. List methods return streams. **RemoteDataSource** — a concrete class composed
  by the same repository; the one built is backup's, Google Drive through `googleapis`.
- **Model** — plain `Equatable` data class; no `fromJson`/`toJson` until a remote data source
  needs them. No code generation for models; the Drift schema is the one generated layer.

Repositories and data sources are **concrete classes** — no abstract interface + `Impl`
pair. That pairing exists to let a domain layer depend on an abstraction; with no domain
layer it is ceremony. mocktail mocks concrete classes fine.

### Target folder structure (partly built — see "Current state")

```
lib/
├── app/                    # MaterialApp, router, theme
│   ├── config/             # initHydratedCubit(), registerLicenses()
│   ├── gallery/            # Debug-only widget gallery
│   ├── routes/
│   ├── theme/
│   └── widgets/            # MainNavScaffold
├── core/                   # Shared across all features
│   ├── constants/          # Locales, context.l10n/locale, assets, device size
│   ├── database/           # AppDatabase (Drift) and tables/
│   ├── di/                 # GetIt service locator (sl) setup
│   ├── error/              # Failure
│   ├── network/            # ApiClient (Dio), api_constants.dart — not built
│   ├── presentation/       # Shared cubits: manager/<name>/; utils/: enum localization,
│   │                       # the relative day, URL launching, barcode scanning
│   ├── utils/              # guard() → Either<Failure, T>, app_format.dart
│   └── widgets/            # The widget kit — see .claude/rules/widgets.md
└── features/<feature>/
    ├── model/              # Plain Equatable models (JSON only with a remote source)
    ├── data/               # <feature>_local_data_source.dart
    │                       # <feature>_repository.dart
    ├── view/               # Screens + feature-local widgets
    ├── view_model/         # <name>_cubit.dart + <name>_state.dart
    └── <feature>_di.dart   # Feature DI registration
```

## Key Patterns

- **State management**: `flutter_bloc` (Cubit). The Cubit *is* the ViewModel — there is no
  separate ViewModel class. See `.claude/rules/state-management-patterns.md`.
- **Error handling**: repository methods wrap calls in `guard()` and return
  `Either<Failure, T>` (dartz). Never `try`/`catch` by hand in a repository. `guard()` lives
  in `core/utils/guard.dart` and has the shape:

  ```dart
  Future<Either<Failure, T>> guard<T>(Future<T> Function() call);
  ```

  It runs `call()`, returns `Right(value)` on success, and maps anything thrown to
  `Left(Failure.fromException(e))`. `guardStream()` does the same for a stream without ending
  it. Views show `failure.localized(l10n)`, never `Failure.message`.
- **DI**: GetIt (`sl`). Data sources and repositories are `registerLazySingleton`; Cubits are
  `registerFactory` (a fresh instance per screen), except the app-scoped `LocaleCubit`,
  `SettingsCubit`, `BackupCubit` and `RemindersCubit`: `registerLazySingleton`, provided once in
  `OilApp`. A stream-watching one is started by its registration (`..watch()`, `..start()`) with a
  `dispose:` that closes it. Each feature registers in its own `<feature>_di.dart`, called from
  `core/di/dependency_injection.dart`.
- **Models**: plain classes with `Equatable`; no `fromJson`/`toJson` until a remote data source
  needs them. The Drift schema in `lib/core/database/` is the one generated layer.
- **API** (not built): every endpoint of an `ApiClient` API will live in
  `core/network/api_constants.dart`. Never hardcode a URL. Backup's Drive calls name none:
  `googleapis` builds them.
- **UI**: compose screens from the kit in `lib/core/widgets/` — see `.claude/rules/widgets.md`.
  Never a raw Material button, field, snackbar or sheet in a feature.
- **Routing**: a 5-tab `StatefulShellRoute`; every route uses a `MaterialPage` page builder —
  see `.claude/rules/routing-and-navigation.md`.
- **Money**: `Money` (integer piasters) and `MoneyText`; never a `double` amount.

## Current state

The app shell, theme, localization, the Drift database, Products, Sales, Debts, Home, Profits,
Settings, the Excel export, the Google Drive backup and barcodes are built. `flutter analyze` is
clean and the suite
passes. The app is Android only: the id is `com.flutterknights.oil`, the launcher label
"El Ganzory", and a release build signs with `android/key.properties` and fails without it, never with the debug key; the manifest declares `INTERNET` for release too (the README has
the steps). The launcher icon is adaptive (`mipmap-anydpi-v26/ic_launcher.xml` over
`drawable/ic_launcher_*`) with PNGs for API 24–25; the recents title stays `appTitle`. Spec:
`docs/superpowers/specs/2026-10-25-app-icon-design.md`.

**Built:**
- `lib/app/theme/` — `app_colors.dart` (the only file with hex literals, named on a numeric
  scale), `app_icons.dart`, `app_radii.dart`, `app_spacing.dart`, `app_tone.dart`,
  `color_scheme.dart` (`lightColorScheme` + the `context.colorScheme` extension),
  `light_theme.dart` (`lightTheme` with the component themes), `typography_styles.dart`
  (`TypographyStyles`, aliased `TS`). Light theme only; no `ThemeCubit`. See
  `.claude/rules/theming.md`.
- `lib/core/widgets/` — the widget kit, and `lib/app/widgets/main_nav_scaffold.dart`. See
  `.claude/rules/widgets.md`.
- `lib/app/routes/` — the 5-tab shell (all five tabs are live), `/new-product`, `/new-sale`,
  `/invoice` (the sale id in `extra`), `/customer-statement` (the customer id in `extra`),
  `/restock`, `/edit-product` and `/recount` (the product id in `extra`), `/opening-debt`, `/profits`,
  `/oil-reminders`, `/new-reminder` (an optional customer id in `extra`), `/suppliers`, `/supplier` (the supplier id in `extra`), and the debug-only gallery at `/gallery`. See `.claude/rules/routing-and-navigation.md`.
- `lib/core/utils/money.dart`, `digits_input_formatter.dart` and `search_text.dart`; beside
  `lib/core/presentation/utils/enum_localization.dart`, `relative_day.dart` (`relativeDay`:
  «النهارده», «امبارح», else the day and month), `url_launching.dart` (`launchExternalUri`) and
  `barcode_scanning.dart` (`scanBarcode`). These four read `AppLocalizations` or show a widget,
  which `core/utils/` never does.
- `test/support/pump_app.dart` — `testApp`, `testLocales` and `expectMeetsGuidelines`.
- `lib/app/config/hydrated_cubit_config.dart` — `initHydratedCubit()`, called from `main()`
  **before** `initializeDependencies()`.
- `lib/l10n/` — ARB sources under `arb/`, generated output under `gen/` (committed). Arabic is
  the template. Read strings with `context.l10n`. See `.claude/rules/localization.md`.
- `lib/core/presentation/manager/locale/locale_cubit.dart` — `HydratedCubit<Locale>`,
  registered `registerLazySingleton`. Seeds Arabic; the device locale is ignored.
- `lib/core/constants/` — `app_locales.dart`, `locale_info.dart` (`context.locale`,
  `context.isArabic`, `context.l10n`), `assets_dir.dart`, `device_size_info.dart`.
- `lib/core/utils/` — `guard.dart`, `dio_error_handler.dart`, `app_format.dart` (all number and
  date formatting; no screen calls `NumberFormat`/`DateFormat` directly).
- `lib/core/error/failures.dart` — `Failure` and its subclasses, including `DatabaseFailure`;
  `Failure.localized(l10n)` in `enum_localization.dart`. On a device, `drift_flutter` runs SQLite on
  a background isolate whose errors arrive as `DriftRemoteException`, which only the experimental
  `package:drift/remote.dart` exports, so they surface as `UnknownFailure` (the same "try again"
  copy); `DatabaseFailure` is reached by Drift's client-side errors and in tests.
- `lib/core/database/` — `AppDatabase` (Drift, schema 3) with thirteen tables: `products`,
  `customers`, `sales`, `sale_lines`, `payments`, `payment_allocations`, `expenses`, `reminders`
  (added by schema 2, the first `onUpgrade` step, and rebuilt by schema 3's `from < 3` step), the
  supplier tables `suppliers`, `supplier_invoices`, `supplier_payments` and `supplier_allocations`
  (schema 3's `from < 3` step creates them, and each has an `_addedIn` entry at 3) and `settings`,
  whose one row (`CHECK (id = 1)`)
  `onCreate` seeds with «محل الجنزوري للزيوت» and a threshold of 3. Code generation is limited to
  this folder by `build.yaml`, and `app_database.g.dart` is committed. `guardStream()` sits beside
  `guard()`. The shop is live: a schema change is an `onUpgrade` step with a migration test
  (`test/core/database/migration_test.dart`, over `test/fixtures/schema_v1.sql` and `schema_v2.sql`),
  and restore accepts every older copy, so a new table also gets an `_addedIn` entry in
  `BackupLocalDataSource`, and a changed table's older columns are mapped, as a version-2 `reminders`
  is through `_remindersV2`.
- `lib/features/products/` — the Products tab (04) and new product (05) end to end: model, local
  data source, repository, `ProductsCubit`, `NewProductCubit`, views. Spec and plan:
  `docs/superpowers/specs/2026-10-04-data-layer-and-products-design.md` and the matching plan.
  A container's cost may not exceed its selling price on 05, edit and restock (`costAbove` in
  `product.dart`, `FieldError.costAbovePrice`): equal is allowed, a litre price is compared per
  container (`cost × 1000 > literPrice × sizeMl`), and used oil is never checked. Edit and restock
  go through `Product.costAboveWith`, which checks only a cost or price that differs from the stored
  one, so a product already priced below its cost stays editable. 05 refuses an active oil's brand,
  grade and size, folded with `SearchText` (`FieldError.duplicateProduct` on «اللزوجة»), as edit does;
  a stopped match is offered for reactivation and never blocks saving, unless an active twin holds
  that identity, when nothing is offered. Edit checks the identity only when the brand, grade or size
  changed, so a product already sharing its identity stays editable. 05 and edit refuse a selling price of 0 for every kind
  (`FieldError.invalidNumber`), as 03b refuses a line at 0; a cost of 0 still saves.
- Used products (الهالك), inside `lib/features/products/`: as many as the shop needs (used oil, used
  filters), each with no stock and no cost (`used_oil`, `Product.usedOil`; the column keeps its
  name, so old Drive copies still restore), made on 05 through the «مستعمل (هالك)» switch, which
  always shows except while «بيتباع بالقطعة» is on. Its form asks for a name and «السعر» only: no
  size, since a barrel of used oil or a lot of used filters is sold as one unit at an agreed price.
  It is stored at `pieceSizeMl` like a piece, so `byPiece` and `unitNoun` read it as one («قطعة» on
  03b and the invoice); one saved by an older build keeps its size and «جركن». Brand and grade are
  stored empty, so it is always named by its name. A named product's name (`Product.named`: used or a
  piece) is unique among named products, stopped ones included (`takenNames`,
  `FieldError.duplicateName`), on 05 and edit, so no two read alike in 03b's picker. Edit shows the
  name and «السعر» and keeps the stored size. Sales never takes its stock
  (`_takeStock`) or finds it short (`shortageFor`), and 03b shows no «متاح» for it. `isRunningLow` is
  false for it, so «قرب يخلص» and the «النواقص» file skip it; `ExportCubit` leaves it out of
  «المخزون»; 04 shows its price and «هالك · من غير مخزون» (or an older one's «20 لتر · من غير مخزون») with no stock
  line. Each of its lines snapshots cost 0, so its whole total is profit on «الأرباح», home and the
  file with no profit code. It adds no import: sales and export read `usedOil` through Products'
  model, which they already import. Spec and plan:
  `docs/superpowers/specs/2026-10-17-used-oil-design.md` and the matching plan.
- Filters, sold by the piece, inside `lib/features/products/`: one product per type («فلتر زيت») with an
  average price and an average cost, counted and sold by the piece. A piece is an ordinary product with
  `size_ml = 0` (`pieceSizeMl`, `Product.byPiece`), `SaleMode.whole`, empty brand and grade and a required
  name, so there is no schema change and old Drive copies still restore. 05 has a second switch row,
  «بيتباع بالقطعة», beside used oil's, both driven by one `ProductKind` (`kindChanged`). The piece form asks
  for the name, «متوسط التكلفة», «متوسط السعر», «العدد» and «حد النقص», with no barcode. Edit keeps the name,
  the price and the threshold. A piece's name is unique among pieces, stopped ones included
  (`FieldError.duplicateName`), since `sizedTitle` is the name alone. `UnitNoun` (`bottle`, `jerrycan`, `piece`, from `unitNoun(sizeMl)` in
  `product_text.dart`) replaced `countsBottles`, so every count, price and discount says «قطعة», and
  `sizedTitle`, the invoice's size cell and 04's badge and subtitle never print a size for a piece. Sales,
  stock, profit, restock, recount and the export need no piece code: a piece line is `LineUnit.whole` at
  the average cost. Products sort by name after brand, grade and size. Spec and plan:
  `docs/superpowers/specs/2026-10-24-filters-design.md` and the matching plan.
- `lib/features/sales/` — the Sales tab (02), the expense sheet (02b), new sale (03), the add-item
  sheet (03b) and the shortage sheet (03c) end to end: models with `stockAfter` and `shortageFor`,
  one local data source whose `add()` is one transaction, one repository, `SalesCubit`,
  `ExpenseCubit`, `SaleLineCubit`, `NewSaleCubit`, views. Since #27 the data source also reads a
  period's sales, `[start, end)`, through one join of sales, customers and their lines folded into
  one `CostedSale` per sale, and the period's expenses, each through `.get()` and `.watch()`.
  `Profit` (`model/profit.dart`) folds them into `days`, `salesTotal`, `cost`, `salesProfit`,
  `expenseTotal` and `net` for the export, profits and home. Sales imports Products' model,
  `ProductsRepository` and `ProductText`; Products never imports Sales. Spec and plan:
  `docs/superpowers/specs/2026-10-08-sales-and-expenses-design.md` and the matching plan.
- The invoice (08), inside `lib/features/sales/`: `getInvoice`, `InvoiceCubit` and `InvoiceView`,
  opened after a save on 03 (which replaces itself with it) and from 02's rows.
  `buildInvoicePdf` (`view/invoice/`) lays out A5 pages, always in Arabic: one for an ordinary
  sale, more when the lines overflow. Its header prints the stored shop name and, under it, the
  phone and address that exist (`appTitle` while `SettingsCubit` has not loaded). Each line row
  and the totals block are `pw.Inseparable`, so a page break never splits them, and pages after
  the first carry a small grey «فاتورة {id}» header and repeat the column band. The screen
  previews it, shares it and sends it on WhatsApp, the same bytes
  (`printing` draws the preview and «مشاركة»). Every string reaches the PDF through `pdfText` — see
  `.claude/rules/localization.md`. Spec and plan: `docs/superpowers/specs/2026-10-08-invoice-design.md`
  and the matching plan.
  Every PDF that prints sale lines (`buildInvoicePdf`, the preview and `withBalance` alike, and
  `buildStatementPdf` for each invoice) prints `printedLines(invoice.lines)` (`sales/model/invoice.dart`):
  lines with the same `productId`, `LineUnit` and agreed `unitPrice` become one `PrintedLine` where the first
  of them was, their `qty` added (7 L + 0.5 L → «7.5 لتر», filter + filter → «2 قطعة») and their `total` the
  sum of the lines' own totals, never recomputed from the merged quantity, since a litre line rounds to whole
  pounds (¼ L + ¼ L at 145 ج.م is 36 + 36 = 72, not 73), so the rows still add up to `sales.total`.
  `pdfLineRow` takes a `PrintedLine` and prints its `total`. Lines at another price, unit or product stay
  apart, and nothing merges across invoices. 03, 08's screen, `Invoice.lines`, the WhatsApp caption and the
  stored sale keep every line apart. Spec and plan:
  `docs/superpowers/specs/2026-12-13-invoice-pdf-merged-lines-design.md` and the matching plan.
- `pdf` 3.13.1 and `printing` 5.15.1 are dependencies. `printing` does not export its platform
  interface, so tests mock its method channel, `net.nfet.printing`.
- `lib/features/debts/` — the debts tab (06), the customer statement (07, 07c) and the payment
  sheet (07b) end to end, over the tables Sales created: models with `allocate()`, one local data
  source whose one join (`_ledger()`) feeds `watchDebtors()`, `watchStatement()` and the
  export's one-shot `getStatements()` (every customer, in 06's order) and whose
  `addCollection()` is one transaction, one repository, `DebtsCubit`, `StatementCubit`,
  `CollectionCubit`, views. `StatementCubit` takes `SalesRepository` and reads `getInvoice` for
  07's statement PDF, so debts imports sales' `Customer` and `Invoice`, `SalesRepository` and the
  invoice's `pdf_parts.dart`, and reads the app-scoped `SettingsCubit` for 07's caption and PDF
  header; Sales never imports Debts. 02 marks a paid-off آجل sale «خالصة». Spec and plan:
  `docs/superpowers/specs/2026-10-09-debts-and-collections-design.md` and the matching plan.
- `url_launcher` is a dependency, for 07's dial; the manifest's `<queries>` declares the `tel`
  scheme. Tests mock its method channel, `plugins.flutter.io/url_launcher`.
- WhatsApp on 07 and 08: a green «واتساب» control (Font Awesome's logo) sends a PDF with a short
  Arabic caption straight into the customer's chat through `sendOnWhatsapp`
  (`core/presentation/utils/whatsapp_sending.dart`) and `MainActivity`'s
  `com.flutterknights.oil/whatsapp` channel — an `ACTION_SEND application/pdf` intent with a
  `FileProvider` URI and WhatsApp's `jid` extra, WhatsApp Business first then WhatsApp, falling
  back to the system share sheet. The caption is always Arabic and never through `pdfText`. 08's
  footer sends the invoice it previews; 07 asks «الفواتير اللي عليه» or «كشف حساب كامل»
  (`showStatementSendSheet`) unless nothing is owed, then `buildStatementPdf`
  (`debts/view/statement/`) reuses the invoice's `pdf_parts.dart`. `whatsappNumber`
  (`core/utils/whatsapp.dart`) keeps the digits, drops a leading `00` and turns an 11-digit `01…`
  into `201…` for the `jid`, or null for WhatsApp's own picker; `Invoice.customerPhone` is the
  customer's current phone. Spec and plan:
  `docs/superpowers/specs/2026-10-17-whatsapp-design.md` and the matching plan. 08's caption has
  a bold line of its own, «إجمالي حسابك لحد النهارده: {owed} ج.م» (WhatsApp bolds `*…*`), when the
  customer owes on another invoice (`Invoice.owesOnOthers`), cash or آجل, with no setting to turn it off or
  reword it; `getInvoice` reads `Invoice.owed` from the customer's live آجل sales, old debts
  included, and `owed_parity_test.dart` pins it to `Statement.remaining`. The PDF is named «فاتورة
  {id} - {dd-MM-yyyy}.pdf». WhatsApp drops a PDF's caption (checked on 2.26.48: every intent shape, only an image keeps it), so
  08's «واتساب» asks first when the customer owes on another invoice (`showInvoiceSendSheet`): «الفاتورة ومعاها
  إجمالي حسابه» sends a PDF built `withBalance`, whose last total row is «إجمالي حسابك لحد النهارده», and «الفاتورة
  بس» sends the preview. Spec and plan: `docs/superpowers/specs/2026-12-10-invoice-account-total-design.md`,
  `docs/superpowers/specs/2026-12-11-invoice-message-polish-design.md` and the matching plans.
- `lib/features/suppliers/` — what the shop owes each distributor: debts in reverse, with «علينا» where
  06 says «لينا». 06's app bar has a store button (`AppIcons.store`, «الموردين») that pushes `/suppliers`
  (`AppRoutes.suppliersPath`, no `extra`) by path; a row there pushes `/supplier` (`supplierPath`) with the
  supplier id, an `int`, in `extra`, and a missing one redirects to the debts tab.
  - **Tables.** Schema 3 creates `suppliers`, `supplier_invoices` (`total > 0`, `is_opening`, `voided_at`),
    `supplier_payments` (`source` is `'invoice'` or `'payment'`, `voided_at`) and `supplier_allocations`;
    `beforeOpen` adds `supplier_allocations_invoice_id`. A flagged row is never deleted, as in sales.
  - **One join.** `SuppliersLocalDataSource._ledger()` joins suppliers to their invoices, allocations and
    payments, and `_fold` turns the rows into one `SupplierAccount` per supplier (`open`, `paidOff`,
    `payments`, `remaining`, `split(amount)` for the oldest-first preview). `watchAccounts()` (sorted by what
    is owed, then name) and `watchAccount(id)` read it, so the list and the page cannot disagree.
  - **Opening balance.** Entered with a new supplier, as an amount and the day it was owed since: a
    `supplier_invoices` row with `is_opening = 1` stored at that day's midnight (`dateOnly`), so it sorts before
    the same day's invoices and is paid before them; an invoice back-dated before it is older and is paid
    first. There is no "no lines" marker: the column says so. Its void sheet reads «إلغاء المديونية القديمة»,
    and once paid off its row under «فواتير خالصة» reads «المديونية القديمة».
  - **Paid now.** An invoice saved with «دفعت كام دلوقتي» above 0 writes one `source = 'invoice'` payment,
    allocated whole to it, in the same transaction. `voidPayment` touches only `source = 'payment'`, so a
    paid-now is never voided alone: it is voided with its invoice.
  - **Voids.** `voidInvoice` flags the invoice and every live payment allocated to it, whole, in one
    transaction, so a payment that also paid another invoice re-opens it; the voided invoice leaves the
    lists and its payments stay in the history marked «ملغاة», as its sheet says. `voidPayment` re-opens what it
    paid. Each void sheet says every consequence in its own sentence before it happens. The list's app-bar
    «مورد جديد» is disabled until the list has loaded, so `NewSupplierCubit` always has the taken names.
  - **Payments.** Oldest first only. `allocateOldestFirst` (`core/utils/allocation.dart`, over `(id,
    remaining)` records) is shared with debts' `allocate()` and never copied.
  - **Wiring.** Six factory Cubits (`SuppliersCubit`, `SupplierCubit`, `NewSupplierCubit`,
    `SupplierInvoiceCubit`, `SupplierPaymentCubit`, and `VoidSupplierCubit`, whose `voidInvoice` and `voidPayment`
    back both void sheets in `void_supplier_sheets.dart`), registered by `initSuppliers()`. Suppliers imports no other feature, and only the router and DI import it;
    06 pushes its path. Spec and plan: `docs/superpowers/specs/2026-12-13-supplier-accounts-design.md`, the
    binding `docs/superpowers/specs/2026-12-13-supplier-accounts-final.md` (layout and copy) and
    `docs/superpowers/plans/2026-12-13-supplier-accounts.md`.
- `lib/features/home/` — the home tab (01): the blue hero with the shop's name and today's date,
  two quick actions («بيع جديد» pushes `/new-sale`, «تسجيل دفعة» goes to the debts tab), the debts
  and this month's customers, «أكتر ناس عليهم فلوس» (the top three debtors), «النهارده لحد دلوقتي»
  (today's count and its كاش/آجل split), today's net profit and «الشهر ده مقابل اللي فات» (this month's
  net against last month's), «قرب يخلص», and the reminders card the router passes in. Home has no
  `data/`, no `model/` and no tables of its own: `HomeCubit` composes seven existing streams,
  `ProductsRepository.watchAll()`, `DebtsRepository.watchDebtors()`,
  `SalesRepository.watchMonthCustomers(month)`, today's `watchPeriodSales` and `watchPeriodExpenses`,
  and a two-month `watchPeriodSales`/`watchPeriodExpenses` pair partitioned in Dart at the stored
  month start, and its `refreshDay()` re-reads today on resume. The profit row under the
  tiles reads `Profit.net`, or «خسارة النهارده» in red below zero, and pushes `/profits`. `Product.isRunningLow` decides who is running low,
  and `runningLow()` beside it in `product.dart` lists them, negatives first.
  Home imports debts, sales and products, and `ProfitPeriod` from profits for its month boundaries,
  takes sales' `RemindersCard` through `HomeView(remindersCard:)`, which the router's home branch
  fills, so it imports no sales view, and reads the app-scoped `SettingsCubit` for the hero's
  name and `BackupCubit` for the backup pill opposite it (`BackupStatusChip`), which always
  shows: «فعّل النسخ» while unlinked, «بيتنسخ…» while an upload runs, «النسخ واقف» with no copy
  after a failed or offline run, or after a failed run while changes wait, «في انتظار النسخ» while
  other changes wait, «فعّل النسخ» while linked with no copy and nothing waiting, else «آخر نسخة
  …»; the backup card adds «في تغييرات لسه ما اتنسختش» while changes wait. `health` is hydrated, so a failing install keeps «النسخ واقف» across a relaunch, and a good
  restore resets it. A tap goes to the
  settings tab, where the backup card is; the pill never backs up itself (Option A of
  `docs/superpowers/specs/2026-10-31-auto-backup-design.md`). Nothing imports home. Spec and
  plan: `docs/superpowers/specs/2026-10-09-home-design.md` and the
  matching plan.
- `lib/features/settings/` — the settings tab (09): the shop's name, phone and address, edited in
  a sheet (`showShopSheet`, whose `ShopCubit` saves a cleared phone or address as null); the
  currency, read-only («جنيه مصري · ج.م»); the default threshold, whose every step saves; and the
  language row on `LocaleCubit`. One local data source and one repository over the `settings`
  row. `SettingsCubit` is app-scoped like `LocaleCubit`: a lazy singleton started by its
  registration and provided in `OilApp`, so 09, home's hero, the invoice header and the WhatsApp
  messages on 07 and 08 read one stream. New product (05) seeds «حد النقص» from
  `SettingsRepository.get()` while the field is
  untouched. Settings imports no other feature: `SettingsView(extraCards:)` draws a list of cards
  after the preferences card, which the router's settings branch fills with backup's card, then
  export's. Spec and plan: `docs/superpowers/specs/2026-10-09-settings-design.md` and the
  matching plan.
- `lib/features/export/` — 09's «تصدير Excel» card and the five files (12): «المخزون»,
  «النواقص» and «العملاء» snapshot today; «المبيعات» and «الأرباح» (12's sheets «ملخص يومي»,
  «الأرباح بالفاتورة» and «المصروفات») cover the current calendar month. `ExportCubit` takes
  `SalesRepository` (the month's `getPeriodSales` and `getProfit`), `ProductsRepository` and
  `DebtsRepository`, and emits `ready` with plain models; the card's `BlocListener` builds the
  `.xlsx` with `exportFile` (`view/xlsx/`, always Arabic), shares it and calls `done()`, so `ready`
  keeps all five buttons disabled until the share returns. Profit is sales' `CostedSale.profit`
  and `Profit`, which «الأرباح» and home read too; the sheet builders only lay rows out. Export
  imports products, sales and debts; only the router and DI import export. Spec and plan:
  `docs/superpowers/specs/2026-10-09-excel-export-design.md` and the matching plan.
- `lib/features/profits/` — «الأرباح» (#27), pushed from home's profit row:
  - a يوم/أسبوع/شهر switch;
  - the kit's `PeriodNavigator`, which 02's `DayNavigator` now wraps;
  - the net as the hero («خسارة» unsigned in red below zero);
  - the period's sales, cost, sales profit and expenses;
  - for a week or a month, «ملخص يومي» from `Profit.days`.

  `ProfitPeriod` (`model/`) builds a calendar day, a Saturday-to-Friday week and a calendar month
  with the `DateTime` constructor, never a `Duration`, because Egypt keeps summer time.
  `ProfitsCubit` watches `SalesRepository.watchPeriodSales` and `watchPeriodExpenses` as
  `SalesCubit` watches its day, lands a kind switch on the current period, and never steps past
  it. There is no `data/`: the reads are sales', so the screen, home and the «الأرباح» file share
  one computation, and `profit_parity_test.dart` pins September on the screen to the file's
  «الإجمالي». Profits imports sales; the router and DI import profits' views, and home imports its
  `ProfitPeriod` for the month comparison. Spec and plan:
  `docs/superpowers/specs/2026-10-17-profits-design.md` and the matching plan.
- The oil-change reminder («معادهم للتغيير»), inside `lib/features/sales/`: the seller sets, while making an oil
  change, when the next one is due; 08 and its WhatsApp caption show the date, and a list says who is due and
  opens WhatsApp with a reminder. Nothing is guessed from history. A reminder has an `OilKind`
  (`products/model/oil_change.dart`): engine («ماتور») or gearbox («فتيس»), stored by `name`, engine first in
  `OilKind.values`. A sale is an oil change of a kind when its lines `visitOf(lines, kind:)` reads as a visit:
  engine lines (`isEngineOil`: not used (`OilLine.usedOil`), a grade, not by the piece, no gear, ATF, hydraulic or grease word, none of the
  similar non-engine fluids (transmission, brake, coolant or antifreeze, …), no gear grade; any engine
  viscosity, with or without a W) totalling 2 L or more (`_minVisitMl`), or gear lines (`isGearOil`: not used, not by the
  piece, a grade or a name, a gear word, or a gear grade: a winter number of 70 or more when the grade has a W
  (75W-90, so an approval code such as «5W-30 MB 229.5» stays engine), else a number from 70 to 250 (SAE 90,
  80-90, 140); never a hydraulic, grease, brake, coolant, power-steering, ISO VG, compressor or industrial line
  («ISO 100», «VG 220»), so a 1 L ATF bottle named for
  the steering («باور», «دركسيون») is neither kind) totalling 1 L or more (`_minGearVisitMl`). Neither has an upper
  limit and no container line is skipped, since a trailer takes 20–40 L from a drum; `visitsOf` returns both
  kinds a sale makes. `intervalMonths` gives an engine grade's default by its winter number (0W and 5W 6
  months, 10W 4, 15W to 25W 3, none 4) and a gearbox 12 months always; `addMonths` and
  `ReminderSpan.dueFrom` (`sales/model/reminder.dart`) use the `DateTime` constructor like every date here.
  `ReminderSpan.year` is the last chip, «سنة», and `forGrade(grade, kind:)` starts an engine at its grade's
  span and a gearbox at the year.
  - **Table.** `reminders` (`lib/core/database/tables/reminders_table.dart`): each row carries its own
    `customer_id`, `plate`, `kind` (`CHECK` engine or gearbox), `changed_on` (the change's day at local
    midnight, `dateOnly`, never a `Duration`), `remind_on` and a nullable `sent_at`. `sale_id` is optional and
    `UNIQUE (sale_id, kind)`, so one sale carries an engine and a gearbox reminder, and an own-oil reminder has
    none. A nullable `cleared_by` (referencing `sales`) names the oil change that cleared the row and a nullable
    `replaced_by` (referencing `reminders`) the own-oil reminder that replaced it. Column order is part of
    restore's contract (`_columns` compares names in `cid` order), so the Drift table declares them as above.
    Schema 2 created the table; schema 3's `from < 3` step rebuilds it with `alterTable`, filling `customer_id`,
    `plate` and `changed_on` from the row's sale, `kind` as engine and `replaced_by` empty, then
    `dateReminderChanges()` sets each `changed_on` to the sale's local midnight in Dart, so a sale made at 23:30
    keeps its own day, and `kindReminders()` sets `kind` to gearbox on a row whose sale's lines make a gearbox
    visit and no engine visit (1.0.4 counted every grade as engine, so an 80W-90 sale could carry an engine
    reminder); a sale with both visits keeps its engine row. Every row keeps its id, `remind_on`, `sent_at` and `cleared_by`; a schema 1 database
    gets the new shape from schema 2's `createTable`. `test/fixtures/schema_v2.sql` sits beside the v1 fixture
    and the migration test checks 1 → 3 and 2 → 3. Restore accepts a version-1 copy and leaves `reminders`
    empty (`BackupLocalDataSource._addedIn`); a version-2 copy, whose `reminders` has the old columns
    (`_remindersV2`), comes back through one `INSERT … SELECT` over `backup.sales` (`_remindersFromV2`), then
    `dateReminderChanges()` sets each `changed_on` to its local midnight and `kindReminders()` re-kinds the rows,
    in the same transaction, and any other column mismatch is still refused. A void flags the sale, so its reminder stays in the table and
    leaves the list. Restore empties the tables children first (`allTables` reversed), so no sale's delete scans
    `reminders` for the unindexed `cleared_by`. `beforeOpen` adds `reminders_replaced_by`, so restore's delete and
    `_deleteReminder`'s update never scan for `replaced_by`.
  - **03.** For each kind whose `visitOf` the lines make, engine first, a card between the lines and the payment
    draws the kit's `AppSwitchTile` (05's two rows use it too) «فكّرني بتغيير الزيت» or «فكّرني بتغيير زيت
    الفتيس», **off by default**, so a walk-in under a stand-in name never adds one, and nothing is saved while
    it is off. 03 and 08's sheet each draw that switch above `ReminderChoices`, its words from `OilKindText`
    (`reminder_text.dart`, beside `ReminderText`, which holds every per-kind word). Turned on, `ReminderChoices`
    (given the sale's day, from which it bounds the calendar) shows `ChoiceChips` of `ReminderSpan`
    (أسبوعين, شهر, شهرين, 3, 4 and 6 شهور and سنة, each carrying its `months`), an «اختار يوم» button over
    `showDatePicker` (the day after the sale's day to a year after it) and the date they make. The switch,
    chip and day are one `ReminderPick` (`sales/model/reminder.dart`); `NewSaleState.reminders` holds one per
    kind (absent is off) and `ReminderState.pick` one: `activeSpan(grade, kind:)` starts at
    `ReminderSpan.forGrade` and follows the lines until the seller picks one, and `remindOn(saleDay, grade)`
    counts from the sale's day and clamps a picked day into the calendar's bounds. A back-dated sale counts
    from its own day, and `submit` dates the
    sale at one clock read (`soldAt` is always set) and counts the draft's date from it, so a 03 left open
    past midnight counts from the day it saves and a day picked before midnight never lands on the sale's
    own day. A card goes when the lines stop being a visit of its kind. `asksReminderPhone` (a cash sale with a
    reminder on for any kind, whose matched customer has no phone or is new) adds `PhoneField`
    (the kit's, `core/widgets/`: `CustomTextInput` with `ContactPhoneButton`, optional, «من غير رقم مش هنقدر نبعتله
    تذكير») under the last card whose switch is on, the field the debt panel, 08's sheet, the new-reminder screen
    and the new-supplier sheet use too, so there is never a second one. `SaleDraft`
    carries `remindOn` as a map by kind and the phone when the sale is آجل or `asksReminderPhone`; its `visits`
    is a getter over its lines.
  - **One live reminder per car and kind; the last write wins.** A reminder is **live** while `cleared_by` and
    `replaced_by` are both null and, when it has a sale, that sale is not voided (`watchReminders`,
    `getInvoice`, `_clearCar`, `setReminder` and `_liveOnCar` read only those). `add` writes in the sale's
    transaction, per kind the sale makes: **when that kind's switch is on or the sale carries a plate** (the
    clearing guard), `_clearCar` sets `cleared_by` to the new sale on the same customer's other live reminders
    **of that kind**, sent or not, sale-backed or own-oil, whose plate is the same car (`sameCar`: equal under
    `SearchText.fold`, or either plate empty); then the reminder is written if the switch is on. A plate names
    one car, so an oil change on it with the switch off still clears it; a sale with neither a plate
    (`isBlankPlate`, beside `sameCar`: a plate that folds to nothing, blank, spaces or «-», counts as none) nor a
    switch clears nothing, so a mechanic's drum with no plate never
    clears every car of his customer. A gearbox reminder never clears an engine one. An own-oil reminder
    (`SalesRepository.addReminder`) is the reverse: one transaction creates or matches the customer, inserts the
    row and sets `replaced_by` to it on the same customer's other live reminders of its kind on the same car
    (with no plate, only his other plateless ones, so a fleet's cars keep theirs);
    `deleteReminder` («شيل») first empties `replaced_by` on the rows it replaced, then deletes it, so a mistaken
    one brings back what it hid, and «تراجع» writes it again, which replaces them again. `voidSale` empties
    `cleared_by` on the rows its sale cleared, in its transaction, so voiding a
    mistaken oil change brings back what it cleared, and a later oil change clears it again. A write to a
    sale-backed row resets `cleared_by` and `replaced_by`. Known limit: a void restores only the rows that sale
    cleared itself, so a mistaken oil change
    voided after a later oil change on the same car can bring back an older reminder beside the current one;
    «شيل» removes it. No date or invoice number is
    compared, so a returning customer is never reminded of the old change and a fleet owner's other cars keep
    theirs. `SalesRepository.setReminder(saleId, kind, remindOn, {phone})` does the same from 08 in one
    transaction:
    a typed `phone` (trimmed, ignored when blank) goes on the sale's customer first; then a voided sale writes
    nothing more (so it never clears a car), null deletes a live row and keeps a cleared one (so voiding its
    clearer still brings it back), an unchanged day on a live row writes nothing, and a new day clears `sent_at`
    so it can list again; a failed reminder write rolls the phone back. An own-oil row has no sale to save
    through, so `rescheduleReminder(id, remindOn, {phone})` moves it (null deletes it) and clears `sent_at` the
    same way. `setSentAt(id, at)` writes `sent_at` on that one reminder, null clearing it.
  - **08.** `getInvoice` reads every live reminder of the sale into `Invoice.reminders` (one `ReminderDates` per
    kind) and `customerId`; `Invoice.visits` is a getter over its lines and `reminderTargets` lists a
    `ReminderTarget` per kind the lines make, engine first, none for a voided invoice. A live oil-change invoice
    draws one row per target above the footer, «معاد التغيير الجاي» (gearbox «معاد تغيير الفتيس الجاي») over
    «يوم … تقريبًا» (a subtitle,
    so no line cap cuts the date) with «تعديل», or «من غير تذكير» with «ضيف تذكير», and a neutral «اتبعت»
    badge under the day once sent. Both buttons open `showReminderSheet`
    (`ReminderCubit`, `ReminderTarget`, titled «تذكير تغيير الزيت» or «تذكير تغيير زيت الفتيس»): the same switch
    and choices as 03, preselected from the stored date,
    the phone field when the customer has none, «حفظ», which always calls `setReminder(saleId, kind, …)` for a
    target with a sale (the data source writes nothing for an unchanged date) and `rescheduleReminder` for an
    own-oil one, and
    «رجوع», shut while it saves. A save refreshes 08 through `InvoiceCubit.refresh`, which keeps the invoice
    on screen until the new one lands, so no spinner flashes. The WhatsApp caption adds a line per kind whose
    day is today or later, «معاد
    تغيير الزيت الجاي يوم {day month} تقريبًا، نشوفك بالسلامة» for the engine and «معاد تغيير زيت الفتيس الجاي
    يوم {day month} تقريبًا» for the gearbox
    (`InvoiceText.whatsappMessage(today:)`); no setting turns it off.
  - **The list.** `SalesRepository.watchReminders(sentSince:)` streams every unsent reminder of a live sale or of
    no sale, and every one sent since `sentSince`, as `Reminder` (id, sale if any, kind, customer, name, phone,
    plate, `changedOn`, the oil's brand and grade, empty for own oil, `remindOn`, `sentAt`); `watch()` passes a
    week before today.
    `RemindersCubit` is the fourth app-scoped Cubit, a plain Cubit over that stream (not hydrated), started by
    its registration in `sales_di.dart` and provided in `OilApp`, whose lifecycle listener calls its
    `refreshDay()` on resume beside backup's `appResumed()`. `due` keeps what is due within 3 days of an
    injected clock and keeps an overdue one until it is sent or removed, in the stream's order (the day, then
    the reminder's id; nothing re-sorts it); `sendable` (a phone) lists first, oldest first, then `noPhone`, then `notified`: those sent within
    `notifiedDays` (7) of today, badged «تم التنبيه» (neutral) with «واتساب» still there to send again. Both
    screens build their rows with `reminderTile` (`reminder_actions.dart`), whose subtitle starts with «فتيس»
    for a gearbox, then the oil if any, then «فاتورة {id}» for a sale-backed row or «زيت العميل» for an
    own-oil one, then the plate. Home's `RemindersCard` shows
    `sendable` only: the count, the first three rows and «عرض الكل», which pushes `/oil-reminders`
    (`RemindersView`, no `extra`). With nothing to send the card is hidden, so «من غير رقم» rows waiting on the
    list screen never pin it to home; then `RemindersCard(settled: true)`, which the router passes as
    `HomeView(settledRemindersCard:)` at the end of home, lists `notified` the same way, with a neutral count. 02
    always draws a row under its day navigator, «معادهم للتغيير», since it is the way to the list and its
    «تذكير جديد»; its warning badge counts everything due (`due`, phone or not, through a `BlocSelector` on its
    length) and is hidden at zero, and a tap pushes the list; its app bar stays «مصروف» and «بيع جديد».
  - **Own oil («زيت العميل»).** A reminder with no sale, for a customer who brings his own oil. The list's app
    bar «تذكير جديد» pushes `/new-reminder` (`NewReminderView`, `NewReminderCubit`, no `extra`), and 07's
    app-bar «ضيف تذكير» pushes it with the customer's id in `extra`, so the customer is preselected with his
    phone and earlier plates; that customer stays the one saved while the name field holds his name, even when
    another's name folds alike. The screen mirrors 03 and the old-debt screen: the customer picked or typed (a new
    name creates one), an optional `PhoneField`, the plate with the customer's earlier plates and their pills,
    the kind («زيت ماتور» | «زيت فتيس»), «يوم التغيير» (today by default, a year back to today) and
    `ReminderChoices` with no switch above it, counted from the change day. A change day long ago lands the reminder
    in the past, so it is overdue and lists first, and the screen says so. «حفظ» calls
    `SalesRepository.addReminder(ReminderDraft)` and pops back with a snackbar. No sale is ever created for it: a
    sale with no lines is an old debt.
  - **Sending.** A row's green «واتساب» opens WhatsApp through `sendTextOnWhatsapp`
    (`core/presentation/utils/whatsapp_sending.dart`, the channel's `sendText`: an `ACTION_SEND text/plain`
    with the `jid` extra, `wa.me` as the fallback) with an always-Arabic text (`ReminderText.message`, the day of
    the last change, «يوم 29 نوفمبر», worded for the engine or, «زيت فتيس», the gearbox), and calls `markSent`
    only once WhatsApp opened. A «تراجع» snackbar (`CustomSnackBar`'s
    `actionLabel`/`onAction`, whose 15 seconds run only while the app is resumed and start over on return)
    clears it, and `sending` in the state, a set of reminder ids, ignores a second tap on that reminder meanwhile
    and leaves a sale's other reminder alone. A row with
    no phone offers «زوّد رقمه», which opens the sheet. A tap or a long press on a row opens its menu (a
    keyboard cannot reach `onLongPress`): «غيّر المعاد» (the sheet) and «شيل» (deletes it, with «تراجع»
    putting it back with its `sent_at`, through `setReminder(…, sentAt:)` or `ReminderDraft.sentAt`, so a
    sent one stays under «تم التنبيه»). The list's writes (`markSent`, `unmarkSent`, `remove`, `restore`) are keyed by the
    reminder's id, so «تم التنبيه» and «شيل» act on one of a sale's two reminders only. A sent reminder stays a
    week under «تم التنبيه», then leaves the list; it leaves at once when the car's next oil change of its
    kind clears it.
    Badges: overdue danger, today warning, ahead info, the card's count warning.
  - `RemindersCubit`'s write intents (`markSent`, `unmarkSent`, `remove`, `restore`) return
    `Future<Failure?>`, not state: home's card and the list are mounted together, so a failure kept in state
    would show twice. Reminders add no import: sales already imports products, settings and the WhatsApp
    helper. Spec and plan: `docs/superpowers/specs/2026-12-11-oil-change-reminder-design.md` and the matching
    plan; the kinds, own oil and schema 3 are
    `docs/superpowers/specs/2026-12-13-reminder-kinds-design.md` and the matching plan.
- `excel_plus` 2.27.1 (imported `as xl`, only in `xlsx_writer.dart` and tests; `excel` conflicts
  with `pdf` over `xml`) and `share_plus` 13.3.1 (in `export_card.dart` and `whatsapp_sending.dart`)
  are dependencies.
  share_plus writes the file through `path_provider`, so tests mock
  `plugins.flutter.io/path_provider` and `dev.fluttercommunity.plus/share` (`mockShare` in
  `test/support/export.dart`) and wait for a share with `settleShare`, which alternates real time
  in `tester.runAsync` with `pump`: the card's listener runs in the fake zone, the file write in
  the real one.
- `lib/features/backup/` — 09's backup card («النسخ الاحتياطي · Google Drive») and its three
  sheets (the copies, the destructive confirmation, a new install's first-backup question),
  automatic backups, and the state home's pill shows. Backup imports no other feature; only
  the router, DI, `OilApp` and home import it. `BackupLocalDataSource` snapshots the open database
  with `VACUUM INTO` and restores a copy in place: `ATTACH`, validate (`user_version`
  from 1 up to this app's, `quick_check`, `foreign_key_check`, every table's columns, exactly one
  settings row; a table the copy predates (`_addedIn`, now `reminders` at 2 and the four supplier tables at 3) is skipped and left
  empty, and a version-2 `reminders` is mapped through `_remindersV2`), then one transaction that replaces every table and keeps each `sqlite_sequence` at the
  higher of the copy's and this phone's, so no invoice number repeats; `markTablesUpdated` then
  re-runs every watching query.
  `BackupRemoteDataSource`, the app's first remote data source, keeps the copies in Drive's hidden
  `appDataFolder` (`drive.appdata`) through `googleapis` over a private bearer `http.Client`, and
  authorizes through `google_sign_in`'s authorization client only: no sign-in, no Web client.
  Uploads are resumable and named `oil_<AppFormat.fileStamp>.sqlite` in UTC; the newest three
  (`BackupRepository.keptCopies`) are kept. `BackupCubit` is the third app-scoped Cubit, a
  `HydratedCubit` holding `lastBackupAt`, `linked`, `pending` (a change since the last backup;
  a fresh database's first open, which seeds the settings row, is not one) and `health`; `OilApp` provides it,
  and its `AppLifecycleListener` calls `appPaused()` and `appResumed()`, which back up a linked
  install with unsaved changes and retry once the network returns; a linked install also backs
  up 30 seconds after its last change (`BackupCubit.quiet`). Its failures are
  `CancelledFailure`, `IncompatibleBackupFailure` and `InvalidBackupFailure`. An upload in flight
  survives the app leaving the screen. `BackupKeepAlive` (`OilApp`'s `MaterialApp.router`
  builder) reports `isDue` (linked, changes waiting, nothing in progress) and `isUploading` on
  `com.flutterknights.oil/backup`. `MainActivity` then runs `BackupService`, a `dataSync`
  foreground service with a «بيتنسخ دلوقتي…» notification, while no screen shows and an upload
  runs, or for 10 seconds while one is due or after one ends with changes waiting. While the app
  is away, an upload that succeeds with a change saved during it still pending starts the next at
  once, under the same service; a failure waits for its usual retry. One `FlutterEngine` lives for
  the process (`provideFlutterEngine`, `shouldDestroyEngineWithHost` false), so back no longer
  ends Dart, nor does a swipe from recents while the service runs, and a relaunch shows the
  screen it left; each new activity replays the framework's last back handling and recents title,
  which Dart sends only when they change. A new snapshot or restore file first deletes what a
  killed run left. Spec and plan:
  `docs/superpowers/specs/2026-10-10-google-drive-backup-design.md` and the matching plan; the
  keep-alive is a revision in `docs/superpowers/specs/2026-10-31-auto-backup-design.md`.
- `google_sign_in` 7.2.0, `googleapis` 17.0.0 (imported `as drive` in the remote data source),
  `connectivity_plus` 7.3.2 and `http` 1.6.0 are dependencies. Tests mock `GoogleSignIn`,
  `GoogleSignInAuthorizationClient` and `Connectivity` with mocktail and answer Drive with a
  `MockClient`, so no test touches a Google or connectivity channel; `BackupCubit` starts
  unlinked, so app tests never reach either. The manifest turns Android's Auto Backup off
  (`allowBackup="false"`, and `data_extraction_rules.xml` for device transfer), so a reinstall
  starts empty and unlinked. It declares `FOREGROUND_SERVICE`, `FOREGROUND_SERVICE_DATA_SYNC` and
  `WAKE_LOCK` for `BackupService`, and asks for no notification permission. The README has the
  Google Cloud setup a phone needs.
- Barcodes, inside `lib/features/products/` and `lib/features/sales/` (05, 03b): `products` gains a
  nullable, unique `barcode` column, declared last, and `Product` and `ProductDraft` carry it. It
  was added before the shop went live, so no upgrade step covers it. 05's optional «الباركود» is
  text: left to right, ASCII digits, the number pad, never grouped. Its end button scans into it.
  `NewProductCubit.start()` keeps every product's barcode, stopped ones included, and a taken one is
  `FieldError.barcodeTaken` on save; a blank field saves null. Used oil's form hides the field,
  never checks it and saves none (`shows`). 03b's picker ends in a scan button
  while nothing is picked and in ✕ once something is. `SaleLineCubit.barcodeScanned` picks the
  sheet's active product with that code or shows `FieldError.unknownBarcode`. The search also lists
  a product whose barcode is typed exactly, and Enter picks it (`AppAutocompleteField.onSubmitted` →
  `searchSubmitted`), so a USB or Bluetooth scanner works. `scanBarcode(context)` opens a
  full-screen dialog over `mobile_scanner` that reads linear codes only (never a QR code) and
  returns the first, trimmed, or null when it is closed, refused or broken. `NewProductView(scan:)`
  and `showSaleLineSheet(scan:)` default to it, and tests pass a fake. Both features import it from
  core; products still never imports sales. Spec and plan:
  `docs/superpowers/specs/2026-10-17-barcode-design.md` and the matching plan.
- `mobile_scanner` 7.4.2 is a dependency (`^7.4.2`, like every other line; the lock holds 7.4.2),
  with its CameraX and its bundled ML Kit model, which scans offline and makes the APK larger. The
  manifest declares `CAMERA`, as the plugin's own does, with the camera feature not required (a
  barcode can be typed), and the plugin asks for it when scanning starts. The scanner's test mocks `dev.steenbakker.mobile_scanner/scanner/method` and its
  two event channels; no other test builds the scanner. The emulator cannot scan, so demos type the
  barcode.
- Contact picker, on 03, 08's reminder sheet and 09's shop sheet: the kit's `ContactPhoneButton` (a
  «اختار من جهات الاتصال» button, `AppIcons.contact`) ends each phone field, opens Android's own contacts
  list and writes the picked number into the field's controller, replacing what it held.
  `pickContactPhone()` (`core/presentation/utils/contact_picking.dart`, typed `PhonePick`) calls
  `flutter_native_contact_picker`'s `selectPhoneNumber()`, which launches `ACTION_PICK` over
  `Phone.CONTENT_TYPE`: the system hands back the one chosen number, so the app asks for no
  `READ_CONTACTS` and the manifest is unchanged. It returns null for a closed picker, a `PlatformException`
  (a double tap makes the plugin fail the first call) and a missing plugin. `contactPhone`
  (`core/utils/contact_phone.dart`) turns the stored text into the field's own shape: Arabic-Indic digits to
  ASCII, separators dropped, a leading `+20`, `0020`, `+20 (0)` or a bare `20` before 9 or 10 more digits
  to `0`, another country's `+` to `00` (so `whatsappNumber` still drops it), null when no digit is left. Only the number is taken, never the name.
  `NewSaleView(pickPhone:)`, `showReminderSheet(…, pickPhone:)` and `showShopSheet(…, pickPhone:)` default
  to it and tests pass a fake, as the scanner's. A picked number reaches `NewSaleCubit.fieldChanged` like
  typing, so it clears `phoneFromMatch` and a later name change never replaces it. 03's phone field is
  full width under «رقم اللوحة»: beside it in a half-width row the 11 digits overflowed a 360 dp field
  once the button took its 48 dp.
- `flutter_native_contact_picker` 0.0.13 is a dependency. Its test mocks the method channel
  `flutter_native_contact_picker` (`selectPhoneNumber`); no other test touches it.
- Cairo is vendored at `assets/fonts/` in four weights (400/500/600/700) and declared per weight
  in `pubspec.yaml`. `google_fonts` is deliberately not a dependency. Font Awesome Free 6.7.2's
  `fa-brands-400.ttf` is vendored beside it for the one WhatsApp glyph (`AppIcons.whatsapp`), with
  `FONT_AWESOME_LICENSE.txt` registered like Lucide's.

**Not built yet:** `core/network/` — so `ApiClient` and `ApiConstants` are still names the docs
use that the code has not defined. The export has no period picker, so a month exports only
while it is current (export spec D5); «الأرباح» shows any past month, but the file does not.
Backup starts only while the app is open (an upload already running finishes after it leaves the
screen; Force stop still ends it), makes no scheduled daily copy, and never shows, switches
or signs out of the Google account (backup spec D2): no frame draws them. 08 does not print: the
shop has no printer. Editing a sale in place, splitting one collection by hand across invoices, and an
archive of voided sales are out (corrections spec Out); editing a payment waits for a frame (debts spec D10). A cost or a stock for a used product, and
selling one by the litre, are out (used-oil spec Out). A barcode on a piece,
models under one filter type, and a computed average are out (filters spec Out). A barcode is read
only on 05 and 03b: no screen adds one to an existing product, 04, the invoice and the export show
none, and nothing looks one up online (barcode spec Out). WhatsApp sends from 07, 08, the
reminder list and home's reminders card only: nothing from 06, in bulk, on a schedule or without the seller's tap (WhatsApp spec,
Revision Out). The oil-change reminder has no kilometres, no notification, no second reminder for one
change of a kind, no third kind (brake fluid, coolant), no editing of an own-oil reminder's customer, car or
change day (remove it and add it again) and no send without the seller's tap, and a sale with no oil change
gets none (reminder spec Non-goals; reminder-kinds spec Non-goals and Out). Suppliers has no choosing
which invoice a payment pays, no editing of an invoice or a payment, no editing or deleting of a supplier, no
supplier invoice numbers or attachments, no WhatsApp, PDF or Excel, and no link to products, restock, profits,
home or the export (supplier-accounts spec Out).
Issue #3 built the kit and the shell, issue #6 the database and Products, issue #12 Sales, issue
#14 the invoice, issue #16 Debts, issue #18 Home, issue #20 Settings, issue #22 the Excel export,
issue #24 the Google Drive backup, issue #26 used oil, issue #27 the profits screen, issue #28
barcodes, issue #29 WhatsApp and issue #34 home's extras (quick actions, today's split, the top
debtors and this month vs last).

توريد (restock) adds stock and records the latest cost: `lib/features/products/view/restock_view.dart`
and `RestockCubit` over `ProductsRepository.getById`/`restock` (a transactional increment that reads the
row inside the transaction), on the `/restock` route (the product id in `extra`), reached from the
product row's long-press menu (`showProductActionsSheet`) and home's «قرب يخلص». The cost typed replaces
`Product.cost` (آخر سعر); restock never edits prices and used oil is excluded. No schema change — it
UPDATEs existing columns. Design/spec: `docs/superpowers/specs/2026-10-19-restock-design.md` and the plan.

تعديل (edit product) edits identity/prices/threshold/barcode and reactivates a stopped product:
`lib/features/products/view/edit_product_view.dart` and `EditProductCubit` over
`ProductsRepository.getAll`/`update` (`update` writes only the editable columns — never `cost`, stock,
`usedOil` or `stoppedAt`) and the existing `reactivate`, on `/edit-product` (product id in `extra`).
Seeded from a real `Product`, dirty-gated, own-barcode excluded from the taken set. `sizeMl` is read-only
(`CustomSegmentedControl` gained an `enabled` flag). `saleMode` is editable (`saleModeChanged`, part of
`isDirty`): a sale line stores its own unit, so no invoice depends on it; a loose remainder stays on the
stock line after a switch to «جركن بس», for جرد to clear. «لتر بس» reads «سايب بس». Stock and
cost are never edited here (توريد/جرد). Used oil edits name + container + سعر الجركن only. Design/spec:
`docs/superpowers/specs/2026-10-19-edit-product-design.md` and the plan.

جرد (recount) sets a product's counted stock, correcting drift (and clearing a negative):
`lib/features/products/view/recount_view.dart` and `RecountCubit` over `ProductsRepository.getById`/`setStock`
(writes only `sealedQty`/`looseMl` — cost untouched, since sale lines snapshot cost at sale time), on
`/recount` (product id in `extra`). It seeds the current counts, shows a current→after preview, disables save
when nothing changed, and guards a large drop (sealed decrease > `max(minSealed, 1)`, or a positive count to
zero) with a warning `AppBottomSheet` over the form (`confirmLargeDelta`, the 03b→03c sheet-over-screen
precedent). Used oil is excluded. No schema change. Design/spec:
`docs/superpowers/specs/2026-10-19-recount-design.md` and the plan.

Each product row carries a visible **⋮** button (`AppIcons.menu`) that opens `showProductActionsSheet` — long-press
opens the same menu. An active row offers **تعديل · توريد · جرد · إيقاف** (used oil: تعديل · إيقاف — no restock or
recount); a **stopped** row offers **تعديل · تفعيل** (so a stopped product's details are editable before
reactivating — the ⋮ replaces the old inline «تفعيل» button). Routes into `/edit-product`, `/restock`, `/recount`,
the stop sheet, and `ProductsCubit.reactivate`.

Used oil's list price stays as it was saved: the agreed price on 03b follows the market.

Corrections (إلغاء فاتورة · إلغاء تحصيل · اختيار فاتورة) undo a mistaken sale or collection and direct a
collection to one invoice. `sales` and `payments` gain a nullable `voidedAt`, declared last, before the
shop went live. A void **flags**, never deletes, and every aggregate read excludes a flagged row —
`_paid()` (joins live payments only), `_periodSales` (profits, home, the export), `watchMonthCustomers`, and
debts' `_fold`, which keeps a voided sale out of `open`/`paidOff` but still reads its allocations, so 07's
history keeps every voided collection, even one whose only invoice was voided. 02's `watchDay` keeps a voided
sale, flagged `SaleSummary.isVoided` (a danger «ملغاة» badge, its total struck through, out of
`SalesLoaded.total`/`debtCount`); `getInvoice` reads it with `Invoice.isVoided`, and 08 shows a danger «ملغاة»
callout, hides «واتساب»/«مشاركة», and its PDF prints «ملغاة» and only «الإجمالي». 07 keeps a voided collection
in its history with a «ملغاة» badge, but `paymentsOldestFirst` (the statement PDF) and `lastPaymentAt` skip
it, and `remaining` is zero on a voided `SaleSummary`/`Invoice`. No voided row is dimmed with `Opacity`: it
would push text below AA.
- `SalesLocalDataSource.voidSale` is one transaction: a no-op on an already-voided sale; flags the sale;
  `stockRestored` returns each non-used-oil line through `_moveStock`, which `_takeStock` shares (a container
  to `sealedQty`, litres to `looseMl` — an opened container is never re-sealed, so the volume is exact); flags
  **every** payment allocated to the sale, its down-payment and any collection, whole (D1: a collection that
  also paid another invoice re-opens it), in one UPDATE. `voidPreview` → `VoidPreview(takesStock,
  hasDownPayment, hasCollections, reopens)`, and the sheet says each fact in its own sentence (stock back or
  untouched, the down-payment voided, the collection voided, the other invoices owed again, the invoice kept
  «ملغاة»); the caller passes the customer's name. Reached by long-press on a 02 row and the «إلغاء الفاتورة» app-bar action on 08
  (`showVoidSaleSheet`, `VoidSaleCubit.confirm(id)`); `SaleBadge.voided` draws the badge, and the caller
  leaves a voided row without a long-press. Both void sheets open with `showAppBottomSheet(enableDrag: false)`
  and hold `PopScope(canPop: !isBusy)`, so nothing closes them mid-write; `AppBottomSheet(showHandle: false)`
  draws no grab bar on them.
- `DebtsLocalDataSource.voidCollection` flags a `source:'collection'` payment only (`Payment.isCollection`);
  07's collection rows carry a chevron and open `showVoidCollectionSheet` (`VoidCollectionCubit`), which
  renders `Statement.reopenedBy(payment)` («هتتفتح تاني» or «يبقى عليها … ج.م») and
  `remainingWithout(payment)`, its escape reading «رجوع»; a down-payment row reads «المقدّم بيتلغي مع
  الفاتورة». 07's rule line reads «… من الأقدم للأحدث، أو على فاتورة تختارها».
- `addCollection(customerId, amount, {int? saleId})`: a `saleId` puts the whole amount on that open invoice
  through `allocateTo` (beside `allocate()` in `allocation.dart`, which the sheet state also uses) or throws
  `InvoiceClosedFailure`; null keeps oldest-first. 07b shows «الأقدم الأول | اختار فاتورة» when two or more
  invoices are open; each invoice chip reads «فاتورة {id} · {day} · متبقي {amount}». The mode is
  `CollectionState.choosing`: until an invoice chip is picked (`needsPick`)
  the preview is hidden and `submit` refuses; the amount is capped at the chosen invoice's remaining
  (`FieldError.aboveInvoiceRemaining` above it), and the preview reads «التوزيع · على الفاتورة المختارة»,
  each row matched to its invoice by id.
Spec and plan: `docs/superpowers/specs/2026-10-20-corrections-design.md` and the matching plan.

Old debts (مديونية قديمة), from 06's app-bar button to `/opening-debt` (`OpeningDebtView`, `OpeningDebtCubit` over
`SalesRepository.getCustomers`/`addOpeningDebt`): a customer picked or typed as on 03 (a matched one brings
their phone, a new one is created), an optional phone (ASCII digits) and plate (an `AppAutocompleteField` with the
matched customer's earlier plates and their pills, as on 03), a whole-pound amount and a date (`showDatePicker`, today
at most, `AppIcons.calendar`). It saves a debt `sales` row with **no lines**, plate `''` when none is typed,
dated at that day's midnight, so it sorts before the same day's invoices and is paid first, then replaces itself with the customer's 07. There is no schema change, so an
installed copy updates in place and old Drive copies still restore: "no lines" is the marker. A read that
counts sales skips it (`_hasLines` in `watchDay`, `watchMonthCustomers`; `_periodSales` inner-joins the lines),
so it is never a sale, a profit or a month customer; the debts ledger reads it like any debt and flags it
(`DebtInvoice.isOpening`, `Invoice.isOpening`), so collections pay it oldest first. 07's card badges it
«مديونية قديمة» and drops an empty plate (`openPlates` and `Customer.plates` skip `''`; `getInvoice` maps it to
null); the invoice PDF prints «مديونية قديمة» in place of the column band, the statement PDF beside its number.
08's «إلغاء الفاتورة» voids one typed wrong. A test that seeds a `sales` row by hand gives it a line, or it reads
as an old debt. `beforeOpen` creates `sale_lines_sale_id` and `payment_allocations_sale_id` (`CREATE INDEX IF NOT
EXISTS`), so the ledger's `EXISTS` and every `_paid()` stay fast; restore copies rows, so old and new Drive copies are unaffected. 08's void sheet says an old
debt leaves the account (`VoidPreview.isOpening`), 07b's chips name it with its year, and the statement PDF drops
the column band when every invoice on it is an old debt.

Sale polish, inside `lib/features/sales/`:
- 03b's below-cost error names the unit's cost (`fieldPriceBelowCostOf`, `SaleLine.unitCost`: per container, or per
  litre on a litre line), composed in the sheet since `FieldError` carries no value.
- The sales tab's «بيع جديد» on another day pushes `/new-sale` with that day in `extra` (`DateTime`; none for
  today, and home passes none). `NewSaleCubit.start(day:)` keeps it, 03's subtitle reads «بتاريخ …», and
  `SaleDraft.soldAt` (`atClockOn(day, now())`, `core/utils/day_clock.dart`, which `ExpenseCubit` shares) dates
  the sale and its down-payment; for today 03 sends the clock itself, and the data source still reads a null
  `soldAt` as `DateTime.now()`.
- 03b refuses an agreed price below the unit's cost (`FieldError.priceBelowCost`, `SaleLine.belowCost`): the cost
  is per container or per litre, equal is allowed, and a product already listed under its cost still sells at
  its list price (the check needs the price below both). Used oil costs 0, so it has no floor.
- By the litre, 03b's count steps down from 1 to ¾, ½ and ¼ and stops there. `LineUnit.liter.count` is 1 and up
  for whole litres and 0, −1, −2 for 750, 500 and 250 ml (`LineUnit.qty`, `minCount`), so `SaleLineState.count`
  keeps meaning "the number" and the unit switch keeps it; `_emitListPrice` raises a count under the new
  unit's `minCount`. The quantity is stored in ml as before, and every screen prints it as a decimal
  («0.25 لتر», the invoice's PDF too). `QuantityStepper.format` words the value.
- 03's «رقم اللوحة» is an `AppAutocompleteField`, like the customer's: typing lists the matched customer's
  earlier plates (`Customer.plates`, read by `getCustomers` as each customer's distinct plates, latest
  first), and a tap fills the field. The same plates also sit as pills under the field
  («لوحات العميل اللي فاتت»), one tap to fill it. A new customer gets neither.
- 08 keeps «مشاركة» as an icon beside «إلغاء الفاتورة» in the app bar, and its footer is «واتساب» and «تمام»,
  which pops the screen.
- By car, on 07: when the open invoices carry two or more plates (`Statement.openPlates`), pills over «الفواتير
  المفتوحة» filter them («الكل» first; the choice is the view's own state), and the WhatsApp sheet adds one
  «فواتير عربية …» row per plate between its two options (`StatementChoice`). `StatementCubit.send(plate:)` reads
  only `openOn(plate)`; the PDF is titled and named for the car and the caption is `whatsappStatementPlate`, with
  `remainingOn(plate)`. 06's search already matched a plate.

Every Cubit state extends `Equatable`, which arrived with Products. `LocaleCubit` is the exception:
its state is a `Locale`, which already has value equality.

One known issue in `core/`, not a blocker: `guard()`'s bare `catch (e)` also catches `Error`
subtypes and drops the stack trace, so a bad row mapping presents as a generic `UnknownFailure`.
`Failure.message` is an English literal, but no screen shows it.

The design lives in Figma `mUmZTRKRYhOp2bUMrQWm5D`, node `2067-2`. The spec and plan for this
work are in `docs/superpowers/`.

## Rules and skills

Reference rules live in `.claude/rules/`. They are **not** auto-loaded by the harness — read
the relevant one before working in that area (the `paths:` frontmatter documents which files
each one governs):

- `architecture.md` — MVVM layer boundaries, DI, naming
- `state-management-patterns.md` — how to use Cubits and states in widgets
- `design-principles.md` — KISS, DRY, separation of concerns
- `localization.md` — Arabic-first, `gen-l10n`, RTL, directional icons
- `theming.md` — `app/theme/` layout, colour naming, `TS` styles, `context.colorScheme`,
  AppSpacing, AppTone, AppIcons, component themes
- `widgets.md` — the core widget kit catalogue; check it before writing any widget
- `routing-and-navigation.md` — shell branches, root flows, `…Path` constants, `MaterialPage`

Skills in `.claude/skills/` are user-invocable:

- `/new-feature` — scaffold a full feature (model, data, view, view_model, DI) (still
  remote-first; Products, Sales and Debts are the local-database features to rewrite it from, and
  that rewrite is not done — do not use yet)
- `/new-model` — add a plain model (JSON mapping waits for a remote source)
- `/new-view-model` — add a Cubit + state to an existing feature
- `/new-screen` — add a screen to an existing feature
