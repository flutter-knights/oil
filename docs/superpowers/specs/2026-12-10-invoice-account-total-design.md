# The account total on an invoice sent on WhatsApp

The wording of the caption was revised the next day: see `2026-12-11-invoice-message-polish-design.md` (a bold
line of its own, no «عليك», one new string instead of two).

The shop owner (10 December): a customer who owes on several invoices gets each new invoice on WhatsApp
with only that invoice's numbers. He never learns what he owes in all, unless the seller opens 07 and
sends a كشف حساب too. At the end of the invoice's message he should read his whole balance.

## Today

08's «واتساب» sends the invoice PDF with a caption, `Invoice.whatsappMessage`: «أهلًا يا {name}، دي
فاتورتك رقم {number} من {shop}. الإجمالي {total} ج.م», plus «، والباقي عليك {remaining} ج.م» on a آجل
invoice. `remaining` is this invoice's alone. The customer's other open invoices, and an old debt, are on
06 and 07 only.

## Approaches

1. **The total at the end of the caption (chosen).** When the customer owes on another invoice, the
   caption ends «. وإجمالي اللي عليك لحد النهارده {owed} ج.م». No tap is added, it is one WhatsApp
   message, and it is right whenever it is sent, because the caption is built at the tap.
2. **The balance printed on the invoice PDF** («الحساب السابق / الحساب الحالي»). Rejected: an invoice
   records one sale, and a balance read when 08 opens would make two copies of one invoice disagree
   after any later sale or collection. Printing the balance as it stood at the sale would need a
   historical ledger read for a number the customer can already get from 07.
3. **A choice on 08: the invoice, or the invoice and the كشف حساب.** Rejected: it adds a sheet to every
   send to a debtor, two PDFs need `ACTION_SEND_MULTIPLE` through `MainActivity` with WhatsApp's `jid`,
   which no test or emulator here can check, and 07 already sends the full statement in two taps from 06.

## D1 — `Invoice.owed`

`getInvoice` also reads `owed`: everything the customer still owes, this invoice included. It is the sum
of `total − paid` over the customer's آجل sales that are not voided, with `paid` from `_paid()` (live
payments only), an old debt included. That is debts' `Statement.remaining` read through sales, since
sales never imports debts; a parity test pins the two together. `Invoice.owed` defaults to zero.

## D2 — when the caption adds it

`Invoice.owesOnOthers` is `owed > remaining`: another invoice is still open. A paid-off آجل invoice, or a
cash sale, of a customer who owes elsewhere adds it too. A customer whose one debt is this invoice keeps
today's caption: «والباقي عليك» already says it. Two new strings, one per caption, so no sentence is
glued together: `whatsappInvoiceOwed` and `whatsappDebtInvoiceOwed`. «لحد النهارده» dates it, since 02
reopens old invoices.

## D3 — nothing on screen changes

08, its PDF and its buttons stay as they are. The seller sees the caption in WhatsApp's send preview
before sending it. 07's statement PDF reads invoices through `getInvoice` too, and ignores `owed`.

## Revision after review

07's «كشف حساب كامل» reads every invoice through `getInvoice`, so `owed` now runs once per invoice, and
`_paid()` scanned `payment_allocations` for each sale. `beforeOpen` now also creates
`payment_allocations_sale_id` (`CREATE INDEX IF NOT EXISTS`, as `sale_lines_sale_id`): no schema change,
and every `_paid()` and the debts ledger get faster too. On a 100-invoice debtor one `owed` read went from
about 43 ms to 1 ms.

## Out

A كشف حساب attached to 08's send, a balance on the invoice PDF, and the account total on 07's captions
(they already carry it). Reminders are their own design (`docs/design-audit/debts/reminder/`, branch
`design-audit`).
