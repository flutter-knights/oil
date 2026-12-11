# Plan: oil-change reminder, phase 1

Spec: `docs/superpowers/specs/2026-12-11-oil-change-reminder-design.md`. TDD, one commit per task. Stacked on
`invoice-message-settings` (the message card and `MessageSettings`).

1. `oil_change.dart` (pure): engine oil, litres, visit, interval, own gap, `addMonths`, status; table tests.
2. A at the sale: `Invoice.nextOilChange`, the caption line and `MessageSettings.onNextChange` with its
   switch, 08's callout.
3. `sendText` on `MainActivity` and `sendTextOnWhatsapp` (+ `CustomSnackBar` with an action for «تراجع»).
4. `features/reminders`: model, `Reminders.build` (pure), `RemindersLocalDataSource` and repository,
   `RemindersCubit`, DI.
5. Views: row tile, list `/oil-reminders`, the exits sheet, the home card, the message text, the route.
6. CLAUDE.md, review, simplify, PR.
