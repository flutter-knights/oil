# Addendum — corrections group (read right after `brief.md`, it SUPERSEDES the brief where they differ)

This group designs the **correction flows the app lacks**: undoing a mistaken sale and a mistaken
collection, and directing a collection to a chosen invoice (debts spec **D10**). Every stage reads this
file after `brief.md` and obeys it. It is the **second** design group — cohere with the shipped winners
**and** with the inventory-maintenance group's confirm/actions patterns (the consistency pass reads them).

## 1. Rule #10 is superseded for this group

`brief.md` rule 10 ("don't invent features") guarded the redesign of existing screens. **These correction
flows ARE the task.** "Invented" now means anything **outside this group's spec below** or needing **data
the schema can't hold**. Judges: do NOT penalize void/choose-invoice as "invented"; penalize only
out-of-spec additions (an edit-history timeline, partial line-level edits, a reasons taxonomy, a dark theme).

## 2. Scope = CURRENT main (post #26–#29), read-only

Read models + ARB from the **current main worktree** at the absolute `/Users/sameh/Documents/flutter_projects/oil/lib`
paths in each inventory row (NOT `$DA/../../lib` — stale). **That worktree is READ-ONLY.** Template, tokens,
icons, kit, rules from `$DA` as usual.

## 3. Compose the shipped winners + the new maintenance patterns

Read `$DA/sales/_components.md`, `$DA/debts/_components.md`, `$DA/sales/{invoice,sales}/decision.md`,
`$DA/debts/{statement,collection-sheet,debts}/decision.md`, and the inventory-maintenance
`_groups/inventory-maintenance/_components.md` + its `product-actions-sheet`/confirm winners.

- **Destructive confirm** = stop-sheet-B `AppBottomSheet` (`SheetDragHandle`+`SheetHeader`, 14px) + `FormFooter`,
  but **danger-toned** (red ink/fill), not the stop sheet's warning amber — void is destructive, not reversible-hide.
- **Collection/choose-invoice** composes the debts collection-sheet-B (07b) and the statement-A (07) invoice rows.
- **Entry points**: void a sale from the invoice (08) footer and/or the sales row (02); void a collection from
  the statement (07) payment-history row; choose-invoice from inside the collection sheet (07b).
- Reuse the money frame, `DebtInvoice`/`Invoice` rows, StockPill, `MoneyText`. No new structural kit.

## 4. Data model + what a reversal actually touches (read the real files; don't guess)

Tables (schema **v1**): `sales`, `sale_lines` (carry `costSnapshot`), `payments` (`source` = `'sale'` | `'collection'`),
`payment_allocations` (`paymentId`, `saleId`, `amount`), `products` (stock = `sealedQty` + `looseMl`).

- **A sale `add()`** (sales_local_data_source.dart) writes: the `sales` row, its `sale_lines`, **decrements product
  stock** via `_takeStock` (skipped for `usedOil`), and — if آجل with a down-payment — a `payments(source:'sale')`
  row + a `paymentAllocations` row.
- **A collection `addCollection()`** (debts_local_data_source.dart) writes a `payments(source:'collection')` row +
  `paymentAllocations` **allocated oldest-first** by `allocate()` over the open invoices.

So the reversals the UI must express:
- **Void a sale** → restore each non-used-oil line's stock (stock is a running integer, so add the taken amount
  back), drop its lines, and remove its own at-sale payment+allocation. **Hard case (design it):** an آجل sale that
  **later collections were allocated against** — voiding would orphan those payments. Block it («فيه تحصيل على
  الفاتورة دي») or require undoing the collections first. This is the key owner decision the frame settles.
- **Void a collection** → remove the `payments(source:'collection')` row + its allocations; the invoices it had paid
  **re-open** (a `paidOff` invoice can move back to `open`). Show which invoices re-open and by how much.
- **Choose invoice** → instead of `allocate()`'s oldest-first, let the owner direct the amount to a chosen open
  invoice (or split). Reuses the collection sheet; the picker lists the customer's open `DebtInvoice`s.

## 5. Locked / minimal-data decisions (design to these; don't over-build)

- **No audit trail, no edit-history, no reasons taxonomy, no partial line edits.** The schema holds no void log.
  Draw none. (`no-over-engineering-in-oil`.)
- **"Edit a sale" = void + re-enter**, not a line-level editor — that is the honest minimal path; offer it as a
  follow-on action after a void, and raise "do we need true edit?" as an owner question. Do **not** design a full
  sale editor.
- **Invoice numbers are never reused** (backup keeps `sqlite_sequence` high) — a voided sale's id is retired; say so
  if the confirm shows the number.
- **Schema reality:** v1 has no `voidedAt`/soft-delete column. Whether a void hard-deletes in one transaction or
  sets a flag is a **data/eng decision** — design the confirm + result UI for a clean reversal and NOTE the schema
  addition in the decision; don't invent a "voided sales" archive screen.

## 6. Autonomy still applies

Never call AskUserQuestion. Decide, pick reasonable defaults, build, and list the real owner/eng questions (voiding
a collected invoice; hard-delete vs flag; whether true edit is needed; split vs single on choose-invoice) in each
`decision.md` (≤5). Propose Egyptian-register ARB (إلغاء الفاتورة، إلغاء التحصيل، الفاتورة دي عليها تحصيل، اختار
فاتورة، …), quoting existing keys from the current-main `app_ar.arb`.
