# Oil-change reminder (seller-set) Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** The seller turns on a reminder while making an oil-change sale (or later from its invoice); the app shows the date on 08 and its WhatsApp caption, lists reminders coming due on home and on `/oil-reminders`, and opens WhatsApp with the reminder.

**Architecture:** A new `reminders` table (schema 2, the app's first `onUpgrade`), written in the sale's transaction and read through `SalesLocalDataSource`/`SalesRepository`. Everything lives in `lib/features/sales/`; the first design's `lib/features/reminders/` goes. Restore accepts a version-1 copy and leaves `reminders` empty.

**Tech Stack:** Flutter 3.44.6, Drift, flutter_bloc (Cubit), GetIt, mocktail, Maestro 2.10.

**Spec:** `docs/superpowers/specs/2026-12-11-oil-change-reminder-design.md` — read it before any task.

## Global Constraints

- The shop is live on schema 1: every row survives the upgrade, every Drive copy made so far still restores.
- Dates with the `DateTime` constructor, never a `Duration` (Egypt keeps summer time). Calendar-day comparisons go through a day-only value, as `daysUntil` did.
- `.claude/rules/*.md` apply: MVVM, the kit only (no raw Material control in a feature), `context.l10n`, `AppFormat` for every date and number, `AppFormat.isolate` for a name inside a sentence.
- Customer-facing text (WhatsApp) is always Arabic: `lookupAppLocalizations(const Locale('ar'))`.
- User's global rules: no comments, no doc comments; no redundant type annotations.
- Every task ends with `flutter analyze` clean and the touched tests green; the last task runs the whole suite.
- One commit per task, message ending with `Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>`.

## Review Focus

1. **A real phone's upgrade.** A schema-1 database with data opens on the new build with every row and an empty `reminders`; covered by Task 3's fixture test and Task 10's install-over-install on the emulator.
2. **Cash ↔ آجل with the reminder on.** Switching the payment keeps one phone field and the typed number; Task 6 pins it.
3. **A double tap on «واتساب».** One WhatsApp open, one `markSent`; Task 8 pins it.
4. **A back-dated sale whose reminder is already past.** It lists at once as overdue and the caption omits the line; Tasks 5, 7 and 8 pin it.
5. **The app open across midnight.** The 3-day window moves on resume; Task 8 pins it.

---

### Task 1: Strip the first design

**Files:**
- Delete: `lib/features/reminders/**`, `test/features/reminders/**`, `test/support/reminders.dart`, `lib/features/sales/model/oil_sale.dart`, `test/features/sales/data/oil_sales_test.dart`
- Modify: `lib/features/products/model/oil_change.dart`, `lib/features/sales/data/sales_local_data_source.dart` (drop the oil-sales read), `lib/features/sales/data/sales_repository.dart` (drop `watchOilSales`), `lib/features/sales/model/invoice.dart` (drop `nextOilChange`), `lib/features/sales/view_model/invoice_cubit.dart` + `invoice_state.dart` (drop `now` and `nextChange`), `lib/features/sales/view/invoice_view.dart` (drop the callout), `lib/features/sales/view/widgets/sale_text.dart` (drop `nextChange`), `lib/app/app.dart`, `lib/app/routes/app_router.dart`, `lib/core/di/dependency_injection.dart`, `lib/features/home/view/home_view.dart`, ARB files, and their tests.

**Interfaces:**
- Produces: `oil_change.dart` keeps only `OilLine`, `isEngineOil`, `visitOf`, `intervalMonths`, `addMonths` and `minVisitMl`/`maxVisitMl`/`tradeContainerMl`. `OilVisit` becomes `({String brand, String grade, int ml})` (brand of the main line, for the list's label).
- Kept untouched: `sendTextOnWhatsapp` + `MainActivity`'s `sendText`, `CustomSnackBar`'s `actionLabel`/`onAction`, `CustomBadge`'s wrapping, `AppRoutes.oilRemindersPath`, `AppFormat.month`, `AppIcons.droplet`, `reminderMessageFirst` and `reminderMessageFirstNoPlate`.

- [ ] **Step 1:** Delete the files listed; remove every reference (wiring in `app.dart`, router, DI, home, `OilApp`'s resume) so the app is back to main's shape plus the kept pieces.
- [ ] **Step 2:** In `oil_change.dart` remove `OilEstimate`, `OilStatus`, `soonDays`, `staleDays`, `minRhythmDays`, `minGapDays`, `maxGapDays`, `gapsKept`, `_day`, `_ownGapDays`, `nextChange`, `daysUntil`, `statusOn`; add `brand` to `OilVisit`. Trim `oil_change_test.dart` to the kept functions and assert `visitOf(...)!.brand`.
- [ ] **Step 3:** Remove the ARB keys no remaining code reads (`grep` each `reminder*`, `invoiceNextChange*`, `whatsappNextChange` key across `lib/`), keep the two kept messages, `flutter gen-l10n`. Remove `AppIcons.clock`/`phoneOff` only if nothing reads them.
- [ ] **Step 4:** `flutter analyze` → no issues; `flutter test` → all pass.
- [ ] **Step 5:** Commit `Reminders: strip the history-guessing design back to the parts the seller-set reminder reuses`.

### Task 2: `AppSwitchTile` joins the kit

**Files:**
- Create: `lib/core/widgets/app_switch_tile.dart`, `test/core/widgets/app_switch_tile_test.dart`
- Modify: `lib/features/products/view/new_product_view.dart` (`_kindSwitch` uses it), `lib/app/gallery/gallery_view.dart`, `.claude/rules/widgets.md` (catalogue entry under Inputs; replace the "one raw Material control … 05's `Switch`" paragraph; add `CustomSnackBar`'s `actionLabel, onAction` to its entry)

**Interfaces:**
- Produces: `AppSwitchTile({Key? key, required String title, String? subtitle, required bool value, required ValueChanged<bool>? onChanged})` — `MergeSemantics` over `AppListTile(title, subtitle, trailing: Switch(value, onChanged))`, exactly 05's current shape.

- [ ] **Step 1:** Test `AppSwitchTile` over `testLocales`: tapping the row calls `onChanged(!value)`; `expectMeetsGuidelines`; one semantics node carries the title and the toggled state.
- [ ] **Step 2:** Run it → fails (no widget).
- [ ] **Step 3:** Implement; move 05's two rows onto it; add the gallery section.
- [ ] **Step 4:** `flutter test test/core/widgets/app_switch_tile_test.dart test/features/products` → pass.
- [ ] **Step 5:** Commit `Kit: AppSwitchTile, 05's two switch rows move onto it`.

### Task 3: The `reminders` table and the first upgrade

**Files:**
- Create: `lib/core/database/tables/reminders_table.dart`, `test/fixtures/schema_v1.sql`, `test/core/database/migration_test.dart`
- Modify: `lib/core/database/app_database.dart`, `lib/core/database/app_database.g.dart` (regenerated), `CLAUDE.md` (the "schema stays at version 1 until the first release" sentences, both places, become the spec's D1 wording)

**Interfaces:**
- Produces: `Reminders` table, data class `ReminderRow`: `id` int autoincrement; `saleId` int `.unique().references(Sales, #id)()`; `remindOn` dateTime; `sentAt` dateTime nullable. `db.reminders`. `schemaVersion => 2`; `onUpgrade: (m, from, to) async { if (from < 2) await m.createTable(reminders); }`.
- Produces: `test/fixtures/schema_v1.sql` — schema 1's DDL, captured **before** the table is added: open `AppDatabase(NativeDatabase.memory())` on the current code and write every `SELECT sql FROM sqlite_master WHERE sql IS NOT NULL` statement, `;`-separated. Tasks 4 and 10 reuse it. (This replaces the spec's `drift_dev schema dump`: the project runs only two generators.)

- [ ] **Step 1:** Capture the fixture on the unchanged schema (a throwaway script or test; do not commit the script).
- [ ] **Step 2:** Write `migration_test.dart`: `'a schema 1 database keeps every row and gains an empty reminders table'` — create a temp file, run the fixture plus `PRAGMA user_version = 1` through `sqlite3`, insert one row in each of the eight tables (the settings row with id 1), close, open `AppDatabase(NativeDatabase(file))`; expect `PRAGMA user_version` 2, each table's row back, `reminders` empty, and a reminder insertable. Second test: `'a fresh database is created at 2 with reminders'`.
- [ ] **Step 3:** Run → fails (version 1, no table).
- [ ] **Step 4:** Add the table, register it in `@DriftDatabase`, bump the version, add `onUpgrade`; `dart run build_runner build --delete-conflicting-outputs`.
- [ ] **Step 5:** `flutter test test/core/database` → pass; `flutter analyze` clean.
- [ ] **Step 6:** Commit `Database: schema 2 adds the reminders table, the first upgrade`.

### Task 4: Restore accepts a version-1 copy

**Files:**
- Modify: `lib/features/backup/data/backup_local_data_source.dart` (`_check`, the copy loop)
- Test: `test/features/backup/data/backup_local_data_source_test.dart`

**Interfaces:**
- Consumes: `test/fixtures/schema_v1.sql` (Task 3).
- Produces: `_check` accepts `1 <= user_version <= db.schemaVersion`, else `IncompatibleBackupFailure`; a table missing from `backup.sqlite_master` is skipped by the column check and the copy loop.

- [ ] **Step 1:** Tests: `'restores a version 1 copy and leaves reminders empty'` (a v1 file built from the fixture with a product and a sale; after restore the sale is back and `reminders` is empty, even though main held a reminder before); `'a version 2 copy brings its reminders back'` (snapshot → restore round trip); `'refuses a copy from a newer version'` (`user_version` 3 → `IncompatibleBackupFailure`); `'a version 1 copy with other columns is still refused'`.
- [ ] **Step 2:** Run → the version-1 tests fail.
- [ ] **Step 3:** Implement.
- [ ] **Step 4:** `flutter test test/features/backup` → pass.
- [ ] **Step 5:** Commit `Restore: a copy made before reminders still restores, with none`.

### Task 5: Reminders in the sales data layer

**Files:**
- Create: `lib/features/sales/model/reminder.dart`, `test/features/sales/data/reminders_data_test.dart`, `test/features/sales/model/reminder_test.dart`
- Modify: `lib/features/sales/model/sale_draft.dart`, `lib/features/sales/model/sale_line.dart`, `lib/features/sales/model/invoice.dart`, `lib/features/sales/data/sales_local_data_source.dart`, `lib/features/sales/data/sales_repository.dart`, `test/support/sales.dart`

**Interfaces:**
- Consumes: `db.reminders` (Task 3), `visitOf`/`intervalMonths`/`addMonths` (Task 1).
- Produces (`model/reminder.dart`):
  - `enum ReminderSpan { twoWeeks, month, twoMonths, threeMonths, fourMonths, sixMonths }` with `DateTime dueFrom(DateTime saleDay)` (local midnight of the due day: `DateTime(y, m, d + 14)` or `addMonths` of the day), `static ReminderSpan forMonths(int months)` (3, 4, 6 → their value; anything else → `fourMonths`), `static ReminderSpan? matching(DateTime saleDay, DateTime remindOn)`.
  - `class Reminder extends Equatable { int saleId; int customerId; String name; String? phone; String? plate; DateTime saleDay; String oilBrand; String oilGrade; DateTime remindOn; }`, `bool get canSend => phone != null`.
  - `bool sameCar(String? a, String? b)`: true when either is null/blank or `SearchText.fold(a) == SearchText.fold(b)`.
  - `class ReminderTarget extends Equatable { int saleId; int customerId; DateTime saleDay; String oilGrade; DateTime? remindOn; bool hasPhone; }` — what the sheet needs, so a view never fetches an invoice. `Invoice.reminderTarget` and `Reminder.target` build it.
- Produces: `extension on SaleLine { OilLine get oilLine }` and the same on `InvoiceLine`.
- Produces: `SaleDraft` gains `DateTime? remindOn` and `bool isOilChange` (default false). `Invoice` gains `int customerId`, `bool isOilChange`, `DateTime? remindOn`, `DateTime? sentAt`, `String? oilGrade` (for the sheet's default span).
- Produces (`SalesLocalDataSource`, wrapped one-to-one in `SalesRepository` with `guard`/`guardStream`):
  - `add(SaleDraft)`: inside its transaction, after the sale row, when `isOilChange` → `_clearCar(customerId, plate, exceptSaleId: saleId)`, then insert the reminder when `remindOn != null`. Phone: pass `draft.phone` to `_customerId` (the draft decides when it carries one).
  - `Future<void> setReminder(int saleId, DateTime? remindOn)`: one transaction; null deletes the row; a date clears the car's other unsent reminders, then upserts with `sentAt` null.
  - `Future<void> setCustomerPhone(int customerId, String phone)`.
  - `Future<void> markSent(int saleId, DateTime at)`, `Future<void> unmarkSent(int saleId)`.
  - `Stream<List<Reminder>> watchReminders()`: unsent reminders of live sales, one join of reminders, sales, customers, lines and products folded in Dart (as `_periodSales`), oil brand and grade from `visitOf` of the sale's lines, ordered by `remindOn` then sale id.
  - `getInvoice` fills the new `Invoice` fields.

- [ ] **Step 1:** `reminder_test.dart`: `dueFrom` for every span from 31 Jan (month → 28/29 Feb, clamped), from a day in the summer-time change week (no hour drift: result is midnight); `forMonths(3/4/6/5)`; `matching` round-trips each span and is null for a picked day; `sameCar` with `'ق ط ر 1234'` vs `'قطر1234'` (true), different plates (false), null or `''` vs any (true).
- [ ] **Step 2:** `reminders_data_test.dart` over `AppDatabase(NativeDatabase.memory())`: a sale with `remindOn` writes one reminder; an oil-change sale without one deletes the customer's unsent reminder on the same car and keeps the one on another plate and the sent one; `setReminder` replaces the car's newer unsent reminder when set on an older invoice; null deletes; a new date clears `sentAt`; `markSent` hides it from `watchReminders`, `unmarkSent` brings it back; a voided sale's reminder never streams; a cash sale with a phone in the draft writes it on the customer; `getInvoice` carries `customerId`, `isOilChange`, `remindOn`, `sentAt`; a back-dated sale with a reminder already past still streams.
- [ ] **Step 3:** Run → fails.
- [ ] **Step 4:** Implement models, extensions, data source and repository; extend `sampleSaleDraft`/`sampleInvoice` with the new fields.
- [ ] **Step 5:** `flutter test test/features/sales` → pass.
- [ ] **Step 6:** Commit `Sales: a reminder per sale, one unsent per car, written with the sale`.

### Task 6: The switch and choices on 03

**Files:**
- Create: `lib/features/sales/view/widgets/reminder_choices.dart`, `test/features/sales/view/widgets/reminder_choices_test.dart`
- Modify: `lib/features/sales/view_model/new_sale_state.dart`, `new_sale_cubit.dart`, `lib/features/sales/view/new_sale_view.dart`, ARB files, their tests

**Interfaces:**
- Consumes: `ReminderSpan`, `SaleLine.oilLine`, `visitOf`, `intervalMonths` (Tasks 1, 5).
- Produces: `ReminderChoices({required bool on, required ValueChanged<bool> onToggled, required ReminderSpan? span, required ValueChanged<ReminderSpan> onSpan, required DateTime? remindOn, required DateTime? pickedDay, required DateTime firstDay, required DateTime lastDay, required ValueChanged<DateTime> onDayPicked})` — `AppSwitchTile` «فكّرني بتغيير الزيت»; when on, `ChoiceChips<ReminderSpan>` (no label) plus a tonal `CustomElevatedButton` (`AppIcons.calendar`, «اختار يوم» or the picked day) opening `showDatePicker(firstDate: firstDay, lastDate: lastDay, initialDate: remindOn)`, and the line «معاد التغيير الجاي: يوم {d month} تقريبًا». Task 7 reuses it.
- Produces (state): `NewSaleState` gains `bool reminderOn` (false), `ReminderSpan? reminderSpan`, `DateTime? reminderDay`, `bool reminderPicked`; getters `OilVisit? get oilVisit`, `DateTime get saleDay` (`day` or `now`'s day), `DateTime? get remindOn` (null unless on and an oil change; picked day, else the picked span, else `forMonths(intervalMonths(grade))`).
- Produces (cubit): `reminderToggled(bool on)`, `reminderSpanPicked(ReminderSpan span)`, `reminderDayPicked(DateTime day)`; `_validate` sets `isOilChange: state.oilVisit != null`, `remindOn: state.remindOn`, `phone:` the typed phone when آجل or `remindOn != null`.
- ARB (Arabic template, English beside): `reminderSwitch` «فكّرني بتغيير الزيت», `reminderSpanTwoWeeks` «أسبوعين», `reminderSpanMonth` «شهر», `reminderSpanTwoMonths` «شهرين», `reminderSpanMonths` «{count} شهور» (3, 4, 6), `reminderPickDay` «اختار يوم», `reminderDueLine` «معاد التغيير الجاي: يوم {date} تقريبًا», `reminderNoPhone` «من غير رقم مش هنقدر نبعتله تذكير».

- [ ] **Step 1:** Cubit tests: off by default and `remindOn` null; on with a 10W-40 line → `fourMonths`, 5W-30 → six, 20W-50 → three; a picked span stays when the lines change grade; a picked day wins over the span; removing the oil line hides it and the draft carries no reminder; the draft's phone is the typed one when cash and on; cash → آجل → cash with the reminder on keeps the typed phone (Review Focus 2); a back-dated sale (`start(day:)`) counts from that day.
- [ ] **Step 2:** `ReminderChoices` widget test over `testLocales`: off shows only the switch; on shows the chips, the day button and the due line; tapping a chip calls `onSpan`; `expectMeetsGuidelines`.
- [ ] **Step 3:** View test on 03: the section appears only with an oil-change line, between the lines and the payment; on a cash sale with the switch on and a customer without a phone the phone field and «من غير رقم…» show, never twice in آجل; with a matched customer who has a phone, no field.
- [ ] **Step 4:** Run → fail. Implement. Run → pass (`flutter test test/features/sales`).
- [ ] **Step 5:** Commit `New sale: a reminder switch on an oil change, set from the grade`.

### Task 7: 08's reminder row, the sheet and the caption

**Files:**
- Create: `lib/features/sales/view/widgets/reminder_sheet.dart`, `lib/features/sales/view_model/reminder_cubit.dart`, `reminder_state.dart`, tests for each
- Modify: `lib/features/sales/view/invoice_view.dart`, `lib/features/sales/view/widgets/sale_text.dart`, `lib/features/sales/sales_di.dart`, ARB files, `test/features/sales/view/invoice_view_test.dart`, `sale_text_test.dart`

**Interfaces:**
- Consumes: `ReminderChoices` (Task 6), `SalesRepository.setReminder`/`setCustomerPhone` and the `Invoice` fields (Task 5).
- Produces: `ReminderCubit({required SalesRepository repository})`, registered `registerFactory`; `start(ReminderTarget target)` seeds `on` (always true: the sheet opens to add or change), the span from `ReminderSpan.matching` or the picked day, else the default from `intervalMonths(target.oilGrade)`; intents `toggled`, `spanPicked`, `dayPicked`, `phoneChanged`, `save()` → status `saved`/`failed` (writes the phone first when typed, then `setReminder(saleId, on ? remindOn : null)`).
- Produces: `Future<bool> showReminderSheet(BuildContext context, ReminderTarget target, {PhonePick pickPhone = pickContactPhone})` — the phone field shows when `!target.hasPhone`; the day picker runs from the day after `saleDay` to a year after it; returns true when saved; the caller reloads.
- Produces: `InvoiceText.whatsappMessage(AppLocalizations ar, String shopName, {required DateTime today})` adds `whatsappNextChange` «معاد تغيير الزيت الجاي يوم {date} تقريبًا، نشوفك بالسلامة» (`AppFormat.dayMonth(remindOn, 'ar')`) after the balance line when `remindOn` is today or later.
- 08: for a live oil-change invoice, a row above the footer: «معاد التغيير الجاي: يوم {d month} تقريبًا» (+ a neutral `CustomBadge` «اتبعت» when `sentAt` is set) with a text button «تعديل», or «من غير تذكير» with «ضيف تذكير». ARB: `reminderNone` «من غير تذكير», `reminderAdd` «ضيف تذكير», `reminderEdit` «تعديل», `reminderSent` «اتبعت», `reminderSave` «حفظ», `reminderSheetTitle` «تذكير تغيير الزيت».

- [ ] **Step 1:** Cubit tests: seeding from an invoice with each span and with a picked day; turning the switch off saves null; a typed phone is written before the reminder; a failure emits `failed` with the failure.
- [ ] **Step 2:** Sheet and 08 view tests: the row in its three states (none, set, sent), hidden on a voided invoice and on an invoice with no oil change; «تعديل» opens the sheet and a save reloads 08 with the new date; the caption line present for today/later, absent for a past date (Review Focus 4) and with no reminder.
- [ ] **Step 3:** Run → fail. Implement. Run → pass.
- [ ] **Step 4:** Commit `Invoice: the reminder row, its sheet, and the date in the WhatsApp caption`.

### Task 8: The list, home's card and sending

**Files:**
- Create: `lib/features/sales/view_model/reminders_cubit.dart`, `reminders_state.dart`, `lib/features/sales/view/reminders_view.dart`, `lib/features/sales/view/widgets/reminders_card.dart`, `reminder_tile.dart`, `reminder_text.dart`, `reminder_actions.dart`, tests for each, `test/support/reminders.dart` (`FakeRemindersCubit`, `sampleReminder`)
- Modify: `lib/features/sales/sales_di.dart`, `lib/app/app.dart` (provide it; resume calls `refreshDay`), `lib/app/routes/app_router.dart` (`/oil-reminders`; the home branch passes `HomeView(remindersCard: const RemindersCard())`), `lib/features/home/view/home_view.dart` (`final Widget? remindersCard`, drawn under the metric tiles), ARB files, `test/app/routes/app_router_test.dart`, `test/features/home/view/home_view_test.dart`

**Interfaces:**
- Consumes: `SalesRepository.watchReminders`/`markSent`/`unmarkSent`/`setReminder` (Task 5), `showReminderSheet` (Task 7), `sendTextOnWhatsapp`, `CustomSnackBar`'s action.
- Produces: `RemindersCubit({required SalesRepository repository, DateTime Function() now = DateTime.now})`, app-scoped `registerLazySingleton` started `..watch()` with a `dispose:` that closes it. State: `RemindersState { List<Reminder>? all; DateTime today; Failure? failure }` with getters `due` (remindOn ≤ today + 3 days, phone first then «من غير رقم», each oldest due first), `sendable` (`due` with a phone). Intents: `watch()`, `refreshDay()`, `Future<void> markSent(Reminder r)`, `Future<void> unmarkSent(Reminder r)`, `Future<void> remove(Reminder r)`, `Future<void> restore(Reminder r)` (`setReminder(r.saleId, r.remindOn)`).
- Produces: `ReminderText` on `Reminder`: `message(AppLocalizations ar, String shopName)` → `reminderMessageFirst`/`…NoPlate` with `AppFormat.month(saleDay, 'ar')`; `dueText(AppLocalizations l10n, DateTime today)` → `reminderDueToday` «المعاد النهارده», `reminderDueTomorrow` «المعاد بكره», `reminderDueIn` «المعاد بعد {count} …» (ICU plural, all six categories), `reminderOverdue` «المعاد عدّى من {count} …»; `oilLabel` → `'$oilBrand $oilGrade'` isolated.
- Produces: `sendReminder(BuildContext, Reminder)` (guarded against a second tap while one is in flight, Review Focus 3) and `openReminderMenu(BuildContext, Reminder)` («غيّر المعاد» → `showReminderSheet(context, reminder.target)`, «شيل» → `remove` with undo). Snackbars: `reminderOpened` «فتحنا واتساب لـ {name}», `reminderRemoved` «شلنا تذكير {name}», action `undo`.
- Screen `/oil-reminders`: title «معادهم للتغيير», the sendable rows then a «من غير رقم» `SectionHeader` and its rows (trailing «زوّد رقمه» → the sheet), an empty view when none, `CustomErrorView` with retry on failure.
- Card: shown only when `sendable` is not empty; badge with its count; first three `ReminderTile`s with «واتساب»; «عرض الكل» pushes `AppRoutes.oilRemindersPath`.

- [ ] **Step 1:** Cubit tests with an injected clock: the 3-day window (today+3 in, today+4 out), overdue kept, ordering and grouping, `refreshDay` after midnight moves the window (Review Focus 5), `markSent`/`unmarkSent`/`remove`/`restore` call the repository, the stream's failure shows.
- [ ] **Step 2:** Text tests: every due phrase in Arabic (0, 1, 2, 3, 11 days, both directions) and both messages.
- [ ] **Step 3:** Widget tests: the tile (name, oil label, invoice number, plate, due text, «واتساب» or «زوّد رقمه»); the card hidden with only no-phone rows and shown with sendable ones, three at most; the screen's groups, empty and error states; a double tap on «واتساب» opens WhatsApp once (mock the `com.flutterknights.oil/whatsapp` channel) and marks it sent; undo calls `unmarkSent`; the router pushes `/oil-reminders`; home draws the card it is given.
- [ ] **Step 4:** Run → fail. Implement. Run → pass.
- [ ] **Step 5:** Commit `Reminders: the list, home's card, and sending on WhatsApp`.

### Task 9: Docs and the whole suite

**Files:**
- Modify: `CLAUDE.md` (Built list: the reminder, its table, the upgrade and restore rule, the routes; Not built: kilometres, notifications, a second reminder), `.claude/rules/architecture.md` (reminders inside sales; the schema-change rule; home takes the card from the router), `.claude/rules/routing-and-navigation.md` (`/oil-reminders`, no `extra`), `.claude/rules/localization.md` (the reminder message is Arabic like the captions), `.claude/rules/state-management-patterns.md` (`RemindersCubit` app-scoped over a stream)

- [ ] **Step 1:** Update the docs; remove every mention of the first design (`HydratedCubit` log, exits, `lib/features/reminders/`).
- [ ] **Step 2:** `flutter analyze` → no issues; `flutter test` → all pass.
- [ ] **Step 3:** Commit `Docs: the seller-set oil-change reminder`.

### Task 10: Emulator, Maestro and demo data (controller)

**Files:**
- Create: `.maestro/flows/14-oil-reminders/*.yaml` (sale with the switch on → 08 row and caption; add from 08; list send opens the share fallback and leaves the list; switch off saves none), `.maestro/helpers/sale_reminder_on.yaml` if a step repeats
- Modify: `.maestro/README.md` (the new folder and helper)

- [ ] **Step 1:** Upgrade on a device: install main's debug APK on the emulator, add a product and two sales, then `adb install -r` the branch's debug APK; the data is all there and a reminder can be set (Review Focus 1).
- [ ] **Step 2:** Run the new flows and the smoke flows plus 06, 08 and 11 (03 and 08 changed) → all pass.
- [ ] **Step 3:** Seed demo data on the emulator with a throwaway `flutter test` script outside `test/` that builds a schema-2 database through `SalesLocalDataSource`: oils of three grades, a filter, five customers (four with phones), sales over the past months with reminders due today, tomorrow, in 3 days, 5 days overdue, one without a phone, one next month, one sent; push it with `adb push` + `run-as com.flutterknights.oil` into `app_flutter/oil.sqlite`, relaunch, and screenshot home, the list, 03 and 08.
- [ ] **Step 4:** Commit the flows and README.

---

After Task 10: `/code-review` and `/simplify` on the branch, both reports saved under `docs/review/2026-12-11-oil-change-reminder-*.md`, fixes applied, the suite green, the branch pushed and a PR opened for CI. Never merged without the user.
