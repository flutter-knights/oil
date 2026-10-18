# Code review — issue #27 (Profits: today, this week and this month)

**Date:** 2026-10-17
**Scope:** `640df07..088bffe` (12 commits, `ca6ed76` to `088bffe`) on `27-profits-today-this-week-and-this-month-01`, plus
the five fix commits and this report: `Profit`, `CostedSale` and `DayProfit` moved from export to sales; one join for a
period's costed sales, read (`getPeriodSales`) and watched (`watchPeriodSales`), beside `watchPeriodExpenses` and
`getProfit`; export's data layer (`ExportLocalDataSource`, `ExportRepository`) removed, `ExportCubit` reading through
`SalesRepository`; `ProfitPeriod` (day, Saturday-to-Friday week, month); `ProfitsCubit` and «الأرباح» at `/profits`;
`PeriodNavigator` promoted into the kit from `DayNavigator`; home's today's-net row on two more `HomeCubit` streams;
the strings, `AppFormat.monthYear` and the docs.
**Method:** a whole-branch review by three reviewers, one per angle (correctness, conventions and UX, tests). Each read
the spec, the rule files and `git diff main...HEAD`. A sceptic challenged the two findings raised as Important: both are
real gaps, lowered to Minor because the shipped code does what the spec says and only its test was missing. The ten
minors (4 and 7 the same finding) were not challenged. The code was already right under every test-only fix, so each new or strengthened case
was proved against a temporary mutation of the lib line it guards (red), then the lib file was restored (green).
**Verdict:** ready to merge. No Critical or Important defect. One minor was a real correctness gap (home recovering from
an error onto yesterday's net) and one an accessibility gap; both are fixed, as are the test gaps. One informational
minor is left as the spec accepts it.

## Whole-branch review — fixed in `b207440`, `73cacd3`, `d6c19fc`, `aecc4e9` and `c093eb9`

| # | Finding (angle) | Verdict | Fix |
|---|---|---|---|
| C1 | Home's new-day case could not catch one day's sales folded with another day's expenses: the 26th's sale had the 25th's profit, so the mixed fold (100 − 50) equalled the carried 50 and `Equatable` dropped the emit (tests) | Confirmed by the sceptic; Important → Minor (`_watchDay` clears both lists, D7) | The 26th sells at 500: a mixed fold emits 150 and breaks `hasLength(1)`, and the loaded profit is 200. Red with `_watchDay`'s two clearing lines deleted (`b207440`) |
| C2 | No profits case delivers one stream after a swap from a loaded period, so deleting `_show`'s clearing passed the whole file (tests) | Confirmed by the sceptic; Important → Minor (`_show` clears both lists, D4) | 'a period change waits for both new streams, so two periods never mix': load the 25th, `previous()`, only the 24th's sales → still `ProfitsLoading`; then its expenses → the 24th's profit alone. Red with the two lines deleted: it loaded the 24th's sale with the 25th's tea (`b207440`) |
| 1 | After an error that crossed midnight, home could load with yesterday's net under «صافي ربح النهارده»: in `HomeError` `refreshDay` moves `today` only, `_fail` keeps the old day's subscriptions, and a restore re-runs every query (correctness) | Minor, not challenged | `_emitLoaded` returns while `_day != state.today`, so that error leaves only through retry. The case 'a month that turned on the error is watched on the next refresh once home loads' encoded the stale recovery (`_home(_oct1, customers: 150)` from 30 September's streams); it became 'an error that crossed midnight never loads on the old day, only on retry', red before the guard (1 October loaded with 30 September's 100). state-management-patterns.md and spec D7 say so (`d6c19fc`) |
| 2 | The period-watch data-source case built today's range from `DateTime.now()` while `add` stamps the sale with its own clock, so a run across midnight would wait to the timeout (correctness) | Minor, not challenged | The case watches today and tomorrow, still through `add` (`c093eb9`) |
| 3 | «ملخص يومي» rows were not one semantics node: a screen reader stopped on the day, the line and the net (conventions, widgets.md) | Minor, not challenged | Each row sits in `MergeSemantics`, as `_Figure` does; the week case reads «النهارده» and «1,150 جنيه» from one label, which was empty before the wrap (`aecc4e9`) |
| 4, 7 | Home's retry case said "all three" and never checked that the old day-sales and day-expenses subscriptions are cancelled (conventions, tests: one finding twice) | Minor, not challenged | Retitled "all five"; both day controllers join `failed`. Red with `_watchDay`'s two cancels dropped (`73cacd3`) |
| 5 | A `Left` on the sales stream was tested in neither cubit (tests) | Minor, not challenged | Profits' failing-stream case fails the sales stream after its reload; home gains 'a failure on today's sales shows the error'. Each red when its sales listener swallows a `Left` (`73cacd3`) |
| 6 | Home's same-day refresh did not prove the day streams stay subscribed (tests) | Minor, not challenged | It verifies one `watchPeriodSales` and one `watchPeriodExpenses`. Red with the `_day != today` guard dropped (`73cacd3`) |
| 8 | Two D5 rules untested: «ربح المبيعات» in red when negative, and «ملخص يومي» for a month (tests) | Minor, not challenged | A below-cost day (700 / 820) reads «‎-120 ج.م» in danger; a month case finds «ملخص يومي». Red with the tone dropped, and with the list limited to `week` (`aecc4e9`) |
| 9 | `select` from a past period was not shown to land on the current period (tests) | Minor, not challenged | Month, back to August, then week lands on 19 September. Red with `period.startOf(state.start)`, which opened 1 August (`73cacd3`) |

## Refuted

None.

## Rulings taken during the run

- Minor 1's fix is the `_emitLoaded` guard. Setting `_day = null` alone would not stop the old day's streams refilling
  the lists, and subscribing the new day while in error would break D7's "moves `today` only" and treat the day unlike
  the month count. The cost: home no longer leaves an error that crossed midnight on its own; the error view's retry
  does it, and main's "watch the new month on the next refresh once home loads" path is no longer reachable from an
  error. A recovery on the same day is unchanged.
- Minor 2 widens the range instead of moving the case to `addSaleAt`, so it still runs `add`'s transaction and cost
  snapshot.
- Minors 4 and 7 are one fix.

## Deferred (minor)

- 10: the Egypt clock-change cases cannot fail in CI's UTC zone, where a `Duration` week shift still gives
  31 October 00:00. Left as D3 accepts it: this machine runs in Africa/Cairo (`/etc/localtime`), where those cases fail
  on a `Duration` shift, and CLAUDE.md requires a local `flutter test` before every push. CI's zone is shared by every
  branch and is the user's call.
- Main's `watchDay(DateTime.now())` data-source case keeps the same midnight pattern as minor 2; it is not this branch's
  code.
- Still with the user and the design owner (spec Flagged): profit on home reverses 12's «مكانه الملف ده بس»; «الأرباح»
  has no frame and is composed from the kit; «خسارة» with the unsigned amount on the hero and home, the signed «الصافي»
  on the per-day rows; home's row is a tappable list row, not a third tile.
- Not run here: the phone check of «الأرباح» and home's row in both languages, a resume after midnight, and the 1st of a
  month.

## What the reviewers checked

- **Export parity** (`git show main:<path>` against the branch): every export test's Money, qty and DateTime literal
  survives, unchanged in place or moved to `sales_local_data_source_test`, `sales_repository_test`, `profit_test` or
  `costed_sale_test` (615 / 1641, cost 2255 with 1000 paid, `Money(20050)`, 37050 · 250 · 12050, the 0 · 0 · 0 empty
  month, the December/January edge). The one dropped case is the DI check for the deleted data layer. `export_cubit_test`
  now also pins the end bounds ([1 Sep, 1 Oct), [1 Oct, 1 Nov), [1 Dec, 1 Jan)).
- **The join against the old two-query read:** the same inner join on customers and the same correlated `paid`
  subquery, not multiplied by the left join (a two-line sale with two allocations still reads 1000 paid); a sale with no
  line costs zero; newest first, then id, then line id; watch equals get, and a payment re-emits. `profit_parity_test`
  pins 305 / 200 / 105 and the day rows through `ProfitsCubit` (watch) and the export file (get).
- **Periods:** `startOf(week)` lands on Saturday for all seven days 19–25 September, 1 October and 1 January; week and
  month shifts across 30 September/1 October and 31 December/1 January; the range's last day for February, August and
  the year-spanning week; no `Duration` in lib.
- **Conventions:** no raw Material control, `Icons.*`, hex, bare padding or comment; no inferred annotation; every string
  from the ARB files, the new keys after `exportUnitPrice`; `/profits` on `_page`; `ProfitsState` sealed and
  `Equatable`; `ProfitsCubit` a factory, `initProfits` after `initExport` and `initBackup` last; only the router and DI
  import profits or export; `PeriodNavigator` meets every kit-admission step; 320 dp × 1.3 with `expectMeetsGuidelines`
  for the screen, home and the navigator; the nine docs in the spec's table updated with no stale export names.

## Checks

| Check | Result |
|---|---|
| Reviewers, on `088bffe`: `dart format --output=none --set-exit-if-changed lib test` | 361 files, 0 changed |
| Reviewers, on `088bffe`: `flutter analyze` | No issues |
| Reviewers, on `088bffe`: `flutter test` | 1383 passed, 0 failed |
| Reviewers, on `088bffe`: profits, sales, export, home, routes and the navigator under `TZ=Africa/Cairo` | 348 passed |
| After the fixes: `dart format --output=none --set-exit-if-changed lib test` | 361 files, 0 changed |
| After the fixes: `flutter analyze` | No issues |
| After the fixes: `flutter test` (this machine's Africa/Cairo zone) | 1388 passed, 0 failed (1383 + 5 new cases) |
| Each mutation above, run on its test file | Red under the mutation, green once the lib file was restored |
