# Global summary — oil redesign audit

Roll-up across **all seven groups** — **products, sales, debts, home, settings-hub**, plus the second-wave
**inventory-maintenance** and **corrections** — **27 surfaces**. Sources: every `*/_summary.md`,
`_groups/*/_summary.md`, `*/_components.md`, `components.md`, `tokens.md`, and each `*/*/decision.md`. Skills:
`design:design-system`, `design:design-handoff`. Brand fixed, **light theme only**.

## Winners roll-up (family per group)

Families: **a** = dense/power-user · **b** = conservative («نفس الشكل، مظبوط») · **c** = bold rethink.

| group | surfaces | a | b | c |
|---|---|---|---|---|
| products | 3 | 1 | 2 | 0 |
| sales | 6 | 2 | 3 | 1 |
| debts | 3 | 2 | 1 | 0 |
| home | 1 | 1 | 0 | 0 |
| settings-hub | 7 | 4 | 3 | 0 |
| inventory-maintenance | 4 | 0 | 4 | 0 |
| corrections | 3 | 0 | 3 | 0 |
| **total** | **27** | **10** | **16** | **1** |

Pattern holds and sharpens: **a** wins the dense list/ledger tabs and the dense backup sheets; **b** wins the
forms and confirm sheets; **c** wins once (sales/invoice, Share-primary chrome). **Both second-wave groups are
all-B** — every new maintenance and correction surface is the kit-faithful extension, composing the shipped
winners with no new look. Groups mix families coherently because surfaces share the **kit**, not a family.

## Effort roll-up

| effort | count | surfaces |
|---|---|---|
| S | 17 | products/new-product, products/stop-product-sheet, products/product-actions-sheet, products/edit-product, sales/new-sale, sales/sale-line-sheet, sales/stock-shortage-sheet, sales/invoice, debts/collection-sheet, debts/void-payment, debts/choose-invoice, settings/settings, settings/shop-sheet, backup/backup-card, backup/backup-copies-sheet, backup/restore-confirm-sheet, export/export-card |
| M | 10 | products/products, products/restock, products/recount, sales/sales, sales/expense-sheet, sales/void-sale, debts/debts, debts/statement, home/home, backup/found-copies-sheet |
| L | 0 | — |

Net kit delta stays **additive**: **2 promotions to core** (StatusRail standalone; StockPill as a
`custom_badge` preset + a feature-local wrapper), ~14 one-param/one-flag extensions, **2 new feature-local
compositions** (`ProductActionsSheet`, `StockPreview`), 14 new `AppIcons` (5 first-wave + 9 second-wave, `lock` owner-gated), 1 util (`AppFormat.fileSize`), plus
the correction/maintenance data layer (by-id read + 5 writes, 5 new Cubits, 3 routes, 1 model, 1 model field,
`FieldError`/`Failure` additions). No structural new kit; no new theme.

## `--p-*` proposals

**None.** All **27** `decision.md` files report `proposals_used: []`, and **no** `variant-*.html` (original 20 or
the 7 new) references a `--p-` variable. The brand is fixed; every winner colour resolves to an existing code
`--c-*` token, so `tokens.md` › Proposed stays empty. **No winner relies on any proposal.**

## Cross-feature conflicts still open (recommended resolution)

Reconciliations the system has made that need a yes at handoff (engineering/design, not the owner):

| # | conflict | recommended resolution | surfaces |
|---|---|---|---|
| 1 | **`CustomElevatedButton` busy look is app-wide.** The export-card winner's label-kept + spinner-in-leading-slot + per-tone disabled/spinner (P7) re-skins every save footer. The 7 second-wave footers were drawn on the **pre-P7 kit** (their decisions ship "spinner-replaces-child", matching the current `custom_elevated_button.dart`) — they never read `components.md`, so they are not a ruling against P7. | Adopt P7 **once, app-wide** (additive, an improvement); **re-confirm across all save footers incl. the 7 new**, which inherit P7 when it ships. | all save/confirm footers |
| 2 | **StockPill source + negative fill.** Old merge said `new: stock_pill.dart`; inventory-maintenance C1 says a `custom_badge` preset behind a feature-local wrapper. Home ships **solid** red negative; products/sales ship **container**. | Adopt C1 (preset + wrapper) as the build shape; one widget with a `solid` bool, **keep home solid** as a triage escalation (owner Q4). | products/products, products/product-actions-sheet, sales/*, home/home |
| 3 | **`MetricTile` blast radius = sales only.** sales §9 said "flag, don't remove"; home + debts both dropped it. | Record true radius = **sales only**; keep the FittedBox flag; **re-audit sales' bordered «مصروفات» total at 1.3×** before calling it done. | sales/sales, sales/stock-shortage-sheet |
| 4 | **Success-badge ink.** debts §5/§13 put filled «خالصة»/«هتتقفل» in green700; the rule is filled badges ink `tone.onContainer` = grey950 (`app_tone.dart:39`). | **Filled success = grey950**; green700 only for unfilled success text. Corrected in `components.md` P2. | debts/statement, debts/collection-sheet |
| 5 | **Outline `CustomBadge` "products-only".** Earlier notes scoped it to products; debts/home/StockPreview use it. | Outline variant is **shared**; used-by corrected in P2. | products/*, debts/debts, home/home, products/restock+recount |
| 6 | **Trailing affordance (⋮ vs chevron).** A row that navigates **and** has actions. | **⋮ takes the slot, chevron suppressed, row-tap still navigates** (debts/debts, 02 sales row); a product row has no body destination so ⋮ + long-press are its triggers; a destructive action is never a bare chevron row. Settled across S4/X1/X2/X5/X13. | debts/debts, sales/sales, products/products, sales/invoice, debts/statement |
| 7 | **`SectionHeader` trailing count-badge slot** — core or feature-local. | Add to **core** (additive, backward-compatible). | home/home |
| 8 | **Pending tone split.** home chip stale = warning/amber; backup card same-session = info/blue. | Sanctioned **by staleness**: info same-day, warning once stale overnight; gate `linked && pending && lastBackupAt < today`; settings drops the app-bar chip so they never contradict. | home/home, backup/backup-card |
| 9 | **Caution glyph: triangle vs info.** Old merge reserved `AppIcons.warning` (triangle) for data-loss only and put warning confirms/callouts on `info`. But the shipped `stop_product_sheet` uses the **triangle**, and both new groups reuse it for warning confirms **and** warning callouts. | The **triangle = the caution glyph** (warning confirm headers + both warning callouts: restock negative-base, void-sale blocked) and still heads the danger data-loss callout; `info` is the quiet consequence glyph. This **reverses a deliberate prior ruling** (the old merge knew the stop sheet used the triangle and overrode it onto `info`); the new groups composed the unamended stop sheet. Keep the triangle (cheaper — the stop sheet stays unchanged); **needs a handoff yes**. Applied in `components.md` L13/S2. | products/stop + restock, products/recount, sales/void-sale |
| 10 | **Void header glyph.** void-sale's decision mixed **trash-2** (confirm) and **alert-triangle** (blocked); void-payment used **rotate-ccw**. | Unify **every** void header on **rotate-ccw** (undo reads right to the shopkeeper); retire **trash-2** to the expense record-delete; the alert-triangle lives inside the blocked **warning** callout only (corrections C5). | sales/void-sale, debts/void-payment |
| 11 | **Blocked-callout tone.** void-sale's blocked callout was drawn danger red, but it means "go undo the collection first" — the same shape as restock's **warning** negative-base. | Blocked callout = **warning amber**; the sheet **header stays danger** (corrections C10). | sales/void-sale |
| 12 | **`/edit-product` extra type** — `int id` vs a passed `Product` (C3 assumes `getById → null`). | Standardize on **`int id`** in `extra` (like `/restock`, `/recount`, `/invoice`); `getById` reads it. | products/edit-product |

## Unresolved (flag at build — eng gates, not owner Qs)
- **Conflict 3 (sales `MetricTile` at 1.3×)** — a recommendation, not a verified render; re-render before shipping the FittedBox flag.
- **void-sale sealed/loose per-line restore (void-sale decision Q4)** — whether the richer `StockPreview` restore list ships now or after the sealed/loose split settles is an **engineering** gate; the prose baseline `voidSaleBody*` ships first either way. Not an owner question.
- **Double current-stock on توريد (inventory-maintenance C6)** — design default: keep the header pill (subject anchor) **and** the preview «دلوقتي» (before→after); drop the header pill only if the owner finds it redundant.
- **Hard-delete vs `voided` flag** — schema v1 has no soft-delete column; the UI is drawn for a clean reversal either way (owner Q6 covers record retention).

## Open questions for the shop owner (≤14)

Each tagged with the surfaces it blocks. **Q0 is first and over-arching.** The ⋮-affordance question is closed
(inventory-maintenance C4); backup-tone and double-readout are design defaults (above), not owner Qs.

| Q | question | blocks |
|---|---|---|
| 0 | **Scope split.** The original **20** surfaces are the **pre-#26–#29** main (no profit row/screen, no barcode, no WhatsApp, no used-oil); the **7 new** surfaces target **current main** (`Product` has `usedOil` + `barcode`). Do the 20 ship as-is with a follow-up pass to fold in the four newer features, or fold them now? This **moots sales/invoice Print-vs-Share**: current main has no printer and sends on WhatsApp → **ship Share**, void via the app-bar ⋮. | home/home, sales/invoice, sales/sales, sales/sale-line-sheet, debts/statement, products/products, products/new-product |
| 1 | **`sizeMl` / `saleMode` in تعديل** — ship hard-locked (read-only + «مش بيتغير — مربوط بفواتير قديمة»), or owner-gated change-with-warning? They are referenced by old sale lines and the stock math. | products/edit-product |
| 2 | **Price bump on توريد** — cost-only on توريد with list prices edited only in تعديل (locked latest-price decision #5, recommended), or let توريد optionally update list prices too? | products/restock, products/edit-product |
| 3 | **Stopped products in توريد / جرد** — allow while stopped (`stoppedAt` untouched), or only after تفعيل from تعديل? (Used oil stays excluded from both regardless.) | products/restock, products/recount |
| 4 | **Negative StockPill** — unify the fill to soft **container** across all three groups or keep home's **solid** red as a triage escalation? And confirm the **negative pill taps straight to جرد** (fewest taps) vs opening the actions sheet. | products/products, products/product-actions-sheet, sales/*, home/home |
| 5 | **Collected آجل sale** — confirm the **hard block + undo-the-collection-first** (drawn), not a force-cascade. And voiding a collection: **any** collection or only the **latest** (a non-latest void re-opens an older invoice while later allocations stand)? | sales/void-sale, debts/void-payment |
| 6 | **Hard-delete vs `voided` flag** — schema v1 has no soft-delete column; both voids hard-delete in one transaction (clean, loses the record) or add a `voided`/`voidedAt` flag (keeps it, filtered out). Invoice numbers are never reused either way. | sales/void-sale, debts/void-payment |
| 7 | **True edit vs void + re-enter** — is **void + re-enter** («اعمل فاتورة جديدة» / «سجّل دفعة تاني») the accepted minimal path, or is a real sale/payment editor needed later? No line-level editor is drawn. | sales/void-sale, debts/void-payment |
| 8 | **Choose-invoice reach** — single-target (drawn) or **split** one collection across several chosen invoices? On the excess: **spill** oldest-first (drawn, keeps «كل المتبقي» meaningful) or **cap** at the chosen invoice's remaining? | debts/choose-invoice |
| 9 | **Empty active search** — when the النشطة search returns nothing but a stopped product matches, auto-select the «الموقوفة» segment or leave the owner to switch? | products/products |
| 10 | **Undo / re-enter snackbar** — build the faster «اتوقف · تراجع» / «اتشال · تراجع» undo **and** the void «اعمل فاتورة جديدة» re-enter action (one `CustomSnackBar.action` slot, now required by void-sale), or keep the destructive confirms only? | products/products, sales/expense-sheet, sales/void-sale |
| 11 | **«آجل» metric + مصروفات tile** — `debtCount` counts paid-off خالصة credit sales (count can exceed amber rails) — keep? And confirm the «مصروفات» tile shows the day's **total** (quiet) while rows show per-expense danger amounts. | sales/sales |
| 12 | **Data-model gaps (cubit/validation, flagged not built):** (a) cash-sale `customerName` is forced required — allow a blank/«نقدي» customer? (b) keep `allowDecimal` + «كل المتبقي» filling the exact `remaining` so a piaster balance can reach «خالصة», or round the ledger to whole pounds? | sales/new-sale, debts/collection-sheet, debts/statement |
| 13 | **New ARB copy — confirm the Egyptian register (one bundle).** Debt header **«إجمالي الديون»** (over «الديون المستحقة») across 06/home/nav; products «النشطة»/«الموقوفة», negative «سالب … · راجع العدّ»; debts «خالص الحساب», sort «الأعلى مديونية»/«آخر دفعة», «دفع {paid} من {total}»; home «اشتروا الشهر ده», «كله تمام»/«مفيش حاجة قربت تخلص»; backup «اربط Google Drive», «في تغييرات لسه ما اتنسختش», **found-copies overwrite verb** «انسخ الموبايل ده بدل الأقدم» (~27 chars — shorten so it fits beside «استرجاع نسخة» at 1.3×, recommended, vs a stacked footer); `exportNote`; `fileSize`; **inventory-maintenance**: «توريد»، «سعر التوريد» + helper «ده بيبقى آخر سعر للتكلفة»، «الكمية اللي جت»، «العدد الفعلي»، «زيادة {n}»/«أقل بـ {n}»، «مش بيتغير — مربوط بفواتير قديمة»، «الفرق كبير شوية»; **corrections**: «إلغاء الفاتورة»/«ألغِ الفاتورة»، «إلغاء التحصيل»/«ألغِ التحصيل»، «سيبها»/«سيبه»، «الفاتورة دي عليها تحصيل»، «هتتفتح تاني»، «اختار فاتورة»/«المختارة»، «الرقم {id} مش هيترجع»، «الفاتورة اللي اخترتها اتقفلت دلوقتي». | all surfaces with new copy (incl. backup/found-copies-sheet) |
