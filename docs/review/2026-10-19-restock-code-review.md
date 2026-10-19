# Restock (توريد) — code review

Target: `main...restock` · Reviewer: `/code-review` (multi-agent, max effort) · Date: 2026-10-19

**Verdict:** no correctness or data-layer bugs; the data/cubit layer is sound (atomic transaction,
safe force-unwraps, `isClosed` guards, no aliasing). 6 findings, **no merge blockers** — a cluster of
input-field / validation / error-view UX defects on the new screen. Findings 1–5 were **fixed** in
commit `92858c8`; finding 6 is a deferred minor.

| # | severity | file | finding | status |
|---|---|---|---|---|
| 1 | important | `restock_cubit.dart` | A satisfied `addedRequired` error stayed stuck on the added-sealed field: `fieldChanged` cleared only the edited field's error, so typing a valid amount in the **loose** field left the stale «زوّد كمية أول» on the sealed field until the next submit. | **fixed** |
| 2 | important | `restock_view.dart` | The cost and added-sealed numeric fields omitted `allowDecimal: false`, so they accepted a decimal point (rejected only at submit) and `_syncCost` forced the caret to the end on every cost keystroke (two emits per keystroke, no mid-string editing). | **fixed** |
| 3 | moderate | `restock_view.dart` | On a **load** failure the error body showed `genericError` while the status listener simultaneously fired a specific error snackbar — a double, less-specific report. | **fixed** |
| 4 | moderate | `restock_view.dart` | The not-found / load-failure `CustomErrorView`s were placed bare in the scaffold body (top-aligned, non-scrolling, overflow-prone at 1.3×) unlike every other screen, which wraps them in `ScrollableCenter`. | **fixed** |
| 5 | moderate | `restock_view.dart` | The not-found screen's button was labelled «حاول تاني» (retry) but navigated to the products tab, and `restockNotFoundHint` was defined but rendered nowhere (dead string). | **fixed** |
| 6 | minor | `restock_view.dart` | Spec D6 field adornments missing: no جركن/عبوة suffix on the added-sealed field, no «ج.م» prefix on the cost field. | **deferred** |

## Fixes (commit `92858c8`), each pinned by a RED→GREEN test

1. `fieldChanged` clears the shared `addedRequired` (keyed on `addedSealed`) whenever the loose field
   changes — `typing a loose quantity clears a stale addedRequired error`.
2. `allowDecimal: false` on the cost and added-sealed fields (grouped, stable caret, decimals rejected
   at the field) — `the quantity field rejects a decimal`.
3. The load-failure arm renders `failure.localized(l10n)` inline, and the status listener snackbars only
   when `product != null` (a save failure) — `a load failure shows the specific error, not the generic one`.
4. Both error arms wrapped in `ScrollableCenter` (applied with 3/5).
5. The not-found retry calls `cubit.load(id)` (honest retry); the dead `restockNotFoundHint` strings
   removed from both ARBs — `the not-found retry reloads the product`.

## Deferred (minor)

6. Field adornments — matches `new_product`'s cost field (no «ج.م») and needs a bare unit-word ARB key
   the app doesn't have; a one-line view change + one string when the design owner confirms.

Full suite after fixes: **1580 tests pass**, `flutter analyze` clean.
