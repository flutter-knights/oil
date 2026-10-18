# Simplify — issue #27 (Profits: today, this week and this month)

**Date:** 2026-10-17
**Scope:** `git diff main...HEAD` on `27-profits-today-this-week-and-this-month-01` after the code review (`c1c00f4`),
without generated files, ARB files and docs.
**Method:** one pass over the whole change for reuse, duplication, dead code and fit with the code around it (naming,
idiom, no comments, inferred types), then applied. Every change keeps behaviour; `dart format` and `flutter analyze` are
clean and `flutter test` passes 1388/1388 before and after. The code lost 22 lines net (lib 9, tests 13), in `9159bd1`.

## Applied

| Finding (angles) | Change |
|---|---|
| `ProfitsCubit` built today's date by hand twice, in `_firstState` and `_today()`, beside the enum that already does it (reuse, duplication) | Both read `ProfitPeriod.day.startOf(...)`; `_firstState` takes today and is one expression |
| The «ملخص يومي» rows repeated `_Figure`'s `MergeSemantics(AppListTile(trailing: MoneyText(inlineStyle: TS.bold14, tone:)))` with one more field (duplication) | `_Figure` takes an optional `subtitle`; each day row is a `_Figure` |
| The content `BlocBuilder`'s `buildWhen` could never be false: `_show` emits `ProfitsLoading` before every new period, and `_emitLoaded` copies `period`, `start` and `today`, so two loaded states in a row differ only in `profit`, which it compared (dead code) | Dropped, as `DebtsView`'s body has none. The navigator's `buildWhen` stays: it skips Loading → Loaded and profit-only emits. Spec D5 and the plan say so |
| The parity test inserted expenses by hand while `SalesLocalDataSource.addExpense` writes the same row (reuse) | `spend` is `source.addExpense(ExpenseDraft(...))`; the one `source` from `setUp` also backs the repository. Sales, lines and allocations stay raw: `add()` stamps `now()` and derives the cost |
| `DateTime(2026, 9, 27)` written five times in `home_cubit_test` (fit) | `_sep27`, as `profits_cubit_test` names it |
| `export_cubit_test` built `_profit` from a second `[sampleCostedSale()]` beside `_sold` (duplication) | `Profit(sales: _sold, ...)` |
| Home's push case pumped once before `pumpAndSettle`, unlike «عرض الكل» beside it (fit) | The extra `pump()` is gone |

## Skipped

- **One shared two-stream helper for `HomeCubit._watchDay` and `ProfitsCubit._show`**, or a `watchProfit` stream in
  sales: nothing imports profits, so home cannot reuse profits' code; a base in `core/` for two callers is speculative,
  and a combined stream needs a combinator the app does not have. D2 and D4 keep two streams.
- **`HomeCubit`'s day end and `ExportCubit`'s month end through `ProfitPeriod.shift`**: the import rule again (home and
  export never import profits).
- **One `Expense` row mapper for `_periodExpenses` and `watchExpenses`**: `watchExpenses` is main's code, out of this
  pass's scope. Worth one `_expense(row)` in a later change.
- **`Money.abs()` for `loss ? -net : net`** (home's row and the hero): `money.dart` is untouched by this branch, and the
  `loss` flag also picks the label and the tone.
- **A router helper shared by home's push case and «عرض الكل»**: the second is main's test. The same 30 lines of setup
  now appear twice in `home_view_test`; a later change can fold them into one `pumpRouted`.
- **The hero in the kit, or as a `MetricTile`**: 06's total sits in a `Wrap` beside a second column, so it is not the
  same layout, and `MetricTile(large: true)` draws `MoneySize.md`, not `xl`.
- **A `test/support` stub for the period streams** repeated in `home_cubit_test` and `profits_cubit_test`: each cubit
  test stubs its own streams inline, and a shared one would return a record of two maps plus the `opened` list.
- **`ProfitPeriodText.title` reusing `isCurrent`**: the helper is called and tested without a state, and the day title
  needs `today` anyway.
- **`_show`'s `if (state != loading)`**: not redundant. A Cubit emits a state equal to its initial one until it has
  emitted once, so the first `watch()` would emit a duplicate `ProfitsLoading`.
- **`_periodSales` returning a record**: D2's reason holds, `TypedResult.read` needs the instance the query added.
- **`_profits` in `export_sheets.dart` back to an arrow body**: `profits.profit.` five times reads no simpler than the
  local.
- **The parity test's raw sale, line and allocation inserts in `test/support`**: every data-layer test (database,
  debts, backup, sales) keeps its own, and these need a fixed `createdAt` and cost.

## Checks

| Check | Result |
|---|---|
| Before, on `c1c00f4` (the code review's last run) | format clean, analyze clean, 1388 passed |
| `dart format --output=none --set-exit-if-changed lib test` | 361 files, 0 changed |
| `flutter analyze` | No issues |
| `flutter test` | 1388 passed, 0 failed |
| Added lines scanned for comments, typed closure parameters and `<T>[` literals | None but required ones (`<String>[]` for empty lists, declared parameter types) |
