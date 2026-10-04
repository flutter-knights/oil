# Simplify — issue #6 (data layer and Products)

**Date:** 2026-10-04
**Scope:** `git diff origin/main...HEAD` on `6-data-layer-local-database-models-and-repositories`,
without generated files, ARB files and docs.
**Method:** four cleanup reviewers in parallel (reuse, simplification, efficiency, altitude), findings
merged, then applied. Every change keeps behaviour; `flutter analyze` is clean and `flutter test`
passes 435/435 before and after. The code lost 35 lines net, plus one new test helper.

## Applied

| Finding (angles) | Change |
|---|---|
| `ProductsCubit` refolded every product on status-only emits, three passes per stop; the view's `buildWhen` compared fresh lists by identity, so it never skipped (efficiency) | The filtered `active`/`stopped` lists are fields, recomputed only on a stream event or a search; write-status emits reuse them, so `buildWhen` now skips. An empty query skips the filter |
| The form parsed brand, grade and size in three places (view hint, match, validation), and built the automatic name in two (reuse, simplification, altitude) | `NewProductState.text(field)` and `sizeMl` parse once; one `autoName()` in `product_text.dart` serves `ProductText.title` and the hint. The hint and the match now share validation's rule that a size must be above 0 |
| `_matchFor` looped and folded each stopped product on every keystroke (simplification, efficiency) | Stopped products are a map keyed by folded identity, built once in `start()`; a match is one lookup |
| Which fields a sale mode uses was written in the view and in validation (simplification) | `NewProductState.shows(field)` names the rule once |
| `_number` looked up its label with a switch whose last arm only threw (simplification) | The label is a parameter |
| `fieldChanged` copied the errors map on every keystroke (efficiency) | It copies only when that field has an error |
| `StoppedProductsSection` read the language code by hand (reuse) | `context.locale` |
| The second loop over `MapEntry` in `initState` (simplification) | `_controllers.forEach` |
| Five test files repeated the stub, reset and in-memory database setup (reuse, simplification, altitude) | `initTestDependencies()` and `testDatabase()` in `test/support/dependencies.dart` |
| Router tests ended with `pumpWidget(SizedBox())` + `pump(Duration.zero)` to flush Drift's stream-cleanup timer (altitude) | `testDatabase()` sets `closeStreamsSynchronously: true`, which Drift provides for tests; the workaround lines are gone |
| A Mobil `ProductDraft` was written out in four test files; the repository mock was declared three times (reuse, simplification) | `sampleDraft()` and `MockProductsRepository` in `test/support/products.dart` |
| `testRouterApp` copied `testApp`'s text-scale builder (reuse, simplification, altitude) | One `_textScaled()` |
| Screen tests waited out the snackbar with a magic 4 seconds (altitude) | `settleSnackBar()` in `pump_app.dart`, also used by the snackbar's own test |
| View tests defaulted to `const Locale('ar')` (reuse) | `AppLocales.arabic` |

## Skipped

- **DI back to one lazy line** (`database ?? AppDatabase()`): the eager registration of a test
  database is what lets `sl.reset()` close it; the lazy form left it open and Drift warned
  "created multiple times" across tests.
- **A `TypeConverter<Money, int>`**: right once a second table has money; one table today.
- **`SectionHeader(onTap:, expanded:)` or a collapsible `DividedList`**: one caller; the kit admits
  a widget on its second.
- **A lazy product list**: it would need a kit change (`DividedList` is a `Column`); the reviewers
  agreed to profile first.
- **Merging the `whole` and `millilitres` validators into one `num` helper**: every caller would then
  need `.toInt()`, which reads no simpler.
- **Making `AppAutocompleteField.onSelected` optional**: a kit API change outside this diff, for one
  redundant callback.
- **A shared Cubit-test settle helper**: the waits are one line each and in two files.
- **`saleModeChanged` clearing errors through `shows()`**: it would keep a still-visible price's
  error after a mode switch, which is a behaviour change.
