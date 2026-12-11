# Code review: oil-change reminder (branch `oil-change-reminder`)

Scope: everything on the branch on top of `invoice-message-settings` (#49). Six read-only reviewers
(estimate and list correctness; cubit, storage and data safety; UI, accessibility and localization;
WhatsApp and Android; project rules and docs; test quality), then two skeptics per finding (one traces
the code path, one asks whether it can happen in the shipped app). 32 findings: 7 confirmed, 6
contested, 19 rejected. The build was green before and after: `flutter analyze` clean, 2312 tests pass.

## Confirmed and fixed

- **Grade read across words** (`oil_change.dart`): the viscosity regexes ran on text with every space and
  dash removed, so a product line ending in a digit borrowed the next number («HX7 5W-30» read as 75, a
  gear viscosity, and the customer was never listed; «Quartz 9000 5W-40» got 4 months instead of 6).
  `isEngineOil` and `intervalMonths` now read the numbers from the lower-cased text with its separators.
  Tests pin the six shapes, a size typed after the grade, and the months.
- **«غيّرها عند حد تاني» fed its date to the rhythm as a visit**: a car with one real visit got an
  own-rhythm estimate and a false «على مرّاته» chip. `nextChange` now takes `from` (the day the clock
  restarted): the interval is the grade's months, or his real rhythm from two real visits, counted from
  that day. `Reminder.since` carries it, so «بيغيّر كل N شهور» no longer inflates.
- **«غيّر من 3 شهور» read as «changed 3 months ago»**: now «بيغيّر كل 3 شهور».
- **The undo after a send expired while WhatsApp was in front**: the send's snackbar now stays 15
  seconds, the others 6 (the kit default was 3).
- **Test gap**: the «median of the last three gaps» test passed for the median of all four; it now
  separates them. The «changed elsewhere» test only checked that the row left; two tests pin the new date.

## Contested, decided

- Names in the snackbars and the send tooltip are wrapped in `AppFormat.isolate` (localization rule).
- `RemindersCubit`'s stream callback starts with `if (isClosed) return;` (state-management rule).
- Not done: a test that `OilApp` calls `refreshDay()` on resume; the CLAUDE.md line «nothing else imports
  it» (OilApp, the router and DI import reminders too).

## Rejected but cheap, done anyway

- A double tap on the green button logged two reminders and burned both: `sendReminder` now ignores a
  second call for the same car while the first is open (two tests).
- `reminderMore` was never used: removed. The snooze days are one constant (`snoozeDays`).
- A `ReminderEntry` JSON round-trip test (the stored log of real users): every field, and a bad count,
  flag or date falls back.

## Left open

- `getOilSales` has no caller in `lib/` (tests only).
- The reminders stream re-reads 12 months of sale lines on every write to the four tables; judged fine
  for this shop's volume, never measured.
- Spec D5, D6 and D10 and the plan describe an earlier shape (a message card, a local data source, a
  debounced reload); `.claude/rules/widgets.md` does not list the snackbar action.
- The simplify pass was not run: the design is being replaced by a seller-set reminder.
