# Home — Design

**Date:** 2026-10-09
**Status:** Approved 2026-10-09 (every open question settled with its recommended answer, as the user authorized)
**Issue:** #18 · branch `18-home-today-debts-customers-and-low-stock-01` · PR → `main`
**Source design:** row 7 PDF ("الصف 7 · الأبسط + الآجل + سعر الصنف"), frame 01 (PDF p1; Figma `2067:3` carries older
mock data); the notes `2067:752` («زرار البيع اتنقل لتاب المبيعات الجديد») and 12 (profit is off home)
**Builds on:** `2026-10-09-debts-and-collections-design.md` (D1, `watchDebtors`), `2026-10-08-sales-and-expenses-design.md`
(D9), `2026-10-04-data-layer-and-products-design.md`, the kit spec's D6 and feature table, and
`docs/review/2026-10-03-row-7-widget-audit.md`

## Intent

Give the shop one glance at the day: who owes and how much, how many customers bought this month, and which products
are about to run out. Every number already has a stream; home composes three of them and owns no data.

**Success:**

- The home tab shows the shop's name and today's date on the blue hero, the debts and customers tiles, and «قرب يخلص»
  with every low product, negative ones first.
- A sale, a collection, a new product or a stop updates home live, with no pull and no pop result.
- «عرض الكل» switches to the Products tab. A phone that resumes on a new day shows the new date; on a new month the
  customers count restarts.
- `flutter analyze` and `flutter test` are clean, CI is green, a local `flutter build apk --debug` succeeds, and home
  works on an Android phone in both languages.

## Scope

**In:** `HomeCubit`, `HomeState`, `HomeView`, `HomeHeader`, `LowStockCard` and `home_di.dart`; the home branch's
`BlocProvider`; `Product.isRunningLow`; `watchMonthCustomers` on the sales data source and repository; strings in both
languages; rule and doc updates; tests.

**Out:** the backup pill and backup (a later phase); settings; Excel; profit (12 moved it off home); a low-stock
screen; taps on the stat tiles or the low-stock rows; a «مقفول/مقفولة» stock-line variant; a schema change. #27 adds
today's net under the tiles (`2026-10-17-profits-design.md` D7). #34 adds two quick actions, today's كاش/آجل split,
the top three debtors and this-month-vs-last, folded into the existing card and one list
(`2026-10-18-home-extras-design.md`).

## Decisions

### D1 — Home composes; it has no data layer (Q9)

`HomeCubit` subscribes to `ProductsRepository.watchAll()`, `DebtsRepository.watchDebtors()` and
`SalesRepository.watchMonthCustomers(today)`. There is no `features/home/data/` and no `features/home/model/`. Imports
run one way: home → debts, sales, products (models, repositories and `ProductText`); nothing imports home.

### D2 — «العملاء · الشهر ده» counts this month's buyers (Q1)

The distinct `sales.customer_id` with at least one sale, cash or آجل, from the first of the current calendar month
(local time) to the first of the next. No schema change: `customers` has no `created_at`. Flagged to the design owner:
the row 6 notes promised a profit card here, and 12 moved profit off home. #27 adds today's net under the tiles
(`2026-10-17-profits-design.md` D7).

### D3 — Who is «قرب يخلص» (Q4)

A product is running low when it is active and either negative or at or below its threshold:

```dart
bool get isRunningLow =>
    !isStopped && (isNegative || (minSealed > 0 && sealedQty <= minSealed));
```

- **A threshold of 0 means no alert.** `minSealed` defaults to 3 on 05 and is optional; clearing it saves 0, which reads
  as "do not warn me". A negative product still shows.
- **Stopped products never show**: 04's own hint says they are «مخفية من البيع والنقص».
- **Sealed only**, as the footer says («النقص بالجراكن المقفولة»); loose litres count only when they go negative.
- **Order:** a partition, not a comparator, because Dart's `List.sort` is not stable: the negative ones, then the rest,
  each in `watchAll()`'s own order (`brand`, `grade`, `size_ml` ascending). 01's Valvoline before Mobil 1 is mock
  order; home follows the stream, so Mobil 1 comes first. Flagged to the design owner.

```dart
List<Product> _runningLow(List<Product> products) => [
  for (final product in products)
    if (product.isRunningLow && product.isNegative) product,
  for (final product in products)
    if (product.isRunningLow && !product.isNegative) product,
];
```

The getter sits on `Product` beside `isNegative` and `isStopped`, in products' `model/`, which home may import.

### D4 — The card lists everything, or hides (Q5, Q6, Q7)

Every low product shows; there is no cap and the «3» pill counts the rows. With none, the card is gone, header and
footer included. Each row reuses `ProductText.sizedTitle` and `ProductText.stockLine` as they are: 01's «0 جركن مقفول
· سالب 2 لتر سايب» becomes «0 جركن · سالب 2 لتر · راجع العدّ», and «2 عبوة مقفولة» becomes «عبوتين» (the audit's
plural). Flagged to the design owner.

### D5 — «عرض الكل» goes to the Products tab (Q5)

`context.go(AppRoutes.productsPath)`. `HomeView` sits inside a branch and has no `navigationShell`; go_router's
`StatefulShellRoute` switches to the branch that owns the location, and the bar follows `currentIndex`. It is the rule's
"`context.go` for tab roots" (and `RouteErrorView`'s call), and it names no branch index, which
`StatefulNavigationShell.of(context).goBranch(2)` would. The products branch holds only its root route, so nothing
on it is lost; its search and scroll stay.

### D6 — The hero (Q2, Q3)

- The shop name is `appTitle` («محل الجنزوري للزيوت»), as on the invoice; the date is today through `AppFormat.date`
  («الجمعة 25 سبتمبر 2026»), in white (kit spec D6: `blue050` on `blue600` is 3.62:1).
- **No backup pill** until backup exists. `BackupStatusChip` arrives with it.
- **Full bleed.** The PDF draws the hero edge to edge under the status bar; Figma row 6 draws an inset card. The PDF
  wins.
- **The status bar.** Home is the one tab without `AppScaffold` (widgets.md). No `AppBar` means no
  `AnnotatedRegion`, so `HomeHeader` adds its own with what the M3 `AppBar` would give a blue bar: light icons, a
  transparent bar, no navigation-bar fields. The fill stays full bleed; a `SafeArea(bottom: false)` inside it insets
  the text, never a literal.

### D7 — Today and the month

`HomeCubit` takes an injectable clock, `this.now = DateTime.now`, as `SalesCubit` does. `today` (date only) sits on
every state, so the hero renders while loading and on error. `HomeView` mirrors `SalesView`: an
`AppLifecycleListener(onResume: () => context.read<HomeCubit>().refreshDay())`, disposed with the State.
`refreshDay()` emits nothing on the same day; on a new day it re-emits the current state with the new `today`.

- **Loading or Loaded, and the month is not the one the customers stream watches** (also on the same day, after an
  error moved `today`): it first swaps the month subscription (subscribes to the new month, then cancels the old one)
  and keeps the held count. In Loaded the last count stays on screen until the new stream delivers, so a resume never
  flashes a spinner.
- **Error:** it moves `today` only and subscribes to nothing; retry's `watch()` subscribes all three for `_today()`.

Since #34 `HomeCubit` also watches today's sales and expenses and a two-month sales/expenses pair (seven streams in
all): `refreshDay` carries every derived field across midnight, and a new month swaps the two month streams in the same
branch as the customers stream (`2026-10-18-home-extras-design.md` D4/D6).

### D8 — The tiles

Neither tile is tappable (Q8). The debts tile is 06's summary: total = Σ `remaining` over `watchDebtors()`, count =
its length. With no debtor it reads «0 ج.م» and «مفيش ديون» without the danger tone: nothing is owed.

### D9 — Frame choices settled here

- **Counts** are ICU plurals with all six Arabic categories («على عميلين», «على 6 عملاء»). «الحد {n}» is a threshold
  label, not a count, so it takes a plain `int` placeholder.
- **Undrawn states:** a spinner, and `CustomErrorView` with retry (re-subscribes all three), both under the hero.
- **Money size:** `MetricTile(large: true)` draws `MoneyText` `md`, which the code pins at `bold22`/`semi11` (the kit
  spec's prose says `medium12`; the code and `money_text_test.dart` win).
- **Tile gap** `AppSpacing.s10` as `2067:26` draws it; card gaps stay `s12` (kit D7).

## Base (`lib/core/`)

None beyond the `initHome()` call in `core/di/dependency_injection.dart`.

### Kit changes

None. The red stock line goes through `AppListTile.meta`, as `ProductTile` colours its own, because `subtitle` is a
`String` drawn grey.

## Data outside home

- **`lib/features/products/model/product.dart`** — `bool get isRunningLow` (D3).
- **`lib/features/sales/data/sales_local_data_source.dart`** — beside `watchDay`, with `_inMonth` beside `_onDay`:

  ```dart
  Stream<int> watchMonthCustomers(DateTime month) {
    final sales = db.sales;
    final customers = sales.customerId.count(distinct: true);
    final query = db.selectOnly(sales)
      ..addColumns([customers])
      ..where(_inMonth(sales.createdAt, month));
    return query.map((row) => row.read(customers) ?? 0).watchSingle();
  }

  Expression<bool> _inMonth(Expression<DateTime> column, DateTime month) {
    final start = DateTime(month.year, month.month);
    final end = DateTime(month.year, month.month + 1);
    return column.isBiggerOrEqualValue(start) & column.isSmallerThanValue(end);
  }
  ```

  One aggregate row, so `watchSingle()`. It names only `sales`, so Drift re-runs it after any sale (a new customer is
  inserted in the same transaction); a collection does not touch it. `DateTime(y, 13)` normalises to January.
- **`lib/features/sales/data/sales_repository.dart`** — `Stream<Either<Failure, int>> watchMonthCustomers(DateTime
  month) => guardStream(() => local.watchMonthCustomers(month));`
- **Reused unchanged:** `ProductsRepository.watchAll()` (all products, stopped included) and
  `DebtsRepository.watchDebtors()`, which already re-runs after a sale, a collection or a new customer.

## Home (01)

Files: `lib/features/home/home_di.dart`, `view/home_view.dart` (rewritten), `view/widgets/home_header.dart`,
`view/widgets/low_stock_card.dart`, `view_model/home_cubit.dart`, `view_model/home_state.dart`.

**`HomeState`** — sealed, `Equatable`, `today` on the base as `SalesState` carries it:
`HomeLoading(today)`, `HomeLoaded(today, debt, debtors, customers, lowStock)` (`Money`, `int`, `int`,
`List<Product>`), `HomeError(today, failure)`.

**`HomeCubit({required this.productsRepository, required this.debtsRepository, required this.salesRepository, this.now
= DateTime.now})`**, first state `HomeLoading(today: <date of now()>)`:

- `watch()` clears the three held values, emits `HomeLoading` for `_today()` unless equal, swaps the products and
  debtors subscriptions and calls `_watchCustomers(today)`; each swap is synchronous and cancels the old one afterwards
  (state-management-patterns.md).
- Each listener returns when closed and folds: `Left` → `_fail` (clears the three values, emits `HomeError` with
  `state.today`); `Right` → stores `_runningLow(products)`, the debtors, or the count, then `_emitLoaded()`, which
  returns until all three have delivered and then emits `HomeLoaded` with `debt` = Σ `remaining` and `debtors` =
  the debtors' length.
- `refreshDay()` per D7; `close()` cancels all three.

**`HomeView`** — a `StatefulWidget` for the lifecycle listener (D7). It builds a plain `Scaffold`, the one tab without
`AppScaffold`: `Scaffold(body: Column(crossAxisAlignment: stretch, children: [header, Expanded(child: SafeArea(top:
false, child: body))]))`. The hero consumes the top inset; `SafeArea` keeps `AppScaffold`'s other sides. Both builders
read one cubit, as `SalesView`'s do:

```dart
BlocSelector<HomeCubit, HomeState, DateTime>(
  selector: (state) => state.today,
  builder: (context, today) => HomeHeader(today: today),
)
```

```dart
BlocBuilder<HomeCubit, HomeState>(
  buildWhen: (previous, current) =>
      previous is! HomeLoaded ||
      current is! HomeLoaded ||
      previous.debt != current.debt ||
      previous.debtors != current.debtors ||
      previous.customers != current.customers ||
      previous.lowStock != current.lowStock,
  builder: (context, state) => switch (state) {
    HomeLoading() => const Center(child: CircularProgressIndicator()),
    HomeError(:final failure) => ScrollableCenter(
      child: CustomErrorView(
        message: failure.localized(l10n),
        onRetry: cubit.watch,
      ),
    ),
    HomeLoaded() => _HomeBody(state: state),
  },
)
```

so a `refreshDay()` that moves only `today` rebuilds the hero and not the loaded body. `_HomeBody` (private) is a
`SingleChildScrollView` padded `fromSTEB(s16, s12, s16, s16)` holding a `Column(crossAxisAlignment: stretch, spacing:
AppSpacing.s12)` of:

1. **The tiles:** an `IntrinsicHeight` around a `Row(crossAxisAlignment: CrossAxisAlignment.stretch, spacing:
   AppSpacing.s10)` of two `Expanded` tiles, debts first (the start):
   - `MetricTile(large: true, icon: AppIcons.debts, label: homeDebts, money: debt, caption: homeDebtors(debtors),
     tone: debtors == 0 ? null : AppTone.danger)`;
   - `MetricTile(large: true, icon: AppIcons.customers, label: homeCustomers, value: '$customers', caption:
     homeThisMonth)`.

   `bordered` is `MetricTile`'s default style; `inlineMoney` stays false, so the amount is `MoneyText`'s split form
   (amount and a half-size «ج.م»), as 01 draws. The row is `IntrinsicHeight` + `stretch` from the start, because
   `MetricTile` sits at its content's height and two things make the tiles differ: a caption that wraps, and the
   value's `FittedBox(scaleDown)`, which shrinks a long amount's height with its width. It is the repo's first
   `IntrinsicHeight`; two tiles make its cost nothing. At 320 × 1.3× the label «الديون المستحقة» (about 112 dp)
   ellipsizes in about 93 dp, as `MetricTile`'s single-line label does (Risks).
2. **`LowStockCard(products: lowStock, onViewAll: () => context.go(AppRoutes.productsPath))`**, only when `lowStock`
   is not empty (D4).

**`HomeHeader(today)`** (`view/widgets/`):

- `AnnotatedRegion<SystemUiOverlayStyle>(value: const SystemUiOverlayStyle(statusBarColor: Colors.transparent,
  statusBarIconBrightness: Brightness.light, statusBarBrightness: Brightness.dark))`: the M3 `AppBar`'s own transparent
  bar, not a palette colour.
- `ColoredBox(color: scheme.primary)` around `SafeArea(bottom: false)`, padded `fromSTEB(s16, s16, s16, s20)`.
- A start-aligned `Column(spacing: AppSpacing.s2)`: `appTitle` in `TS.bold20` `onPrimary` inside `Semantics(header:
  true)` with the `namesRoute` `AppBar` gives its title per platform, over `AppFormat.date(today, context.locale)` in
  `TS.regular12` `onPrimary` (`2070:58`/`2070:59`: 30 and 18 high).

**`LowStockCard(products, onViewAll)`** (`view/widgets/`) — one `DividedList`:

- `header: SectionHeader(title: lowStockHeader, badge: CustomBadge(text: '${products.length}', tone: AppTone.danger),
  trailing: CustomElevatedButton(variant: ButtonVariant.text, size: ButtonSize.compact, onPressed: onViewAll, child:
  Text(viewAll)))`. The pill counts as `StoppedProductsSection`'s does.
- One `AppListTile` per product: `title: product.sizedTitle(l10n)`; `meta: Text(product.stockLine(l10n), style:
  TS.regular12)` coloured `AppTone.danger.colors.color` when `isNegative`, else `onSurfaceVariant`; `trailing:`
  `CustomBadge(text: lowStockNegative, tone: AppTone.danger, solid: true)` when negative, else `CustomBadge(text:
  lowStockMin(product.minSealed), tone: AppTone.danger)`. No `onTap`: no chevron, no button semantics.
- Last, `lowStockFooter` in `TS.regular11` `onSurfaceVariant` (`2067:72` is 16 high, the captions' size; the stock
  lines are 18), padded `symmetric(vertical: AppSpacing.s10)`; as the last child it gets `DividedList`'s rule above
  it, as the frame draws.

**DI and routing** — `initHome()` registers `HomeCubit(productsRepository: sl(), debtsRepository: sl(),
salesRepository: sl())` as a factory, called from `initializeDependencies()` after `initDebts()`. The home branch
becomes `_branch('home', AppRoutes.homePath, BlocProvider(create: (_) => sl<HomeCubit>()..watch(), child: const
HomeView()))`.

## Strings

New keys, Arabic template with descriptions and English (9).

| Key | Arabic | English |
|---|---|---|
| `homeDebts` | الديون المستحقة | Debts due |
| `homeDebtors` | {count, plural, =0{مفيش ديون} =1{على عميل واحد} =2{على عميلين} few{على {count} عملاء} many{على {count} عميل} other{على {count} عميل}} | {count, plural, =0{No debts} =1{1 customer owes} other{{count} customers owe}} |
| `homeCustomers` | العملاء | Customers |
| `homeThisMonth` | الشهر ده | This month |
| `lowStockHeader` | قرب يخلص | Running low |
| `viewAll` | عرض الكل | View all |
| `lowStockNegative` | بالسالب | Negative |
| `lowStockMin` | الحد {threshold} | Min {threshold} |
| `lowStockFooter` | النقص بالجراكن المقفولة · «بالسالب» = راجع العدّ | Counted in sealed containers · “Negative” = recount |

`homeDebtors`'s `=0` repeats `debtsEmpty`'s «مفيش ديون» inside the plural, since a branch cannot call another key.
`lowStockMin`'s `threshold` is an `int`.

**Reused:** `appTitle` (its `@description`, "shown in the OS task switcher", becomes "The shop's name: the task
switcher, the home header, the error page and the printed invoice"), `retry`, `genericError` and `databaseError` (through
`Failure.localized`), `currencySymbol` and `moneySemantics` (through `MoneyText`), `productAutoName` (through
`sizedTitle`), and the `stock*` keys (through `stockLine`). `emptyTitle` stays: the gallery still calls it.

## Rules and docs

| File | Change |
|---|---|
| `CLAUDE.md` | Current state: home (01) built from three existing streams, with no tables of its own; only settings is a placeholder; the Built list gains `lib/features/home/`; "home and settings have no data yet" becomes settings only; next: settings, Excel, backup |
| `architecture.md` | Imports across features: home → debts, sales, products (models, repositories, text helpers), and nothing imports home; a ViewModel may take several features' repositories (`HomeCubit`, as `NewSaleCubit` takes two) |
| `state-management-patterns.md` | Stream-subscribing Cubits: `HomeCubit` waits for three streams as `SalesCubit` waits for two; its `refreshDay()` swaps only the month stream (new first, then cancel the old; not in Error) and keeps the last count until the new one lands |
| `routing-and-navigation.md` | Navigation calls: a screen inside a branch switches tabs with `context.go(<tab>Path)` (home's «عرض الكل»); `goBranch` stays in `MainNavScaffold` |
| `widgets.md` | `AppScaffold`'s entry: home builds a plain `Scaffold`, and `HomeHeader` sets the status bar through `AnnotatedRegion` |
| `docs/review/2026-10-03-row-7-widget-audit.md` | The stock-line row: home reuses `stockLine` as is (D4); the `AppScaffold` home exception is built |
| `docs/superpowers/specs/2026-09-26-design-system-and-app-patterns-design.md` | Feature table: `HomeHeader` built; `BackupStatusChip` waits for backup. P1: `relativeDay` was built by #16, and the home header shows the full date. `MoneyText`'s split-form prose follows the code: `md` `bold22`/`semi11`, `lg` `bold24`/`semi12`, `xl` `bold28`/`semi14`, `xxl` `bold30`/`semi15` |

## Testing

Test paths mirror `lib/`. `MockProductsRepository`, `MockSalesRepository` and `MockDebtsRepository` already sit in
`test/support/`; `sampleToday` (2026-09-25, a Friday) is the frame's date. No new support file; one edit:
`sampleProduct` in `test/support/products.dart` gains `int minSealed = 3` (today a literal), so tests can set 0 and 5.
`sampleDraft` keeps its literal 3. `MetricTile`'s amount is two `Text`s, so a test finds it by
`find.bySemanticsLabel('14,490 جنيه')` (or `find.text('14,490')`), never `find.text('14,490 ج.م')`.

| Test | Asserts |
|---|---|
| `test/features/products/model/product_test.dart` (new) | `isRunningLow`: negative sealed; negative loose with sealed above the threshold; sealed equal to it; below; above (not low); threshold 0 with 0 sealed (not low); threshold 0 and negative (low); stopped at its threshold or negative (not low) |
| `test/features/sales/data/sales_local_data_source_test.dart` (extended) | `watchMonthCustomers`, with the file's `addSaleAt(createdAt, …)` for fixed times: 0 with no sales; one customer's two sales count once; a cash and a آجل customer count two; 23:59:59 on the previous month's last day and 00:00:00 on the next month's first are out, 00:00:00 on this month's first is in; December's window ends on 1 January; watching `DateTime.now()`'s month, the count goes 0 → 1 after `add` and stays 1 after a second `add` for the same customer |
| `test/features/sales/data/sales_repository_test.dart` (extended) | `watchMonthCustomers`: `Right`, and `Left` through `guardStream` |
| `test/features/home/view_model/home_cubit_test.dart` | Loading until all three deliver (two of three stay Loading); Loaded's `debt`, `debtors`, `customers`; `lowStock` drops a healthy and a stopped product, puts a negative one first and keeps the rest in the stream's order (fed Valvoline before Mobil, they stay so); `watchMonthCustomers` gets the clock's day; a `Left` on any stream → Error, and a `Right` on each of the other two leaves it Error; `watch()` gives Loading, cancels the old subscriptions, and three fresh deliveries give Loaded; a later emission updates Loaded; `refreshDay()`: same day emits nothing; a new day in the month moves `today` without a new month call; Loaded on 30 Sep → 1 Oct calls it for October, the September stream has no listener, the old count stays until October delivers, and a later September emission no longer changes `customers`; Loading with products and debtors delivered on 30 Sep → 1 Oct gives `HomeLoading(1 Oct)` and October's count gives Loaded on 1 Oct; Error on 30 Sep → 1 Oct moves `today`, stays Error and does not call `watchMonthCustomers` for October (`verifyNever` with the October date), and retry calls it for October; `close()` cancels all three |
| `test/features/home/view/widgets/home_header_test.dart` | «محل الجنزوري للزيوت» as a header and «الجمعة 25 سبتمبر 2026» (and the English date), both `onPrimary`, on `primary`; the `AnnotatedRegion`'s light icons on a transparent bar; the top padding follows `MediaQuery`'s top inset; ar and en, `expectMeetsGuidelines` |
| `test/features/home/view/widgets/low_stock_card_test.dart` | The «3» pill counts the rows; the negative row's «بالسالب» is solid and its stock line red; «الحد 3» and «الحد 5» are tinted and their stock lines `onSurfaceVariant`; the footer is the last child, after a divider, in `regular11`; «عرض الكل» calls `onViewAll`; no row has a chevron or button semantics; ar and en, `expectMeetsGuidelines` |
| `test/features/home/view/home_view_test.dart` | Fake Cubit; the hero while loading, on error and loaded; a `today`-only emit moves the hero's date and keeps the tiles; the spinner; the localized error and retry → `watch`; the tiles (`bySemanticsLabel('14,490 جنيه')`, «على 6 عملاء», «143», «الشهر ده»); no debtor → `bySemanticsLabel('0 جنيه')` and «مفيش ديون», neither in the danger colour; the card shows when `lowStock` is not empty and «قرب يخلص» is gone when it is; «عرض الكل» goes to `productsPath` (a stub `GoRouter` through `testRouterApp`, as `debts_view_test.dart` does); resume → `refreshDay`; ar and en at 320 × 640 and 1.3× text with a debt of 123,450: no overflow, both tiles the same height, `expectMeetsGuidelines` |
| `test/features/home/home_di_test.dart` | `HomeCubit` is a factory |
| `test/app/routes/app_router_test.dart` (updated) | The home tab reads the database: empty, «مفيش ديون», 0 customers and no card; a product inserted at its threshold shows in the card; «عرض الكل» shows `ProductsView`, the bar selects «المنتجات», and `HomeView` stays alive offstage; a آجل sale through `SalesLocalDataSource.add` updates both tiles live |

Before the PR: `flutter analyze`, `flutter test`, `flutter build apk --debug`, a whole-branch review with its report in
`docs/review/`, and a run on an Android phone in both languages: a cold start on home (status-bar icons light over
blue), a sale that drops a product to its threshold, a negative sale, a collection that clears a customer, «عرض الكل»,
and a resume after the date changes.

## Review focus

The five inputs most likely to bite a user:

1. **A product exactly at its threshold, and a threshold of 0:** 3 left with «حد النقص» 3 shows «الحد 3»; a product with
   no threshold and 0 sealed stays silent until it goes negative (D3).
2. **A negative product:** first in the card whatever its name, red stock line ending «راجع العدّ», solid «بالسالب»; a
   product negative only in loose litres counts; stopping it removes it from home at once.
3. **A phone left on across midnight and the month's end:** resume moves the date; on the 1st the customers count
   restarts from that month's sales, with no spinner flash; a sale at 23:59:59 counts in the month it was made.
4. **Writes made on another tab or screen:** home's branch stays alive in the `IndexedStack`, so a sale on 03, a
   collection on 07b or a stop on 04 shows on home when the user comes back; a customer who pays off drops out of both
   debt figures, and the last debtor turns the tile to «مفيش ديون».
5. **English and large text at 320 wide:** the hero name wraps, a 6-digit amount scales down in its `FittedBox` while
   both tiles keep one height, «الديون المستحقة» ellipsizes, «عرض الكل» moves under the title in `SectionHeader`'s
   `Wrap`, and Latin names stay isolated in `sizedTitle`.

## Risks

- **Two listeners on the ledger:** with 06 and home both mounted, every write folds every customer's ledger twice. One
  shop's volume is small; the debts spec already keeps an index free to add.
- **A screen kept on all night** never resumes, so the date stays stale until the next resume, as 02's day does.
- **Status bar on Android 14 and below:** the engine's default is a translucent scrim; the transparent colour
  `HomeHeader` asks for is what every `AppBar` already asks for. Check it on the phone run.
- **`minSealed` 0 is silent by design** (D3); a shop that clears every threshold sees only negative stock.
- **The debts label at 320 × 1.3×:** `MetricTile`'s label is one line, so «الديون المستحقة» ends in an ellipsis
  there (at 1× it fits at 320). Accepted; the kit keeps one-line labels.
- **Flagged to the design owner:** D2's definition of the customers count, D3's row order (Mobil 1 before Valvoline,
  unlike 01's mock), D4's stock-line wording, D6's missing backup pill and full-bleed hero, and D8's zero-debt tile.
