# Code review — issue #10 (cleanup of #6 leftovers and stale docs)

**Date:** 2026-10-08
**Scope:** `164a11b` on `10-clean-up-6-leftovers-and-stale-docs` — the web leftovers, `pubspec.yaml`,
`CLAUDE.md`, five rules, the `new-view-model` and `new-screen` skills and the #6 spec.
**Method:** three fresh reviewers (accuracy against the code, completeness against the issue,
consistency between documents), each finding challenged by one sceptic. 10 findings survived, five
distinct defects; 2 were rejected. `flutter analyze` is clean and `flutter test` passes 433/433
(435 before, less the two web compile tests).

## Fixed in `48cf1d5`

| # | Finding | Fix |
|---|---|---|
| 1 | `state-management-patterns.md` still required `if (isClosed) return;` before every emit, including a leading loading emit; the rewritten skill and the Products Cubits check only after an `await` and inside `listen` | The rule takes the skill's wording: after an `await` and first thing in a `listen` callback |
| 2 | `new-screen` step 3 said the route is the `BlocProvider` boundary, then kept `_page(state, const XView())`, a bare view | One template: a root flow wraps the `BlocProvider` in `_page`, a tab root passes it as `_branch`'s view |
| 3 | The listener-driven resync sample still matched a signal state (`n is WellSaved`) the same file says the status field replaced | `listenWhen` compares `status` and fires on `saved` |
| 4 | `new-screen`'s `BlocBuilder` had no `buildWhen`, so every write status rebuilt the list | `buildWhen` on the list, as `ProductsView` does |
| 5 | `new-view-model` named `new_product_cubit.dart` as the form reference but required a sealed state | List states are sealed; a form state is one `final class` with `copyWith` and a status |

## Rejected

- "The prose says `status`, the sample says `write`": the field name is not a defect; the prose now
  says "write-status field (`write`)" anyway.

## Not in this PR

- The `new-feature` skill stays remote-first with its "do not use yet" note; it is rewritten once
  sales gives a second local-database feature.
- The doc comment in `guard.dart` stays (comments the user wrote are left alone).
- Deleting the untracked generated `ios/` and `macos/` folders and the merged local branches is a
  local step for the user; the auto-mode classifier blocked it.
