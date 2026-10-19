# Restock (توريد) — simplify pass

Target: `main...restock` · `/simplify` (4 cleanup agents: reuse / simplification / efficiency / altitude) · 2026-10-19

Quality only — no correctness hunting (that was `/code-review`). The four agents converged on the new
feature's cubit/view; findings were mutually compatible and applied as one coherent refactor.

## Applied

| # | angle | finding | fix |
|---|---|---|---|
| 1 | altitude (root cause) | The "add at least something" rule was a **cross-field invariant mis-keyed** under `errors[addedSealed]`, which forced the one-directional `if (field == loose) remove(addedSealed)` special-case and rendered «زوّد كمية أول» under the sealed box even for a litre sale. | A form-level **`RestockState.quantityError`** slot, cleared on every `fieldChanged`, re-validated in `submit`, shown under the «الوارد» `SectionHeader` (the `CollectionCubit.amountChanged` clear-on-edit precedent). The `loose` special-case is gone. |
| 2 | simplification + altitude | The same quantities were **parsed twice** — in the `RestockState` getters (for the preview) and again in the cubit's `_whole`/`_loose` validators. | `addedSealed`/`addedLooseMl` are now `int?` getters (0 empty, null invalid) — the single parse path. `submit` reads them (null → `invalidNumber`); `_whole`/`_loose` deleted; `_cost` kept (it alone needs empty → `required`). Mirrors `NewProductState.sizeMl`. |
| 3 | simplification | The `addedRequired` guard restated the null checks via `containsKey` + `?? 0`. | Collapsed to `addedSealed != null && addedLooseMl != null && addedSealed + addedLooseMl <= 0`. |
| 4 | simplification | The `notFound` and load-failure `switch` arms differed only by message. | Folded into one `_ when product == null` arm; the message is chosen by `status`. |
| 5 | efficiency | `buildWhen` compared `Map != Map` (identity, always true) + always-fresh maps, so the **whole form rebuilt on every keystroke** — the "wide BlocBuilder" smell the state-management rule names. | `fieldChanged` keeps the `errors` map identity when nothing is removed; `input` dropped from the body `buildWhen`; the «بعد التوريد» preview extracted into a `BlocSelector<_, _, (int, int)>` — now only the preview line rebuilds per keystroke. |
| 6 | reuse + altitude | Cost seed hand-rolled `(piasters / 100).round()`. | `piasters ~/ 100` — the house idiom (`sale_line_cubit`, `expense_cubit`, `collection_sheet`). |

Each applied change is covered by the existing cubit/view tests; the quantity-error move added one test
(`submitting with nothing added shows the quantity error`) and shifted two cubit assertions from
`errors[addedSealed]` to `quantityError`.

## Noted / not changed (KISS — raised, not pushed)

- **Used-oil "can't restock" is encoded as `notFound`** (`restock_cubit.load`) and separately hidden in the
  actions sheet. A `Product.canRestock` getter would be one source, but with two call sites on a plain bool,
  KISS wins — deferred ([[no-over-engineering-in-oil]]).
- **`litresToMl` cross-feature** — the `(litres*1000).round()` conversion recurs across products (new-product
  + restock). A shared `DigitsInputFormatter.litresToMl` would unify it, but that's a pre-existing,
  cross-file refactor outside this diff — left for a dedicated change.
- **`LowStockCard.onTapProduct` nullable** — confirmed correct (three test callers omit it); kept nullable.
- **`product_actions_sheet` returns an enum, the view dispatches** — confirmed at the right seam
  (`architecture.md`: a sheet returns its outcome, the view navigates); not changed.

Reports live beside the `/code-review` findings at `docs/review/2026-10-19-restock-code-review.md`.
