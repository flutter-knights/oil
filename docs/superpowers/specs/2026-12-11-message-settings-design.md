# The WhatsApp invoice message: a bold balance line the owner controls

Follow-up to `2026-12-10-invoice-account-total-design.md` (PR #48).

## Why

The balance was appended to the end of the caption in the same sentence. The owner wanted it on its own
bold line, without «عليك» in «والباقي», and wanted to decide whether it goes out and how it reads. The
invoice PDF file name also carries no date. The app has real users now, so nothing may touch their data.

## Decisions

- **D1. The line.** The caption is the unchanged head («أهلًا يا {name}، دي فاتورتك رقم {n} من {shop}.
  الإجمالي {total} ج.م»), a آجل invoice adds «، والباقي {remaining} ج.م», and a customer who owes on other
  invoices gets `\n*{line}*`. WhatsApp turns `*…*` into bold; the default line is «إجمالي حسابك لحد
  النهارده: {owed} ج.م». The four caption keys of #48 become two plus `whatsappBalanceLine`.
- **D2. Two switches**, one for cash invoices and one for آجل invoices, both on by default. Customers who owe
  nothing elsewhere never get a line, whatever the switches say.
- **D3. The wording is one editable line**, not the whole message. `{owed}` is replaced by the amount; a
  line without it, or an empty one, is refused (`BalanceLineError`), and `*` and new lines cannot be typed
  (the stars would break the bold). At most 80 characters. «رجّع الأصلي» restores the default.
- **D4. Stored in a `HydratedCubit`** (`MessageSettingsCubit`, app-scoped like `BackupCubit`), not in the
  `settings` table: no schema change, no migration, older Drive copies restore as before. A reinstall brings
  the defaults back, which is harmless for one line. A broken stored value reads as the defaults.
- **D5. The PDF is named «فاتورة {id} - {dd-MM-yyyy}.pdf»** for both «مشاركة» and the WhatsApp send. The
  invoice number stays the sale id: it is unique, searchable and what the customer quotes on a call.
- **D6. UI.** A «رسالة الواتساب» section on 09 between the preferences and the extra cards: two switch
  rows and a «نص السطر» row opening a sheet (field, «إدراج المبلغ», a live preview, «حفظ», «رجّع الأصلي»).
  The row is disabled, with its reason, only when both switches are off. Design:
  `oil-design-audit/docs/design-audit/settings/whatsapp-message/`.

## Out

Editing the rest of the message, per-customer wording, the statement's caption (07), the reminder text
(a separate feature), a settings column (D4).
