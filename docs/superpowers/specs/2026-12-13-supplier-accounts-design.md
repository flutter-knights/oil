# Supplier accounts («حسابات الموردين»)

Date: 2026-12-13. Branch `reminder-kinds-suppliers-pdf-merge`. Small on purpose.

## Why

The owner buys oil on credit from several distributors and keeps what he owes them on paper. He wants
the app to tell him, per distributor and in total, what the shop still owes, and to record each invoice
and each payment as they happen.

## Goals

- A list of every supplier with what the shop still owes each, and the total.
- A supplier's page: each invoice with its date, total, paid and remaining; the supplier's payments; the
  overall remaining. An opening balance («مديونية قديمة») for what was owed before the app.
- Add a supplier, add an invoice (date, total, amount paid now), record a payment, and correct a mistake
  by voiding an invoice or a payment, as corrections do for sales.

## Non-goals

- **No items and no stock.** A supplier invoice is only a total; restock (توريد) stays the way stock and
  cost move. Nothing here touches products, profits, home or the export.
- No choosing which invoice a payment pays (oldest first only), no editing an invoice or a payment
  (void and add again), no editing or deleting a supplier, no WhatsApp, no PDF, no Excel sheet.

## Anti-goals

- Counting a supplier invoice as an expense or a cost: profit already takes cost from each sale line's
  snapshot, so a purchase there would count it twice.
- A second, different allocation or voiding model: this is debts in reverse and must read like it.

## Approaches considered

1. **Mirror debts with stored allocations (chosen).** Four tables shaped like `sales`/`payments`/
   `payment_allocations`; a payment is split oldest first when it is recorded and the split is stored;
   voiding flags rows. Same rules the owner already knows from 06/07.
2. Fold payments over invoices at read time, no allocation table. Smaller, but voiding an invoice would
   silently re-route old payments to other invoices, which debts never does (it voids the payments
   allocated to a voided sale). Rejected: a second model.
3. Reuse `customers`/`sales` with a flag. Rejected: every sales read (profits, 02, home, export) would
   need to skip it, the same trap as a line-less sale.

## Design

### Where it lives

`/suppliers`, pushed from an app-bar action «الموردين» on the debts tab (06), beside «مديونية قديمة».
Why there: 06 is where the owner already reads money owed («لينا»); suppliers is the same question the
other way («علينا»). Settings is configuration, home is the day, and the five tabs are full.

### Schema 3 (shared with the reminder rebuild)

```
suppliers            (id, name TEXT NOT NULL, phone TEXT NULL)
supplier_invoices    (id, supplier_id → suppliers, created_at, total INT CHECK (total > 0),
                      is_opening BOOL NOT NULL DEFAULT 0, voided_at NULL)
supplier_payments    (id, supplier_id → suppliers, amount INT CHECK (amount > 0), created_at,
                      source TEXT CHECK (source IN ('invoice', 'payment')), voided_at NULL)
supplier_allocations (id, payment_id → supplier_payments, invoice_id → supplier_invoices,
                      amount INT CHECK (amount > 0))
```

- Money in piasters (`Money`), as everywhere. An opening balance is an invoice with `is_opening = 1`
  (a new table can say so plainly; no "no lines" marker).
- `onUpgrade` `from < 3` creates the four tables in the same step as the reminders rebuild; the
  migration test checks they exist after 1 → 3 and 2 → 3.
- `BackupLocalDataSource._addedIn` gains the four at 3, so a version-1 or version-2 copy restores
  with them empty. `beforeOpen` adds `CREATE INDEX IF NOT EXISTS supplier_allocations_invoice_id`.

### Rules (debts in reverse)

- **Invoice**: a day (today by default, never after today, at that day's clock as `atClockOn` does for a
  back-dated sale), a total > 0 and «دفعت كام دلوقتي» from 0 to the total. A non-zero paid-now is one
  payment, `source = 'invoice'`, allocated whole to that invoice, in the same transaction.
- **Payment**: an amount > 0 and at most what is owed, split oldest first over the open invoices
  (`created_at`, then `id`) and stored. The oldest-first split is the same function debts uses: lift
  `allocate()` to work on `(id, remaining)` pairs, or share it from `core/utils`, never copy it.
- **Opening balance**: optional when adding a supplier: an amount and the day it was owed since (today at
  most). It is stored at that day's midnight so it sorts first and is paid first, as 06's old debt is.
- **Void an invoice**: flags it and every live payment allocated to it, whole (debts' D1), in one
  transaction; a payment that also paid another invoice re-opens it. The sheet first says each
  consequence in its own sentence (the paid-now voided; payments voided; which invoices owe again).
- **Void a payment**: only `source = 'payment'`; a paid-now goes with its invoice. Its sheet says which
  invoices owe again and the remaining after.
- Remaining per invoice = total − live allocations; a supplier's remaining = sum over live invoices.
  Voided rows stay in the history with a «ملغاة» badge, never dimmed with `Opacity`.
- A supplier's name is required and unique among suppliers (folded with `SearchText`); phone optional
  (ASCII digits, the contact picker).

### Screens

The look is chosen with the design-mockups pass (four HTML variants, a UX judge and a Flutter judge, one
combined final, picked by me on the judges' scores since the owner is not in the loop). The working files
live in the git-ignored `docs/design-audit/suppliers/accounts/`; the binding result is committed as
`docs/superpowers/specs/2026-12-13-supplier-accounts-final.md` (plus `final-suppliers.html`). The content,
whatever the layout:

- **Suppliers (`/suppliers`)**: the total owed to all suppliers; one row per supplier: name and what is
  owed (or «خالص»), sorted by owed then name; «مورد جديد» in the app bar; an empty state.
- **Supplier (`/supplier`, the id in `extra`)**: the remaining; «فاتورة جديدة» and «دفعة» actions (dial
  when a phone exists); open invoices (date, total, paid, remaining; «مديونية قديمة» badge for the
  opening one); paid-off invoices; payments (date, amount, the invoices it paid; «مع الفاتورة» for a
  paid-now). A tap on an invoice or a payment opens its void sheet.
- Sheets: new supplier (name, phone, opening balance and its day), new invoice (day, total, paid now),
  payment (amount, the oldest-first preview as 07b shows it), void invoice, void payment.

### Code

`lib/features/suppliers/` in the usual layout: `model/`, `data/suppliers_local_data_source.dart`,
`data/suppliers_repository.dart`, `view/`, `view_model/`, `suppliers_di.dart`. It imports debts only for
the shared allocation (or core, if it moves there); nothing imports suppliers except the router, DI and
06's app bar route. Cubits are factories, one per screen or sheet; the two screens watch streams.

## Left to the builder

- Final layout and copy from the mockups; exact ARB keys.
- How many cubits the sheets need (one per sheet like debts, or a shared void cubit).

## Out

Choosing an invoice for a payment, editing, deleting a supplier, supplier invoice numbers, attachments,
WhatsApp/PDF/Excel, linking a supplier invoice to a restock.
