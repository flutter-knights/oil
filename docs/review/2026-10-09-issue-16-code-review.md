# Code review — issue #16 (debts and collections)

**Date:** 2026-10-09
**Scope:** `aea2f07..51c68f2` on `16-debts-the-debts-tab-customer-statement-and-collections-06-07`: the base helpers
(`dayMonthYear`, `relativeDay`, `FieldError.aboveRemaining`, `url_launcher` and `launchExternalUri`), the debts models
and `allocate`, the ledger and its two streams, `addCollection`, the repository and DI, the debts strings, 02's
«خالصة», the debts tab (06), the statement (07, 07c), the payment sheet (07b), `/customer-statement`, and the docs.
**Method:** before execution, the plan's 13 tasks were replayed in order in one clean worktree (every edit matched,
886 tests green). Each task then had a fresh implementer and a fresh reviewer (spec and quality); the data layer, the
strings, the Cubits with validation and every screen were reviewed on the most capable model. Then came a whole-branch
review: four reviewers on the most capable model, one per angle (correctness and data, UI/RTL/kit/accessibility,
tests, spec and conventions), with a sceptic challenging each one's findings. `dart format` is clean, `flutter
analyze` is clean, `flutter test` passes 898/898, and the debug arm64 APK builds.
**Verdict:** ready to merge. The correctness angle found nothing; one Important finding (UI) was fixed, and the
useful minors with it.

## Per-task reviews

12 of 13 tasks passed their first review. Task 11 (the payment sheet) took one fix round:

| Task | Finding | Fix |
|---|---|---|
| 11 (07b) | Editing the amount while the payment saved crashed the sheet's listener (a cleared field) or popped an amount other than the one saved (a typed number or a pill), so the snackbar could announce the wrong figure (plan-mandated) | `CollectionCubit.amountChanged` ignores input while busy, and the sheet disables its field and pills; a Cubit test and a sheet test hold the save open and edit |

## Whole-branch review — fixed in `51c68f2`

| # | Finding (angle) | Fix |
|---|---|---|
| 1 | **Important.** The statement's header showed a phone typed with spaces or «+» reversed in Arabic («5678 234 101 20+»); 06 isolated the same value (UI) | The header isolates the phone; a test pins a spaced «+» phone and the dial |
| 2 | A history row was two screen-reader stops (UI, downgraded) | Each row is one `MergeSemantics` stop |
| 3 | A long plate squeezed «فاتورة 1042» to a sliver and overflowed at 320/1.3x (UI) | The card's title and plate badge sit in a `Wrap`, so the plate drops below |
| 4 | English «Remaining» ellipsized in its tile at 1.3x; «… left» named two different amounts on one 07b row; "Last payment Today" (UI) | "Due", "{day} · {amount} due", "Last payment: {day}" (Arabic unchanged) |
| 5 | The debt-then-name order and the same-second id order were not pinned by any test that could fail (tests) | The fixtures now oppose the fold order; a final `customer.id` key fixes equal debts with equal names |
| 6 | The pill's busy guard and the launcher's mode were not observable in their tests (tests) | The sheet test checks the field stays empty; the launcher test is named for what it checks |
| 7 | `localization.md` stated the card date rule more broadly than spec D7 (conventions) | Scoped to the statement card and the paid-off row |

Parked minors folded into the same commit: one `0 < amount ≤ remaining` bound in `CollectionCubit` instead of two;
an Arabic-Indic amount test; a payment whose rows are not adjacent in the ledger; `addCollection` for an unknown
customer and for nothing open; the statement stream staying alive past an unknown id; a full-stack test that closes
two invoices (the plural snackbar, the caption gone); the spec's `_PaymentProgressBar` name.

## Rejected

- «The same-second order is unpinned» as a new finding: it was parked in Task 3 and fixed in this wave.
- «The device run and CI have not happened»: both follow this review (the PR's CI, and the user's phone run).

## Rulings taken during the run

- `_ledger()` returns a raw `JoinedSelectStatement`: drift 2.35.1's `join` is raw-typed. The spec was corrected.
- On Android `launchUrl` throws `ACTIVITY_NOT_FOUND` when nothing can dial; `launchExternalUri` treats a throw and a
  `false` alike. The spec was corrected.
- `DebtsCubit` clears its search when the list empties or the stream fails, because the search bar unmounts with the
  list; otherwise 06 would read «مفيش نتايج» with nothing typed.
- A cash-only customer's statement stream emits an empty statement; only an unknown id errors.
- «تسجيل دفعة» and the allocation caption sit inside the summary card, as frame 07 draws them.
- Commits name the model that wrote them in their `Co-Authored-By` line.

## Deferred (minor)

- On 06, a customer with no phone and a seven-figure debt at 1.3x text keeps only a few pixels of their name: the
  badge sits beside the name and `AppListTile`'s trailing money is unbounded. A kit-level fix.
- A plate longer than about 30 characters still overflows `CustomBadge` at 320/1.3x; the badge never wraps.
- An 18-digit amount overflows `int` when multiplied into piasters (`DigitsInputFormatter.wholeNumber` →
  `Money.pounds`); the expense sheet shares the path. A digit cap belongs in the shared input.
- `DebtsCubit.search` while in error stores the query (unreachable from the UI).
- The `url_launcher` channel mock was verified on macOS; CI on Ubuntu runs the same tests.
- Still with the design owner: «اختيار فاتورة معينة», voiding or editing a payment, the snackbar in place of 07c's
  banner, the caption rule, and «آخر دفعة» without the colon.
- Not run here: the on-device check in both languages (a part-paid آجل sale, a collection that closes one invoice and
  leaves another, one that clears the customer, a customer without a phone, a dial, opening an invoice from a card,
  and 02 showing «خالصة»).
