# Code review — issue #34 (Home extras)

**Date:** 2026-10-18
**Scope:** `27-profits-today-this-week-and-this-month-01...163a586` (12 commits; #27 not re-reviewed),
plus the fixes in `b0f4e8b`, a spec touch-up and this report, on
`34-home-extras-quick-actions-today-so-far-top-debtors-this-month-vs-last`: the two quick-action
buttons; «النهارده لحد دلوقتي» (today's كاش/آجل split, derived from `_todaySales`); «أكتر ناس عليهم
فلوس» (the top three debtors, `TopDebtorsCard`); «الشهر ده مقابل اللي فات» (this month's net against
last month's, from one two-month `watchPeriodSales`/`watchPeriodExpenses` pair partitioned at the
stored month start); the six new `HomeLoaded` fields with `refreshDay` carrying every one; the
`home → profits` import of `ProfitPeriod`; the eight new strings; and the rule and doc edits.
**Method:** a whole-branch review of this branch's own change only (`git diff 27-profits…HEAD`): the
spec (`2026-10-18-home-extras-design.md`) and plan, then `home_cubit.dart`, `home_state.dart`,
`home_view.dart`, `top_debtors_card.dart`, the three changed test files and `app_router_test.dart`,
checked against the spec's five review-focus points. A sceptic challenged each of the three important
findings; the four minors were not challenged. The three confirmed findings were applied test-first:
each new or strengthened test was first proven to **fail** against a mutation of the code it pins,
then to pass against the shipped code, and the mutation reverted, so `lib/` carries only the one
intended `home_view.dart` change. `dart format` is clean, `flutter analyze` is clean, and
`flutter test` passes 1418/1418 (1415 before, +3 new standalone cubit tests).
**Verdict:** ready to merge. The shipped code is correct on every point checked — the كاش/آجل split
by sale type (collection-stable, the re-emit dropped at `Equatable`), the month boundary from
`ProfitPeriod.month.startOf`/`.shift` (no `Duration`) partitioned at the stored `_thisStart`,
`refreshDay` rebuilding `HomeLoaded` field by field from `current.*` (the six new fields `required`,
so an omission is a compile error), the top-debtor push with `customer.id`, and no new platform
channel, font or permission. The review found no Critical issue; its three findings were all
**test-coverage gaps** (one Important, two Minor after the sceptic), now pinned, and the four
unchallenged minors are three fixed and one deferred to the design owner.

## Confirmed findings — fixed in `b0f4e8b`

| # | Finding (severity after the sceptic) | Fix |
|---|---|---|
| 1 | **Important.** The month **expense** stream — one of `HomeCubit`'s seven — had its `Left`/error path untested. The one month-failure test feeds `saleStreams[_aug1]` (month sales); `fail('sales')`/`fail('expenses')` key on `state.today`, which can never equal `_aug1`, so `expenseStreams[_aug1]` is never reached. A listener that swallowed its `Left` instead of folding to `_fail` would pass the whole suite. The shipped listener folds to `_fail` correctly. | A test feeds `expenseStreams[_aug1]` a `Left` after load and asserts `HomeError`. Proven to fail against a month-expense listener that swallows the `Left` (stays `HomeLoaded`). |
| 2 | **Minor** (important → minor). The last-month **expense** partition was never exercised: the only month expense delivered was this-month (Sep 2), so `lastMonthNet` computed with `expenses: const []` would pass every test. The shipped code partitions on `spentAt.isBefore(thisStart)`. | The partition test now also delivers an Aug 31 23:59:59 expense (→ `lastMonthNet`) and moves the this-month expense to Sep 1 00:00, pinning both sides of the boundary as the sales side already is (`lastMonthNet` 120, `monthNet` 400). Proven to fail against `expenses: const []` (yields 200). |
| 3 | **Minor** (important → minor). `refreshDay`'s carry of `todayDebt` and both month nets, the `topDebtors` same-instance carry, and the new-month list clear were all unpinned. `loadOn` delivers empty month lists, so every carried net and `todayDebt` was `Money.zero`; a literal `Money.zero`, a swapped net, a `topDebtors.toList()` copy, or a dropped clear would all survive the suite. The shipped code carries every field from `current.*`, forwards `topDebtors` as the same instance, and clears the held month lists on a month swap. | A new test loads non-zero month nets and a today debt, rolls to a new same-month day, and asserts the full carried state (`todayDebt` 950, `monthNet` 500, `lastMonthNet` 200). The existing new-day test now asserts `same(topDebtors)`. A new test seeds a September month sale, rolls the month, and asserts no stale month figure emits. Each proven to fail against its mutation (net swap + `todayDebt` → zero; `topDebtors.toList()`; dropping `_monthSales`/`_monthExpenses = null`). |

## Minor findings

| # | Finding | Action |
|---|---|---|
| 1 | The quick-action buttons render at uneven heights at 320 dp × 1.3× in both languages: the Row had no `IntrinsicHeight` (unlike the tiles' Row right below it), and «تسجيل دفعة» / «Record payment» wraps to two lines (~58 dp) while «بيع جديد» / «New sale» stays one (~48 dp). Cosmetic; no overflow. | **Fixed.** The Row is wrapped in `IntrinsicHeight` with `crossAxisAlignment: stretch`, the pattern the tiles' Row already uses, so both buttons take the taller height. The 1.3× layout loop now asserts the two button heights are equal (proven to fail, ar and en, with `center` alignment). Spec D1 touched up to match. |
| 2 | A losing month is signalled by colour alone: the trailing `MoneyText(-monthNet, tone: danger)` carries no loss word, unlike #27's net row and this row's own last-month meta. | **Deferred** (see below). |
| 3 | The CLAUDE.md home bullet listed the blocks out of display order — top debtors after today's net profit, though `_HomeBody` renders `TopDebtorsCard` before the day-and-month card (spec D5). | **Fixed.** Reordered «أكتر ناس عليهم فلوس» before «النهارده لحد دلوقتي» and the day-card rows. |
| 4 | The «الشهر ده مقابل اللي فات» delta line's plain caption colour was unasserted; a regression tinting the delta (green for a better month, red for a worse one) would not be caught. | **Fixed.** The delta-wording test now asserts both «أكتر بـ 200» and «أقل بـ 200» read in `onSurfaceVariant`, never a tone. |

## Rejected

None. The sceptic confirmed all three important findings as real (downgrading two in severity) and overturned none.

## Deferred (minor)

- **A losing month shown by colour alone** (minor #2). Spec D4 deliberately chose this — the net-profit
  row above teaches the red-means-loss reading, and `danger` is reserved for an actual loss — so a text
  loss marker needs a new string and a design call. The case worth the design owner's eye: `monthNet`
  −200 with `lastMonthNet` −500 gives a positive delta, so the subtitle reads «أكتر بـ 300» next to an
  unmarked trailing «200» — a screen-reader or colour-blind user is told the month is up and hears no
  loss (WCAG 1.4.1). Raised, not changed.
- **Not run here:** `flutter build` and device runs were out of scope for this run, so no APK was built
  and the app was not run on a phone. On the merged `test` branch the user builds the debug APK and
  checks in both languages: tap «بيع جديد» and «تسجيل دفعة»; sell كاش then آجل and watch the day split
  and the month comparison follow; tap a top debtor; resume after midnight and after a month's end; and
  confirm a backup restore moves last month.
