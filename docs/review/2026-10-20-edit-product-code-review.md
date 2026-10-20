# Edit product (تعديل) — code review

Target: `main...edit-product` · Reviewer: `/code-review` (multi-agent, max effort) · Date: 2026-10-20

**Verdict:** no crash-class or data-corruption bug. The data-layer `update()` (editable columns only),
own-barcode exclusion, `Money.pounds` round-trip, the `sizeMl`/`saleMode` locks, and close-guarded async
all check out. 5 findings; 3 fixed on the branch, 1 ruling, 1 deferred.

| # | severity | file | finding | status |
|---|---|---|---|---|
| 1 | completeness | `edit_product_view.dart` | The stopped-product reactivate callout is unreachable in #37 alone — no stopped product can open the edit screen (stopped rows have only an inline «تفعيل»). | **ruling** — PR #39 wires stopped rows to the ⋮ menu → edit, delivering reachability; the stack ships it together. Callout stays. |
| 2 | important | `edit_product_cubit.dart` | Edit validated only barcode uniqueness, not identity, so editing brand/grade could silently create a duplicate `brand\|grade\|sizeMl` product (New Product's match/reactivate guard was bypassed). | **fixed** |
| 3 | important | `edit_product_state.dart` | `isDirty` compared the input/initial Maps with `!=` (reference identity), so reverting a field to its original value left the form dirty → an enabled save that issued a no-op `update()`. | **fixed** |
| 4 | minor | `edit_product_state.dart` | Dead `sizeMl` getter copied from `NewProductState` (drives New Product's match flow; unused here). | **fixed** (removed) |
| 5 | minor | `edit_product_cubit.dart` | `EditProductCubit`/`State` duplicate `NewProductCubit`/`State` (validators, `shows()`, `copyWith`, write-runner). | **deferred** — two separate screens with similar forms; a shared product-field base is a follow-up, not forced now (`no-over-engineering`). |

## Fixes (each pinned by a RED→GREEN test)

2. `EditProductCubit` keeps an `_identities` set (other non-used-oil products' folded `brand|grade|sizeMl`
   keys, excluding self) from `load`; `_validate` raises `FieldError.duplicateProduct` on the grade field
   when the edited identity collides — `editing to another product's identity raises duplicateProduct`.
   New ARB `fieldDuplicateProduct` «فيه منتج بنفس الماركة واللزوجة والحجم».
3. `isDirty` now compares the maps by value (length + per-entry) — `reverting a changed field clears isDirty`.
4. The dead `sizeMl` getter removed; suite proves nothing referenced it.

## Rulings / deferrals
- **#1** — reachability is delivered by #39 (stacked); the three PRs merge together. If #37 ever shipped
  alone, the callout would be dead until stopped rows get the menu.
- **#5** — accepted duplication between the New and Edit product cubits; revisit with a shared base only if a
  third product-form screen appears.

Full suite after fixes: `flutter analyze` clean; suite green.
