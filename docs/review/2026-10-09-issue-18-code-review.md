# Code review — issue #18 (home)

**Date:** 2026-10-09
**Scope:** `244327b..5b0abbb` on `18-home-today-debts-customers-and-low-stock-01`: `Product.isRunningLow`,
`watchMonthCustomers` on the sales data source and repository, home's strings, `HomeCubit` and `HomeState`, the hero
(`HomeHeader`) and «قرب يخلص» (`LowStockCard`), `HomeView` and the home branch, and the docs.
**Method:** before execution, the plan's 7 tasks were replayed in order in one clean worktree (every edit matched, 951
tests green). Tasks 1–3 (small, independent, fully specified) went to one implementer and one reviewer; Tasks 4–7
each had a fresh implementer and a fresh reviewer, the Cubit, the widgets and the screen on the most capable model.
Then came a whole-branch review: four reviewers on the most capable model, one per angle (correctness and lifecycle,
UI/RTL/kit/accessibility, tests, spec and conventions), with a sceptic challenging each one's findings. `dart format`
is clean, `flutter analyze` is clean, `flutter test` passes 957/957, and the debug arm64 APK builds (126.9 MB).
**Verdict:** ready to merge. The correctness and conventions angles found nothing; no Critical or Important finding
survived; the confirmed minors were fixed.

## Per-task reviews

5 of 6 dispatches passed their first review. Task 5 took one fix round:

| Task | Finding | Fix |
|---|---|---|
| 5 (the hero and the card) | The card's order test fed an already-alphabetical list, so a card that sorted by name would pass (plan-mandated) | A test hands the card an unsorted list and asserts that order; it fails against a sorting card |

## Whole-branch review — fixed in `5b0abbb`

| # | Finding (angle or task review) | Fix |
|---|---|---|
| 1 | After a stream error across the 1st, `HomeLoaded` could return with last month's customers and keep it until the next month change: `refreshDay()` compared the new day with the state's `today`, which the error path had already moved (Task 4 review) | `HomeCubit` remembers the month its customers stream watches and swaps when the day's month differs, even on a same-day resume |
| 2 | Each «قرب يخلص» row was three TalkBack stops: title, stock line, badge (UI) | Each row is one `MergeSemantics` stop |
| 3 | Home announced nothing when TalkBack landed on it: the M3 `AppBar` names the route on every other tab (UI) | The shop name is `Semantics(header: true, namesRoute: true)` on Android, as `AppBar` gates it |
| 4 | In landscape with a side cutout or three-button navigation the hero's text sat under it (Task 6 review) | `SafeArea(bottom: false)` inside the full-bleed fill; tests pin the top and side insets at the header and the screen |
| 5 | The low-stock partition was not pinned against a sort: Dart insertion-sorts lists of 32 or fewer (tests) | A 40-product case fails against a negative-first sort |
| 6 | `watch()`'s reset and `refreshDay()` keeping the same low-stock list were untested (Task 4 review) | A delivery between the failure and the retry; `same(before)` after a new day |

## Rejected

- «The live month tests read the clock twice and could fail across a month-end midnight»: a window of milliseconds,
  the same pattern as the accepted `watchDay` live test.

## Rulings taken during the run

- Tasks 1–3 went to one implementer and one reviewer as a batch.
- A threshold of 0 means "do not warn"; a negative product still shows (spec D3).
- «عرض الكل» wraps under the title at 2× text, where it actually wraps at 320 wide (from about 1.75×), not at 1.3×.
- `HomeError` keeps D7's "subscribe to nothing"; the stale-month case is closed by tracking the watched month instead.
- Commits name the model that wrote them in their `Co-Authored-By` line.

## Deferred (minor)

- The «3» count pill beside «قرب يخلص» is its own TalkBack stop, as `SectionHeader`'s badge is app-wide.
- A screen left in the foreground across midnight keeps the old date until the next resume, as 02's day does.
- `HomeHeader`'s header test table row in the spec does not list the new side-inset and `namesRoute` checks.
- Still with the design owner: what «العملاء · الشهر ده» counts (D2), the row order (Mobil 1 before Valvoline, unlike
  01's mock), the stock-line wording (D4), no backup pill and the full-bleed hero (D6), and the zero-debt tile (D8).
- Not run here: the on-device check in both languages (a cold start on home with light status-bar icons, a sale that
  drops a product to its threshold, a negative sale, a collection that clears a customer, «عرض الكل», and a resume
  after the date changes).
