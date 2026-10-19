# Simplify — issue #34 (Home extras)

**Date:** 2026-10-18
**Scope:** `git diff 27-profits-today-this-week-and-this-month-01...HEAD` on
`34-home-extras-quick-actions-today-so-far-top-debtors-this-month-vs-last`, without generated files,
ARB files and docs.
**Method:** one cleanup pass over the whole branch diff (reuse, duplication, dead code, idiom),
reviewed with a stronger model, then applied. Every change keeps behaviour; `dart format` and
`flutter analyze` are clean and `flutter test` passes 1418/1418 before and after. The code lost 17
lines net and gained one test-support helper.

## Applied

| Finding (angle) | Change |
|---|---|
| The one-open-invoice debtor `Statement` was built by three local helpers — `_owes(id, pounds)` (cubit test), `_owes(id, name, pounds)` (card test) and `_debtor(id, name, pounds)` (view test), the last two byte-identical (reuse, duplication) | One `sampleDebtor({id, name, pounds})` in `test/support/debts.dart`, its name defaulting to `sampleCustomer`'s so the cubit test's nameless calls stay equal. The three locals are gone; the dedup orphaned `money.dart` and `support/sales.dart` in the card test and `support/sales.dart` in the view test — removed |
| `TopDebtorsCard`'s `pump` test helper carried `debtors` and `locale` parameters that no call ever passed (dead code) | Reduced to `pump(WidgetTester tester)`; it builds the card from `_top` and lets `testApp` default the locale to Arabic |
| `_emitLoaded` wrote the month `Profit` fold twice — once `!isBefore(thisStart)` for `monthNet`, once `isBefore` for `lastMonthNet` — the same eight lines with the predicate flipped (duplication) | One local closure `netWhere(keep)` folds `monthSales`/`monthExpenses` on a date predicate; `monthNet` and `lastMonthNet` pass the two sides of the boundary. The boundary tests pin both sides |
| `TopDebtorsCard.onOpen` was typed `void Function(Statement)` — the only such field in `lib/`; every comparable callback (`onReactivate`, `onSelected`, `onSegmentChanged`, …) is a `ValueChanged<T>` (idiom) | `ValueChanged<Statement>` |

## Skipped

- **Sharing the `GoRouter` + `MultiBlocProvider` setup across `home_view_test`'s four routed
  tests.** `new_product_view_test` does use a local `pump` that builds its router, but that helper
  hardcodes the one route set every test there shares. `home_view_test`'s four routed tests each
  register different destinations (`/new-sale`+`/debts`, `/customer-statement`, `/profits`,
  `/products`), so a helper would have to take the routes as a parameter. Two of the four («عرض
  الكل», `/profits`) predate the branch — it added only one `ensureVisible` line to each — and are
  written inline, so the branch's two new routed tests (quick actions, the top-debtor row) are kept
  inline to read like the routed tests already beside them in the file. A helper used by only the
  two new ones would split the file between two styles; extending it to all four would rewrite the
  two tests the branch otherwise left alone.
- **Reusing a loss-wording helper for the `homeLastMonth` meta string.** No such helper exists:
  profits composes its loss through `MoneyText` (`loss ? -net : net` with a `danger` tone), not as a
  `String`, so there is nothing to reuse. Home's «{profitsLoss} {abs}» string is the smallest
  correct form for an ICU `{net}` placeholder.
- **Collapsing `_watchDay` and `_watchMonths` into one subscribe helper.** `_watchDay` is #27 code,
  and a shared helper needs setter callbacks for the four held fields — more indirection than it
  removes, for two readable callers.
- **Deriving the month partition from `_month` instead of a separate `_thisStart`.** `_month` is #18
  code that drives the customers watch; reusing it would couple the partition boundary to that watch.
- **A `Money` sum extension for the `todayCash`/`todayDebt`/`debt` folds.**
  `fold(Money.zero, (sum, x) => sum + …)` is the codebase-wide money-sum idiom (14 call sites); an
  extension would be a `core/` change beyond this diff.
- **Folding the net- and month-row trailing into a helper.** The `loss ? -x : x` /
  `tone: loss ? danger : null` pattern is #27's exact `MoneyText` idiom, used app-wide; a signed
  `MoneyText` would be a kit change outside the diff, and D5 keeps #27's net row byte-identical.
- **Renaming the cubit test «… retry subscribes all five».** The branch renamed its siblings to
  "seven" but left this one; its body verifies five of the now-seven streams (the new-day-relevant
  ones), so "seven" would overclaim and adding the two month verifications is new coverage, not
  simplification. The name line is not in the branch diff. Left, flagged here.
