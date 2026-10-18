# Audit — debts/debts (المديونيات, frame 06)

Scope: Tab 4. Header SectionCard (total + customer count), AppSearchBar, sort note, DividedList of
DebtorTiles → statement (07). Before: `before/figma.png` only (one populated frame; no empty/loading/
error captures — those axes audited from code). Light only.

Built on the shared kit: `AppScaffold`, `SectionCard`, `AppSearchBar`, `DividedList`, `AppListTile`,
`MoneyText`, `CustomBadge`, `CustomEmptyView` — tile anatomy matches products (`meta` slot, scope goal met).

## P0 — blockers
None. Token-clean, danger money uses the red700 ink (AA), tiles clear 48dp, chevron auto-mirrors.

## P1 — fix before ship
| # | Area | Issue | Evidence | Fix |
|---|---|---|---|---|
| 1 | hierarchy | Header's two metrics compete: total is `MoneySize.xl` (bold28 amount) and count is `TS.bold28` — equal weight, so the headline "how much is owed" doesn't win. For a shopkeeper the EGP total is the hero; the count is context. | debts_view.dart:84,99 | Raise total to `MoneySize.xxl` and/or demote the count value to `TS.bold22`. Keep total leading (inline-start). |
| 2 | density/scannability | Tile shows only phone · invoiceCount. "Last activity" is already modelled (`lastPaymentText`, `Statement.payments` filled by `_fold` in `watchDebtors`) but unused — the one signal for who's gone quiet while owing. | debt_text.dart:18-29; debtor_tile.dart:25; debts_local_data_source.dart:16-23 | Add as the tile `meta` (slot products already uses): «آخر دفعة {day}» (arb:462) / fall back to «لسه مفيش دفعات» (arb:485). Existing data + copy — no new feature. |

## P2 — polish
| # | Area | Issue | Evidence | Fix |
|---|---|---|---|---|
| 3 | consistency | Same number is «إجمالي الديون» here but «الديون المستحقة» on home. | app_ar.arb:434 vs 556 | Pick one term across both tabs. |
| 4 | RTL/bidi + copy | Phone shown raw «01122334455» (isolated, not grouped) — harder to scan than brief's «010 1234 5678». Also the search hint «ابحث بالاسم أو التليفون أو اللوحة» is long; may truncate in the field at 1.3×. | debt_text.dart:15; app_ar.arb:438 | Group phone 3-4-4 at display only (keep stored raw); verify hint fit or shorten. |
| 5 | a11y boundary | `بدون تليفون` badge text is grey950 (passes easily), but its container tint = grey050 = the page bg, so on a white card the pill has no visible edge (~1.1:1 boundary). | debtor_tile.dart:22-24; app_tone.dart:18-25; custom_badge.dart | Cosmetic only; if touched, add the neutral `.border` (grey200) 1px outline. |
| 6 | a11y text | Sort note «مرتبين من الأعلى مديونية» is `TS.regular12` grey500 on the grey050 page ≈ 4.5:1 — passes by a hair; weakest text on screen. | debts_view.dart:64,117 | Leave, but don't shrink it further. |
| 7 | text scaling | Header `Wrap` stacks the two columns at 1.3× (total keeps `FittedBox`, survives). Tile `MoneySize.sm` has no FittedBox — name (`maxLines:2`) + badge + money crowd and the name truncates early. | debts_view.dart:72,82; app_list_tile.dart | Verify with `--scales 1.3`; consider name `maxLines:1` so money never clips. |

## Microcopy (ux-copy)
- «مرتبين من الأعلى مديونية» (arb:440), «مفيش ديون» (arb:442), «مفيش نتايج» (arb:62), «بدون تليفون» (arb:449),
  invoiceCount plurals (arb:241) — all on-voice, match «خالصة»/«قرب يخلص». Keep verbatim.
- Empty state is title-only («مفيش ديون»); no-debts is good news. One warm line per the empty-state pattern
  («كله متحصّل، مفيش عميل عليه فلوس» or similar) would soften it — optional, keep register.

## States coverage
loading = bare centered spinner (fine); error = `CustomErrorView` with retry=`cubit.watch` (good); two empties
modelled distinctly — feature-empty drops header+search (ScrollableCenter), search-miss keeps them. All correct.

## What works
- Pure kit reuse; zero raw hex; tile anatomy consistent with products (`product_tile.dart:27,31` — same AppListTile+meta).
- Danger tone carries header total and per-row balance via the 700 ink — AA-safe, no colour-only loss (every row
  is a debt, so red is systemic, not the sole signifier). `MoneyText` ships `moneySemantics`; tiles `MergeSemantics`.
- `AppIcons.forward` sets `matchTextDirection: true` — chevron correct in both ar and the en locale.
- Latin phone isolated via `AppFormat.isolate`; sorted largest-debt-first; two empties already distinguished.

## Skills used
design:design-critique · design:accessibility-review · design:ux-copy
