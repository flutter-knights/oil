# Home extras Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Give the home tab (01) four blocks under the hero — two quick-action buttons, «النهارده لحد دلوقتي» (today's
sales count and its كاش/آجل split), «أكتر ناس عليهم فلوس» (the top three debtors) and «الشهر ده مقابل اللي فات» (this
month's net against last month's) — composing streams home already has, with no schema change and no new data layer.

**Architecture:** MVVM per `.claude/rules/architecture.md`. Home owns no data (home D1): `HomeCubit` already watches
products, debtors, this month's customers and today's sales/expenses (five streams). This feature derives the day split
and the top three from streams it holds, and adds one two-month stream pair (`watchPeriodSales`/`watchPeriodExpenses`
over `[lastStart, nextStart)`) partitioned in Dart at the stored month start — seven streams in all. The month
boundaries come from `ProfitPeriod.month` (a new `home → profits` model import, D7). The view folds the two new rows into
#27's existing card, adds one `TopDebtorsCard`, and puts the quick actions at the top of the scroll body.

**Tech Stack:** Flutter 3.44.6, Dart 3.12.2, flutter_bloc 9 (Cubit), dartz, get_it, go_router 18, intl, mocktail 1.0.5.
No new package, no `build_runner`, no schema change.

**Spec:** `docs/superpowers/specs/2026-10-18-home-extras-design.md`

## Global Constraints

- Work only in `/Users/sameh/Documents/flutter_projects/oil-34` on branch
  `34-home-extras-quick-actions-today-so-far-top-debtors-this-month-vs-last`. Do not push, open a PR, switch branches,
  rebase, run `git worktree`, `flutter clean` or `flutter build`, or run on a device. No task builds an APK: those are
  the user's checks on the merged `test` branch.
- Write no comments and no doc comments in any file (global CLAUDE.md). Leave existing comments alone.
- Omit every type annotation the compiler infers. Annotate only fields, return types and parameters.
- No new package. No schema change: `AppDatabase` stays at version 1, `app_database.g.dart` is untouched.
- Imports run one way: the only new cross-feature edge is `home → profits` for the `ProfitPeriod` enum (D7). Home still
  imports no profits view or view-model; nothing imports home. The router and DI still import profits' views/DI; home now
  also imports its `ProfitPeriod` — so the existing lines that say *only* the router and DI import profits (Global
  Constraints below, CLAUDE.md, architecture.md, the profits spec) are now false and Task 5 rewrites each.
- Build every month boundary with `ProfitPeriod.month.startOf` / `.shift` (D4/D7), never a `Duration` and never an
  inline `DateTime(y, m ± 1)`.
- Money is `Money` (integer piasters), drawn through `MoneyText` or `AppFormat.money`; never a raw minus on screen —
  a loss reads «{profitsLoss} {abs}» (#27 idiom).
- Kit only in features; tokens only (`context.colorScheme`/`AppTone`, `TS`, `AppSpacing`, `AppIcons`). No kit change.
- Every user-facing string lives in `lib/l10n/arb/app_ar.arb` (with an `@` description) and `app_en.arb`. Run
  `flutter gen-l10n` after editing them and commit the generated `lib/l10n/gen/`. Only Task 1 edits the ARB files.
- In a Cubit: `if (isClosed) return;` first in every stream listener; a subscription swap subscribes the new stream
  synchronously and cancels the old one afterwards; `close()` cancels every subscription.
- Run `dart format` on the files you touched before each commit. Each commit message ends with `Refs #34` and then,
  as the **last line, exactly**: `Co-Authored-By: Claude Opus 4.8 <noreply@anthropic.com>`.
- Baseline on this branch: `flutter analyze` is clean, `dart format --set-exit-if-changed lib test` is clean, and
  `flutter test` passes 1388 tests.

## Review Focus

1. **The day split after a collection (D2).** A part-paid آجل sale sits wholly under آجل (Σ `total` over `isDebt`), and
   when the sales stream re-delivers after a collection (only `CostedSale.paid` changed) the split and nets are equal, so
   the state does not re-emit from that stream. Pinned in Task 2.
2. **The month boundary (D4).** A sale at 23:59:59 on the last of last month stays in last month; one at 00:00 on the
   first is this month; the partition reads the Cubit's stored `_thisStart`, not `state.today`. Pinned in Task 2.
3. **Midnight and the 1st (D6).** `refreshDay` rebuilds `HomeLoaded` field by field and must carry every new field, or a
   block blanks across midnight; on the 1st it re-subscribes both month streams (and customers) and keeps the old
   figures until the new month delivers. Pinned in Task 2.
4. **A quiet day and a losing month (D2/D4).** Zeros read in every block; a losing month shows the absolute in danger on
   the trailing net, with the delta worded «أقل بـ …» and the last-month figure «خسارة {abs}», never a minus. Pinned in
   Task 2 (values) and Task 4 (render).
5. **Layout at 320 dp (D1/D5).** The quick-action `Row`, the folded rows (count/delta as wrapping caption lines, not
   badges) and the top-debtors list must not overflow and must meet the tap-target guideline at 320 × 1.3× (and the
   existing 2× loop). Pinned in Task 4.

---

## File map

| File | Responsibility |
|---|---|
| `lib/l10n/arb/app_{ar,en}.arb`, `lib/l10n/gen/` | 8 new keys |
| `lib/features/home/view_model/home_state.dart` | `HomeLoaded` gains six required derived fields |
| `lib/features/home/view_model/home_cubit.dart` | the day split, the top three, the two-month stream pair and its partition; `refreshDay` carries every field |
| `lib/features/home/view/widgets/top_debtors_card.dart` | the D3 list (new) |
| `lib/features/home/view/home_view.dart` | `_HomeBody`: quick actions, the folded card rows, the top-debtors list, `buildWhen` |
| `test/features/home/home_strings_test.dart`, `view_model/home_cubit_test.dart`, `view/widgets/top_debtors_card_test.dart`, `view/home_view_test.dart`, `test/app/routes/app_router_test.dart` | tests |
| `CLAUDE.md`, `.claude/rules/{architecture,state-management-patterns,routing-and-navigation}.md`, two earlier specs | docs |

---

### Task 1: The home-extras strings

**Files:**
- Modify: `lib/l10n/arb/app_ar.arb`, `lib/l10n/arb/app_en.arb`, `lib/l10n/gen/` (generated)
- Test: `test/features/home/home_strings_test.dart` (extend)

**Interfaces:**
- Produces, on `AppLocalizations`: `homeTopDebtors`, `homeTodaySoFar`, `homeMonthVsLast`, `homeMonthSame` (plain
  getters); `homeCashDebt(String cash, String debt)`, `homeLastMonth(String net)`, `homeMonthUp(String amount)`,
  `homeMonthDown(String amount)` (one `String` placeholder each).

The 8 keys go in one block right after `lowStockFooter` (the end of #18's home block), before `settingsShop` (spec
Strings). Values from the spec's Strings table; every placeholder is `"type": "String"`. Descriptions:

| Key | `@description` |
|---|---|
| `homeTopDebtors` | Home list header over the top three debtors by what they owe; a row opens that customer's statement |
| `homeTodaySoFar` | Home row title: today's sales so far — the invoice count and the cash/deferred split |
| `homeCashDebt` | Home «today so far» line: today's cash total and deferred total, without the currency (placeholders `cash` «1,200», `debt` «950») |
| `homeMonthVsLast` | Home row title: this calendar month's net profit against all of last month's |
| `homeLastMonth` | Home «this month vs last» line: last month's net, preformatted, a loss already worded (placeholder `net` «3,400» or «خسارة 200») |
| `homeMonthUp` | Home «this month vs last» delta when this month is ahead, by the amount (placeholder `amount` «1,200») |
| `homeMonthDown` | Home «this month vs last» delta when this month is behind, by the amount, shown without a minus (placeholder `amount` «1,200») |
| `homeMonthSame` | Home «this month vs last» delta when the two months' nets are equal |

- [ ] **Step 1: Write the failing tests** in `home_strings_test.dart`, beside the existing cases:

```dart
test('the home-extras rows read in Egyptian Arabic', () {
  expect(
    [ar.homeTopDebtors, ar.homeTodaySoFar, ar.homeMonthVsLast, ar.homeMonthSame],
    ['أكتر ناس عليهم فلوس', 'النهارده لحد دلوقتي', 'الشهر ده مقابل اللي فات', 'زي اللي فات'],
  );
  expect(ar.homeCashDebt('1,200', '950'), 'كاش 1,200 · آجل 950');
  expect(ar.homeLastMonth('3,400'), 'الشهر اللي فات 3,400');
  expect(ar.homeMonthUp('1,200'), 'أكتر بـ 1,200');
  expect(ar.homeMonthDown('1,200'), 'أقل بـ 1,200');
});

test('the home-extras rows read in English', () {
  expect(
    [en.homeTopDebtors, en.homeTodaySoFar, en.homeMonthVsLast, en.homeMonthSame],
    ['Who owes the most', 'Today so far', 'This month vs last', 'Same as last month'],
  );
  expect(en.homeCashDebt('1,200', '950'), 'Cash 1,200 · Deferred 950');
  expect(en.homeLastMonth('3,400'), 'Last month 3,400');
  expect(en.homeMonthUp('1,200'), 'Up 1,200');
  expect(en.homeMonthDown('1,200'), 'Down 1,200');
});
```

- [ ] **Step 2: Run them to see them fail**

Run: `flutter test test/features/home/home_strings_test.dart`
Expected: compile errors — `homeTopDebtors` and the other new names are not defined.

- [ ] **Step 3: Add the strings.** Edit both ARB files as the table says. Run `flutter gen-l10n`.

- [ ] **Step 4: Run the tests to see them pass** — the Step 2 command. Expected: all pass.

- [ ] **Step 5: Verify** — `flutter analyze` → `No issues found!`, then `flutter test` → all pass.

- [ ] **Step 6: Format and commit**

```bash
dart format test/features/home/home_strings_test.dart
git add lib/l10n test/features/home/home_strings_test.dart
git commit -m "Add the home-extras strings" -m "Eight keys for the quick actions' labels (reused), «today so far», the top-debtors header and «this month vs last», in one block after #18's home keys." -m "Refs #34" -m "Co-Authored-By: Claude Opus 4.8 <noreply@anthropic.com>"
```

---

### Task 2: `HomeCubit` composes the split, the top three and the month comparison

**Files:**
- Modify: `lib/features/home/view_model/home_state.dart`, `lib/features/home/view_model/home_cubit.dart`
- Test: `test/features/home/view_model/home_cubit_test.dart` (extend),
  `test/features/home/view/home_view_test.dart` (widen `_loaded` only — see below)

This task changes the view-model; the view (`home_view.dart`) is untouched, so the view's rendered output does not
change and both `home_view_test` (existing cases) and `app_router_test` stay green. Because the new `HomeLoaded` fields
are **required** (spec D6), this task also widens the `_loaded` helper in `home_view_test` so that file still compiles —
no new view assertions here (those are Task 4).

**Interfaces:**
- Consumes: `CostedSale` (`isDebt`, `total`, `createdAt`), `Expense` (`spentAt`), `Profit` (`Profit(sales:, expenses:).net`),
  `Statement`, `ProfitPeriod.month` (`startOf`, `shift`), `SalesRepository.watchPeriodSales`/`watchPeriodExpenses`
  (already consumed for the day), `DebtsRepository.watchDebtors`, `Money` (`+`, unary `-`, `isNegative`, `zero`).
- Produces:
  - `HomeLoaded` gains, after `profit` and `lowStock`, six **required** fields (no default — spec D6: "widen, don't
    break" means adding fields and defaulting none, so a missing field in the `refreshDay` arm is a compile error, not a
    block silently blanked across midnight): `List<Statement> topDebtors`, `int todaySalesCount`, `Money todayCash`,
    `Money todayDebt`, `Money monthNet`, `Money lastMonthNet`. All six join `props`. Add the `Statement` import to
    `home_state.dart`. Because the fields are required, every `HomeLoaded` construction — the Cubit's `_emitLoaded` and
    `refreshDay` arm, the cubit test's `_home` and its two direct `HomeLoaded(...)`, and the view test's `_loaded` — must
    pass all six in this task.
  - `HomeCubit` gains: `_monthSalesSubscription` (`StreamSubscription<Either<Failure, List<CostedSale>>>?`),
    `_monthExpensesSubscription` (`…List<Expense>>?`), held `List<CostedSale>? _monthSales`, `List<Expense>? _monthExpenses`,
    `DateTime? _thisStart`; and `void _watchMonths(DateTime today)`.
  - `_watchMonths` sets `_thisStart = ProfitPeriod.month.startOf(today)`, clears `_monthSales`/`_monthExpenses`, and
    subscribes `watchPeriodSales(last, next)` and `watchPeriodExpenses(last, next)` where
    `last = ProfitPeriod.month.shift(_thisStart!, -1)` and `next = ProfitPeriod.month.shift(_thisStart!, 1)`, cancelling
    the previous two subscriptions last (the `_watchDay` shape).
  - `watch()` calls `_watchMonths(today)` after `_watchDay(today)`.
  - `refreshDay()`'s `newMonth` branch calls `_watchMonths(today)` beside `_watchCustomers(today)` (both behind the
    existing `current is! HomeError` guard). Its `HomeLoaded` arm carries all six new fields from `current.*`, passing
    `current.topDebtors` through as the **same instance** so `buildWhen`'s identity compare (as it already does for
    `lowStock`) keeps the top-debtors list from a needless repaint on a date-only change (D6).
  - `_fail` clears `_monthSales` and `_monthExpenses` too; `close()` cancels the two new subscriptions too.
  - `_emitLoaded` now returns early unless all seven held values are non-null (adds `_monthSales`, `_monthExpenses`), and
    computes, for the emitted `HomeLoaded`:
    - `topDebtors: debtors.take(3).toList()`;
    - `todaySalesCount: todaySales.length`; `todayCash:` Σ `total` over `!isDebt`; `todayDebt:` Σ `total` over `isDebt`;
    - partition `_monthSales` by `createdAt.isBefore(_thisStart!)` and `_monthExpenses` by `spentAt.isBefore(_thisStart!)`,
      then `monthNet: Profit(sales: thisSales, expenses: thisExp).net` and
      `lastMonthNet: Profit(sales: lastSales, expenses: lastExp).net`.

The folds (the Σ over `total` by `isDebt`, and the two partitions) are the bodies the signatures leave open; write them
with `where`/`fold`, no `Duration`.

**Test helper changes** (`home_cubit_test.dart`):
- Add `final _aug1 = DateTime(2026, 8);`, `final _sep1 = DateTime(2026, 9);`, `final _nov1 = DateTime(2026, 11);`
  (`_oct1`, `_sep26`, `_sep27`, `_sep30` exist). The month subscriptions reuse the existing
  `watchPeriodSales`/`watchPeriodExpenses` mocks, which key `saleStreams`/`expenseStreams` by the range start — the
  day's key is `today`, the month's is `_aug1` (September clocks) or `_sep1` (after the roll-over), which never collide,
  so month lists are delivered through the existing `deliver(sales:, expenses:, day:)` with `day:` set to the last-month
  start.
- `loadOn(at)` additionally delivers the month empties: after the day delivery, `await deliver(sales: const [],
  expenses: const [], day: _aug1)` (every `loadOn` caller uses a September clock, so `last == _aug1`).
- `_home(...)` gains the six fields as named params (the fields are required on `HomeLoaded`, but `_home` gives them
  defaults). `_owing.take(3).toList()` is **not const**, so it can't be a parameter default: take
  `List<Statement>? topDebtors` and write `topDebtors ?? _owing.take(3).toList()` in the body (the pattern `_loaded`
  already uses for `lowStock ?? _lowStock`); `todaySalesCount = 0` and `todayCash`/`todayDebt`/`monthNet`/`lastMonthNet =
  Money.zero` are const and stay parameter defaults (empty day and month on load).
- `_loaded(...)` in `home_view_test` gains the same six as optional params forwarded to `HomeLoaded` (defaults
  `topDebtors = const []`, `0`, `Money.zero`), so the file compiles; its existing cases are unchanged and still pass
  (the view is untouched this task).
- Every case that reaches `HomeLoaded` without `loadOn` (the two low-stock cases, 'a sale, a stop…', 'retry…', the three
  new-month cases, 'an error that crossed midnight') also delivers the month empties (`sales:/expenses:` to `day: _aug1`,
  or `day: _sep1` after the roll-over); otherwise the Cubit stays `Loading`. No expected value changes except as below.
- 'a sale, a stop and the last debtor paying off': the two direct `HomeLoaded(...)` gain `topDebtors: [_owing[1]]` then
  `topDebtors: const []` (as `owing` shrinks), with the day/month fields at their defaults.

- [ ] **Step 1: Write the failing tests** — extend `home_cubit_test.dart`:

  - Retitle the first case 'starts loading today from the clock, and loads once all **seven** streams deliver': also
    `verify(() => salesRepository.watchPeriodSales(_aug1, _oct1)).called(1)` and the matching `watchPeriodExpenses`;
    after the five earlier streams `states` is empty, after `deliver(sales: const [], day: _aug1)` still empty, and
    after `deliver(expenses: const [], day: _aug1)` it is `[_home(sampleToday)]`.

  - 'today\'s split counts the day and partitions it by sale type':

    ```dart
    await loadOn(DateTime(2026, 9, 25, 15, 40));
    await deliver(sales: [
      sampleCostedSale(total: const Money.pounds(400)),
      sampleCostedSale(id: 2, isDebt: true, total: const Money.pounds(950), paid: const Money.pounds(300)),
    ]);
    expect(
      (loaded().todaySalesCount, loaded().todayCash, loaded().todayDebt),
      (2, const Money.pounds(400), const Money.pounds(950)),
    );
    ```

  - 'a collection re-delivering the sales stream leaves the split and emits nothing' (extend the existing
    'a collection that leaves the profit equal emits nothing'): after `deliver(sales: [sampleCostedSale(isDebt: true)])`
    and `states.clear()`, `deliver(sales: [sampleCostedSale(isDebt: true, paid: const Money.pounds(100))])` leaves
    `states` empty and `loaded().todayDebt` unchanged.

  - 'the top three debtors are watchDebtors\' first three': after `loadOn`, `loaded().topDebtors` equals
    `_owing.take(3).toList()`; after `deliver(owing: [_owes(9, 100)])` it is `[_owes(9, 100)]` (fewer than three); a
    reorder (`deliver(owing: [_owing[1], _owing[0], ..._owing.skip(2)])`) re-emits with the new first three.

  - 'the month comparison partitions a two-month range at the month start':

    ```dart
    await loadOn(DateTime(2026, 9, 25, 15, 40));
    verify(() => salesRepository.watchPeriodSales(_aug1, _oct1)).called(1);
    verify(() => salesRepository.watchPeriodExpenses(_aug1, _oct1)).called(1);
    await deliver(
      day: _aug1,
      sales: [
        sampleCostedSale(id: 10, createdAt: DateTime(2026, 8, 31, 23, 59, 59),
          total: const Money.pounds(500), cost: const Money.pounds(300)),
        sampleCostedSale(id: 11, createdAt: DateTime(2026, 9), total: const Money.pounds(900),
          cost: const Money.pounds(400)),
      ],
      expenses: [sampleExpense(id: 20, spentAt: DateTime(2026, 9, 2), amount: const Money.pounds(100))],
    );
    expect((loaded().lastMonthNet, loaded().monthNet), (const Money.pounds(200), const Money.pounds(400)));
    ```

  - `refreshDay`:
    - Update 'refreshing on the same day changes nothing' — `verify(() => salesRepository.watchPeriodSales(any(), any())).called(2)` and the same for `watchPeriodExpenses` (day + month), `watchMonthCustomers` still `.called(1)`.
    - Update 'a new day in the month moves today and keeps every subscription but the day\'s' — the month streams are
      **not** re-subscribed (`verify(() => salesRepository.watchPeriodSales(_aug1, _oct1)).called(1)` across the test);
      only the day range re-subscribes; `states` is `[_home(DateTime(2026, 9, 26))]`.
    - New 'a new month re-subscribes both month streams and keeps the last figures until October delivers': `loadOn(DateTime(2026, 9, 30, 21, 15))`, clock `DateTime(2026, 10, 1, 8)`, `refreshDay()`; verify `watchPeriodSales(_sep1, _nov1)` and `watchPeriodExpenses(_sep1, _nov1)` each `.called(1)`; `saleStreams[_aug1]!.hasListener` is false; the emitted state is `_home(_oct1)` (carrying the old zeros) until the new month delivers.
    - 'a new day in the month keeps the month streams' (part of the above): after a same-month `refreshDay`, `saleStreams[_aug1]!.hasListener` stays true.

  - 'a failing month stream shows the error, and retry re-subscribes all seven': `fail` reaches a month stream via
    `saleStreams[_aug1]!.add(const Left(_failure))`; `cubit.state` is `HomeError`; `watch()` then subscribes products,
    debtors, customers, and both day and month `watchPeriodSales`/`watchPeriodExpenses`.

  - Extend 'close cancels all five subscriptions' → '…all seven': also `saleStreams[_aug1]!.hasListener` and
    `expenseStreams[_aug1]!.hasListener` are false after `close()`.

- [ ] **Step 2: Run them to see them fail**

Run: `flutter test test/features/home/view_model/home_cubit_test.dart`
Expected: compile errors / failures — `HomeLoaded` has no `topDebtors`, `monthNet`, …; `_watchMonths` is not defined.

- [ ] **Step 3: Widen `HomeLoaded` (six required fields), then write the Cubit changes** (`_watchMonths`, the
  seven-stream `_emitLoaded` with the split/top-three/partition, the `refreshDay` arm and branch, `_fail`, `close`), and
  update the construction sites the required fields force (the two direct `HomeLoaded(...)` in `home_cubit_test` and the
  `_home`/`_loaded` helpers). Import `ProfitPeriod` into `home_cubit.dart` and `Statement` into `home_state.dart`.

- [ ] **Step 4: Run the tests to see them pass** — the Step 2 command. Expected: all pass.

- [ ] **Step 5: Verify** — `flutter analyze` → `No issues found!`, then `flutter test` → all pass (view and router tests
  still green: the view is unchanged, so its rendered output does not change).

- [ ] **Step 6: Format and commit**

```bash
dart format lib/features/home/view_model test/features/home/view_model/home_cubit_test.dart test/features/home/view/home_view_test.dart
git add lib/features/home/view_model test/features/home/view_model/home_cubit_test.dart test/features/home/view/home_view_test.dart
git commit -m "HomeCubit: today's split, the top three debtors and this month vs last" -m "HomeLoaded gains six required derived fields; the Cubit derives the day count and كاش/آجل split from the sales it already holds, takes watchDebtors' first three, and adds one two-month stream pair partitioned at ProfitPeriod.month's start — seven streams, with refreshDay carrying every field (topDebtors by identity) across midnight and the month roll-over." -m "Refs #34" -m "Co-Authored-By: Claude Opus 4.8 <noreply@anthropic.com>"
```

---

### Task 3: `TopDebtorsCard`

**Files:**
- Create: `lib/features/home/view/widgets/top_debtors_card.dart`
- Test: `test/features/home/view/widgets/top_debtors_card_test.dart` (new)

**Interfaces:**
- Consumes: `Statement` (`customer.name`, `customer.id`, `remaining`), the kit (`DividedList`, `SectionHeader`,
  `AppListTile`, `MoneyText`), `AppTone.danger`, `context.l10n.homeTopDebtors`.
- Produces: `class TopDebtorsCard extends StatelessWidget` with `final List<Statement> debtors;` and
  `final void Function(Statement) onOpen;`. It builds a `DividedList(header: SectionHeader(title: l10n.homeTopDebtors),
  children: [for (final debtor in debtors) AppListTile(title: debtor.customer.name, trailing:
  MoneyText(debtor.remaining, size: MoneySize.sm, tone: AppTone.danger), onTap: () => onOpen(debtor))])` — name and
  amount only, no badge, no subtitle (D3). The caller supplies `onOpen`, so the widget needs no router (like
  `LowStockCard`'s `onViewAll`). **This `onOpen` callback replaces the spec's in-card `context.push` and its router
  stub** (D3's row `onTap` push and the spec Testing line's "stub router"): the push moves to the view in Task 4, and
  this widget just reports the tapped `Statement`. Each row is tappable, so `AppListTile` wraps it in `MergeSemantics`
  and the amount's semantics node merges into the row.

- [ ] **Step 1: Write the failing test** `top_debtors_card_test.dart`, using `sampleStatement`/`sampleCustomer`
  (debts support) and `testApp` (framed). For each of `testLocales`, pump three debtors and a recording `onOpen`:
  - the header reads «أكتر ناس عليهم فلوس» / "Who owes the most";
  - there is one `AppListTile` per debtor, each showing its `customer.name`;
  - give the debtors distinct remainings; because each row is merged, read a debtor's amount through its row —
    `tester.getSemantics(find.widgetWithText(AppListTile, name)).label` contains «… جنيه» (not `find.bySemanticsLabel`
    on the amount, which the merge hides) — and check its colour via `tester.widget<Text>(find.text(<that amount>)).style.color == AppTone.danger.colors.color`;
  - tapping a row calls `onOpen` once with that `Statement` (assert on the captured argument);
  - no `CustomBadge` and no subtitle (`expect(find.byType(CustomBadge), findsNothing)`);
  - `await expectMeetsGuidelines(tester)`.

- [ ] **Step 2: Run it to see it fail**

Run: `flutter test test/features/home/view/widgets/top_debtors_card_test.dart`
Expected: compile error — `TopDebtorsCard` is not defined.

- [ ] **Step 3: Write `TopDebtorsCard`** to the signature above.

- [ ] **Step 4: Run the test to see it pass** — the Step 2 command. Expected: all pass.

- [ ] **Step 5: Verify** — `flutter analyze` → `No issues found!`, then `flutter test` → all pass.

- [ ] **Step 6: Format and commit**

```bash
dart format lib/features/home/view/widgets/top_debtors_card.dart test/features/home/view/widgets/top_debtors_card_test.dart
git add lib/features/home/view/widgets/top_debtors_card.dart test/features/home/view/widgets/top_debtors_card_test.dart
git commit -m "Add TopDebtorsCard" -m "A DividedList of the top debtors by what they owe, each row the customer's name and remaining in red, opening that customer via an onOpen callback; name and amount only, lighter than the debts tab's DebtorTile." -m "Refs #34" -m "Co-Authored-By: Claude Opus 4.8 <noreply@anthropic.com>"
```

---

### Task 4: `HomeView` draws the four blocks

**Files:**
- Modify: `lib/features/home/view/home_view.dart`
- Test: `test/features/home/view/home_view_test.dart` (extend), `test/app/routes/app_router_test.dart` (update)

**Interfaces:**
- Consumes: `HomeLoaded`'s six new fields (Task 2), `TopDebtorsCard` (Task 3), `CustomElevatedButton`
  (`ButtonVariant.filled`/`tonal`, `ButtonSize.xl`), `AppRoutes.newSalePath`/`debtsPath`/`customerStatementPath`,
  the Task 1 strings, `AppFormat.money`, `profitsLoss` (reused).
- Produces, in `_HomeBody`'s `Column` (D5 order): the quick-action `Row`, the two tiles (unchanged), the top-debtors
  list, the folded card, «قرب يخلص» (unchanged); and the extended `buildWhen`.

Build detail (the pieces the spec fixes):
- **Quick actions:** `Row(spacing: AppSpacing.s10, children: [Expanded(CustomElevatedButton(size: ButtonSize.xl,
  onPressed: () => context.push(AppRoutes.newSalePath), child: Text(l10n.newSale))), Expanded(CustomElevatedButton(size:
  ButtonSize.xl, variant: ButtonVariant.tonal, onPressed: () => context.go(AppRoutes.debtsPath), child:
  Text(l10n.recordPayment)))])` — no icon (D1).
- **Top debtors:** `if (state.topDebtors.isNotEmpty) TopDebtorsCard(debtors: state.topDebtors, onOpen: (debtor) =>
  context.push(AppRoutes.customerStatementPath, extra: debtor.customer.id))`, placed after the tiles' `IntrinsicHeight`.
- **The card:** the existing `DividedList` gains a row before #27's and one after it (#27's row kept byte-identical):
  - D2: `AppListTile(title: l10n.homeTodaySoFar, subtitle: l10n.invoiceCount(state.todaySalesCount), meta:
    Text(l10n.homeCashDebt(AppFormat.money(state.todayCash), AppFormat.money(state.todayDebt)), style:
    TS.regular12.copyWith(color: context.colorScheme.onSurfaceVariant)), trailing: MoneyText(state.todayCash +
    state.todayDebt, size: MoneySize.sm))`.
  - D4: with `final monthLoss = state.monthNet.isNegative;` and `final d = state.monthNet - state.lastMonthNet;`,
    `AppListTile(title: l10n.homeMonthVsLast, subtitle: d == Money.zero ? l10n.homeMonthSame : d.isNegative ?
    l10n.homeMonthDown(AppFormat.money(-d)) : l10n.homeMonthUp(AppFormat.money(d)), meta:
    Text(l10n.homeLastMonth(<last>), style: the same caption style), trailing: MoneyText(monthLoss ? -state.monthNet :
    state.monthNet, size: MoneySize.sm, tone: monthLoss ? AppTone.danger : null))`, where `<last>` is
    `state.lastMonthNet.isNegative ? '${l10n.profitsLoss} ${AppFormat.money(-state.lastMonthNet)}' :
    AppFormat.money(state.lastMonthNet)` (#27 idiom, composed in the view).
- **`buildWhen`:** add `previous.topDebtors != current.topDebtors`, `… todaySalesCount`, `… todayCash`, `… todayDebt`,
  `… monthNet`, `… lastMonthNet` to the existing list. (`!=` on a `List` is identity, as the existing `lowStock` line
  relies on, which is why `refreshDay` forwards `current.topDebtors` as the same instance, Task 2.)

The `_loaded` helper already carries the six fields (widened in Task 2); this task only adds cases that pass them.

- [ ] **Step 1: Write the failing tests**

  `home_view_test.dart`:
  - 'the quick actions push new sale and go to debts': build the router-backed `HomeView` (as the «عرض الكل» case does)
    with `/new-sale`→`Text('new sale')` and `/debts`→`Text('debts')`; tapping «بيع جديد» shows "new sale", tapping
    «تسجيل دفعة» shows "debts".
  - Update 'the hero takes the top inset once, and the tiles sit under it': the quick-action `Row` is now the body's
    first child, so assert the `Row`'s top (the first `CustomElevatedButton`, or the `Row` above the tiles) at
    `HomeHeader` bottom + `AppSpacing.s12`, and the first `MetricTile` below it — not `MetricTile.first` at header +
    `s12`.
  - '«النهارده لحد دلوقتي» shows the count, the split and the total': `_loaded(todaySalesCount: 3, todayCash: const
    Money.pounds(1200), todayDebt: const Money.pounds(950))`; the row (`find.widgetWithText(AppListTile, 'النهارده لحد
    دلوقتي')`) shows «3 فواتير», «كاش 1,200 · آجل 950», and `find.bySemanticsLabel('2,150 جنيه')` findsOneWidget.
  - 'a quiet «النهارده لحد دلوقتي» reads zeros': `_loaded()` shows «0 فاتورة» and «كاش 0 · آجل 0».
  - '«الشهر ده مقابل اللي فات» words the delta above, below and equal': three pumps —
    `_loaded(monthNet: 900, lastMonthNet: 700)` → «أكتر بـ 200»; `(700, 900)` → «أقل بـ 200»; `(700, 700)` → «زي اللي
    فات»; each shows «الشهر اللي فات …» and the trailing this-month net.
  - 'a losing month reads the absolute in danger, last month «خسارة …», no minus':
    `_loaded(monthNet: const Money.pounds(-200), lastMonthNet: const Money.pounds(-50), lowStock: const [])`; the trailing
    shows `bySemanticsLabel('200 جنيه')` with `_colorOf(tester, '200') == AppTone.danger.colors.color`, the meta reads
    «الشهر اللي فات خسارة 50», and no «-» appears (`find.textContaining('-')` findsNothing — pass `lowStock: const []`
    so the default grades' hyphens, «GTX 20W-50» etc., don't match; or scope the check to the D4 tile with
    `find.descendant`).
  - 'the top-debtors list shows with debtors and is gone with none': `_loaded(topDebtors: [<three statements>])` shows a
    `TopDebtorsCard`; `_loaded()` shows none.
  - '`buildWhen` repaints on each new field': one small case per field — push `_loaded()` then a state differing only in
    `topDebtors` (a list with a debtor name), only in `todaySalesCount`, only in `todayCash`, only in `todayDebt`, only
    in `monthNet`, only in `lastMonthNet`, and assert the changed value renders. (An *equal* re-emit can't be tested
    through `_FakeHomeCubit` — the Cubit drops it before `buildWhen`.)
  - Fix 'no debtor reads «مفيش ديون»': **keep the existing `profit: const Money.pounds(1240)`** (without it #27's net row
    draws `'0'`, so `find.text('0')` matches two and `_colorOf` throws) and add non-zero day and month figures
    (`_loaded(debt: Money.zero, debtors: 0, profit: const Money.pounds(1240), todayCash: const Money.pounds(300),
    monthNet: const Money.pounds(500))`), so `bySemanticsLabel('0 جنيه')` and `find.text('0')` match only the debt tile.
  - Widen the 320 × 1.3× guideline loop's `_loaded` with long debtor names, large `debt`/`todayCash`/`todayDebt`/`monthNet`
    figures and an **unequal** `lastMonthNet` (so the delta is «Up/Down …», never «Same as last month»); it keeps
    `expectMeetsGuidelines` and `takeException()` null. The existing 2× «عرض الكل» loop pumps `_loaded()` with the new
    rows present — give it the same unequal delta so its `takeException()` stays null.
  - #27's three profit-row cases ('…sits under the tiles with a chevron', '…losing day…', 'a tap…pushes /profits') stay
    as they are (the row is unchanged); confirm they still pass.
  - The new blocks push the card and «قرب يخلص» lower in the 800 × 600 test view, so any tap on a target that may fall
    below the fold (the profit row, «عرض الكل», a top-debtor row) calls `tester.ensureVisible(finder)` first, as the
    settings/gallery router tests do, or scrolls the `SingleChildScrollView`, to avoid a "would not hit test" warning.

  `app_router_test.dart` (spec Testing):
  - In 'the home tab follows a deferred sale and its collection', update the quiet-home counts: `find.bySemanticsLabel('0
    جنيه')` → `findsNWidgets(3)` and `find.text('0')` → `findsNWidgets(5)`. After the آجل sale, assert the day split and
    the month comparison by their unique lines — `find.text('كاش 0 · آجل 950')` and `find.text('أكتر بـ 130')` — and the
    top-debtor row by the customer's name (`find.text('كريم')`), in place of the now-ambiguous `bySemanticsLabel('950
    جنيه')`; `profitRow(tester)` still contains «130 جنيه». After the collection, `find.text('كريم')` findsNothing and
    the debts tile reads «مفيش ديون» (`bySemanticsLabel('0 جنيه')` findsOneWidget again — the debt tile alone), while the
    day split «كاش 0 · آجل 950» and the month line «أكتر بـ 130» are unchanged (the sale still counts today and this
    month; a collection moves `paid`, not `total` or `isDebt`).
  - New 'home\'s quick actions open new sale and the debts tab': from a booted router, tap «بيع جديد» → `NewSaleView`
    over the bar; pop; tap «تسجيل دفعة» → the debts tab is selected (`NavigationBar.selectedIndex == 3`, the bar still
    showing). (Model it on the existing «عرض الكل» router case.)

- [ ] **Step 2: Run them to see them fail**

Run: `flutter test test/features/home/view/home_view_test.dart test/app/routes/app_router_test.dart`
Expected: failures — the new blocks are not drawn; the quiet-home counts differ.

- [ ] **Step 3: Write `_HomeBody` and extend `buildWhen`** to the detail above.

- [ ] **Step 4: Run the tests to see them pass** — the Step 2 command. Expected: all pass.

- [ ] **Step 5: Verify** — `flutter analyze` → `No issues found!`, then `flutter test` → all pass.

- [ ] **Step 6: Format and commit**

```bash
dart format lib/features/home/view/home_view.dart test/features/home/view/home_view_test.dart test/app/routes/app_router_test.dart
git add lib/features/home/view/home_view.dart test/features/home/view/home_view_test.dart test/app/routes/app_router_test.dart
git commit -m "Draw home's quick actions, today's split, the top debtors and the month comparison" -m "_HomeBody puts two ButtonSize.xl quick actions above the tiles, a TopDebtorsCard under them, and folds «today so far» and «this month vs last» into #27's card as rows whose count and delta are wrapping caption lines (no title badge, which overflows 320 dp); buildWhen covers every new field." -m "Refs #34" -m "Co-Authored-By: Claude Opus 4.8 <noreply@anthropic.com>"
```

---

### Task 5: Docs and the final check

**Files:**
- Modify: `CLAUDE.md`, `.claude/rules/architecture.md`, `.claude/rules/state-management-patterns.md`,
  `.claude/rules/routing-and-navigation.md`, `docs/superpowers/specs/2026-10-17-profits-design.md`,
  `docs/superpowers/specs/2026-10-09-home-design.md`
- Unchanged: `widgets.md`, `localization.md`, `theming.md`, `design-principles.md` — this feature adds no kit widget,
  no wording helper, no token.

Documentation only. Write in the voice these files already use (plain sentences, names in backticks, frames by number).
Read each file in the worktree first for its exact current wording.

- [ ] **Step 1: `CLAUDE.md`** — in the home bullet (around «the debts and this month's customers, today's net profit, and
  «قرب يخلص»»): add the quick actions, today's كاش/آجل split, the top three debtors and this-month-vs-last; change
  `HomeCubit` "composes five existing streams … `watchPeriodExpenses`" to "composes seven existing streams" and add the
  two-month pair; add that `HomeCubit` imports `ProfitPeriod` for the month boundaries. In the **profits bullet**, fix the
  line that says only the router and DI import profits (home now imports its `ProfitPeriod`). Add #34 to the issue list.

- [ ] **Step 2: `.claude/rules/architecture.md`** — three lines are now false and must be rewritten: the import-graph
  line gains `home → profits` (for `ProfitPeriod`); "nothing imports home, export or profits" → "nothing imports home or
  export" (profits now has one importer, home, for a model); "Home imports all three and nothing imports home" (the
  `HomeCubit` paragraph) → "all three, and `ProfitPeriod` from profits"; and the profits paragraph's "Home pushes
  `/profits` by its path and imports nothing from profits" → it imports `ProfitPeriod`. Note `HomeCubit` watches seven
  streams.

- [ ] **Step 3: `.claude/rules/state-management-patterns.md`** — in the `HomeCubit` paragraph: "five streams" → "seven
  streams" (adding this month's and last month's sales/expenses as one two-month pair); add that a new month swaps the
  two month streams (clearing their held lists) in the same `newMonth` branch as the customer count, and that the
  two-month range is partitioned at the stored month start (`_thisStart`), never `state.today`.

- [ ] **Step 4: `.claude/rules/routing-and-navigation.md`** — under navigation from home: «بيع جديد» `push('/new-sale')`;
  «تسجيل دفعة» `go('/debts')`; a top-debtor row `push('/customer-statement', extra: customerId)`.

- [ ] **Step 5: The two earlier specs** — in `2026-10-17-profits-design.md` (under D3/D7), add that since #34 home
  imports `ProfitPeriod.month` for its month comparison, and fix its "Neither imports profits" line (home now does, for
  the enum); in `2026-10-09-home-design.md` (under Out/D7), one line that #34 adds the quick actions, the day split, the
  top debtors and the month comparison, folded into the existing card and one list.

- [ ] **Step 6: Verify everything**

```bash
dart format --set-exit-if-changed lib test
flutter analyze
flutter test
grep -rnE "^import .*/profits/" lib/features/home | grep -v "profit_period"
grep -rn "only the router and DI import profits\|imports nothing from profits\|Neither imports profits\|imports all three" CLAUDE.md .claude docs/superpowers
git status --short
```

Expected: `dart format` changes nothing (exit 0); `flutter analyze` prints `No issues found!`; `flutter test` ends with
`All tests passed!`, above the 1388 baseline; the first import grep prints nothing (home imports only
`profit_period.dart` from profits); the second grep returns only rewritten lines (each now naming home's `ProfitPeriod`
import), no stale "only the router and DI" / "imports nothing from profits" / "Neither imports profits" / "imports all
three"; `git status --short` lists the six doc files and nothing else.

- [ ] **Step 7: Commit**

```bash
git add CLAUDE.md .claude/rules docs/superpowers/specs
git commit -m "Document home's extras" -m "CLAUDE.md and the rules record home's seven streams, the day split, the top debtors and this-month-vs-last, the home → profits edge for ProfitPeriod, and the navigation from the quick actions and the debtor rows; the profits and home specs point at #34." -m "Refs #34" -m "Co-Authored-By: Claude Opus 4.8 <noreply@anthropic.com>"
```

After this task the branch is ready for the user. On the merged `test` branch they run `/code-review` and `/simplify`
(reports in `docs/review/`), build the debug APK, and run the spec's phone checks. No task here pushes, opens a PR or
merges.

---

## Deviations

- **Task 2 — the day split carried across midnight.** The plan was silent on the day split in the "a new day in the
  month moves today" case. Per D6 (`refreshDay` carries every field, as it already carries `profit`), the re-emitted
  `HomeLoaded` keeps the old day's `todaySalesCount`/`todayCash`/`todayDebt` until the new day's stream delivers, so the
  test expects `_home` to carry them. Cost if wrong: one test-expectation edit.

- **Task 4 — the debtor-row push got its own view test.** Plan Task 3 moved the `/customer-statement` push out of
  `TopDebtorsCard` into the view's `onOpen` callback, but Task 4's test list never re-added the spec's assertion ("a row
  tap pushes `/customer-statement` with `customer.id`", spec Testing). That left `onOpen: (debtor) => context.push(
  AppRoutes.customerStatementPath, extra: debtor.customer.id)` untested — the router test only checked the name was
  present. Added `home_view_test`'s 'a top-debtor row opens that customer's statement' (router-backed, asserts
  `statement 7` from `state.extra`). Cost if wrong: one test.

- **Task 4 — resumed from a prior session's uncommitted, green work.** Task 4's `home_view.dart` and the two test files
  were implemented by an earlier session, left uncommitted and green (`t4-test.txt` → 1414) but with no commit and no
  ledger line. Rather than discard correct, reviewed work and re-implement (which would risk regression), this session
  got the RED evidence against the resumed code before committing: stashing the Task 4 view (the pre-Task-4 view) fails
  14 `home_view_test` cases including the new debtor-row test, and removing only the six new `buildWhen` clauses fails
  all six `buildWhen repaints` cases (proving each isolates its field — the `_loaded` helper shares one `_lowStock`
  instance, so `lowStock` never masks the field under test), then GREEN with the code restored. Cost if wrong: none
  beyond the prior work standing.

- **Task 5 — the Step 6 grep is legitimately non-empty, and the profits D7 line follows the spec, not Step 5.** Step 6's
  Expected says the stale-line grep "returns only rewritten lines". After the edits it still matches `architecture.md`'s
  rewritten line (which now names home's `ProfitPeriod`), the home-extras spec's own "superseding"/"D3 there" references,
  and the historical plan files — none of which should change (editing a historical plan retroactively would be wrong).
  All live doc assertions (CLAUDE.md, the three rules, the profits spec's D3 import note) are rewritten. Separately, the
  spec's Rules-and-docs row asks for a line under the profits spec's **D3 and D7** — Step 5 named only the D3 import note,
  so the spec wins: a D7 line was added noting `_todaySales` also feeds home's كاش/آجل split and `ProfitPeriod.month`
  computes the month comparison. Cost if wrong: a doc wording edit.
