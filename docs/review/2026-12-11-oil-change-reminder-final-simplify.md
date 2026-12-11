# /simplify — oil-change reminder, seller-set (final)

Branch `oil-change-reminder` against `main` (b912659), at 9c67f77. Four cleanup reviewers ran in
parallel (reuse, simplification, efficiency, altitude). Their findings were merged into one brief:
24 items applied in five commits (b361d64, 8ae52fb, c97a6e7, 625bcb6, cb865ed) and 8 skipped. A
review of the wave then found four regressions, fixed in af74dc4 (below). At the end `flutter
analyze` is clean and `flutter test` passes 2376.

## Applied

**Data layer**
- `dateOnly` replaces four hand-rolled `DateTime(y, m, d)`.
- Restore reads `_columns` once per table instead of a second `sqlite_master` query.
- Restore deletes children before parents. On three years of synthetic data the delete phase went
  from 1.26 s to 0.017 s of CPU, and it removes `main`'s own unindexed foreign-key scans too.
- One `_setPhone` serves both phone writes.
- `markSent`/`unmarkSent` become one `setSentAt(saleId, at)`.
- `setReminder(saleId, remindOn, {phone})` writes the phone and the date in one transaction.
  The "an unchanged day writes nothing" rule now lives only in the data source.
- `voidSale` empties `cleared_by` for the rows its sale cleared, so a live reminder is simply
  `cleared_by IS NULL` and the voided-sale subquery leaves three queries.
- `_clearCar` skips an empty update.
- `watchReminders` starts its join from `reminders` instead of reading every sale line.

**Models**
- `SaleDraft.isOilChange` and `Invoice.isOilChange`/`oilGrade` are read from the lines, no longer
  stored flags.
- `ReminderSpan` carries its months, and `forGrade(grade)` gives the default span.
- One `ReminderPick` (switch, span, picked day) serves 03 and 08's sheet. It keeps the reminder's
  date between the day after the sale and a year after it.
- `ReminderChoices` takes the sale's day.
- 03 reads the clock once per sale.

**Views**
- `due` keeps the stream's order.
- `RemindersState.copyWith` covers every field.
- One tile builder serves home's card and the list. One button replaces the tile's two
  near-identical ones.
- 02's row rebuilds only when the count changes.

**WhatsApp**
- One channel call in Dart, one `openInWhatsapp` in Kotlin.

**Tests**
- Shared fixtures: `sampleReminderTarget`, the reminder list helpers, `mockLauncher`, a gated
  `mockWhatsapp`, `stubReminderWrites`, and 02's pump helpers.
- Dead parameters and no-op fakes are removed.
- No more real-time waits in the reminder action tests.

Three items change behaviour, each pinned by a test that failed first:
- A failed reminder write rolls back the phone saved with it.
- A void empties `cleared_by`.
- A picked day saved after midnight is clamped into the allowed days.

## Skipped

- The `wa.me` fallback through `launchExternalUri`, and one "has a usable phone" check on
  `whatsappNumber`: both change behaviour.
- Restore through `AppDatabase`'s own migration: a redesign of the live-backup path, left for its
  own change.
- `PhoneField` in the kit for debts and settings, and a shop-name helper: both reach outside this
  branch's files.
- Removing `RemindersView`'s `buildWhen`: the state-management checklist keeps it.
- Dropping `plateText`'s trim: a cheap defensive step.
- Caching `oilVisit` on every keystroke: about 0.1 ms.
- A shorter restore check that skips a table by version alone: the applied `_columns` check
  does the same without assuming how a copy was made.

## After the wave

A behaviour review of the five commits found four things, all fixed in af74dc4, each with a test
that failed first:

- A save with the switch off deleted a reminder that a later oil change had cleared, so voiding
  that later sale could no longer bring it back. `setReminder` now deletes only a live row.
- `setReminder` on a voided sale could clear the car's other reminders, and nothing would bring
  them back. It now returns after the phone write.
- Running the two reads together turned a failed read into a generic failure instead of a
  database one. The reads are sequential again.
- «اختار يوم» showed the raw picked day while the saved date was clamped. It shows the clamped day.
