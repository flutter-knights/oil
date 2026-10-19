# debts/choose-invoice — forward spec (NEW, debts D10)

Forward spec, not a critique. A NEW surface: let the owner **direct** a collection to a chosen open
invoice instead of the implicit oldest-first `allocate()`. Lives **inside** the collection sheet (07b)
over the dimmed statement (07); no new route, no schema change. Sibling voids are specced elsewhere.

## Goal
Default (oldest-first) stays one tap; a «اختار فاتورة» mode reveals the open invoices so the owner can
aim the money at one (the invoice the customer is asking about), then preview the split.

## Data it reads / DIRECTS (real fields — no reversal here)
- Reads `Statement.open` (`List<DebtInvoice>`: `id`, `createdAt`, `plate`, `total`, `paid`, `remaining`).
- **Writes the SAME two tables `addCollection()` writes** — no schema change:
  - `payments(customerId, amount, createdAt, source:'collection')`
  - `payment_allocations(paymentId, saleId, amount)` — one per touched invoice.
- Only **which `saleId`s and in what order** change. Default mapping: **chosen invoice first, then the rest
  oldest-first**, then `allocate()` unchanged → any amount over the chosen invoice's `remaining` spills
  oldest-first; «كل المتبقي» and the `PaymentAllocationPreview` keep working for free.
- Validation unchanged: amount ≤ `Statement.remaining` (`FieldError.aboveRemaining`).
- Cubit: `CollectionCubit` gains a chosen `saleId?` (null = oldest-first) + `invoiceChosen(id)`; the
  closed-ids return in `addCollection` must index against the **same reordered** open list.

## Sibling void effects (REVERSE — pinned for group coherence, specced elsewhere)
| flow | undoes (real fields) | key UI state |
|---|---|---|
| void-sale | re-add each non-`usedOil` line's taken stock to `products.sealedQty`/`looseMl`; drop its `sale_lines`; drop its own `payments(source:'sale')` + allocation; retire the `sales` id (never reused) | **blocked** when any `payment_allocations.saleId = id` belongs to a `source:'collection'` payment → «الفاتورة دي عليها تحصيل» |
| void-collection | drop the `payments(source:'collection')` row + its `payment_allocations`; `paid` drops per invoice | **re-opened** list from `Payment.allocations` (`saleId`,`amount`): paidOff → open, «هيرجع على {n} فاتورة» |

**Data blind spot (flag):** `Payment` model has no `source`; `_Ledger.statement()` drops it, so a sale
down-payment shows in `Statement.payments` and 07 can't tell it from a collection. Void-collection needs
`source` added to `Payment` before it can offer «إلغاء التحصيل» only on real collections.

## States (choose-invoice)
| state | shows |
|---|---|
| editing | mode toggle «الأقدم الأول \| اختار فاتورة»; default = oldest-first (chooser hidden) |
| populated | chosen mode: open-invoice rows (number · date · `plate` · `remaining`), one selected; amount field + chips + preview |
| validation | amount > owed → `fieldAboveRemaining` «أكبر من المتبقي عليه», preview kept (keep last-valid) |
| confirm | **not** a danger sheet — the live `PaymentAllocationPreview` + default-primary `FormFooter` «تأكيد الدفعة» is the confirm (debts never passes `primaryTone`) |
| saved | reuse `collectionSaved` / `collectionSavedClosedOne` / `collectionSavedClosedMany` |
| error | `guard` → `failure.localized`; **stale pick** — `addCollection` re-reads open invoices in-txn, so a chosen invoice another collection just closed surfaces cleanly, not silently |
| (single) | `open.length == 1` → hide the whole chooser; plain collection sheet |

## Composed winning components (name + lib path, all `/Users/.../oil-design-audit/lib`)
- CollectionSheet shell — `core/widgets/app_bottom_sheet.dart` + `sheet_header.dart` (collection-sheet-B).
- Mode toggle — `core/widgets/custom_segmented_control.dart` (الأقدم الأول \| اختار فاتورة).
- Picker rows — `InvoiceLedgerRow` (statement-A §7, `features/debts/view/widgets/invoice_ledger_row.dart`)
  made selectable via `AppListTile(onTap:, showChevron:false)` + a leading selected dot (no kit radio exists).
- Amount — `core/widgets/custom_numeric_input.dart`; presets — `core/widgets/choice_chips.dart` (widget label, money frame).
- Split preview — `features/debts/view/widgets/payment_allocation_preview.dart` (+1px border; header reworded off «الأقدم الأول» when directed).
- After-balance — `core/widgets/summary_row.dart` (`owesAfterPayment`, «خالصة» at 0); footer — `core/widgets/form_footer.dart`.
- Void confirm (sibling) — danger-toned `AppBottomSheet` + `SheetHeader` + `FormFooter` (addendum §3), red ink.

## Key interaction choices
- **Inline reveal, not a stacked sheet:** the toggle flips the collection sheet in place and reveals the
  open-invoice rows — avoids a picker sheet over the collection sheet (03b→03c would allow it, but inline
  keeps one surface and the preview in view).
- **Spill, not cap:** over-the-chosen amount spills oldest-first so «كل المتبقي» keeps meaning; capping
  would force that chip to change. (Owner Q below.)
- **Single, not split, as v1:** pick one invoice; multi-target split deferred (owner Q).
- **Void = block, not cascade:** a sale with a later collection on it is **blocked** with «الغِ التحصيل الأول», never a silent multi-undo.

## Open questions (owner/eng, ≤5)
1. Directed collection: **spill** the excess oldest-first or **cap** at the chosen invoice's remaining?
2. **Split** one collection across several chosen invoices, or single-target only?
3. Void a sale that has a later collection allocated — hard-block, or guide to undo the collection first?
4. Void = **hard-delete in one txn** vs add a `voidedAt`/soft-delete column (schema add; no archive screen either way)?
5. Is a true **line-level sale editor** needed, or is "void + re-enter" (follow-on action after a void) enough?

## Skills used
design:ux-copy
