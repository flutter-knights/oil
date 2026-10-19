# debts/void-payment — brief (NEW surface, forward spec)

A danger-toned confirm sheet over the customer statement (07) that **reverses one collection**: it
removes the `payments` row + its `payment_allocations`, so every invoice that payment had paid
re-opens. Debts spec **D10**. Not a critique — this screen doesn't exist yet. Scope: current main,
read-only models. Entry: tap a «سجل الدفعات» row in statement-A; acts only on `source:'collection'`.

## Data it reads (real fields)

| From | Field | Use |
|---|---|---|
| `Payment` (`debts/model/payment.dart`) | `id, createdAt, amount, allocations` | the row tapped; header + re-open list |
| `Allocation` | `saleId, amount` | per-invoice re-open amount |
| `Statement` | `open`, `paidOff`, `remaining` | classify each `saleId`; after-balance |
| `DebtInvoice` | `id, plate, total, remaining` | re-open row label |

**Data gap to spec:** `Payment` drops the `payments.source` column (exists in `payments_table.dart`
`CHECK (source IN ('sale','collection'))`). Add `Payment.source`, map it in `_Ledger.statement()`.
A `source:'sale'` down-payment row shows **no void** (a one-line hint → it goes with its invoice /
void-sale); `voidCollection` refuses a non-collection id.

## Ledger effect it reverses (one `db.transaction`, real names)

- `delete paymentAllocations where paymentId = X`, then `delete payments where id = X` (allocations
  first — FK). Hard delete; v1 has **no** `voidedAt`/soft-delete column (note for eng).
- For each `allocation.saleId`: if in `paidOff` → **re-opens** (paidOff→open); if in `open` →
  `remaining` grows by `allocation.amount`, stays open. After-balance = `remaining + payment.amount`
  → **always > 0**, so the summary is always danger money (never the «خالصة» branch).
- `voidCollection(paymentId)` returns the re-opened sale ids (mirror of `addCollection`→closed ids).

## States

| State | Shows |
|---|---|
| **confirm** | danger `SheetHeader` (`rotate-ccw`, «إلغاء التحصيل», subtitle «{amount} ج.م · {day}») → re-open list «الفواتير اللي هتتفتح تاني» (rows: «فاتورة {id}» · `plate` · trailing `MoneyText` +amount · badge «هتتفتح تاني» on paidOff rows) → `SummaryRow` «المتبقي عليه بعد الإلغاء» danger → footer |
| **inProgress** | footer `isLoading` spinner, rows + chips dim |
| **done** | sheet pops; `watchStatement` re-emits (row gone, invoices back under «الفواتير المفتوحة», hero flips «خالص الحساب»→«المتبقي عليه», sticky «تسجيل دفعة» returns, customer re-enters 06 + home total); `CustomSnackBar` mirrors `collectionSaved*` |
| **error** | inline `failure.localized` line, footer primary → retry (no block path exists) |

No **blocked** state: dropping allocations only lowers `paid`, so any collection is safely voidable.
This is the "undo collections first" path that void-sale's blocked آجل state points back to.

## Composes (shipped winners)

- Danger confirm = the **sales expense-delete** precedent (`AppBottomSheet` + `SheetHeader` danger +
  `FormFooter(primaryTone: AppTone.danger)`): sales `_components.md` §5/§6, `lib/core/widgets/app_bottom_sheet.dart`, `sheet_header.dart`, `form_footer.dart`.
- Re-open list = **PaymentAllocationPreview run in reverse** (debts §13, `lib/features/debts/view/widgets/payment_allocation_preview.dart`): same container + `AppListTile` rows, «هتتفتح تاني» where §13 has «هتتقفل».
- `SummaryRow` (debts §14), `MoneyText` frame (§15), `CustomBadge` warning «هتتفتح تاني», `CustomSnackBar`, `CustomErrorView` — all `lib/core/widgets/`.
- Host = statement-A (`debts/statement/decision.md`); StatementCubit gains `voidPayment(id)`; new `DebtsLocalDataSource.voidCollection` + `DebtsRepository.voidCollection` via `guard()`.

## Interaction choices

- **Confirm anatomy:** keep danger to header + primary button + after-money; re-open badge is
  **warning** (آجل colour), not red — no wall of red. Primary «إلغاء التحصيل»; secondary **«رجوع»**
  (never `cancel`=«إلغاء» — ambiguous beside «إلغاء التحصيل»). One noun («التحصيل») in title, button, snackbar.
- **Undo-first, not block:** void-payment is the undo step; no block UI.
- **Single tap entry:** tap the payment row → confirm (one action, no ⋮ menu). Whole payment only — no split/partial void (schema holds no partial-void).

## Open questions (owner/eng)

1. Hard-delete the `payments` row, or add a `voided` flag / audit column (v1 has none — hard delete loses the record)?
2. Void **any** collection, or only the latest? Voiding a non-latest re-opens an older invoice while later allocations stand.
3. Should a void need extra friction (typed/second confirm, like backup-restore) or is one danger tap enough?
4. Is true **edit-payment** (change amount / re-target invoice) needed, or is void + re-collect (collection sheet / choose-invoice) the honest minimal path?
5. May the at-sale `source:'sale'` down-payment ever be voided here, or strictly via void-sale?

## Skills used
design:ux-copy (Egyptian-register labels); design:design-critique, design:design-handoff (composition).
