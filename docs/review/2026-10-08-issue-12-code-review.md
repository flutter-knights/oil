# Code review — issue #12 (sales and expenses)

**Date:** 2026-10-08
**Scope:** `f4d1f3f..9fbfc13` on `12-sales-the-sales-tab-new-sale-and-expenses` — the six sales tables, the sale
transaction and stock rule, the sales tab (02), the expense sheet (02b), the new-sale screen (03), the add-item sheet
(03b), the shortage sheet (03c), the kit changes, grouping while typing, and the docs.
**Method:** each of the plan's 18 tasks had a fresh implementer and a fresh reviewer (spec and quality). The
riskiest tasks (data source, `NewSaleCubit`, the new-sale screen, grouping) were reviewed on the most capable model.
Then came a whole-branch review: four reviewers on the most capable model, one per angle (correctness and data,
UI/RTL/kit, tests and the deferred minors, spec and conventions), with a sceptic challenging each one's findings.
`dart format` is clean, `flutter analyze` is clean and `flutter test` passes 689/689.
**Verdict:** ready to merge. One Important finding, fixed; no Critical findings.

## Per-task reviews

17 of 18 tasks passed their first review. Task 14 (03b) took one fix round, which added a test for the safeguard that
drops a picked product when its name is edited. Each reviewer's ⚠️ items were closed by the controller re-running
`flutter analyze` and the full suite at that task's head.

## Whole-branch review — fixed in `4544c5d` and `9fbfc13`

| # | Finding (angles) | Fix |
|---|---|---|
| 1 | **Important.** `SalesCubit` read today once, at creation. On a phone left open overnight the tab kept yesterday as «النهارده», the next arrow stayed disabled, a sale saved in the morning did not appear in the list, and «+ مصروف» saved expenses on yesterday (all four angles) | Today comes from the clock in `_show` and `nextDay()`; `refreshDay()` moves to the new day (or keeps an earlier day the user is viewing), called on app resume through an `AppLifecycleListener` in `SalesView` and before the expense sheet opens. Four Cubit tests with a clock that passes midnight, two view tests |
| 2 | Each sale line's pencil read the same «تعديل الصنف», and the card's texts were separate screen-reader stops (UI) | `MergeSemantics` makes each line one stop that starts with the product and taps to edit; a test pins it |
| 3 | Review Focus 5's phone write-back echo was untested (tests) | A test echoes the matched phone back and checks it still follows the match |
| 4 | The cash-sale test never typed a plate, so «a كاش sale carries no plate» was untested (tests) | The test types a plate; the saved draft has none |
| 5 | «+ بيع جديد», the only way into 03, had no test (tests) | The router test opens `/new-sale` from the tab |

## Rejected

- «03b's «متاح» repeats `shortageFor`'s fold over earlier lines»: both go through the one `stockAfter` (spec D5); the
  loops differ in what they return.
- «The audit calls «النهارده»/«امبارح» strings in `DayNavigator`»: they are ARB keys it chooses; the meaning stands.

## Rulings taken during the run

- Task 14 reuses Task 11's `saveEdit`/`delete` and Task 16 reuses Task 12's `newSale`/`total` ARB keys.
- The framed stepper's track is white, as frame 03b draws a field, not the segmented control's grey.
- The add-item sheet's ✕ shows once a product is picked, as drawn; typed text clears with the keyboard.
- `NewSaleCubit.start()` passes only active products, so the add-item sheet does not filter them again.
- `FormFooter`'s leading summary got `heightFactor: 1` (it stretched a bottom bar to the full screen).
- The phone is never grouped while typing.
- Commits name the model that wrote them in their `Co-Authored-By` line.

## Deferred (minor)

- Tests that would be nice: the six foreign keys beyond two, Arabic plurals at 0/10/100 for line counts, a cash draft
  with `paidNow > 0`, a synchronous throw in `guardStream`, the bottle path and a raised price in 03b, the stale
  previous-day event in `SalesCubit`, the comma backspace in a real `TextField`.
- A phone kept in the foreground across midnight, or coming back from `/new-sale`, keeps the old day until the next
  resume or «+ مصروف»; an error retry after midnight keeps the old day.
- The edit form of an expense truncates a non-whole-pound amount (none exist: amounts are whole pounds).
- The new-sale view seeds its controllers without grouping; only a future «edit sale» would see it.
- The framed stepper needs a bounded width; `widgets.md` does not say so.
- Still with the design owner: the stop flow and the unit-noun rule from #6; no frame for restock, recount, product
  edit or voiding a sale.
- Not run here: the on-device check in both languages (clear the app data first; the schema stays at version 1).
