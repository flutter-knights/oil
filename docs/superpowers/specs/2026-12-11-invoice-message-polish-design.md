# The WhatsApp invoice message: a bold balance line and a dated file name

Follow-up to `2026-12-10-invoice-account-total-design.md` (PR #48).

## Why

The balance was appended to the end of the caption in the same sentence. The owner wanted it on its own
bold line and without «عليك» in «والباقي», and the invoice PDF's file name carried no date.

An editable line with switches for cash and آجل invoices was designed and built, then dropped at the
owner's word: the wording is fixed, the same for everyone, with no setting. Nothing is stored beyond the
invoice itself, so no table, column or Drive copy changes (the app has real users).

## Decisions

- **D1. The caption.** The unchanged head («أهلًا يا {name}، دي فاتورتك رقم {n} من {shop}. الإجمالي {total}
  ج.م»); a آجل invoice adds «، والباقي {remaining} ج.م»; a customer who owes on other invoices
  (`Invoice.owesOnOthers`), cash or آجل, gets `\n*إجمالي حسابك لحد النهارده: {owed} ج.م*`. WhatsApp turns
  `*…*` into bold. The two `…Owed` keys of #48 are gone: `whatsappBalanceLine` replaces them.
- **D2. The PDF is named «فاتورة {id} - {dd-MM-yyyy}.pdf»** for «مشاركة» and the WhatsApp send. The invoice
  number stays the sale id: it is unique, searchable and what the customer quotes on a call.

## Out

A setting for the line, per-customer wording, the statement's caption (07).
