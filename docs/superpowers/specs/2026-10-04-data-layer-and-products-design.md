# Data Layer and Products — Design

**Date:** 2026-10-04
**Status:** Draft for review
**Issue:** #6 · branch `6-data-layer-local-database-models-and-repositories` · PR → `main`
**Source design:** row 7 PDF ("الصف 7 · الأبسط + الآجل + سعر الصنف"), frames 04 (products), 05 (new
product), 10 (data model) and 11 (screen map)
**Builds on:** `2026-09-26-design-system-and-app-patterns-design.md` ("Decided now, built later") and
`docs/review/2026-10-03-row-7-widget-audit.md`

## Intent

Give oil its local database and prove the whole chain, from table to screen, with one feature:
Products. Every later feature (sales, debts, settings) adds its own tables to the same database and
copies the shape set here. Nothing is built for a screen that is not in this phase.

**Success:**

- The Products tab lists the shop's products from the database, searches them, and updates the moment a
  product is added, stopped or reactivated, with no manual refresh.
- The new-product screen saves a product, and offers to reactivate a stopped one with the same brand,
  grade and size.
- A long-press stops a product; the collapsed "منتجات موقوفة" card brings it back.
- `flutter analyze` and `flutter test` are clean, and the app runs on an Android phone in both languages.

## Scope

**In:** Drift and its code generation, `AppDatabase`, the `products` table, `guardStream()`, a
database `Failure` and failure localization, the products model, data source, repository, two Cubits,
two screens (04, 05), the stop sheet, `AppListTile.onLongPress`, strings in both languages, rule and
doc updates, tests.

**Out:** the other seven tables in frame 10 (each lands with its feature), settings (the shortage
threshold defaults to 3 until Settings is built), product edit, restock and recount (no frame),
backup, PDF and Excel, JSON on models (nothing remote exists), the web target for the database.

## Decisions

### D1 — Drift, as the kit spec decided

Frame 10 says "sqflite"; the kit spec chose Drift, and the user confirmed it. Drift's `watch()`
queries refresh every screen after any write, which is what the stream-subscribing Cubit pattern in
`state-management-patterns.md` assumes; sqflite would need a hand-rolled change bus.

Verified on Flutter 3.44.6 / Dart 3.12.2 in a scratch copy: `drift` 2.35.1, `drift_flutter` 0.3.1,
`drift_dev` 2.35.1, `build_runner` 2.15.1, `sqlite3` 3.5.2 (SQLite 3.53.4). Code generation, an
in-memory test with `watch()`, and `flutter build apk --debug` all ran. `build_runner` ≥ 2.15.2 and
`sqlite3` ≥ 3.6 do not resolve (Flutter pins `meta` 1.18.0), so neither is raised. SQLite ships
through `sqlite3`'s native-assets hook, which downloads a checked binary on the first build;
`sqlite3_flutter_libs` is not added.

### D2 — Products only; each feature brings its own tables

The user chose "base + Products" over building all eight tables now. Tables without a caller would be
guesses about query shapes the sales and debts screens have not exercised yet. Before the first
release the schema stays at version 1 and later tables are added to it; once a release ships, each
schema change gets a Drift migration.

### D3 — The `products` table, with three changes to frame 10

| Column | Type | Note |
|---|---|---|
| `id` | integer, auto-increment | |
| `name` | text, nullable | optional; the screen shows an automatic name when empty |
| `brand`, `grade` | text | |
| `size_ml` | integer | litres × 1000 |
| `sale_mode` | text, `CHECK IN ('whole','liter','both')` | |
| `cost` | integer piasters | per sealed container |
| `whole_price` | integer piasters, **nullable** | null for لتر بس |
| `liter_price` | integer piasters, **nullable** | null for جركن بس |
| `sealed_qty` | integer | may go negative (sales come later) |
| `loose_ml` | integer | may go negative |
| `min_sealed` | integer | shortage threshold, in sealed containers |
| `stopped_at` | datetime, **nullable** | replaces `is_active`; null means active |

- Prices are nullable rather than 0, so "no price for this mode" cannot be read as "free".
- `stopped_at` replaces `is_active` because frame 04 shows the date ("اتوقف 10 سبتمبر"), and one column
  cannot disagree with itself.
- `sale_mode` is stored as text and mapped to the `SaleMode` enum in the data source, so the enum stays
  in the feature's model and `core/database` imports no feature.
- Dates use Drift's default storage, unix seconds (UTC-based), and are shown in local time. Text
  storage is not enabled; changing it after the first release would need a migration.

### D4 — Plain model, mapped in the data source

`Product` is a plain class in `features/products/model/`. Drift's generated row class is named
`ProductRow` (`@DataClassName`) and never leaves `ProductsLocalDataSource`, which maps it. This keeps
the dependency one-way (features → core) as `architecture.md` requires.

Models carry **no `fromJson`/`toJson`** in this phase: nothing serialises them, and backup copies the
database file. JSON arrives with the remote data source. `CLAUDE.md`'s model bullet says so.

### D5 — Search in memory

`ProductsCubit` filters the live list with `SearchText.fold` over name, brand and grade. One shop's
catalogue fits in memory, and SQL `LIKE` cannot fold Arabic spelling variants without a stored
folded column.

### D6 — Stopping a product: a long-press and a confirm sheet

No frame shows how a product is stopped, though 04 lists stopped products and 05 offers to reactivate
one. The user chose a small invented flow: long-press a product row, confirm in a sheet. `AppListTile`
gains `onLongPress`, which screen readers also expose as an action. Keyboard users cannot reach it;
a visible menu replaces it if the designer draws one. This goes to the design owner.

### D7 — Write outcomes are a status field, app-wide

Plain `flutter_bloc`, as its own form examples do (`FormzSubmissionStatus`): a state that a write can
change carries a `status` (`idle`, `inProgress`, `success`, `failure`) and, on failure, the `Failure`.
Every write emits `inProgress` first, so a second identical failure is still a change and the
`BlocListener` (`listenWhen: (p, n) => p.status != n.status`) shows its snackbar or pops the screen.
State holds no signal variants, no builder has to exclude them, and nothing re-emits the list after a
write. This replaces wakil's `_emitSignal` (a signal state, then a restore) here and as the sample in
`state-management-patterns.md`. Confirm-then-continue keeps its `cancelConfirmation()`, which is the
same idea: reset the status so an equal state can fire again.

### D8 — Prices in whole pounds

The new-product prices and cost are whole pounds (`Money.pounds`), as every frame shows. Size and loose
stock accept decimal litres (2.5) and are stored as millilitres.

### D9 — wakil's shapes where they fit

Mirrored: a Cubit-aware screen with Cubit-free widgets in `view/widgets/`; sealed states with an empty
list as `Loaded`; one `_emitLoaded()`; a listener beside the builder; Cubits created at
the route with a cascade (`sl<ProductsCubit>()..watch()`); a `show…` sheet launcher that returns a
result; `init<Feature>()` with named constructor parameters; mocktail on concrete classes; Cubit tests
that collect `cubit.stream`; hand-written fake Cubits in widget tests.

Not mirrored: `_emitSignal` (D7), pagination, patching lists by hand after writes (the live query does it), shell-route
nesting, hand-styled rows, `Form`/`GlobalKey` validation, entity pickers, popup menus and swipes,
`…Page` classes, string messages in states.

## Base (`lib/core/`)

- **Dependencies:** `drift ^2.35.1`, `drift_flutter ^0.3.1`, `sqlite3 ^3.5.2` (for the web-safe
  `SqliteException` in `package:sqlite3/common.dart`), `equatable`; dev `drift_dev ^2.35.1`,
  `build_runner ^2.15.1`, `mocktail ^1.0.5`.
- **`build.yaml`** restricts Drift's builder to `lib/core/database/**`; the generated `*.g.dart` is
  committed, like `lib/l10n/gen/`.
- **`lib/core/database/app_database.dart`** — `AppDatabase([QueryExecutor? executor])`, defaulting to
  `driftDatabase(name: 'oil')`; schema version 1; `PRAGMA foreign_keys = ON` before open.
  **`lib/core/database/tables/products_table.dart`** holds the table.
- **DI:** `initializeDependencies({AppDatabase? database})` registers `database ?? AppDatabase()` as a
  lazy singleton, then calls `initProducts()`. Tests that mount the router pass
  `AppDatabase(NativeDatabase.memory())`.
- **`guardStream<T>(Stream<T> Function() source)`** beside `guard()` in `guard.dart`: every event
  becomes `Right`, every error `Left(Failure.fromException(e))` without ending the stream, and a
  synchronous throw from `source` becomes a single `Left`.
- **Failures:** `Failure.fromException` gains a database branch (`SqliteException`,
  `DriftWrappedException`, `InvalidDataException` → `DatabaseFailure`). Errors from `drift_flutter`'s
  background isolate arrive as `DriftRemoteException`, whose only import (`package:drift/remote.dart`)
  is experimental and whose stable re-export pulls in `dart:isolate`; they stay `UnknownFailure`, whose
  message («حصلت مشكلة، حاول تاني») says the same. On a device that is every SQLite error, so
  `DatabaseFailure` covers only Drift's client-side errors (`InvalidDataException`,
  `DriftWrappedException`) and in-memory tests. A `localized(l10n)` extension
  in `enum_localization.dart` maps `DatabaseFailure` to `databaseError` and anything else to
  `genericError`. The existing `Failure` classes are left alone.

## Products data (`lib/features/products/`)

- **`model/sale_mode.dart`** — `enum SaleMode { whole, liter, both }`.
- **`model/product.dart`** — `Product` (`Equatable`): `id`, `name?`, `brand`, `grade`, `sizeMl`,
  `saleMode`, `cost`, `wholePrice?`, `literPrice?` (`Money`), `sealedQty`, `looseMl`, `minSealed`,
  `stoppedAt?`; getters `isStopped` and `isNegative` (`sealedQty < 0 || looseMl < 0`).
- **`model/product_draft.dart`** — `ProductDraft`, the validated values of a new product, as
  `add()` takes them.
- **`data/products_local_data_source.dart`** — `ProductsLocalDataSource({required this.db})`:
  `watchAll()` (sorted by brand, grade, size), `getAll()`, `add(ProductDraft)`, `stop(int id)` (sets
  `stopped_at` to now), `reactivate(int id)`. Throws; never catches.
- **`data/products_repository.dart`** — `ProductsRepository({required this.local})`: the same five
  methods, each one line of `guard()` or `guardStream()`.
- **`products_di.dart`** — `initProducts()`: data source and repository as lazy singletons,
  `ProductsCubit` and `NewProductCubit` as factories.

## Products tab (04)

`ProductsView` is the only Cubit-aware part. Created at its branch as
`BlocProvider(create: (_) => sl<ProductsCubit>()..watch(), child: const ProductsView())`.

- `AppScaffold(title: المنتجات, actions: [منتج جديد])`; the button pushes `AppRoutes.newProductPath`.
- An `AppSearchBar` ("ابحث بالاسم أو الماركة أو اللزوجة") pinned above the list.
- The builder switches on the state: `ProductsLoading` → a centred spinner; `ProductsError` →
  `CustomErrorView` with retry (`watch()` again); `ProductsLoaded` → the list, or `CustomEmptyView`
  ("لسه مفيش منتجات", with a new-product action) when there are no products at all, or a no-results
  `CustomEmptyView` when the search matches nothing.
- **`ProductTile(product, onLongPress)`** (`view/widgets/`) on `AppListTile`:
  - title: `name`, else the automatic name `«brand grade — N لتر»` (brand and grade in
    `AppFormat.isolate`);
  - badge (info): جركن + لتر · جركن بس · لتر بس;
  - subtitle: «Mobil · 5W-30 · 4 لتر»;
  - meta: the stock line at the start, the prices at the end.
- **Stock line:** sealed count with the unit noun — عبوة when the size is 1 L or less, جركن otherwise —
  with all six Arabic plural forms; then «· 2.5 لتر سايب» unless the mode is جركن بس and nothing is
  loose. A negative value reads «سالب 2 لتر», and the line turns red (`AppTone.danger`) with «· راجع
  العدّ». **Prices:** «جركن 950 · لتر 260», only the modes the product sells, with the same noun.
- **`StoppedProductsSection(stopped, onReactivate)`** — collapsed by default, its open flag kept in the
  widget. `DividedList(header:)` inside `AnimatedSize`; the header (title "منتجات موقوفة", a neutral count
  badge, `AppIcons.expand`/`collapse`, and «مخفية من البيع والنقص · تاريخها محفوظ») is one tappable
  target with `Semantics(expanded:)`. Rows: the name, «اتوقف 10 سبتمبر», a tonal «تفعيل». Hidden when
  the filtered stopped list is empty. «مقفولة افتراضيًا» from the frame is dropped as a designer note.
- **`showStopProductSheet(context, product)`** returns `bool?`: an `AppBottomSheet` (warning tone)
  "إيقاف المنتج؟", the product name, "هيتخفى من البيع والنقص، وتاريخه محفوظ.", footer «إيقاف» /
  «إلغاء». On `true` the View calls `stop(id)`.
- A `BlocListener` on `ProductsLoaded.write` shows «اتوقف المنتج», «اتفعّل المنتج» or the localized
  failure.

**`ProductsCubit({required this.repository})`** — `watch()` subscribes to `watchAll()` (swap, then
cancel the old subscription); `search(query)`; `stop(id)`; `reactivate(id)`; `close()` cancels.
States: `ProductsLoading`, `ProductsLoaded(active, stopped, query, write, writeFailure)`,
`ProductsError(failure)`. `write` is `ProductWrite { idle, inProgress, stopped, reactivated, failed }`;
a stream update keeps it, and `stop`/`reactivate` set `inProgress` before the result.

## New product (05)

A top-level route, `AppRoutes.newProductPath = '/new-product'`, covering the tab bar; created as
`BlocProvider(create: (_) => sl<NewProductCubit>()..start(), child: const NewProductView())`.

- `AppScaffold(title: منتج جديد)` with the back button; the State owns the `TextEditingController`s and
  calls the Cubit's setters.
- **Banner:** when brand, grade and size match a stopped product (folded with `SearchText`), a warning
  `CalloutPanel` "في منتج موقوف بنفس البيانات", «Mobil · 5W-30 · 4 لتر — تفعّله بدل ما تضيف منتج
  جديد؟», with «تفعيل المنتج» (reactivates and closes) and «لا، منتج جديد» (hides the banner for that
  identity). A match does not block saving.
- **Card 1:** اسم المنتج (optional; hint «تلقائي: Mobil 5W-30 — 4 لتر»); a row of الماركة
  (`AppAutocompleteField` over the existing brands), اللزوجة, الحجم (decimal, suffix لتر); طريقة البيع
  (`FieldLabel` + `CustomSegmentedControl<SaleMode>`: جركن بس · لتر بس · الاتنين, default الاتنين).
- **Card 2:** a 3-column grid — التكلفة, سعر الجركن, سعر اللتر / جراكن مقفولة, لتر سايب, حد النقص
  (default 3). جركن بس hides سعر اللتر and لتر سايب; لتر بس hides سعر الجركن.
- **Footer:** `FormFooter(حفظ المنتج)` in `AppScaffold.bottomBar`, rebuilt by a `BlocSelector<…, bool>` on
  `status == inProgress`. A `BlocListener` on `status` shows «اتحفظ المنتج» or «اتفعّل المنتج» and pops
  on `saved`/`reactivated`, and shows the localized failure and stays on `failed`.

**`NewProductCubit({required this.repository})`** — `start()` loads the products once (brands for
suggestions, stopped ones for the match); `fieldChanged(ProductField, String)` stores a field's text,
clears its error and recomputes the match; `saleModeChanged(SaleMode)`; `submit()` validates everything
into a `ProductDraft` and saves, and does nothing while a save is in progress; `reactivateMatch()`;
`dismissMatch()`. The state is one `NewProductState(input, saleMode, errors, brands, match, status,
failure)`, a form with a status in `flutter_bloc`'s style, where `status` is
`NewProductStatus { editing, inProgress, saved, reactivated, failed }`. A failure keeps the input.

**Validation** (`FieldError` per `ProductField`): brand, grade and size required; size > 0; cost and
the prices the mode sells required, whole pounds; sealed count required, a whole number ≥ 0; loose
litres optional, ≥ 0; threshold a whole number ≥ 0. A bad number is `invalidNumber`.

## Kit, strings and formatting

- **`AppListTile(onLongPress:)`** — an `InkWell` long-press, treated like `onTap` for the semantics
  wrapper; catalogue line, gallery entry and test.
- **`AppFormat.dayMonth(DateTime, languageCode)`** («10 سبتمبر»). Litres use the existing
  `AppFormat.decimal(ml / 1000)` («2.5», «4»).
- **Strings** (Arabic template with descriptions, then English): the screen copy above, the sale-mode
  labels, the stock-line plurals (`jerrycans`, `bottles` with `=0`, `one`, `two`, `few`, `many`,
  `other`), the sheet, the banner, the snackbars and `databaseError` («حصلت مشكلة، جرّب تاني»).

## Rules and docs

| File | Change |
|---|---|
| `CLAUDE.md` | Current state: the database and Products are built; models carry no JSON until a remote source exists |
| `architecture.md` | `guardStream()` exists; `initializeDependencies({AppDatabase? database})` as the test seam |
| `state-management-patterns.md` | The status field for write outcomes (D7) replaces the signal-state listener sample; the review checklist gains "a write emits `inProgress` first"; the stream sample uses `watchAll()` and a named constructor |
| `widgets.md` | `AppListTile`'s `onLongPress` |
| `docs/review/2026-10-03-row-7-widget-audit.md` | `StoppedProductsSection` and the stock line marked built |

## Testing

Test paths mirror `lib/`.

| Test | Asserts |
|---|---|
| `test/core/utils/guard_test.dart` (new) | `guardStream`: events → `Right`, an error → `Left` without closing, a sync throw → one `Left`; the database branch → `DatabaseFailure` |
| `test/core/database/app_database_test.dart` | foreign keys on; the `sale_mode` check rejects an unknown mode |
| `test/features/products/data/products_local_data_source_test.dart` | against `AppDatabase(NativeDatabase.memory())`: add and read back (mapping, nullable prices, ml), sort order, `watchAll` emits after a write, stop sets `stopped_at`, reactivate clears it |
| `test/features/products/data/products_repository_test.dart` | mocked data source: `Right` and `Left` for each method, `watchAll` through `guardStream` |
| `test/features/products/view_model/products_cubit_test.dart` | mocked repository with a test-owned stream: Loading → Loaded, Error, search, active/stopped split, `close()` cancels; stop/reactivate pass through `inProgress`; two identical failures each reach the listener |
| `test/features/products/view_model/new_product_cubit_test.dart` | field errors, mode-dependent requirements, the stopped match, save → `inProgress` then `saved`, failure → `failed` with the draft intact, a second failure fires again, reactivate |
| `test/features/products/view/products_view_test.dart`, `new_product_view_test.dart` | fake Cubits; ar and en; 320 wide and 1.3× text without overflow; long-press opens the sheet and confirm calls `stop` once; the banner's buttons; hidden fields per mode |
| `test/features/products/view/widgets/*_test.dart` | the stock line and plurals, the unit noun, the negative line, the collapsed section |
| `test/core/widgets/app_list_tile_test.dart` (extended) | long-press fires and is exposed to semantics |
| `test/app/routes/app_router_test.dart` (updated) | passes an in-memory database; `/new-product` covers the bar |

Before the PR: `flutter analyze`, `flutter test`, `flutter build apk --debug`, and a run on an Android
phone adding, searching, stopping and reactivating a product in both languages.

## Risks

- **First build needs network:** the `sqlite3` hook downloads its binary. CI will need it too.
- **iOS and web are untested.** The database is native-only in this phase; `flutter build web` must still
  compile, and the Products tab is not expected to work on the web.
- **`dartz` is unmaintained** (last release December 2021). It works and the codebase uses it
  throughout; `fpdart` is the maintained successor if it ever breaks.
- **The stop flow is invented** (D6) and the unit-noun rule (≤ 1 L → عبوة) is inferred from two frames;
  both go to the design owner.
