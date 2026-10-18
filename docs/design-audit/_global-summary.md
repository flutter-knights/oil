# Global summary — oil redesign audit

Roll-up across all five groups (**products, sales, debts, home, settings-hub**), 20 surfaces.
Sources: every `*/_summary.md`, `_groups/*/_summary.md`, `*/_components.md`, `components.md`, `tokens.md`,
and each `*/*/decision.md`. Skills: `design:design-system`, `design:design-handoff`. Brand fixed,
**light theme only**.

## Winners roll-up (family per group)

Families: **a** = dense/power-user · **b** = conservative («نفس الشكل، مظبوط») · **c** = bold rethink.

| group | surfaces | a | b | c |
|---|---|---|---|---|
| products | 3 | 1 | 2 | 0 |
| sales | 6 | 2 | 3 | 1 |
| debts | 3 | 2 | 1 | 0 |
| home | 1 | 1 | 0 | 0 |
| settings-hub | 7 | 4 | 3 | 0 |
| **total** | **20** | **10** | **9** | **1** |

Pattern holds across groups: **a** wins the dense list/ledger tabs and the dense backup sheets; **b**
wins the forms and confirm sheets; **c** wins once (sales/invoice, chrome-only Share-primary). Groups
mix families coherently because surfaces share the **kit**, not a family.

## Effort roll-up

| effort | count | surfaces |
|---|---|---|
| S | 13 | products/new-product, products/stop-product-sheet, sales/new-sale, sales/sale-line-sheet, sales/stock-shortage-sheet, sales/invoice, debts/collection-sheet, settings/settings, settings/shop-sheet, backup/backup-card, backup/backup-copies-sheet, backup/restore-confirm-sheet, export/export-card |
| M | 7 | products/products, sales/sales, sales/expense-sheet, debts/debts, debts/statement, home/home, backup/found-copies-sheet |
| L | 0 | — |

Net kit delta is **additive**: 2 promotions to core (StockPill, StatusRail), ~12 one-param/one-flag
extensions, 5 new `AppIcons`, 1 new util (`AppFormat.fileSize`), and feature-local row/card rewrites.
No structural new kit; no new theme.

## `--p-*` proposals

**None.** All 20 `decision.md` files report `proposals_used: []` / "none — code tokens only", and no
`variant-*.html` references a `--p-*` variable. The brand is fixed and every winner colour resolves to
an existing code `--c-*` token, so `tokens.md` › Proposed stays empty. No winner relies on any proposal.

## Cross-feature conflicts still open (recommended resolution)

Reconciliations the system has made but that need a yes at handoff (engineering/design, not the owner):

| # | conflict | recommended resolution | surfaces |
|---|---|---|---|
| 1 | **`CustomElevatedButton` busy look is app-wide.** Export's spinner-in-icon-slot + label-kept + per-tone disabled/spinner also re-skins the FormFooter save busy state in products/sales/debts, already signed off. | Adopt **once, app-wide** (additive, an improvement); **re-confirm** against the three prior save footers at handoff. | all save footers |
| 2 | **StockPill negative fill diverges.** home ships **solid** red; products/sales ship **container** (soft) for the same semantic. | Ship one widget with a `solid` bool; **keep home solid** as a triage-surface escalation (contract + ink otherwise identical), or unify to container — owner-facing as Q3. | products/products, sales/sale-line-sheet, sales/new-sale, home/home |
| 3 | **`MetricTile` blast radius.** sales §9 said "flag, don't remove — home + debts also use it"; both later dropped it. | Record true radius = **sales only**; keep the FittedBox flag for sales; **re-audit sales' bordered «مصروفات» total at 1.3×** (same non-wrapping-money shape home proved overflows). | sales/sales, sales/stock-shortage-sheet |
| 4 | **Success-badge ink.** debts §5/§13 put filled «خالصة»/«هتتقفل» in green700; sales §3 / home §7 / settings-hub §9 rule all filled badges ink `tone.onContainer` = grey950 (`app_tone.dart:39`). | **Filled success badge = grey950**; green700 only for unfilled success text. Corrected in `components.md` P2; change debts/statement + debts/collection-sheet. | debts/statement, debts/collection-sheet |
| 5 | **Outline `CustomBadge` "products-only".** sales §3 / settings-hub §9 call the outline variant products-only, but debts and home use it. | Outline variant is shared; its used-by includes **debts/debts** and **home/home**. Corrected in `components.md` P2. | products/products, debts/debts, home/home |
| 6 | **Trailing affordance.** sales #9: chevron=navigate, ⋮=action sheet; but `DebtLedgerRow` navigates **and** has a ⋮. | Rule: when both apply, **⋮ takes the trailing slot, chevron is suppressed, row-tap still navigates**. Added to `components.md` S4. | debts/debts |
| 7 | **`SectionHeader` trailing count-badge slot** — core or feature-local (home is the only consumer today). | Add to **core** `section_header.dart` (additive, backward-compatible — same pattern as FormFooter's `primaryTone`). | home/home |
| 8 | **Header term** «إجمالي الديون» (06/home X10) vs the task-quoted «الديون المستحقة». | Use **«إجمالي الديون»** — unifies with debts `TotalHeroHeader` and nav «المديونيات». Changing home's string is a home-feature edit; flag before shipping. | home/home, debts/debts |
| 9 | **Pending tone split.** home chip stale = warning/amber; backup card same-session = info/blue. | Sanctioned **by staleness**: **info** while same-day, **warning** once stale overnight — two distinct states; the card is the detail, the chip the glance; settings drops the app-bar chip so they never contradict. | home/home, backup/backup-card |

## Open questions for the shop owner (≤12)

Each tagged with the surfaces it blocks. **Q0 is first and over-arching.**

| Q | question | blocks |
|---|---|---|
| 0 | **Scope: the audit predates issues #26–#29.** These mockups are the pre-#26..29 main — they have **no profit row/profits screen, no barcode field or scan, no WhatsApp control, and no used-oil product**. Do these redesigns ship as-is and the four newer features get a follow-up pass, or fold them in now? (Natural fits: a 3rd MetricLedger row → `/profits`; a WhatsApp control beside Share; the barcode field/scan on the forms; the no-stock used-oil row; `DayNavigator` now wraps `PeriodNavigator`.) This also **moots sales/invoice Print-vs-Share**: current main has no printer and sends on WhatsApp, so **ship Share**. | home/home, sales/invoice, debts/statement, products/products, products/new-product, sales/sale-line-sheet, sales/sales |
| 1 | **Debt header term:** confirm **«إجمالي الديون»** over «الديون المستحقة» across tab 06, home and nav. | home/home, debts/debts |
| 2 | **Empty active search:** when the النشطة search returns nothing but a stopped product matches, auto-select the «الموقوفة» segment, or leave the owner to switch manually? (The `CustomElevatedButton` busy-look approval is engineering, not owner — see conflict 1.) | products/products |
| 3 | **Negative StockPill fill:** unify to soft **container** across all three groups, or keep home's **solid** red as a triage escalation? | products/products, sales/sale-line-sheet, sales/new-sale, home/home |
| 4 | **Backup pending tone:** confirm same-day = **info** and overnight-stale = **warning** are two states, and the home-chip gate `linked && pending && lastBackupAt < today`. | home/home, backup/backup-card |
| 5 | **found-copies overwrite verb:** «انسخ الموبايل ده بدل الأقدم» (~27 chars) won't fit beside «استرجاع نسخة» at 1.3× — shorten the verb (recommended) or accept a single-consumer stacked footer? | backup/found-copies-sheet |
| 6 | **Undo snackbar:** build the faster «اتوقف · تراجع» / «اتشال · تراجع» undo (needs a `CustomSnackBar` action slot) now, or keep the destructive confirms only? | products/products, sales/expense-sheet |
| 7 | **⋮ affordance:** its menu holds one action today (stop) / two (collect+call) / edit+delete — keep the kebab (room to grow) or a verb-specific glyph? | products/products, debts/debts, sales/expense-sheet |
| 8 | **P0 piaster rounding:** keep `allowDecimal` + «كل المتبقي» filling the exact `remaining` (so a piaster balance can reach «خالصة»), or round the ledger to whole pounds? Affects data, not just UI. | debts/collection-sheet, debts/statement |
| 9 | **«آجل» metric + مصروفات tile:** `debtCount` counts paid-off خالصة credit sales (count can exceed amber rails) — keep? And confirm the «مصروفات» tile shows the day's **total** (quiet) while rows show per-expense danger amounts. | sales/sales |
| 10 | **Cash-sale customer:** `_validate` forces `customerName` required even on a cash sale — allow a blank/«نقدي» customer? (A cubit/validation data change, flagged not built.) | sales/new-sale |
| 11 | **New ARB copy — confirm the Egyptian register (one bundle):** segments «النشطة»/«الموقوفة»; negative «سالب … · راجع العدّ»; debts «خالص الحساب», sort «الأعلى مديونية»/«آخر دفعة», «{amount} ج.م على فاتورة {number}», «دفع {paid} من {total}»; home «اشتروا الشهر ده», «كله تمام»/«مفيش حاجة قربت تخلص»; backup «اربط Google Drive», «في تغييرات لسه ما اتنسختش», confirm «رجّع النسخة» vs noun entry «استرجاع نسخة», and the **undrawn reversible `pending:false` restore-confirm copy** (no data-loss line); `exportNote` «كل زر بيعمل ملف Excel ويفتح المشاركة»; one `fileSize` string. | all surfaces with new copy (incl. backup/restore-confirm-sheet) |

## Unresolved (flag at build)
- **Conflict 3 (sales `MetricTile` at 1.3×)** is a recommendation, not a verified fix — the sales bordered «مصروفات» tile must be rendered at 1.3× before the FittedBox flag is called done.
- **Q8 (piaster rounding)** and **Q10 (cash-sale customer)** are data-model decisions outside the design pass — they change cubits/validation, not just widgets.
