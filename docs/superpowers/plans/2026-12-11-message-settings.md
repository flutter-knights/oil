# Plan: the WhatsApp invoice message settings

Spec: `docs/superpowers/specs/2026-12-11-message-settings-design.md`. TDD, one commit per task.

1. `MessageSettings` model (`amountTag`, `lineError`, `showsFor`, json) and `MessageSettingsCubit`
   (`HydratedCubit`), with their tests.
2. ARB keys (`whatsappBalanceLine`, the settings and sheet strings), drop the two `…Owed` keys, drop «عليك»,
   regenerate `lib/l10n/gen`.
3. `InvoiceText.whatsappMessage(message:)`: head, then `\n*{line}*`; `MessageSettingsText` (`template`, `line`).
4. `InvoiceView`: `_fileName(invoice)` with the date, the caption reads `MessageSettingsCubit`.
5. `MessageCard` and `showMessageLineSheet` on 09; DI registration and the `OilApp` provider.
6. CLAUDE.md, review (`docs/review/`), simplify, PR.
