# Recount (جرد) — code review

Target: `edit-product...recount` · Reviewer: `/code-review` (max effort) · Date: 2026-10-20

8 findings. Findings 1–3 correctness, 4–7 cleanup/convention/doc, 8 a ruling. All referenced symbols
compile; the gap the correctness findings live in was an untested negative-stock path.

| # | severity | file | finding | status |
|---|---|---|---|---|
| 1 | important | `recount_state.dart` | `countedSealed` lacked the `< 0` guard its sibling `countedLooseMl` has — a seeded negative could be written straight back. | **fixed** (guard added) |
| 2 | important | `recount_state.dart` / `recount_cubit.dart` | A **negative** product dead-ended: counts were seeded verbatim (`-2`), so `countedLooseMl`→null, `hasChange`→false, Save disabled, «nothing will change» shown — for the exact case recount exists to fix. | **fixed** (seed clamps negatives to 0 → opens clearable, saves non-negative) |
| 3 | important | `recount_view.dart` | A load failure rendered as permanent «not found» with no error surfaced (same shape restock had). | **fixed** (not-found vs failed distinguished; inline specific failure) |
| 4 | minor | `recount_cubit.dart` | `_seed` used stringly-typed `saleMode.name != 'whole'` instead of `SaleMode.whole`. | **fixed** |
| 5 | minor | `recount_view.dart` | Body `BlocBuilder` included `input`, so the whole form rebuilt per keystroke (restock keeps input out and isolates the preview in a `BlocSelector`). | **fixed** (preview → `BlocSelector`; `input` dropped from body `buildWhen`) |
| 6 | minor | `recount_view.dart` | Seeded sealed value wasn't grouped via `DigitsInputFormatter.grouped` (a ≥1000 seed showed ungrouped until edited). | **fixed** |
| 7 | minor | `CLAUDE.md` | Cited a recount spec/plan that didn't exist on the branch. | **fixed** (wrote `docs/superpowers/{specs,plans}/2026-10-19-recount*.md`) |
| 8 | plausible/low | `recount_cubit.dart` | `_isLargeDelta` checks only sealed, so a large **loose-only** drop isn't guarded. | **ruling: intended** — the design's large-delta is sealed-focused; a loose-only guard is an owner call (noted in the spec's Out). |

Each correctness fix is pinned by a RED→GREEN test (negative-clear in the cubit test; load-failure in the
view test). Full suite green, `flutter analyze` clean.
