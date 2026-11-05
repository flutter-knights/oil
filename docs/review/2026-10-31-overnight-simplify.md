# Overnight branch — simplify

Target: `bf6bbeb..a920030` on `overnight/cost-validation-e2e-backup` · Reviewer: `/simplify` (reuse, simplification,
efficiency, altitude in parallel) · Date: 2026-10-31

Already deferred by the code review, not re-raised: `BackupStatusChip` repeating `CustomSegmentedControl`'s focus code,
and the `money()` closures in the new-product and edit Cubits.

## Applied

| # | angle | file | change |
|---|---|---|---|
| 1 | altitude + simplification | `product.dart`, edit and restock Cubits | The "an unchanged value is never checked" rule lived twice: edit's `changed()` closure and restock's `if (cost == product.cost) return`. It is now `Product.costAboveWith({cost, wholePrice, literPrice})`, which checks only what differs from the stored product. Edit passes its typed prices, restock its typed cost. Both closures and the pieces' `sizeMl: pieceSizeMl` are gone |
| 2 | simplification | `product.dart`, `new_product_cubit.dart` | `costAbove`'s `sizeMl` is optional and skips the litre check when null, so 05's `sizeMl ?? 0` and `sizeMl == null ? null : literPrice` pair is gone |
| 3 | simplification | `new_product_state.dart` → `new_product_cubit.dart` | The public `ProductFieldErrors` extension on a generic map had one user; it is a private extension in the Cubit, and `clearedBy` returns the map instead of `null`-when-unchanged |
| 4 | simplification | `app_format.dart` | `_latin` resolves the language itself; five callers stopped wrapping `_resolve` |
| 5 | simplification | `product_test.dart` | The `costAbove` group is one table of 11 cases; a `costAboveWith` group pins the exemption at the model |
| 6 | simplification | `home_header_test.dart` | Four pill-label tests are one table of 8 states, each checking that the other two labels are absent; the 48 dp button loop runs once per locale, not per label, since the chip never branches on its text |
| 7 | reuse + simplification | `home_view_test.dart` | Five copies of the router, three fakes and `MultiBlocProvider` block are one `pumpRouted(tester, routes, {state})`; the settings-tab test runs once, not per label |
| 8 | simplification | `edit_product_cubit_test.dart` | "puts each error on its own price" and "fixing one price keeps the other" are one test |
| 9 | simplification | `restock_cubit_test.dart`, `new_product_view_test.dart` | A `restocked()` matcher replaces the repeated `restock(any(), …)` in `setUp` and two `verifyNever`s; a `column(label)` finder replaces two inline ancestor finders |

## Skipped

- **One `BackupState` classification for the card and the pill** (altitude). The card on Settings reads «آخر محاولة نسخ
  ما نجحتش» for any failed health; the pill on home stays on «آخر نسخة …» when nothing waits. That is intended: the card
  reports the last run, the pill whether anything is at risk. Unifying them changes one of the two. Written into the spec.
- **Efficiency**: nothing worth a change. `_latin` costs no more than the `DateFormat` built per call before; the header's
  `buildWhen` already skips status-only emits (pinned by `same(header)`); `costAbove` runs on submit only.

Full suite 1840 green, `flutter analyze` clean.

## Third round: the late fixes

Target: `021023d..ff7bcad`, `lib/` and `test/` only. Four reviewers: reuse, simplification, efficiency, altitude.
Applied in `3b8ec7f`.

**Applied**
- **One millilitres reader** (reuse, altitude). `DigitsInputFormatter.millilitres` normalizes Arabic digits and `٫`,
  caps at nine whole digits and converts to millilitres. All five litre fields use it, keeping only their own sign check.
  It replaces `ff7bcad`'s `decimalNumber`, which left the ×1000 at every caller.
- **One cap** (simplification): `_limit` serves `wholeNumber` and `millilitres`, instead of `> 999999999` beside
  `>= 999999999 + 1`.
- **One active-identity set** (reuse, simplification). `activeOilIdentities` in `product.dart` builds 05's `_active` and
  تعديل's set; تعديل drops its own identity at load, so its save check is flat again.
- **`costAbove` in doubles** (altitude, a correctness note). A nine-digit litre price times a 100,000 L size wrapped
  int64 and blamed the cost, which is the symptom `edcbbca` set out to end.
- **Tests**: the twin tests now pin each rule. The no-op `saleModeChanged` lines and the over-cap assertions that
  repeated their neighbours are gone.

**Skipped**
- **Every «تفعيل» path refusing an active twin** (altitude). That is Q5, the owner's call.
- **`money({positive})` versus a separate price closure** (simplification). The alternative repeats the `Money` mapping;
  kept as is.
- **Efficiency**: nothing worth a change.

Full suite 1863 green, `flutter analyze` clean.
