# Code review — issue #6 (data layer and Products)

**Date:** 2026-10-04
**Scope:** `b0e8513..9add704` on `6-data-layer-local-database-models-and-repositories` — the Drift
database, `guardStream`, `DatabaseFailure`, the Products feature (04, 05), `AppListTile.onLongPress`,
`AppFormat.dayMonth`, strings and docs.
**Method:** one fresh reviewer on the most capable model, against the spec, the plan and its Review
Focus, with the executor's rulings. It ran `flutter analyze` (clean), `flutter test` (434 passed) and
`flutter build web` (compiles). Fixes landed in `5dc21d9`; the suite is 435/435 after them.
**Verdict:** ready to merge with fixes — no Critical findings; every Review Focus case has a test.

## Fixed

| # | Finding | Fix |
|---|---|---|
| 1 | `CLAUDE.md` described models two ways (manual JSON at lines 45 and 70, none at 96), and `/new-model` still taught JSON | Both lines and the skill describe plain `Equatable` models; JSON waits for a remote source |
| 2 | The Task 2 ruling said `DatabaseFailure` "rarely" shows on a device; it never does — `drift_flutter` runs SQLite on a background isolate, so every SQLite error is a `DriftRemoteException` → `UnknownFailure` | Spec, `CLAUDE.md` and the ruling say `DatabaseFailure` covers Drift's client-side errors and tests; the user sees the same "try again" either way |
| 3 | «لا، منتج جديد» dismissed by id; the spec says by identity, so a second stopped duplicate was offered again | Dismissal keyed on folded brand, grade and size; test "dismissing hides every stopped product with that identity" RED→GREEN |
| 6 | Date storage mode undecided (free now, a migration later) | D3 records Drift's default unix seconds |
| 7 | The 320 × 1.3 tests covered only empty states | They now expand the stopped card and show the form's errors and banner (passed first run: no layout defect) |
| 9a | `StreamTransformer<T, Either<Failure, T>>` spelled out a type inference reaches | Removed |

## Deferred (minor)

- A write snackbar can repeat after `Loaded → ProductsError → Loaded` with the same write status
  (only if a Drift watch errors and recovers).
- Retry on the products error view shows no loading state.
- The automatic-name hint is single-line and can clip a long brand.
- `StoppedProductsSection` reads `Localizations.localeOf` where `context.locale` exists; the form
  rebuilds on each keystroke to refresh the name hint.

## Set aside, with rulings

- The stopped card's header is a raw `InkWell`: the kit has no collapsible header, and `InkWell`
  gives focus, Enter and a screen-reader action.
- Long-press is unreachable by keyboard, and the ≤ 1 L → عبوة rule is inferred: both are with the
  design owner (spec D6 and Risks).
- `NewProductCubit.start()` ignores a failed read: the form still saves, without suggestions or
  the stopped-product offer.
- English copy, `guard()` catching `Error` (a known pre-existing issue), substring search (D5) and
  the whole-form rebuild stand as they are.
- iOS and web runtime, and the on-device run, are the user's gate before merge.
