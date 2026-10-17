# Profits — Design

**Date:** 2026-10-17
**Status:** Approved 2026-10-17 (every open question settled with its recommended answer, as the user authorized)
**Issue:** #27 · "Profits: today, this week and this month (01)" · branch `27-profits-today-this-week-and-this-month-01` ·
PR → `main`
**Source design:** none drawn for the screen. Its words come from 12, the profit file («الأرباح», «ملخص يومي»). Home is
01, and the row 6 notes promised a profit card there (home spec D2).
**Builds on:** `2026-10-09-excel-export-design.md` (D4, D5), `2026-10-09-home-design.md` (D1, D7, D8),
`2026-10-08-sales-and-expenses-design.md` (`DayNavigator`, `_onDay`), `2026-10-09-debts-and-collections-design.md` (D3,
the `_ledger()` pattern)

## Intent

The owner sees the shop's profit for a day, a week or a month without exporting a file. Until now only the Excel
«الأرباح» file showed profit, and only for the current month. A new screen, «الأرباح», steps through periods. Home shows
today's net profit and taps through to that screen. The screen, home and the file all use one computation, so the same
month shows the same number in all three.

**Success:**

- Home shows «صافي ربح النهارده» under its two tiles. Tapping it pushes «الأرباح», open on today.
- «الأرباح» switches between يوم, أسبوع and شهر and steps back and forth. On the 1st, one step back reaches the month that
  just closed. It cannot step past the current period.
- For each period the screen shows the sales, their cost, the sales profit, the expenses and the net as the hero. A week or
  a month also lists its days. A sale or an expense updates home and the screen live.
- A database test proves that a month's net on the screen equals the «الإجمالي» row of the same month's «ملخص يومي» sheet.
- `flutter analyze` and `flutter test` are clean, CI is green, a local `flutter build apk --debug` succeeds, and both
  surfaces work on an Android phone in both languages.

## Scope

**In:**
- `lib/features/profits/`: `ProfitPeriod`, `ProfitsCubit`, `ProfitsState`, `ProfitsView`, its text helper and DI.
- The move of the range reads and the profit fold from export to sales (D1).
- Export recomposed over `SalesRepository`.
- Home's profit row.
- `PeriodNavigator` promoted to the kit, with `DayNavigator` becoming a wrapper.
- The `/profits` route, `AppFormat.monthYear`, strings in both languages, rule and doc updates, tests.

**Out:** charts, comparisons, custom date ranges, a period picker for the Excel export (export D5 stays deferred), profit
per product, a tap on a per-day row, a lower bound on stepping back, a sixth tab, a schema change.

## Decisions

### D1 — One profit computation, owned by sales

The reads that cost a period's sales and list its expenses move from export to sales, with their models. Sales owns
those tables. Export, profits and home then compose the reads, as home composes them today.

- **Models move to `lib/features/sales/model/`.**
  - `ExportSale` becomes `CostedSale` in `costed_sale.dart`. Its fields and getters (`remaining`, `collected`,
    `profit`) do not change.
  - `DayProfit` moves as is.
  - `ProfitsExport`'s fold (`days`, `salesProfit`, `expenseTotal`, `net`) moves verbatim into a new
    `Profit(sales, expenses)` in `profit.dart`. `Profit` also gains `salesTotal` (Σ `total`) and `cost` (Σ `cost`) for
    the screen. Export D4 keeps the arithmetic on the model.
- **The reads move to `SalesLocalDataSource`** as range reads (D2). Its private `_paid()` and `_inMonth` replace
  export's copies of them (export spec, "private copies").
- **Export loses its data layer.** `export_local_data_source.dart` and `export_repository.dart` are deleted.
  `ExportCubit` takes `SalesRepository` in place of `ExportRepository`, as `HomeCubit` does.
  `ProfitsExport(month, profit)` keeps `month` for the file name. The sheet builders read `profits.profit.*`.
- **Imports:** profits → sales (the repository and the models). Home's edge to sales already exists. Export → sales
  narrows from a data layer to the repository and models. Nothing imports profits but the router and DI. Nothing new
  imports export.

The brief offered another option: profits imports export's repository. The code rules it out, because home needs the same
stream (D7). Home → export would break architecture.md's "nothing imports home or export". It would also make a file
feature the source of home's data. Moving the reads is a larger diff, mostly moved files and renamed test helpers. In
return, nothing imports export. Merge risk with #26: it may edit `ExportCubit._load`'s stock arm, next to the sales and
profits arms this changes, and `SalesLocalDataSource._takeStock`, far from the new reads. Flagged.

### D2 — Live reads: one join feeds both the file and the screen

Export's `getSales` runs two queries in a transaction, so it cannot be watched. Home's branch stays alive in the
`IndexedStack`, and its other tiles follow every sale (home Review focus 4). A one-shot profit on home would be stale after
any sale. So the read becomes one join, folded in Dart and consumed by both `.get()` and `.watch()`. This is the
`_ledger()` pattern (debts D3, architecture.md).

```dart
(JoinedSelectStatement, Expression<int>) _periodSales(DateTime start, DateTime end) {
  final sales = db.sales;
  final lines = db.saleLines;
  final paid = _paid();
  final query = db.select(sales).join([
      innerJoin(db.customers, db.customers.id.equalsExp(sales.customerId)),
      leftOuterJoin(lines, lines.saleId.equalsExp(sales.id)),
    ])
    ..addColumns([paid])
    ..where(_between(sales.createdAt, start, end))
    ..orderBy([
      OrderingTerm.desc(sales.createdAt),
      OrderingTerm.desc(sales.id),
      OrderingTerm.asc(lines.id),
    ]);
  return (query, paid);
}
```

- The builder returns `paid` with the query, because `TypedResult.read` finds an added column by the instance the query
  added.
- `_costed(rows, paid)` folds one row per line into one `CostedSale` per sale, in first-seen order (newest first). Each
  line costs `LineUnit.values.byName(unit).times(Money(costSnapshot), qty)`. A sale with no line costs `Money.zero`,
  through the left join, as `costs[sale.id] ?? Money.zero` does today.
- One statement reads one snapshot, so the transaction goes.
- `_periodExpenses(start, end)` is export's `getExpenses` query, newest first, mapped to `Expense`. 02's
  `watchExpenses(day)` (oldest first) stays as it is.
- `_between(column, start, end)` is `column ≥ start & column < end`. `_onDay` and `_inMonth` become one-line callers of
  it.

| `SalesLocalDataSource` | `SalesRepository` |
|---|---|
| `getPeriodSales(start, end)`, `watchPeriodSales(start, end)` | `getPeriodSales` (`guard`), `watchPeriodSales` (`guardStream`) |
| `getPeriodExpenses(start, end)`, `watchPeriodExpenses(start, end)` | `watchPeriodExpenses` (`guardStream`) |
| | `getProfit(start, end)` → `Profit` from both one-shot reads (`guard`), as `ExportRepository.getProfits` built it |

**Freshness:** the screen and home subscribe, so a sale on 03, an expense on 02b or a backup restore updates them with no
pop result. A collection re-runs the sales stream, because the `paid` subquery reads `payment_allocations`. On home the
held `Money` profit is unchanged, so `Equatable` drops the emit. On the screen, `ProfitsLoaded` carries the
`CostedSale`s and their `paid`, so it rebuilds with the same figures. Pushed over the bar, the screen sees no writes of its own, so its stream
matters only for uniformity. Home is the surface that needs it.

### D3 — Periods: calendar day, Saturday-to-Friday week, calendar month

`lib/features/profits/model/profit_period.dart`, smallest first, the segments' order:

```dart
enum ProfitPeriod {
  day,
  week,
  month;

  DateTime startOf(DateTime value) => switch (this) {
    ProfitPeriod.day => DateTime(value.year, value.month, value.day),
    ProfitPeriod.week => DateTime(
      value.year,
      value.month,
      value.day - (value.weekday - DateTime.saturday) % 7,
    ),
    ProfitPeriod.month => DateTime(value.year, value.month),
  };

  DateTime shift(DateTime start, int steps) => switch (this) {
    ProfitPeriod.day => DateTime(start.year, start.month, start.day + steps),
    ProfitPeriod.week => DateTime(start.year, start.month, start.day + 7 * steps),
    ProfitPeriod.month => DateTime(start.year, start.month + steps),
  };
}
```

- A period is `[start, shift(start, 1))` in local time. This is the repo's convention (`_onDay`, `_inMonth`, export D5),
  so a sale at 23:59:59 counts on its own day.
- The arithmetic uses the `DateTime` constructor, never `Duration(days:)`, as `SalesCubit._shift` does. Egypt has kept
  summer time since 2023, so a day is not always 24 hours. `DateTime(y, 13)` normalises to January.
- Export keeps its own month bounds (`DateTime(y, m)`, `DateTime(y, m + 1)`), and home its own day
  (`DateTime(y, m, d + 1)`). Neither imports profits.

### D4 — `ProfitsCubit` holds the period and its start

**`ProfitsState`** is sealed and `Equatable`. The base holds `ProfitPeriod period`, `DateTime start` and `DateTime today`,
with `bool get isCurrent => start == period.startOf(today)`. Its variants are `ProfitsLoading`,
`ProfitsLoaded(profit: Profit)` and `ProfitsError(failure)`.

**`ProfitsCubit({required this.repository, this.now = DateTime.now})`** takes `SalesRepository`. Its first state is
`ProfitsLoading(period: day, start: today, today: today)`. It mirrors `SalesCubit` with its two streams:

- `watch()` is `_show(state.period, state.start)` (also retry).
- `select(period)` returns on the same period. Otherwise it shows **the current period of the new kind**:
  `_show(period, period.startOf(_today()))`. One rule, and the stepper walks back from there (my call).
- `previous()` is `_show(period, period.shift(start, -1))`, with no lower bound (my call: an older period reads zeros).
- `next()` returns unless `start.isBefore(period.startOf(_today()))`. It uses the injectable clock, not `state.today`,
  as `SalesCubit.nextDay` does (my call).
- `refreshDay()`, on resume, returns on the same day. Otherwise it calls
  `_show(period, isCurrent ? period.startOf(today) : start)`, which emits `ProfitsLoading` with the new `today` as
  `SalesCubit.refreshDay` does. The labels need the new `today` («امبارح», «الأسبوع ده»).
- `_show` clears both held lists and emits `ProfitsLoading` unless it is equal. It then swaps the sales and expenses
  subscriptions for `[start, shift(start, 1))`: new first, cancel afterwards. `_emitLoaded` waits for both and emits
  `ProfitsLoaded(profit: Profit(sales:, expenses:))`. A `Left` on either stream gives `ProfitsError`. `close()` cancels
  both. `if (isClosed) return;` opens each listener.

### D5 — The screen «الأرباح»

`ProfitsView` is a `StatefulWidget` for `AppLifecycleListener(onResume: refreshDay)`, as `SalesView` is. Its body is
`AppScaffold(title: exportProfits, body: Column)`. The segmented control and the navigator are pinned and render in every
state. Only the content below them switches. Undrawn, composed from the kit:

1. `CustomSegmentedControl<ProfitPeriod>` (full width) with «يوم» · «أسبوع» · «شهر», calling `cubit.select`. It sits in a
   `BlocSelector` on `period`, padded `fromSTEB(s16, s12, s16, s4)` as 02 pads its search.
2. `PeriodNavigator` (D6), padded `symmetric(horizontal: s16, vertical: s4)`. Its `BlocBuilder` rebuilds when `period`,
   `start` or `today` changes. `onNext` is null when `isCurrent`.
3. A `BlocBuilder` that rebuilds when the variant, `profit` or `today` changes:
   - Loading shows the spinner.
   - Error shows `ScrollableCenter(CustomErrorView(failure.localized(l10n), onRetry: cubit.watch))`.
   - Loaded shows `_ProfitsBody`: a `SingleChildScrollView` padded `fromSTEB(s16, s8, s16, s16)` holding a
     `Column(stretch, spacing: s12)` of:
   - **The hero:** a `SectionCard` holding `MergeSemantics` around a start-aligned column, as 06's total is drawn. On top
     sits the label in `TS.regular12` `onSurfaceVariant`, over `FittedBox(scaleDown)` around `MoneyText(size: xl)`. A net
     ≥ 0 reads «الصافي» with the amount in the default colour. **A negative net reads «خسارة» with the absolute amount in
     `AppTone.danger`**, so no minus sits beside the word loss (my call). The file still writes «الصافي» with the sign;
     the figure is the same.
   - **The figures:** a `DividedList` of four `MergeSemantics(AppListTile(title, trailing: MoneyText(inlineStyle:
     TS.bold14)))` rows:
     - «المبيعات»: `salesTotal`
     - «التكلفة»: `cost`
     - «ربح المبيعات»: `salesProfit`, in danger when negative
     - «المصروفات»: `expenseTotal`, always in danger, as 02's «مصروفات» metric and the file's red column are.
   - **«ملخص يومي»**, for a week or a month only, when `profit.days` is not empty: a `DividedList(header:
     SectionHeader(title: exportDaily))` with one row per `DayProfit`, newest first, as the sheet lists them. Each row is
     an `AppListTile`:
     - `title`: `relativeDay(l10n, languageCode, day.day, today: today)`.
     - `subtitle`: `profitsDayLine(AppFormat.money(salesProfit), AppFormat.money(expenses))`, written without «ج.م» as
       `salePaidLine` is.
     - `trailing`: `MoneyText(day.net, inlineStyle: TS.bold14)`, signed and in danger when negative, as the sheet shows it.

     There is no tap. The list comes from `Profit.days`, so it costs no query: the brief's condition holds.

An empty period shows zeros in the hero and the four figures, and no per-day section (my call; the file's empty month
writes a 0 · 0 · 0 total).

### D6 — The stepper: `PeriodNavigator` joins the kit

Profits cannot import sales' `DayNavigator`: across features only models, repositories and `<name>_text.dart` helpers may
be imported (architecture.md). A second feature is also what promotes a widget (widgets.md). So DayNavigator's body moves
to `lib/core/widgets/period_navigator.dart`:

- `PeriodNavigator({required title, required subtitle, required previousTooltip, required nextTooltip, required
  onPrevious, VoidCallback? onNext})`. A null `onNext` disables the next arrow.
- It keeps the layout exactly: `SectionCard(padding: s4)`, the neutral `CustomIconButton`s `AppIcons.back` and
  `AppIcons.forward`, and a `MergeSemantics` column of the title (`TS.bold15`) over the subtitle (`TS.regular12`).
- `DayNavigator` keeps its file, constructor and tests. Its `build` returns one `PeriodNavigator` with `relativeDay`, the
  full date, `previousDay`/`nextDay` and `onNext: isToday ? null : onNext`. The Sales tab does not change, and
  `day_navigator_test.dart` passes as is.
- `ProfitPeriodText` (`view/widgets/profit_text.dart`) words the three kinds:

| Kind | Title | Subtitle | Tooltips |
|---|---|---|---|
| day | `relativeDay`: «النهارده» · «امبارح» · «15 سبتمبر» | `AppFormat.date` «الجمعة 25 سبتمبر 2026» | `previousDay` · `nextDay` |
| week | current «الأسبوع ده», else `weekOf(dayMonth(start))` «أسبوع 12 سبتمبر» | `periodRange(dayMonth(start), dayMonthYear(last day))` «19 سبتمبر – 25 سبتمبر 2026» | `previousWeek` · `nextWeek` |
| month | current `homeThisMonth` «الشهر ده», else `AppFormat.monthYear` «أغسطس 2026» | the same range, «1 سبتمبر – 30 سبتمبر 2026» | `previousMonth` · `nextMonth` |

Day keeps «امبارح», which `relativeDay` gives for free. A previous week or month gets no «اللي فات» title of its own: its
date says it (my call; two strings fewer). The range needs no isolation marks: like `AppFormat.date`, both pieces are
Arabic words with Latin digits. A test pins the strings, and the phone run checks the render.

### D7 — Home (01): today's net under the tiles

A third tile does not fit 01's row: at 320 dp and 1.3× text «الديون المستحقة» already ellipsizes. `MetricTile` also has no
`onTap`. So `_HomeBody` gains one full-width row between the tiles and «قرب يخلص», in 09's tappable-row idiom:

```dart
DividedList(
  children: [
    AppListTile(
      title: state.profit.isNegative ? l10n.homeLoss : l10n.homeProfit,
      trailing: MoneyText(
        state.profit.isNegative ? -state.profit : state.profit,
        size: MoneySize.sm,
        tone: state.profit.isNegative ? AppTone.danger : null,
      ),
      onTap: () => context.push(AppRoutes.profitsPath),
    ),
  ],
)
```

`AppListTile` brings the chevron, the 48 dp minimum, button semantics and an `InkWell` a keyboard reaches. There is no new
icon. The screen opens on today, the day the row shows.

- **`HomeLoaded`** gains `Money profit`, today's `Profit(...).net`. `HomeView`'s `buildWhen` adds `previous.profit !=
  current.profit`.
- **`HomeCubit`** gains two subscriptions (`watchPeriodSales`, `watchPeriodExpenses`), held `_todaySales` and
  `_todayExpenses`, and `DateTime? _day`. `_watchDay(today)` swaps both for `[today, DateTime(y, m, d + 1))`: new first,
  then cancel. It **clears both held lists**, so `_emitLoaded`, which now waits for all five, never folds one day's sales
  with another day's expenses.
  - `watch()` calls `_watchDay(today)` after `_watchCustomers(today)`. `_fail` clears all five. `close()` cancels all five.
  - `refreshDay()` gains, beside the month check: when not in `HomeError` and `_day != today`, call `_watchDay(today)`.
    The re-emitted `HomeLoaded` keeps the last profit under the new date until both new streams deliver, as the
    customers count does across a month (home D7). In `HomeError` it moves `today` only, and retry subscribes all five.

### D8 — The route

`AppRoutes.profitsPath = '/profits'`. It is a top-level `GoRoute` beside the other root flows, so it covers the bar, with
`pageBuilder: _page(state, BlocProvider(create: (_) => sl<ProfitsCubit>()..watch(), child: const ProfitsView()))`. It
takes no `extra`, so there is no redirect. Home pushes it. `initProfits()` registers `ProfitsCubit(repository: sl())` as a
factory. `initializeDependencies()` calls it after `initExport()`, keeping `initBackup()` last.

### D9 — Words: the file's vocabulary, one key per word

The screen reuses the file's keys, so a word cannot drift between the two: `exportProfits` (title), `exportNet`,
`exportSalesProfit`, `exportExpenses`, `exportDaily`, `cost`, and `navSales` for the sales figure. The file has no Σ price,
and «السعر» is per invoice, so «المبيعات» it is. Their `@description`s say where else each appears, since today they end
"always Arabic in the file". Renaming one now renames a file stem, a sheet or a column too (export Risks already notes it
for `navSales`).

## Base (`lib/core/`, `lib/app/`)

- **`core/widgets/period_navigator.dart`** (new, D6). Added to widgets.md's catalogue, a gallery section (a day with next
  disabled, a past week) and `test/core/widgets/period_navigator_test.dart`.
- **`core/utils/app_format.dart`**: `static String monthYear(DateTime value, String languageCode)` with `'MMMM y'`
  («أغسطس 2026», "August 2026").
- **`app/routes/app_routes.dart`**, **`app_router.dart`**, **`core/di/dependency_injection.dart`** (D8).

### Kit changes

None beyond `PeriodNavigator`. Home's row and the screen use `AppListTile`, `DividedList`, `SectionCard`, `MoneyText`,
`CustomSegmentedControl` and `SectionHeader` as they are.

## Data and models outside profits

- **`sales/model/costed_sale.dart`**, **`day_profit.dart`**, **`profit.dart`** (D1).
- **`sales/data/sales_local_data_source.dart`**, **`sales_repository.dart`** (D2).
- **`sales/view/widgets/day_navigator.dart`**: its body becomes a `PeriodNavigator` (D6).
- **`export/model/export_data.dart`**: `SalesExport(month, sales: List<CostedSale>)`; `ProfitsExport(month, profit:
  Profit)`, whose fold has moved.
- **`export/view_model/export_cubit.dart`**: `ExportCubit({required this.salesRepository, required
  this.productsRepository, required this.debtsRepository, this.now})`. `_load` reads `month = DateTime(y, m)` and
  `end = DateTime(y, m + 1)`. Sales becomes `getPeriodSales(month, end)` mapped to `SalesExport`. Profits becomes
  `getProfit(month, end)` mapped to `ProfitsExport(month: month, profit: …)`.
- **`export/export_di.dart`**: only the Cubit factory remains. **`export/view/xlsx/export_sheets.dart`** uses
  `CostedSale` and reads `profits.profit.days`, `.salesProfit`, `.expenseTotal`, `.net`, `.sales` and `.expenses`.
- **Deleted:** `export/data/` (both files), `export/model/export_sale.dart`, `export/model/day_profit.dart`.
- **`home/`** (D7): `home_state.dart`, `home_cubit.dart`, `home_view.dart`.

## Profits (`lib/features/profits/`)

`model/profit_period.dart` (D3), `view_model/profits_state.dart` and `profits_cubit.dart` (D4), `view/profits_view.dart`
(D5), `view/widgets/profit_text.dart` (`ProfitPeriodText`: `label`, `previousTooltip`, `nextTooltip`, `title(l10n,
languageCode, start, today:)`, `subtitle(l10n, languageCode, start)`), `profits_di.dart`. No `data/`: the reads are
sales'.

## Strings

New keys, Arabic template with descriptions, and English (14):

| Key | Arabic | English |
|---|---|---|
| `profitsLoss` | خسارة | Loss |
| `homeProfit` | صافي ربح النهارده | Today's net profit |
| `homeLoss` | خسارة النهارده | Today's loss |
| `periodDay` | يوم | Day |
| `periodWeek` | أسبوع | Week |
| `periodMonth` | شهر | Month |
| `thisWeek` | الأسبوع ده | This week |
| `weekOf` | أسبوع {date} | Week of {date} |
| `periodRange` | {from} – {to} | {from} – {to} |
| `previousWeek` | الأسبوع اللي قبله | Previous week |
| `nextWeek` | الأسبوع اللي بعده | Next week |
| `previousMonth` | الشهر اللي قبله | Previous month |
| `nextMonth` | الشهر اللي بعده | Next month |
| `profitsDayLine` | ربح المبيعات {profit} · المصروفات {expenses} | Sales profit {profit} · Expenses {expenses} |

All placeholders are `String`s: `date` «12 سبتمبر», `from` «19 سبتمبر», `to` «25 سبتمبر 2026», `profit` «1,200»,
`expenses` «50».

**Reused, descriptions updated (D9):**
- From the file: `exportProfits`, `exportNet`, `exportSalesProfit`, `exportExpenses`, `exportDaily`, `cost`, `navSales`.
- From home and sales: `homeThisMonth` (the month title), `previousDay` and `nextDay`.

**Reused unchanged:** `dayToday` and `dayYesterday` (through `relativeDay`), `currencySymbol` and `moneySemantics` (through
`MoneyText`), `retry`, `genericError` and `databaseError` (through `Failure.localized`).

## Rules and docs

| File | Change |
|---|---|
| `CLAUDE.md` | Built: `lib/features/profits/` (the screen, `ProfitsCubit` over `SalesRepository`'s period streams, `/profits`). Sales gains the period reads, `CostedSale` and `Profit`. Export has no data layer: `ExportCubit` takes `SalesRepository`, `ProductsRepository` and `DebtsRepository`, and "Profit is `ExportSale.profit` and `ProfitsExport.days`" becomes `CostedSale.profit` and `Profit`. Home composes five streams and shows today's net. Routes gain `/profits`. The kit gains `PeriodNavigator`. Not built: the export's period picker stays (D5), and the screen now reaches any past month. The issue list gains #27 |
| `architecture.md` | Imports: profits → sales (repository and models); nothing imports profits but the router and DI; export reads `SalesRepository`, and its files use `CostedSale`, `Profit` and `Expense` (no longer `LineUnit`); `HomeCubit` still takes three repositories. `SalesLocalDataSource` joins its period sales to their lines once and feeds `.get()` and `.watch()`, as `_ledger()` does |
| `state-management-patterns.md` | `ProfitsCubit` watches two streams like `SalesCubit`. A period change swaps both, `next` is guarded by the clock, and a kind switch lands on the current period. `HomeCubit` waits for five; a new day swaps the two day streams and clears their held lists, so no frame mixes two days |
| `routing-and-navigation.md` | Full-screen flows: «الأرباح» (`/profits`, no `extra`), pushed from home |
| `widgets.md` | Catalogue: `PeriodNavigator` (`title, subtitle, previousTooltip, nextTooltip, onPrevious, onNext`; a null `onNext` disables next). Tone meanings: a loss (profits' hero and home's row) is `danger` |
| `localization.md` | Periods: a week or month subtitle is `periodRange` of `AppFormat.dayMonth` and `dayMonthYear` («19 سبتمبر – 25 سبتمبر 2026»); an older month's title is `AppFormat.monthYear` («أغسطس 2026»); a day reuses `relativeDay` and `AppFormat.date` |
| `docs/superpowers/specs/2026-10-09-excel-export-design.md` | One line under Intent and D5: since #27, profit also shows on «الأرباح» and home, and the reads live in sales (this spec, D1) |
| `docs/superpowers/specs/2026-10-09-home-design.md` | One line under Out and D2: #27 adds today's net profit (this spec, D7) |
| `docs/superpowers/specs/2026-09-26-design-system-and-app-patterns-design.md` | Feature table: `DayNavigator` wraps the kit's `PeriodNavigator`. The note "Home promises a profit card in the notes but shows customers" adds that #27 built one |

## Testing

Test paths mirror `lib/`. `sampleToday` (2026-09-25) is a Friday, the last day of its week, so the current week is
19–25 September and next is disabled. `sampleExportSale` moves to `test/support/sales.dart` as `sampleCostedSale`.
`MockExportRepository` is deleted. `FakeExportCubit` overrides `salesRepository` in place of `repository`.

| Test | Asserts |
|---|---|
| `test/features/profits/profit_parity_test.dart` (new) | **The brief's equality, end to end** over `testDatabase()`. Data: September 2026 with a كاش container sale, a part-paid آجل litre sale (3 L at a per-litre `cost_snapshot`), a sale below cost, a sale at 23:59:59 on the 30th, an expense-only day, and outside the month a sale at 00:00 on 1 October and an expense on 31 August. Steps: a `ProfitsCubit` over a real `SalesRepository` with a clock in September, `select(month)`, and the first `ProfitsLoaded`; an `ExportCubit` over the same database and clock, `export(profits)`, then `exportFile(data, ar)` decoded with `decodeXlsx`. Its «ملخص يومي» «الإجمالي» row equals the Cubit's `salesProfit`, `expenseTotal` and `net`, and its day rows equal `profit.days`. Neither side is the other's fixture |
| `test/features/sales/data/sales_local_data_source_test.dart` (extended) | Export's data-source cases moved here with ranges: September runs from 1 September 00:00 (in) to 1 October 00:00 (out), 23:59:59 on the 30th in; December ends at 1 January; a litre line costs 3 × the per-litre snapshot; a container line `cost × qty`; Σ allocations as `paid`, 0 for كاش; customer names; newest first, equal times by id; expenses newest first with a null title kept. New: a sale with two lines folds to one `CostedSale` with both costs; a sale with no line costs 0; `watchPeriodSales` emits again after `add(draft)` with the new sale costed; `watchPeriodExpenses` emits after `addExpense`; a one-day range holds only that day |
| `test/features/sales/data/sales_repository_test.dart` (extended) | The four methods: `Right` and `Left`; `getProfit` joins both reads and fails when either does |
| `test/features/sales/model/profit_test.dart` (new) | `ProfitsExport`'s fold cases moved from `export_data_test.dart`: 23:59:59 on its own day, an expense-only day nets below zero, كاش and unpaid آجل count fully, a below-cost sale goes negative, days newest first over the union, the sums, empty → no days and 0 · 0 · 0. New: `salesTotal` and `cost`, and `salesProfit == salesTotal − cost` |
| `test/features/sales/model/costed_sale_test.dart` (new) | `ExportSale`'s cases moved: `remaining`, `collected`, `profit` |
| `test/features/profits/model/profit_period_test.dart` | `startOf(week)` for each weekday of 19–25 September → Saturday 19 September; Thursday 1 October 2026 → 26 September; Friday 1 January 2027 → 26 December 2026; `shift` of a week ± 1 across a month end and a year end; `shift` of a month December → January and January → December; `shift` of a day across a month end; day and month `startOf` drop the time |
| `test/features/profits/view_model/profits_cubit_test.dart` | First state day/today. `watch` subscribes `[today, tomorrow)`. Loaded waits for both streams; a later emission updates it. `select(week)` → `[19 Sep, 26 Sep)`; `select(month)` → `[1 Sep, 1 Oct)`; the same kind calls nothing. `previous` and `next` shift. `next` on the clock's current period calls nothing. After midnight, with `state.today` stale, `next` steps to the clock's day with the new `today`, and a second `next` calls nothing (as `sales_cubit_test.dart`'s 'the next day after midnight moves to the new today'). `refreshDay`: same day emits nothing; a new day on the current day moves to it; on a past period keeps `start` and moves `today`; on the current month keeps `start`. A `Left` on either stream → Error; retry re-subscribes. Old subscriptions are cancelled on a swap, both on `close()`; closed mid-stream emits nothing |
| `test/features/profits/view/profits_view_test.dart` | With a fake Cubit: segments «يوم» · «أسبوع» · «شهر» call `select`. Navigator titles and subtitles per D6 in ar and en («الأسبوع ده» over «19 سبتمبر – 25 سبتمبر 2026», «أسبوع 12 سبتمبر», «الشهر ده», «أغسطس 2026» over «1 أغسطس – 31 أغسطس 2026»), with the tooltips per kind. Next is disabled when current; previous calls `previous`. The hero «الصافي» with the amount (`bySemanticsLabel`); a negative net → «خسارة» with the absolute amount in danger. The four figures and their tones. «ملخص يومي» for week and month only, with «النهارده» and «ربح المبيعات 1,200 · المصروفات 50» and a signed red net on a losing day; none for a day or an empty period. Spinner; localized error and retry → `watch`; resume → `refreshDay`. ar and en at 320 × 640 and 1.3× text: no overflow, `expectMeetsGuidelines` |
| `test/features/profits/profits_strings_test.dart` | `ProfitPeriodText` labels and tooltips in both languages |
| `test/features/profits/profits_di_test.dart` | `ProfitsCubit` a factory over `sl<SalesRepository>()` |
| `test/core/widgets/period_navigator_test.dart` (new) | Title over subtitle as one semantics node; a null `onNext` disables next; both taps; tooltips; arrows mirror in ar; `testLocales`, `expectMeetsGuidelines` |
| `test/features/sales/view/widgets/day_navigator_test.dart` | **Unchanged**, and passing |
| `test/core/utils/app_format_test.dart` (extended) | `monthYear` → «أغسطس 2026», "August 2026" |
| `test/features/home/view_model/home_cubit_test.dart` (extended) | `profit` is today's net from the two day streams, called with `[today, tomorrow)`. Loaded waits for five. A sale emission updates `profit`. `refreshDay` on 25 → 26 Sep subscribes the 26th and leaves the 25th without a listener; the 26th's sales alone keep the old `profit`, and its expenses then give the new one. In Error it subscribes nothing for the new day; retry subscribes all five. `close()` cancels five |
| `test/features/home/view/home_view_test.dart` (extended) | «صافي ربح النهارده» with `bySemanticsLabel('1,240 جنيه')` and a chevron; −200 → «خسارة النهارده» and `bySemanticsLabel('200 جنيه')` in danger; a tap pushes `profitsPath` (stub router through `testRouterApp`); a `profit`-only emit rebuilds the body; 320 × 640 and 1.3× text: no overflow, `expectMeetsGuidelines` |
| `test/app/routes/app_router_test.dart` (updated) | `/profits` is a `MaterialPage` over the bar; home's row opens `ProfitsView`, and back lands on home. A sale through `SalesLocalDataSource.add` updates home's row live, and the same sale shows on «الأرباح»'s day |
| Export tests (updated) | `export_cubit_test.dart` mocks `SalesRepository` (`getPeriodSales` and `getProfit` with `[1 Sep, 1 Oct)`). `export_di_test.dart`: the Cubit's `salesRepository` is `sl<SalesRepository>()`. `export_sheets_test.dart` and `export_card_test.dart` build `ProfitsExport(month:, profit: Profit(...))` from `sampleCostedSale`. `export_data_test.dart` keeps "each export names its kind". `export_local_data_source_test.dart` and `export_repository_test.dart` are deleted, their cases moved above |

Before the PR: `flutter analyze`, `flutter test`, `flutter build apk --debug`, a whole-branch review with its report in
`docs/review/`, and on an Android phone in both languages:
- Sell and add an expense, then come back to home: the row follows.
- Open «الأرباح»: switch kinds and step back over a month end.
- On a week that spans two months, check the range reads right to left.
- Resume after midnight.

## Review focus

The five inputs most likely to bite a user:

1. **The file and the screen disagree:** the parity test is the guard. A litre line and a below-cost sale must cost the
   same through `.get()` and `.watch()`.
2. **Week edges:** a Saturday opens a week and a Friday closes it; a week across 30 September/1 October and one across
   31 December/1 January; the clocks changing in Egypt never shift a boundary off midnight.
3. **Midnight and the 1st:** resume on a new day moves home's row and a current period; on the 1st, one step back on «شهر»
   reaches the closed month; next stays disabled on the current period.
4. **A losing day:** expenses only, or a sale below cost. Home reads «خسارة النهارده» and the screen «خسارة», each with
   the amount unsigned in red. The per-day row keeps the file's signed «الصافي».
5. **Home after a sale on 03:** the row follows like the tiles do. A collection leaves it unchanged, and resume never
   mixes two days.

## Risks

- **A refactor of merged code.** Export's data layer goes and its tests move (D1). The parity test and the moved cases pin
  the behaviour, but merging beside #26 may conflict in `ExportCubit._load`.
- **#26's used oil** counts toward profit like any line, at its `cost_snapshot`, since profit reads `sale_lines` only;
  #26 changes stock, not lines.
- **Five streams on home:** every sale re-runs the sales join twice (home and, while open, the screen) and every
  collection re-runs it once. One shop's volume is small.
- **A year-spanning week** reads «26 ديسمبر – 1 يناير 2027»: the first date carries no year.
- **A screen kept on across midnight** stays on the old day until a resume, as 02 and home do.
- **Reused keys** tie the screen's words to the file's stems, sheets and columns (D9).

## Flagged

**To the user and the design owner:**

- **Profit on home reverses 12's note «مكانه الملف ده بس»**, the export spec's "Profit appears nowhere else" and the home
  spec's Out line. The issue asks for it, so it is built. Profit shown on the counter phone may have been 12's reason.
- **No frame for «الأرباح»:** the segments, the navigator, the hero, the four figures and the per-day list are composed
  from the kit (D5).
- **Loss wording:** «خسارة» with the absolute amount on the hero and on home, while the file and the per-day rows keep a
  signed «الصافي» (D5). A positive net is not green, because no tone means profit.
- **Home's row** sits under the two tiles as a tappable list row with a chevron, not a third tile (D7).
- **«المبيعات»** names the period's Σ total, a figure the file does not have (D9).
- **Profit counts a آجل sale when it is made**, not when it is collected (export D4); the screen inherits that rule.

**Invented here (my calls):**

- The reads move to sales, not into an export dependency (D1).
- A kind switch lands on the current period, and stepping back has no lower bound (D4).
- An older week is «أسبوع 12 سبتمبر» and an older month «أغسطس 2026»; there is no «اللي فات» title (D6).
- An empty period shows zeros (D5).
- `refreshDay` re-subscribes on a new day, as `SalesCubit`'s does (D4).
- Expenses are red even at zero, as 02's metric is (D5).
