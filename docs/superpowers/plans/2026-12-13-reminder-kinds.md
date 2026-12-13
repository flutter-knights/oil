# Oil-change reminders: kinds, and reminders without a sale — Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** A reminder has a kind (engine «ماتور» or gearbox «فتيس»), gear-oil lines offer a gearbox reminder, and the seller can add a reminder with no sale («زيت العميل») from the list or from 07.

**Architecture:** `OilKind` and the litre rules live in `products/model/oil_change.dart`. Schema 3 rebuilds `reminders` so each row carries its own customer, car, kind and change day, `sale_id` turns optional and `UNIQUE (sale_id, kind)` holds. Everything else stays in `lib/features/sales/`: one data source and one repository, `NewReminderCubit` and `NewReminderView` for `/new-reminder`.

**Tech Stack:** Flutter 3.44.6, Drift 2.35 (`alterTable`/`TableMigration`), flutter_bloc (Cubit), GetIt, mocktail, sqlite3 CLI (fixture only).

**Spec:** `docs/superpowers/specs/2026-12-13-reminder-kinds-design.md`. It builds on `docs/superpowers/specs/2026-12-11-oil-change-reminder-design.md`. Read both before any task.

## Global Constraints

- The shop is live on schema 2. Every reminder keeps its id, `remind_on`, `sent_at` and `cleared_by`. Version-1 and version-2 Drive copies still restore.
- Schema 3 is shared with the supplier-accounts plan. This plan owns `schemaVersion => 3` and the `if (from < 3)` block. The supplier plan only appends its `createTable` calls inside that block and its `_addedIn` entries at 3.
- Never create a line-less sale for a reminder. A sale with no lines marks an old debt.
- Dates use the `DateTime` constructor, never a `Duration` (Egypt keeps summer time). A change day is `dateOnly(...)` local midnight, computed in Dart, never in SQL.
- `OilKind` is stored by `name` (`'engine'`, `'gearbox'`). Engine is always listed first (`OilKind.values` order).
- `.claude/rules/*.md` apply: MVVM, the kit only, `context.l10n`, `AppFormat` for dates, and `AppFormat.isolate` for a name inside a sentence. WhatsApp text is always Arabic (`lookupAppLocalizations(const Locale('ar'))`).
- The user's global rules: no comments or doc comments anywhere, and no redundant type annotations.
- Codegen: `dart run build_runner build --delete-conflicting-outputs` rewrites `lib/core/database/app_database.g.dart`, and `flutter gen-l10n` rewrites `lib/l10n/gen/`. Commit both outputs. Arabic (`app_ar.arb`) is the template; add each key to `app_en.arb` too.
- The disk is nearly full. Never build an APK.
- Every task ends with `flutter analyze` → "No issues found!" and `flutter test` → all pass. Make one commit per task. Each message ends with `Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>`.
- Mocktail: register `OilKind.engine` and a `sampleReminderDraft()` as fallback values wherever `any()` matches them.

## Review Focus

1. **Own-oil rows have `sale_id NULL`.** `sale_id <> :by` is NULL in SQL, so a sale's clearing would silently skip own-oil reminders. A seller expects the next oil change on that car to clear them. Task 4 pins this with "a sale clears an own-oil reminder of its kind on the same car".
2. **One sale with two reminders (engine + gearbox).** «واتساب», «تم التنبيه», «شيل» and the sending guard must act on one row, not both. Task 4 pins "setSentAt marks only that reminder", and Task 7 pins "sending one of a sale's two reminders leaves the other's button enabled".
3. **A migrated row whose sale was made late in the evening.** `changed_on` must equal `dateOnly(sale.createdAt)` in the phone's zone, never the UTC day. Task 2's fixture holds a sale at 23:30 Cairo time.
4. **A non-gear fluid with a gear-range number in its grade** (hydraulic «ISO 100», grease «EP 2 / 220»). It is neither gearbox nor engine, so it must not offer a card or clear a reminder. Task 1 pins this.
5. **A blank or whitespace plate.** It counts as no plate for the clearing guard, so a switched-off visit with plate `''` or `'  '` clears nothing. Task 3 pins this.

---

### Task 1: Kinds, detection and the year span

**Files:**
- Modify: `lib/features/products/model/oil_change.dart`, `lib/features/sales/model/reminder.dart` (`ReminderSpan`, `ReminderPick`), `lib/features/sales/view/widgets/reminder_choices.dart` (chip label), `lib/l10n/arb/app_ar.arb`, `lib/l10n/arb/app_en.arb`
- Test: `test/features/products/model/oil_change_test.dart`, `test/features/sales/model/reminder_test.dart`, `test/features/sales/view/widgets/reminder_choices_test.dart`

**Interfaces:**
- Produces:
  - `enum OilKind { engine, gearbox }`
  - `const minVisitMl = 2000;` and `const minGearVisitMl = 1000;`. `maxVisitMl` and `tradeContainerMl` go.
  - `bool isGearOil(OilLine line)` and `bool isEngineOil(OilLine line)`
  - `OilVisit? visitOf(Iterable<OilLine> lines, {OilKind kind = OilKind.engine})`
  - `Map<OilKind, OilVisit> visitsOf(Iterable<OilLine> lines)`: the kinds the lines make, in `OilKind.values` order
  - `int intervalMonths(String grade, {OilKind kind = OilKind.engine})`
  - `ReminderSpan.year(12)`, declared last
  - `static ReminderSpan forGrade(String grade, {OilKind kind = OilKind.engine})`
  - `ReminderPick.activeSpan(String grade, {OilKind kind = OilKind.engine})`
  - `ReminderPick.remindOn(DateTime from, String grade, {OilKind kind = OilKind.engine})`

**Detection rules:**
- Split today's `_notEngine` into two patterns:
  - `_gearWord`: `gear|atf|dexron|cvt|transmission|transmax|transaxle|differential|ناقل|جير|فتيس|ديفرنس|ترانس`
  - `_otherFluid`: every other word now in `_notEngine` (hydraulic, grease, brake, coolant, antifreeze, radiator, and their Arabic forms)
- A **gear grade** is a grade, read through `_plain`, holding a whole number from 70 to 250 that stands apart from other digits. These are the SAE gear numbers (70W–85W, 80–250).
  - Settled ambiguity: the spec says "70 or more". Taken literally, that reads «Quartz 9000 5W-40» as gear oil, and today's test calls it engine oil. Capping the range at 250 keeps that test true.
- `isGearOil`:
  - not a piece (`sizeMl != pieceSizeMl`);
  - has a grade or a name;
  - the folded brand, grade and name do not match `_otherFluid`;
  - and either the folded text matches `_gearWord` or the grade is a gear grade.
- `isEngineOil`: has a grade, is not a piece, matches neither pattern, and its grade is not a gear grade.
- Engine visit: the engine lines total 2 L or more. There is no upper limit and no container is skipped.
- Gearbox visit: the gear lines total 1 L or more, with no upper limit.
- Both kinds return the main line's brand and grade, and the total ml.
- `intervalMonths(_, kind: gearbox)` is always 12.

- [ ] **Step 1: Write the failing tests.** In `oil_change_test.dart`:
  - `'a gear grade is gear oil, not engine oil'`: for each of `75W-90`, `80W-90`, `85W-140`, `SAE 90`, `80-90`, `140`, `GL-5 75W-90`: `isGearOil` is true and `isEngineOil` is false. Remove these four from `'any grade counts, with a W or without one'`, which keeps `20-50`, `SAE 40` and the rest as engine.
  - `'a gearbox word makes gear oil'`: `ATF Dexron III`, `جير 80W`, brand `Gear King` with `5W-30`, and name `زيت فتيس` with grade `''` → `isGearOil` true.
  - `'other fluids with a gear-range number are neither'`: `هيدروليك` + `ISO 100`, `Grease` + `EP 220`, `Prestone` + `G12` antifreeze → `isGearOil` and `isEngineOil` both false.
  - `'an engine product line number is not a gear grade'`: `Quartz 9000 5W-40` and `Motul 300V 5W-40` → `isEngineOil` true, `isGearOil` false.
  - `'pieces and used oil are never gear oil'`: `sizeMl: 0` with name `فلتر فتيس` → false.
  - Replace `'3 L is the smallest visit and 12 L the largest'` with `'an engine visit is 2 L or more, with no upper limit'`:
    - 1×1000 → null; 2×1000 → 2000;
    - 10×4000 → 40000;
    - loose 1000 → null; loose 2000 → 2000.
  - Replace `'a trade container of 10 L or more is skipped'` with `'a drum counts toward the visit'`: `[line(sizeMl: 20000), line()]` → ml 24000.
  - `'a gearbox visit is gear lines from 1 L, with no upper limit'`:
    - `visitOf([line(grade: '80W-90', sizeMl: 1000)], kind: OilKind.gearbox)!.ml == 1000`;
    - 500 ml loose → null;
    - 12×1000 → 12000;
    - an engine-only `[line()]` → null for gearbox.
  - `'gear lines add no engine litres'`: `[line(grade: '80W-90', sizeMl: 1000, qty: 3)]` → `visitOf(...)` (engine) is null.
  - `'visitsOf lists engine before gearbox'`: `[line(), line(grade: '80W-90', sizeMl: 1000, qty: 3)]` → `.keys.toList() == [OilKind.engine, OilKind.gearbox]`.
  - `'gearbox is always a year'`: `intervalMonths('80W-90', kind: OilKind.gearbox) == 12` and `intervalMonths('', kind: OilKind.gearbox) == 12`.

  In `reminder_test.dart`:
  - `'year lands on the calendar's last day'`: `ReminderSpan.year.dueFrom(DateTime(2026, 3, 10)) == DateTime(2027, 3, 10) == reminderLastDay(DateTime(2026, 3, 10))`.
  - `ReminderSpan.forMonths(12) == ReminderSpan.year`.
  - `ReminderSpan.forGrade('', kind: OilKind.gearbox) == ReminderSpan.year` and `ReminderSpan.forGrade('') == ReminderSpan.fourMonths`.
  - `const ReminderPick(on: true).activeSpan('80W-90', kind: OilKind.gearbox) == ReminderSpan.year`.

  In `reminder_choices_test.dart`, `'the year chip «سنة» is last'`.
- [ ] **Step 2:** Run `flutter test test/features/products/model/oil_change_test.dart test/features/sales/model/reminder_test.dart test/features/sales/view/widgets/reminder_choices_test.dart`. Expected: FAIL to compile, because `OilKind`, `isGearOil` and `ReminderSpan.year` do not exist yet.
- [ ] **Step 3: Implement.** Add the ARB key `reminderSpanYear`: «سنة» / "A year". `ReminderChoices._label` returns it for `ReminderSpan.year`. Run `flutter gen-l10n`.
- [ ] **Step 4:** Run `flutter test`. Fix any older test whose fixture relied on the 3–12 L window or the 10 L skip (in `new_sale_cubit_test`, `reminders_data_test` and `invoice_test`) by changing the fixture, never the rule. Then run `flutter analyze`. Expected: clean.
- [ ] **Step 5:** Commit `Reminders: an oil kind, gear-oil detection, 2 L engine and 1 L gearbox visits, the year span`.

### Task 2: Schema 3: `reminders` rebuilt, migrated and restored

**Files:**
- Create: `test/fixtures/schema_v2.sql`
- Modify: `lib/core/database/tables/reminders_table.dart`, `lib/core/database/app_database.dart` (+ `.g.dart`), `lib/features/backup/data/backup_local_data_source.dart`, `lib/features/sales/data/sales_local_data_source.dart` (compile only), `test/support/sales.dart`
- Test: `test/core/database/migration_test.dart`, `test/features/backup/data/backup_local_data_source_test.dart`, `test/features/sales/data/reminders_data_test.dart` (helpers only)

**Interfaces:**
- Produces `Reminders`, with columns in this exact order, which is the restore contract:
  - `id` (autoIncrement)
  - `saleId` (`integer().nullable().references(Sales, #id)`)
  - `customerId` (`references(Customers, #id)`)
  - `plate` (`text().nullable()`)
  - `kind` (`text().withDefault(const Constant('engine')).check(kind.isIn(const ['engine', 'gearbox']))`)
  - `changedOn` (`dateTime()`)
  - `remindOn`
  - `sentAt` (nullable)
  - `clearedBy` (`@ReferenceName('clearedReminders')`, nullable, references `Sales`)
  - `replacedBy` (`@ReferenceName('replacedReminders')`, `integer().nullable().references(Reminders, #id)`)
  - `uniqueKeys => [{saleId, kind}]`
- Produces `Future<void> dateReminderChanges()`, a method on `AppDatabase` itself, not an extension, because the migration calls it with an implicit `this`. It sets `changed_on = dateOnly(changed_on)` on every row not already at midnight. Migration and restore both call it.
- Produces `schemaVersion => 3`.

- [ ] **Step 1: Generate the fixture before touching the table**, at main's schema 2.
  1. Write a throwaway `test/make_v2_fixture_test.dart`. It opens `AppDatabase(NativeDatabase(File('build/fixture/v2.sqlite')))`, runs `customSelect('SELECT 1').get()` so `onCreate` seeds settings, and closes.
  2. `mkdir -p build/fixture && flutter test test/make_v2_fixture_test.dart && rm test/make_v2_fixture_test.dart`.
  3. Pipe these rows into `sqlite3 build/fixture/v2.sqlite`, with fixed epoch seconds:
     - customers:
       - `(1, 'أحمد سعيد', '01012345678')`
       - `(2, 'محمد فتحي', NULL)`
     - products: `(1, 'Castrol', '10W-40', 4000, 'both', 70000, 4, 0, 3)`
     - sales:
       - 1: customer 1, debt, plate `'ق ط ر 1234'`
       - 2: customer 1, debt, plate `'ن ص ق 7310'`
       - 3: customer 2, cash, plate NULL, `created_at` at **21:30 UTC** (23:30 in Cairo)
       - 4: customer 1, debt, plate `'ق ط ر 1234'`
     - sale_lines: one `whole` line of product 1 per sale.
     - reminders (`id, sale_id, remind_on, sent_at, cleared_by`):
       - `(1, 2, …, NULL, NULL)` live
       - `(2, 3, …, <epoch>, NULL)` sent
       - `(3, 1, …, NULL, 4)` cleared
  4. `sqlite3 build/fixture/v2.sqlite .dump > test/fixtures/schema_v2.sql && rm -r build/fixture`. The dump carries no `user_version`, so tests set `PRAGMA user_version = 2`, as `schema_v1.sql` does.
- [ ] **Step 2: Write the failing tests.** In `migration_test.dart`:
  - `'a schema 1 database …'` expects version 3 and inserts its reminder with `customerId: 1, changedOn: DateTime(2026, 3, 10)`.
  - New `'a schema 2 database keeps each reminder, filled from its sale'`. Execute the fixture, set `user_version = 2`, open the database. Assert:
    - version 3;
    - row 1: `(saleId 2, customerId 1, plate 'ن ص ق 7310', kind 'engine', sentAt null, clearedBy null, replacedBy null)`, with `remindOn` unchanged;
    - row 2 keeps its `sentAt`; row 3 keeps `clearedBy == 4`;
    - each row's `changedOn == dateOnly(sale.createdAt)`, read through Drift; row 2 is the late-evening sale;
    - every other table keeps its row count, and `PRAGMA foreign_key_check` is empty;
    - a `gearbox` row on sale 2 inserts, and a second `engine` row on sale 2 throws `SqliteException`.
  - `'a fresh database is created at 3 with reminders'`.

  In `backup_local_data_source_test.dart`:
  - `_addReminder` moves to the new companion.
  - The snapshot test expects `user_version` 3; "refuses a copy from a newer version" uses 4.
  - Rename `'a version 2 copy brings its reminders back'` to version 3.
  - New `'a version 2 copy maps its reminders onto their sales'`. Build the copy from `schema_v2.sql` + `user_version = 2`, restore, and assert the same row-by-row mapping as the migration test. Also assert `foreign_key_check` is empty, and that the next inserted reminder id is above 3.
  - New `'a version 2 copy whose reminders have other columns is refused'`: `ALTER TABLE reminders ADD COLUMN note TEXT` → `InvalidBackupFailure`.
  - `'restores a version 1 copy and leaves reminders empty'` stays.
- [ ] **Step 3:** Run both test files. Expected: FAIL. The schema is still 2.
- [ ] **Step 4: Implement the table and the migration.** Write the table and run `build_runner`. Then in `onUpgrade`:

  ```dart
  if (from < 2) await m.createTable(reminders);
  if (from < 3) {
    if (from == 2) {
      await m.alterTable(
        TableMigration(
          reminders,
          columnTransformer: {
            reminders.customerId: const CustomExpression<int>(
              '(SELECT customer_id FROM sales WHERE sales.id = reminders.sale_id)',
            ),
            reminders.plate: const CustomExpression<String>(
              '(SELECT plate FROM sales WHERE sales.id = reminders.sale_id)',
            ),
            reminders.changedOn: const CustomExpression<DateTime>(
              '(SELECT created_at FROM sales WHERE sales.id = reminders.sale_id)',
            ),
          },
          newColumns: [reminders.kind, reminders.replacedBy],
        ),
      );
      await dateReminderChanges();
    }
  }
  ```

  The supplier plan appends its `createTable` calls at the end of the `from < 3` block.
- [ ] **Step 5: Implement restore.** In `BackupLocalDataSource`:
  - `_check` returns `(List<String>, int)`, the tables and the copy's version.
  - For `reminders`, when the version is 2 and the copy's columns equal `static const _remindersV2 = 'id,sale_id,remind_on,sent_at,cleared_by'`, the table is accepted. Any other column mismatch still throws.
  - The copy loop uses this statement for that table, then calls `db.dateReminderChanges()` inside the same transaction:

  ```sql
  INSERT INTO main.reminders (id, sale_id, customer_id, plate, kind, changed_on, remind_on, sent_at, cleared_by, replaced_by)
  SELECT r.id, r.sale_id, s.customer_id, s.plate, 'engine', s.created_at, r.remind_on, r.sent_at, r.cleared_by, NULL
  FROM backup.reminders r JOIN backup.sales s ON s.id = r.sale_id
  ```
- [ ] **Step 6: Keep the app compiling at today's engine-only behaviour.**
  - `_writeReminder(...)` now also takes `customerId`, `plate` and `changedOn` (`dateOnly(sale.createdAt)`). Its upsert target is `[db.reminders.saleId, db.reminders.kind]`, and the conflict also resets `replacedBy`.
  - Update the `RemindersCompanion.insert` helpers in `test/support/sales.dart`, `reminders_data_test.dart` (`unclearedSaleIds` reads `row.saleId!`) and the backup test.
- [ ] **Step 7:** `flutter analyze` → clean, and `flutter test` → all pass.
- [ ] **Step 8:** Commit `Schema 3: reminders carry their customer, car, kind and change day; a version-2 copy still restores`.

### Task 3: Sale-backed reminders per kind

**Files:**
- Modify: `lib/features/sales/model/sale_draft.dart`, `lib/features/sales/model/invoice.dart`, `lib/features/sales/model/reminder.dart` (`ReminderTarget.kind`), `lib/features/sales/data/sales_local_data_source.dart`, `lib/features/sales/data/sales_repository.dart`, `lib/features/sales/view_model/new_sale_cubit.dart`, `lib/features/sales/view_model/reminder_cubit.dart`, `lib/features/sales/view_model/reminders_cubit.dart`, `lib/features/sales/view/invoice_view.dart`, `lib/features/sales/view/widgets/sale_text.dart`, `test/support/sales.dart`
- Test: `test/features/sales/data/reminders_data_test.dart`, `test/features/sales/model/invoice_test.dart`, `test/features/sales/model/sale_draft_test.dart` (create if missing), `test/features/sales/view_model/reminder_cubit_test.dart`

**Interfaces:**
- Consumes: `OilKind` and `visitsOf` from Task 1, and the Task 2 table.
- Produces:
  - `SaleDraft.remindOn` becomes `Map<OilKind, DateTime>`, default `const {}`. `bool get isOilChange` is replaced by `Map<OilKind, OilVisit> get visits`.
  - `typedef ReminderDates = ({DateTime remindOn, DateTime? sentAt});` in `invoice.dart`. `Invoice.reminders: Map<OilKind, ReminderDates>`, default `const {}`, replaces `remindOn` and `sentAt`.
  - `Invoice.visits`. `List<ReminderTarget> get reminderTargets` holds one target per visit kind, engine first, and is empty when voided. It replaces `oilVisit`, `isOilChange`, `oilGrade` and `reminderTarget`.
  - `ReminderTarget` gains `required OilKind kind`.
  - `SalesLocalDataSource.setReminder(int saleId, OilKind kind, DateTime? remindOn, {String? phone})`, and the repository method of the same shape.
  - Private `_clearCar(int customerId, String? plate, OilKind kind, {required int by})`. It reads the reminder rows' own `customer_id`, `plate` and `kind`. A row is live while both `cleared_by` and `replaced_by` are null, and it matches when `sale_id IS NULL OR sale_id <> by`.
- `add` decides per kind: for each kind in `draft.visits`, let `on = draft.remindOn[kind]`.
  - When `on != null` or `draft.plate?.trim().isNotEmpty == true`, call `_clearCar(..., kind, by: saleId)`.
  - Then, when `on != null`, call `_writeReminder(..., kind, on)`.
  - A visit with neither clears nothing.
- `getInvoice` reads every live row of the sale into `reminders`.
- Mechanical call-site updates for this task:
  - `NewSaleCubit._validate` sends `{OilKind.engine: date}` from today's single pick. Task 5 replaces it.
  - `ReminderCubit.save` passes `target.kind`.
  - `RemindersCubit.remove`/`restore` and `Reminder.target` pass `OilKind.engine` until Task 4. `sampleReminderTarget` gains `kind`.
  - `InvoiceView` draws today's `_ReminderRow` once per `reminderTargets` entry, from `invoice.reminders[target.kind]`.
  - `whatsappMessage` reads `reminders[OilKind.engine]`.
  - `sampleSaleDraft` keeps `DateTime? remindOn` (engine) and gains `DateTime? gearboxOn`. `sampleInvoice` keeps `remindOn`/`sentAt` (engine) and gains `Map<OilKind, ReminderDates>? reminders`.

- [ ] **Step 1: Write the failing tests.** In `reminders_data_test.dart`, add a gear product (`sampleDraft(grade: '80W-90', sizeMl: 1000)`) sold in 3 bottles, plus a new group `'kinds'`:
  - `'a gearbox change writes a gearbox reminder and leaves the car's engine one'`: the stored kinds are `{'engine', 'gearbox'}`, and both rows are uncleared.
  - `'one sale with engine and gear lines writes both kinds'`: two rows with the same `sale_id`.
  - `'an engine change clears only the car's engine reminders'`.
  - `'a visit with its switch off and a plate clears its kind on that car'`.
  - `'a visit with its switch off and no plate clears nothing'`: a cash sale.
  - `'a blank or spaced plate counts as none'`: `plate: ''` and `plate: '  '`, switch off → nothing cleared.
  - `'a visit with its switch on and no plate clears that kind on every car of the customer'`.
  - `'setReminder on the gearbox kind leaves the engine row'`: the engine `remindOn` and `sentAt` are unchanged.
  - `'a void brings back the gearbox reminder its sale cleared'`.
  - In the `getInvoice` group: `'carries one entry per live kind'`, so `invoice.reminders.keys == {engine, gearbox}`.

  Edit the existing `'an oil change without a day clears the same car's reminders, sent or not, and not another car's'` so it still holds: it sells with a plate. Add `'a cash oil change without a day clears nothing'`.

  In `invoice_test.dart`:
  - `'reminderTargets lists engine then gearbox, each with its stored day'`;
  - `'a voided invoice has no targets'`;
  - `'an old debt has no targets'`.

  In `sale_draft_test.dart`, `'visits names the kinds the lines make'`.

  In `reminder_cubit_test.dart`, `'save passes the target's kind'`: `verify(() => repository.setReminder(1078, OilKind.gearbox, any(), phone: null))`.
- [ ] **Step 2:** Run those files. Expected: FAIL to compile.
- [ ] **Step 3:** Implement the interfaces above.
- [ ] **Step 4:** `flutter analyze` → clean, and `flutter test` → all pass.
- [ ] **Step 5:** Commit `Reminders: one per kind on a sale; a visit clears its kind only with its switch on or a plate`.

### Task 4: Reminders stand on their own: own oil, id-keyed list writes

**Files:**
- Create: `lib/features/sales/model/reminder_draft.dart`
- Modify: `lib/features/sales/model/reminder.dart`, `lib/features/sales/data/sales_local_data_source.dart`, `lib/features/sales/data/sales_repository.dart`, `lib/features/sales/view_model/reminders_cubit.dart`, `lib/features/sales/view_model/reminders_state.dart`, `lib/features/sales/view_model/reminder_cubit.dart`, `lib/features/sales/view_model/reminder_state.dart`, `lib/features/sales/view/widgets/reminder_actions.dart`, `lib/features/sales/view/widgets/reminder_tile.dart`, `lib/features/sales/view/widgets/reminder_text.dart`, `lib/features/sales/view/widgets/reminder_choices.dart`, `lib/features/sales/view/widgets/reminder_sheet.dart`, `lib/features/sales/view/new_sale_view.dart` (renames only), `test/support/sales.dart`, `test/support/reminders.dart`
- Test: `test/features/sales/data/reminders_data_test.dart`, `test/features/sales/view_model/reminders_cubit_test.dart`, `test/features/sales/view_model/reminder_cubit_test.dart`, `test/features/sales/model/reminder_test.dart`

**Interfaces:**
- Produces the models:
  - `ReminderDraft({int? customerId, required String customerName, String? phone, String? plate, required OilKind kind, required DateTime changedOn, required DateTime remindOn})`, an Equatable.
  - `Reminder({required int id, int? saleId, OilKind kind = OilKind.engine, required int customerId, required String name, String? phone, String? plate, required DateTime changedOn, required String oilBrand, required String oilGrade, required DateTime remindOn, DateTime? sentAt})`. `saleDay` is renamed `changedOn`.
  - `Reminder.target` and `ReminderDraft get draft`. The draft carries `customerId`, `name`, `plate`, `kind`, `changedOn` and `remindOn`, with no phone.
  - `ReminderTarget({int? saleId, int? reminderId, required OilKind kind, required int customerId, required DateTime changedOn, required String oilGrade, DateTime? remindOn, required bool hasPhone})`. `saleDay` is renamed `changedOn`. `ReminderChoices.saleDay` is renamed `changedOn` too.
- Produces on the data source, each method mirrored on `SalesRepository` with a `guard`:
  - `Future<int> addReminder(ReminderDraft draft)`. In one transaction: `_customerId(...)` (creates the customer or sets the phone), insert, then set `replaced_by = newId` on the customer's other live rows of that kind on the same car (`sameCar`), sale-backed or own-oil.
  - `Future<void> rescheduleReminder(int id, DateTime? remindOn, {String? phone})`. A typed phone, trimmed, goes on the row's customer first. Null removes the row as `deleteReminder` does. An unchanged day writes nothing. A new day sets `remind_on` and clears `sent_at`.
  - `Future<void> deleteReminder(int id)`. In one transaction: `replaced_by = NULL` where `replaced_by = id`, then delete the row.
  - `Future<void> setSentAt(int id, DateTime? at)`: keyed by the reminder id.
  - `watchReminders`:
    - `reminders` inner-joins `customers` on `reminders.customer_id`;
    - it left-outer-joins `sales`, `sale_lines` and `products` on `reminders.sale_id`;
    - a row lists when it is live, its sent filter holds, and `sales.voided_at IS NULL`;
    - order is `remind_on`, then `reminders.id`, then the line id;
    - rows group by reminder id;
    - `oilBrand`/`oilGrade` come from `visitOf(lines, kind: row.kind)` for a sale, or are empty for own oil;
    - `plate` `''` maps to null.
- Produces on the cubits:
  - `RemindersState.sending` is `Set<int>` of reminder ids. `RemindersCubit.beginSend(int reminderId)` and `endSend(int reminderId)`.
  - `markSent`/`unmarkSent` → `setSentAt(reminder.id, …)`.
  - `remove` → `deleteReminder(reminder.id)`.
  - `restore` → `setReminder(saleId, kind, remindOn)` for a sale, else `addReminder(reminder.draft)`.
  - `ReminderCubit.save` → `setReminder(saleId, kind, remindOn, phone:)` when `target.saleId != null`, else `rescheduleReminder(target.reminderId!, remindOn, phone:)`.
  - `ReminderState.activeSpan`/`remindOn` pass `kind: target.kind`.
  - `reminderTile` keys `sending` by `reminder.id`. Its subtitle shows `invoiceTitle(saleId)` only when `saleId != null`; Task 7 adds «زيت العميل».

- [ ] **Step 1: Write the failing tests.** In `reminders_data_test.dart`, a new group `'own oil'`:
  - `'addReminder writes a row with no sale, its customer, car, kind and days'`;
  - `'a new name creates the customer with the phone'`;
  - `'a typed phone goes on a matched customer'`;
  - `'it replaces the customer's live reminder of its kind on the same car, sale-backed or own oil'` (`replacedBy == newId`);
  - `'it leaves another kind, another car and another customer'`;
  - `'two own-oil reminders of different customers both insert'`, which shows that NULL `sale_id` passes the unique key;
  - `'deleteReminder brings back what it replaced'`;
  - `'deleteReminder removes a sale-backed row by id'`;
  - `'rescheduleReminder: a new day clears sent_at; the same day keeps it; null deletes and brings back what it replaced; a typed phone goes on its customer'`;
  - `'a sale clears an own-oil reminder of its kind on the same car'` (Review Focus 1);
  - `'voiding that sale brings the own-oil reminder back'`.

  In the `'watchReminders'` group:
  - `'an own-oil reminder lists with no sale and no oil'` (`saleId` null, `oilBrand == ''`);
  - `'a replaced reminder never streams'`;
  - `'a gearbox reminder names the gear oil, not the engine oil'`;
  - `'is ordered by the day, then the reminder'`.

  In the `'setSentAt'` group, `'marks only that reminder, not the sale's other kind'` (Review Focus 2). Existing `setSentAt(saleId, …)` calls look up the row's id with a `reminderOf(saleId, [kind])` helper.

  In `reminders_cubit_test.dart`:
  - `'markSent and unmarkSent write by reminder id'`;
  - `'remove deletes by id'`;
  - `'restore puts a sale-backed reminder back through setReminder with its kind'`;
  - `'restore re-adds an own-oil reminder from its draft'`;
  - `'beginSend refuses the same id twice and accepts another reminder of the same sale'`.

  In `reminder_cubit_test.dart`:
  - `'an own-oil target saves through rescheduleReminder'`;
  - `'an own-oil gearbox target starts at a year'`.
- [ ] **Step 2:** Run them. Expected: FAIL to compile.
- [ ] **Step 3:** Implement. `sampleReminder` gains `id` (default 1), `saleId` (nullable, default 1078), `kind` and `changedOn`. `dueReminder(id, …)` sets both `id` and `saleId` to `id`. Add `sampleReminderDraft()`. `stubReminderWrites` also stubs `deleteReminder`, `addReminder` and `rescheduleReminder`.
- [ ] **Step 4:** `flutter analyze` → clean, and `flutter test` → all pass.
- [ ] **Step 5:** Commit `Reminders stand on their own: own-oil add, replace and remove; list writes by reminder id`.

### Task 5: 03 offers a card per kind

**Files:**
- Modify: `lib/features/sales/view_model/new_sale_state.dart`, `lib/features/sales/view_model/new_sale_cubit.dart`, `lib/features/sales/view/new_sale_view.dart`, `lib/features/sales/view/widgets/reminder_choices.dart`, `lib/features/sales/view/widgets/reminder_sheet.dart`, ARB files
- Test: `test/features/sales/view_model/new_sale_cubit_test.dart`, `test/features/sales/view/new_sale_view_test.dart`, `test/features/sales/view/widgets/reminder_choices_test.dart`

**Interfaces:**
- Produces on `NewSaleState`:
  - `final Map<OilKind, ReminderPick> reminders` (default `const {}`) replaces `reminder`. An absent kind is off.
  - `Map<OilKind, OilVisit> get visits`
  - `ReminderPick pick(OilKind kind)`
  - `ReminderSpan? activeSpan(OilKind kind)`
  - `DateTime? remindOn(OilKind kind)`
  - `Map<OilKind, DateTime> remindFrom(DateTime? from)`: only kinds that are both visits and switched on.
  - `asksReminderPhone`: `!isDebt && remindFrom(saleDay).isNotEmpty` and no phone on the match.
- Produces on `NewSaleCubit`: `reminderToggled(OilKind kind, bool on)`, `reminderSpanPicked(OilKind kind, ReminderSpan span)` and `reminderDayPicked(OilKind kind, DateTime day)`. `_validate` sends `remindOn: state.remindFrom(dateOnly(soldAt))`.
- Produces `ReminderChoices` gaining `required OilKind kind`. The switch title is `reminderSwitch` for engine and `reminderSwitchGearbox` for gearbox. `reminder_sheet.dart` passes `target.kind`.
- New ARB key `reminderSwitchGearbox`: «فكّرني بتغيير زيت الفتيس» / "Remind me to change the gearbox oil".
- In the view, one `SectionCard` per `state.visits` key, between the lines and the payment, engine first. The phone field (`asksReminderPhone`) is drawn once, in the last card.

- [ ] **Step 1: Write the failing tests.** In the cubit tests:
  - `'gear lines alone offer only a gearbox reminder, a year ahead once on'`;
  - `'engine and gear lines offer both, each off'`;
  - `'turning on one kind sends only that kind's date'`;
  - `'both on sends both dates, each from its own default'`: a `10W-40` engine line gives 4 months and an `80W-90` gear line 12, each counted from the sale's day;
  - `'a kind whose lines go away leaves the draft'`;
  - `'the phone is asked when either kind is on'`.

  In the view tests:
  - `'engine and gear lines draw two cards, «فكّرني بتغيير الزيت» before «فكّرني بتغيير زيت الفتيس»'`;
  - `'one phone field however many cards are on'`.

  In the choices test, `'the gearbox switch reads «فكّرني بتغيير زيت الفتيس»'`.
- [ ] **Step 2:** Run them. Expected: FAIL.
- [ ] **Step 3:** Implement, and run `flutter gen-l10n`.
- [ ] **Step 4:** `flutter analyze` → clean, and `flutter test` → all pass.
- [ ] **Step 5:** Commit `03: an engine and a gearbox reminder card, each off by default`.

### Task 6: 08 shows a row per kind, and the caption a line per kind

**Files:**
- Modify: `lib/features/sales/view/invoice_view.dart`, `lib/features/sales/view/widgets/sale_text.dart`, `lib/features/sales/view/widgets/reminder_sheet.dart`, ARB files
- Test: `test/features/sales/view/invoice_view_test.dart`, `test/features/sales/view/widgets/sale_text_test.dart`, `test/features/sales/view/widgets/reminder_sheet_test.dart`

**Interfaces:**
- Consumes: `Invoice.reminderTargets` and `Invoice.reminders` (Task 3).
- Produces:
  - `_ReminderRow({required OilKind kind, required DateTime? remindOn, required bool sent, required VoidCallback onPressed})`.
    - The title is always the kind's: `reminderNextTitle` («معاد التغيير الجاي») or the new `reminderNextTitleGearbox` («معاد تغيير الفتيس الجاي»).
    - The subtitle is `reminderDueDay(...)`, or `reminderNone` («من غير تذكير») when there is no reminder. Settled: with two rows, a title of «من غير تذكير» would not say which kind it means.
    - The button reads «ضيف تذكير»/«تعديل», and the «اتبعت» badge shows as today.
  - The sheet title is `reminderSheetTitle` or the new `reminderSheetTitleGearbox` («تذكير تغيير زيت الفتيس»).
  - `whatsappMessage` adds one line per kind in `reminders` whose day is today or later, engine first. Engine uses `whatsappNextChange` as today; gearbox uses the new `whatsappNextGearboxChange`: «معاد تغيير زيت الفتيس الجاي يوم {date} تقريبًا».

- [ ] **Step 1: Write the failing tests.** In the invoice view tests:
  - `'an invoice with engine and gear lines draws two reminder rows, engine first'`;
  - `'a gearbox row with none reads «معاد تغيير الفتيس الجاي» over «من غير تذكير»'`;
  - `'the gearbox «ضيف تذكير» opens «تذكير تغيير زيت الفتيس»'`.

  Update the existing engine none-state test to the new subtitle.

  In the text tests:
  - `'the caption adds «معاد تغيير زيت الفتيس الجاي يوم 10 مارس تقريبًا» after the engine line'`;
  - `'a past gearbox day adds no line'`.
- [ ] **Step 2:** Run them. Expected: FAIL.
- [ ] **Step 3:** Implement, and run `flutter gen-l10n`.
- [ ] **Step 4:** `flutter analyze` → clean, and `flutter test` → all pass.
- [ ] **Step 5:** Commit `08: a reminder row and a caption line per kind`.

### Task 7: The list, home's card and the WhatsApp message read the kind

**Files:**
- Modify: `lib/features/sales/view/widgets/reminder_tile.dart`, `lib/features/sales/view/widgets/reminder_text.dart`, ARB files
- Test: `test/features/sales/view/widgets/reminder_tile_test.dart`, `test/features/sales/view/widgets/reminder_text_test.dart`, `test/features/sales/view/widgets/reminder_actions_test.dart`

**Interfaces:**
- Produces:
  - The subtitle is `[if gearbox reminderGearboxTag «فتيس», if oil oilLabel, saleId != null ? invoiceTitle(saleId) : reminderOwnOil «زيت العميل», if plate]`, joined with ` · `.
  - `ReminderText.message` switches on `(kind, plateText)`. Engine keeps today's pair. Gearbox uses the new pair, dated with `changedOn`:
    - `reminderMessageGearbox`: «أهلًا يا {name}، معاك {shop}. آخر مرة غيّرنا زيت فتيس عربية {plate} كانت يوم {date}، ومعاد تغيير زيت الفتيس الجاي قرّب تقريبًا. تنوّرنا في أي وقت.»
    - `reminderMessageGearboxNoPlate`: «أهلًا يا {name}، معاك {shop}. آخر مرة غيّرنا زيت فتيس عربيتك كانت يوم {date}، ومعاد تغيير زيت الفتيس الجاي قرّب تقريبًا. تنوّرنا في أي وقت.»
  - Own oil uses its kind's pair.

- [ ] **Step 1: Write the failing tests.** In the tile tests:
  - `'a gearbox row starts «فتيس · »'`;
  - `'an own-oil row reads «زيت العميل» and no invoice'`;
  - `'an engine sale row is unchanged'`.

  In the text tests:
  - `'a gearbox message, with and without a plate'`: exact strings;
  - `'an own-oil engine message uses the engine wording and its change day'`.

  In the actions tests, `'sending one of a sale's two reminders leaves the other's button enabled'` (Review Focus 2). Use two `sampleReminder`s with `saleId: 1078`, `id: 1` and `id: 2`, and `sending: {1}`.
- [ ] **Step 2:** Run them. Expected: FAIL.
- [ ] **Step 3:** Implement, and run `flutter gen-l10n`.
- [ ] **Step 4:** `flutter analyze` → clean, and `flutter test` → all pass.
- [ ] **Step 5:** Commit `Reminder list and message: «فتيس» and «زيت العميل»`.

### Task 8: «تذكير جديد»: the own-oil screen, its route, and 02's row always shown

**Files:**
- Create: `lib/features/sales/view_model/new_reminder_state.dart`, `lib/features/sales/view_model/new_reminder_cubit.dart`, `lib/features/sales/view/new_reminder_view.dart`
- Modify: `lib/app/routes/app_routes.dart`, `lib/app/routes/app_router.dart`, `lib/features/sales/sales_di.dart`, `lib/features/sales/view/reminders_view.dart`, `lib/features/sales/view/sales_view.dart` (`_RemindersRow`), `lib/features/sales/view/widgets/reminder_choices.dart`, `lib/features/sales/view/widgets/reminder_text.dart`, ARB files
- Test: `test/features/sales/view_model/new_reminder_cubit_test.dart`, `test/features/sales/view/new_reminder_view_test.dart`, `test/app/routes/app_router_test.dart`, `test/features/sales/view/sales_view_test.dart`, `test/features/sales/view/reminders_view_test.dart`, `test/features/sales/sales_di_test.dart`

**Interfaces:**
- Consumes: `SalesRepository.getCustomers` and `addReminder(ReminderDraft)` (Task 4), `phoneAfterMatch`, `customers.named`, `PhoneField`, `ReminderChoices`, `CustomSegmentedControl`, `AppAutocompleteField` and `ChoiceChips`.
- Produces the route: `AppRoutes.newReminderPath = '/new-reminder'`. It takes an optional `int` customer id in `extra`, with no redirect, the way `/new-sale` takes its optional day: `sl<NewReminderCubit>()..start(customerId: state.extra as int?)`. Register it in DI with `registerFactory(() => NewReminderCubit(repository: sl()))`.
- Produces the state:
  - `enum NewReminderField { customerName, phone, plate }`
  - `enum NewReminderStatus { loading, loadFailed, editing, inProgress, saved, failed }`
  - `NewReminderState({customers, input, kind = OilKind.engine, required changedOn, pick = const ReminderPick(on: true), errors, phoneFromMatch, status, failure})`
  - getters: `text(field)`, `match`, `activeSpan`, `remindOn` (`pick.remindOn(changedOn, '', kind: kind)`) and `isBusy`
- Produces the cubit:
  - `NewReminderCubit({required SalesRepository repository, DateTime Function() now = DateTime.now})`
  - `start({int? customerId})`: after customers load, a known id behaves exactly like typing that customer's name, so it fills the phone and offers the plates. An unknown id preselects nothing.
  - `fieldChanged(NewReminderField field, String text)`: as `OpeningDebtCubit`.
  - `kindChanged(OilKind kind)`
  - `changedOnPicked(DateTime day)`: ignores a day after today or before `DateTime(today.year - 1, today.month, today.day)`.
  - `spanPicked(ReminderSpan span)` and `dayPicked(DateTime day)`
  - `submit()`: the name is required (`FieldError.required`). It sends `ReminderDraft(customerId: match?.id, customerName, phone/plate blank→null, kind, changedOn, remindOn: state.remindOn!)`, then ends `saved` or `failed`.
- Produces the view (`AppScaffold` titled `newReminder`). It shows, in order:
  - the customer autocomplete;
  - `PhoneField` (optional, with the contact picker; `NewReminderView(pickPhone:)` defaults to `pickContactPhone`);
  - the plate autocomplete with the matched customer's plates and their `ChoiceChips`, as on 03;
  - a `CustomSegmentedControl<OilKind>` («زيت ماتور» | «زيت فتيس»);
  - a «يوم التغيير» date button (`showDatePicker`, from a year back to today);
  - `ReminderChoices(kind:, onToggled: null, …)`;
  - under them, `reminderDueText(l10n, today, remindOn)`.

  The footer is «حفظ». On `saved` the view pops and shows `CustomSnackBar.showSuccess(newReminderSaved)`.
- Produces on `ReminderChoices`: `onToggled` becomes `ValueChanged<bool>?`. When it is null, there is no switch row and the choices always show.
- Produces `String reminderDueText(AppLocalizations l10n, DateTime today, DateTime remindOn)`, top-level in `reminder_text.dart`. `ReminderText.dueText` delegates to it.
- Produces on `RemindersView`: an app-bar `CustomElevatedButton(size: compact, icon: AppIcons.add)` «تذكير جديد» that pushes `newReminderPath` with no `extra`. The empty state shows that action too.
- Produces on 02's `_RemindersRow`: always drawn. Its `CustomBadge` count shows only while `due > 0`.
- New ARB keys (ar / en):

  | Key | Arabic | English |
  |---|---|---|
  | `newReminder` | «تذكير جديد» | "New reminder" |
  | `reminderKindEngine` | «زيت ماتور» | "Engine oil" |
  | `reminderKindGearbox` | «زيت فتيس» | "Gearbox oil" |
  | `newReminderChangedOn` | «يوم التغيير» | "Change day" |
  | `newReminderSaved` | «اتسجل التذكير» | "Reminder saved" |

  `newReminderSaved` is this plan's copy: the spec names a snackbar but not its words.

- [ ] **Step 1: Write the failing tests.** In the cubit tests (mocktail repository, clock 2026-07-10):
  - `'start with a customer id preselects him, his phone and his plates'`;
  - `'an unknown id preselects nothing'`;
  - `'engine starts four months from the change day, gearbox a year'`;
  - `'a change day a year back is kept; earlier or after today is ignored'`;
  - `'a change day long past gives a reminder already overdue, and it still saves'`;
  - `'submit without a name marks it required and writes nothing'`;
  - `'submit sends the draft and ends saved'`, verifying the exact `ReminderDraft`;
  - `'a failure ends failed with it'`.

  In the view tests:
  - `'the kind control reads «زيت ماتور» then «زيت فتيس»'`;
  - `'there is no switch row'`;
  - `'a past date shows «المعاد عدّى من …»'`;
  - `'save pops and shows «اتسجل التذكير»'`;
  - `expectMeetsGuidelines` over `testLocales`.

  In the router tests, `'/new-reminder opens with no extra and with a customer id'`. In the sales view tests, `'the reminders row shows with nothing due, without a badge'`. In the reminders view tests, `'«تذكير جديد» pushes /new-reminder'`. In the DI test, `NewReminderCubit` is a factory.
- [ ] **Step 2:** Run them. Expected: FAIL.
- [ ] **Step 3:** Implement, and run `flutter gen-l10n`.
- [ ] **Step 4:** `flutter analyze` → clean, and `flutter test` → all pass.
- [ ] **Step 5:** Commit `«تذكير جديد»: a reminder with no sale, from the list; 02's row always leads there`.

### Task 9: 07 adds «ضيف تذكير»

**Files:**
- Modify: `lib/features/debts/view/statement_view.dart`
- Test: `test/features/debts/view/statement_view_test.dart`

**Interfaces:**
- Consumes: `AppRoutes.newReminderPath` and its `int?` extra (Task 8).
- Produces: while `StatementLoaded`, an app-bar `CustomIconButton(icon: AppIcons.droplet, tooltip: l10n.reminderAdd, onTap: () => context.push(AppRoutes.newReminderPath, extra: id))`, placed before «واتساب».

- [ ] **Step 1: Write the failing test.** `'«ضيف تذكير» pushes /new-reminder with the customer id'`. Use a GoRouter stub that records the location and `extra == id`. At 360 dp, the customer's name still shows (`find.text(name)` is hit-testable).
- [ ] **Step 2:** Run it. Expected: FAIL.
- [ ] **Step 3:** Implement.
- [ ] **Step 4:** `flutter analyze` → clean, and `flutter test` → all pass.
- [ ] **Step 5:** Commit `07: «ضيف تذكير» opens a new reminder for the customer`.

### Task 10: Docs

**Files:**
- Modify: `CLAUDE.md` ("Current state"), `.claude/rules/routing-and-navigation.md`, `.claude/rules/architecture.md` ("Schema changes")

- [ ] **Step 1: CLAUDE.md.**
  - `AppDatabase` is schema 3. `reminders` is rebuilt by the `from < 3` step, and that step is shared with the supplier tables.
  - Add `schema_v2.sql` beside the v1 fixture.
  - Restore maps a version-2 `reminders` through `_remindersV2`.
  - In the oil-change reminder bullet:
    - `OilKind` and the 2 L engine / 1 L gearbox visits; gear grades 70–250;
    - gearbox is 12 months, with the «سنة» chip;
    - a row carries its own customer, car, kind and change day;
    - liveness (`cleared_by`/`replaced_by`) and the clearing guard (switch on or a plate);
    - own oil and `/new-reminder` (optional customer id), from the list and 07;
    - list writes keyed by reminder id;
    - 02's row always shows.

  Remove the sentences this replaces: "3–12 L", "a container line of 10 L or more skipped", "`sale_id` unique", "keyed by sale", and "while anything is due".
- [ ] **Step 2: Rules.** In `routing-and-navigation.md`, add `/new-reminder`'s optional `int` extra beside `/new-sale`'s, and say 02's row always shows. In `architecture.md`, say the migration test uses `schema_v1.sql` and `schema_v2.sql`, and that a changed table's restore maps an older copy's columns, as `reminders` at 2 does.
- [ ] **Step 3:** `flutter analyze` → clean, and `flutter test` → all pass.
- [ ] **Step 4:** Commit `Docs: reminder kinds, own oil and schema 3`.
