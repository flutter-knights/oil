# Plan: the WhatsApp invoice message polish

Spec: `docs/superpowers/specs/2026-12-11-invoice-message-polish-design.md`. TDD.

1. ARB: `whatsappDebtInvoice` without «عليك», `whatsappBalanceLine` added, the two `…Owed` keys removed;
   regenerate `lib/l10n/gen`.
2. `InvoiceText.whatsappMessage`: the head, then `\n*{line}*` when the customer owes elsewhere.
3. `InvoiceView`: `_fileName(invoice)` with the date, for share and WhatsApp.
4. CLAUDE.md (the caption, the real-users note).
