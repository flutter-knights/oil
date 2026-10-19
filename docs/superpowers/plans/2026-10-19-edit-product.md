# Edit product (تعديل المنتج) Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:executing-plans. Steps use checkbox syntax.

**Goal:** A تعديل screen that edits a product's identity/prices/threshold/barcode and reactivates a stopped product, built from the new-product-B form seeded from a real `Product`.

**Architecture:** MVVM. `EditProductView` → `EditProductCubit` → `ProductsRepository.getById`/`update`/`reactivate` → `ProductsLocalDataSource.update` → Drift. New `/edit-product` route. No schema change (UPDATE of editable columns only).

**Spec:** `docs/superpowers/specs/2026-10-19-edit-product-design.md`

## Global Constraints
- MVVM boundaries, `guard()` in repo, `if (isClosed) return;` after awaits, no comments, type inference, Arabic-first ARB (`flutter gen-l10n`), kit widgets only, `MaterialPage` routes, both `flutter analyze` and `flutter test` clean. Money is piasters (`Money.pounds`).

## Review Focus
- **Own-barcode not flagged:** editing a product and re-saving its unchanged barcode must NOT raise `barcodeTaken` (its own code is excluded); another product's code must. (Task 2.)
- **Stock/cost untouched:** `update` must never write `cost`/`sealedQty`/`looseMl`/`usedOil`/`stoppedAt` — a round-trip edit leaves stock and cost exactly as they were. (Task 1.)
- **Used-oil shape:** a used-oil product edits name + container + سعر الجركن only; no barcode/saleMode/stock fields render. (Task 2/3.)
- **Dirty-gate:** footer disabled until a field changes; a pristine stopped product shows reactivate as the only live action. (Task 3.)
- **Locked fields read-only:** `sizeMl` and `saleMode` cannot be changed. (Task 3.)

---

### Task 1: `ProductsLocalDataSource.update` + `ProductsRepository.update`

**Files:** modify `products_local_data_source.dart`, `products_repository.dart`; test both data tests.

**Interfaces — Produces:**
- `ProductsLocalDataSource.update(int id, ProductDraft draft) -> Future<void>` — one `db.update(products)..where(id)` writing ONLY name, brand, grade, sizeMl, saleMode, wholePrice, literPrice, minSealed, barcode (Value()-wrapped). Never cost/sealedQty/looseMl/usedOil/stoppedAt.
- `ProductsRepository.update(int id, ProductDraft draft) -> Future<Either<Failure, Unit>>` — `guard(() => local.update(...).then((_) => unit))`.

- [ ] Write failing data-source tests: `update changes identity/prices/threshold/barcode but keeps stock and cost` (add `_mobilSuper`, update with a draft carrying different name/brand/prices/minSealed/barcode AND different cost/sealedQty, read back: editable fields changed, `cost`/`sealedQty`/`looseMl` unchanged); `update clears a barcode to null`.
- [ ] Run → FAIL (undefined). Implement. Run → PASS.
- [ ] Repo tests: `update` returns `Right(unit)` forwarding args; a throw → `Left(DatabaseFailure)`. Implement via `guard`.
- [ ] `flutter analyze` + commit.

### Task 2: `EditProductCubit` + `EditProductState` + ARB

**Files:** create `view_model/edit_product_cubit.dart`, `edit_product_state.dart`; modify both ARBs; test `edit_product_cubit_test.dart`.

**Interfaces — Produces:** `EditProductState` (`final class` Equatable + copyWith): `product` (the seeded `Product`), `input` (`Map<ProductField,String>` — reuse the existing `ProductField` enum from new_product_state), `saleMode`, `errors`, `brands`, `status` (`editing|inProgress|saved|reactivated|failed`), `failure`, getters `isBusy`, `isDirty`, `shows(field)` (used-oil shape like `NewProductState.shows`). `EditProductCubit({required ProductsRepository repository})` with `load(int id)` (getById → seed input from product, collect other barcodes minus this id, brands), `fieldChanged`, `submit()` (validate → `update`), `reactivate()`.

- [ ] ARB keys from the spec; `flutter gen-l10n`.
- [ ] Failing cubit tests (mocktail + the `Duration.zero` flush idiom): `load seeds the form from the product`; `submit saves the edited draft and emits saved`; `re-saving the product's own barcode does not raise barcodeTaken`; `another product's barcode raises barcodeTaken`; `a used-oil product exposes only name/size/wholePrice`; `isDirty is false until a field changes`; `reactivate calls repository.reactivate and emits reactivated`; `a failed update emits failed`.
- [ ] Run → FAIL. Implement (mirror `NewProductCubit` validation + `_barcodes` seeded minus this id; `update` instead of `add`; seed `input` from the product; `isDirty` = input differs from the seeded snapshot or saleMode changed — but saleMode is locked so only input). Run → PASS. analyze + commit.

### Task 3: `EditProductView`, `/edit-product` route, DI, `CustomSegmentedControl(enabled:)`

**Files:** create `view/edit_product_view.dart`; modify `app_routes.dart`, `app_router.dart`, `products_di.dart`, `core/widgets/custom_segmented_control.dart`; test `edit_product_view_test.dart`, `app_router_test.dart`, `custom_segmented_control_test.dart`.

**Interfaces:** `AppRoutes.editProductPath = '/edit-product'`; `CustomSegmentedControl(enabled: bool = true)`.

- [ ] `CustomSegmentedControl`: add `enabled` (default true); when false, every segment `onTap` is null and the control dims (wrap in `Opacity`/`IgnorePointer`). Failing kit test: a disabled control does not call `onSegmentChanged` on tap. Implement. Gallery unaffected (default true).
- [ ] DI factory `EditProductCubit`; route with `redirect` guard + `BlocProvider(create: sl<EditProductCubit>()..load(id))`.
- [ ] Failing view tests (testRouterApp): `seeds fields from the product`; `sizeMl and saleMode are read-only`; `a stopped product shows the reactivate callout`; `saving pops with the success snackbar`; `used oil shows the reduced form`. Router tests: `/edit-product` redirect + positive (mirror the restock router tests).
- [ ] Implement the view (reuse new-product-B body seeded; locked sizeMl via `enabled:false`, saleMode via the new flag; read-only stock row; reactivate `CalloutPanel`; dirty-gated `FormFooter`; saved/failed/reactivated `BlocListener`). Run → PASS. analyze + commit.

### Task 4: actions-sheet تعديل row + docs

**Files:** modify `view/widgets/product_actions_sheet.dart` (+ its test), `products_view.dart` wiring, `CLAUDE.md`, routing rule.

- [ ] `ProductActionsSheet` gains a تعديل action (`ProductAction.edit`) for both active and used-oil products; `products_view._openActions` routes it to `/edit-product`. Failing tests: the menu shows تعديل; tapping it navigates to EditProductView. Implement.
- [ ] Update `CLAUDE.md` (edit now built) + routing rule root-flow list (`/edit-product`).
- [ ] Full `flutter analyze && flutter test` clean. Commit.
