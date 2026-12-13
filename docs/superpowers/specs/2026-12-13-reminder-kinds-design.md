# Oil-change reminders: kinds, and reminders without a sale

Date: 2026-12-13. Branch `reminder-kinds-suppliers-pdf-merge`. Builds on
`2026-12-11-oil-change-reminder-design.md`; everything there still holds unless this spec says otherwise.

## Why

The seller-set reminder (schema 2) exists only when a sale's lines read as an engine-oil change. Two
real cases slip through:

- **The customer brings his own oil** and the shop only does the change. No oil is sold, so no
  reminder, yet the car is a regular.
- **Gearbox oil («زيت فتيس»).** Microbus drivers buy engine oil here and forget the gearbox. They come
  back for both, but `isEngineOil` excludes gear oil on purpose, so no gearbox reminder is offered.

Success: the seller can remind a customer of an engine change or a gearbox change, whether or not the
oil came from the shop, and the two kinds never interfere.

## Goals

- A reminder has a **kind**: engine («ماتور») or gearbox («فتيس»). Each kind has its own default
  interval, its own wording on 03, 08, the list, home's card and the WhatsApp message, and its own
  "one unsent reminder per car, last write wins" rule: a gearbox reminder never clears an engine one.
- **Gear-oil lines** on 03 offer a gearbox reminder the way engine-oil lines offer an engine one.
- A reminder can be **added with no sale** («زيت العميل»): customer, phone, car, kind, the day of the
  change and when to remind.
- Everything that works today keeps working: off by default on 03, a void restores what its sale
  cleared, «تم التنبيه» for a week, «شيل»/«تراجع», `sendable`/`noPhone`/`notified`, home's card.

## Non-goals

- No kilometres, notifications, schedules, bulk sends (unchanged from the reminder spec).
- No third kind (brake fluid, coolant). The enum makes one cheap later; nothing is built for it now.
- No sale for an own-oil change: the shop may charge for labour, but recording money is not this
  feature.

## Anti-goals

- **Never a line-less sale for a reminder.** A sale with no lines is the old-debt marker
  (`DebtInvoice.isOpening`, `Invoice.isOpening`, `_hasLines`); a reminder-only sale would turn into a
  debt, a profit row or a month customer somewhere.
- Never lose a live reminder in the migration, and never refuse an older Drive copy.

## Approaches considered

1. **Reminders stand on their own (chosen).** The `reminders` row carries its own customer, car, kind
   and change day; `sale_id` becomes optional. A sale-backed reminder links its sale; an own-oil
   reminder has none. No read of `sales` changes, because no sale is created.
2. **A "service" product** («تغيير زيت بزيت العميل») sold at a labour price so the visit is an ordinary
   sale with one line. Rejected: 05 refuses a price of 0, a free change would need a fake price, and
   the service line would appear in profits, 02's day, the export and stock rules.
3. **Reminder on any sale**, not only oil changes (the own-oil customer usually buys a filter).
   Rejected: misses the customer who buys nothing, and still cannot tell a gearbox from an engine.

A table rebuild is unavoidable anyway: one sale can now carry an engine *and* a gearbox reminder, so
`sale_id UNIQUE` must become `UNIQUE (sale_id, kind)`, which SQLite cannot alter in place.

## Design

### Kinds and detection (`lib/features/products/model/oil_change.dart`)

- `enum OilKind { engine, gearbox }` lives beside `visitOf`, because detection lives there; sales
  imports it as it already imports `visitOf`. Stored in the database by `name`.
- `isGearOil(OilLine)`: a grade or a name, not by the piece, and the folded brand + grade + name matches
  a gearbox word: `gear|atf|dexron|cvt|transmission|transmax|transaxle|differential|ناقل|جير|فتيس|
  ديفرنس|ترانس`, or its grade is a gear grade (next bullet). (These words are already in `_notEngine`,
  so a line is never both.)
- `visitOf(lines, {OilKind kind = OilKind.engine})` (owner's rule, 2026-12-13): **engine: engine lines
  totalling 2 L or more, no upper limit, and no container is skipped** (a trailer or a truck takes 20–40 L,
  often from a drum). **Gearbox: gear lines totalling 1 L or more, no upper limit** (a truck gearbox takes
  10 L or more; a car or microbus 2–4 L in 1 L bottles; under 1 L is a top-up). This replaces today's 3–12 L
  window and the 10 L trade-container skip. A false offer only shows a card that is off by default; what a
  false visit could do is clear reminders, which the clearing rule below guards. Both return the same
  `OilVisit` (the main line's brand and grade, the ml).
  An own-oil reminder set by hand has no lines and passes through no litre rule.
- **A gear grade is gearbox, not engine.** A line is gear oil when a gearbox word matches **or** its grade
  holds a number of 70 or more, with or without a W (75W-90, 80-90, 85W-140, SAE 90, 140). No engine grade
  reaches 70 (engine tops out at 60), so this never takes an engine oil. This partly reverses #51, which made
  every grade count as engine because there was no gearbox kind: left there, an 80W-90 change of 3 L would
  offer the engine card and clear the car's engine reminder, exactly the interference this spec forbids.
  #51's other point stays: a grade without a W still counts (20-50 is engine, 80-90 is gearbox), and a line
  with no grade and no gearbox word is neither. `isEngineOil` excludes gear oil by the same test.
- `intervalMonths(grade, {kind})`: engine unchanged (by winter number, none 4); **gearbox always 12**
  (the owner's call: a gearbox change is yearly). `ReminderSpan` gains `year(12)`, shown last as «سنة»
  on 03, 08's sheet and the new screen; it lands on the calendar's last day (a year after the change),
  so the bounds hold. `ReminderSpan.forGrade` gains the kind the same way. An own-oil reminder has no
  grade, so it starts at 4 months (engine) or 12 (gearbox).

### Schema 3: the `reminders` table rebuilt

```
reminders (
  id           INTEGER PRIMARY KEY AUTOINCREMENT,
  sale_id      INTEGER NULL REFERENCES sales (id),
  customer_id  INTEGER NOT NULL REFERENCES customers (id),
  plate        TEXT NULL,
  kind         TEXT NOT NULL DEFAULT 'engine' CHECK (kind IN ('engine', 'gearbox')),
  changed_on   INTEGER NOT NULL,            -- the change's day, local midnight
  remind_on    INTEGER NOT NULL,
  sent_at      INTEGER NULL,
  cleared_by   INTEGER NULL REFERENCES sales (id),
  replaced_by  INTEGER NULL REFERENCES reminders (id),
  UNIQUE (sale_id, kind)
)
```

- Column order is part of the restore contract (`_columns` compares names in `cid` order), so the Drift
  table declares them in this order.
- `customer_id`, `plate` and `changed_on` are stored on every row, sale-backed ones too, copied from the
  sale when it is written. One code path reads every reminder, and a sale is never edited, so the copy
  cannot drift.
- **Migration** (`onUpgrade`, `if (from < 3)`): rebuild the table with Drift's `alterTable`
  (`TableMigration` with `newColumns` and `columnTransformer`), filling `customer_id`, `plate` and
  `changed_on` from the row's sale (`changed_on` = the sale's day at local midnight, computed in Dart
  or SQL as the builder sees fit, but it must equal `dateOnly(sale.createdAt)`), `kind = 'engine'`,
  `replaced_by = NULL`. Every existing row keeps its id, `remind_on`, `sent_at` and `cleared_by`.
- `test/fixtures/schema_v2.sql` is generated from the schema-2 database with reminder rows (live, sent,
  cleared), and `migration_test.dart` checks 1 → 3 and 2 → 3 keep every row and its meaning.
- **Restore**: a version-2 copy's `reminders` has the old columns. `BackupLocalDataSource` keeps refusing
  a copy whose columns differ, except for this one known shape: a copy with `user_version` 2 restores
  `reminders` through one `INSERT … SELECT` that joins `backup.sales` for `customer_id`, `plate` and
  `changed_on`. A version-1 copy still leaves `reminders` empty. (The supplier tables add their own
  `_addedIn` entries at 3; see the supplier spec.)

### Liveness and "one unsent reminder per car, per kind"

A reminder is **live** while `cleared_by IS NULL AND replaced_by IS NULL`, and, when it has a sale,
that sale is not voided. The list, 08 and the clearing rule read only live rows.

- **A sale clears** (now per kind, and guarded): `add` reads the sale's visits; for each kind it has,
  **when that kind's switch is on or the sale carries a plate**, it sets `cleared_by = sale` on the same
  customer's other live reminders **of that kind** whose plate is the same car (`sameCar`), sale-backed or
  own-oil alike, then writes the reminder if the switch is on. Why the guard: with no upper limit, a
  mechanic buying a drum with no plate now reads as a visit, and an empty plate matches every car of that
  customer, so it would silently clear all his cars' reminders. A plate names one car (an oil change on it
  with the switch off still clears it, as today); a switch turned on is the seller saying "this is a
  change". A sale with neither clears nothing. `voidSale` empties `cleared_by` on
  the rows it cleared, so a voided mistake brings them back.
- **An own-oil reminder replaces**: writing one sets `replaced_by = new id` on the same customer's other
  live reminders of its kind on the same car. Removing an own-oil reminder («شيل») first empties
  `replaced_by` on the rows it replaced, then deletes it, so a mistaken one brings back what it hid,
  as a void does for a sale. «تراجع» writes it again, which replaces them again.
- A write to a sale-backed row (08's sheet, `_writeReminder`'s upsert) resets `cleared_by` and
  `replaced_by`, as it resets `cleared_by` today.
- `sent_at`, the sent week, `due`/`sendable`/`noPhone`/`notified` are unchanged.

### Model (`lib/features/sales/model/reminder.dart`)

- `Reminder` gains `id`, `kind`, `saleId` becomes `int?`, and `saleDay` reads `changed_on` (rename to
  `changedOn` if it reads better; the builder's call). `oilBrand`/`oilGrade` stay, empty for own oil.
- The list, `markSent`, `unmarkSent`, `remove` and `restore` key a reminder by its **id**.
  `RemindersState.sending` holds reminder ids.
- `ReminderTarget` gains `kind` and an optional `reminderId`; `saleId` becomes optional. The sheet
  saves through the sale (`setReminder(saleId, kind, remindOn, {phone})`) when it has one, else
  reschedules the own-oil row by id.
- `ReminderPick` is unchanged; 03 holds one per kind.

### 03 (new sale)

- `NewSaleState` holds `reminders: Map<OilKind, ReminderPick>` (absent = off). For each kind whose
  `visitOf` the lines make, a card is drawn between the lines and the payment, engine first:
  «فكّرني بتغيير الزيت» and «فكّرني بتغيير زيت الفتيس». Both are **off by default**, and a card leaves
  when its lines stop being a visit of its kind.
- `SaleDraft.remindOn` becomes `Map<OilKind, DateTime>`; `isOilChange` becomes `visits` (the kinds the
  lines make). `asksReminderPhone` is true when any kind is on.

### 08 (invoice)

- `getInvoice` reads every live reminder of the sale; `Invoice.remindOn`/`sentAt` become one entry per
  kind. `Invoice.reminderTargets` lists a target per visit kind the lines make (engine first).
- One reminder row per target above the footer. Engine keeps «معاد التغيير الجاي»; gearbox reads
  «معاد تغيير الفتيس الجاي». «من غير تذكير»/«ضيف تذكير», «تعديل» and «اتبعت» as today.
- The WhatsApp caption adds a line per kind whose day is today or later: engine as today; gearbox «معاد
  تغيير زيت الفتيس الجاي يوم {day month} تقريبًا».
- The sheet's title follows the kind: «تذكير تغيير الزيت» / «تذكير تغيير زيت الفتيس».

### The list, home's card and the message

- A row's subtitle starts with «فتيس» for a gearbox reminder (engine rows unchanged), then the oil if
  any, then «فاتورة {id}» for a sale-backed row or «زيت العميل» for an own-oil one, then the plate.
- The WhatsApp text (`ReminderText.message`) has a gearbox pair beside today's engine pair: «… آخر مرة
  غيّرنا زيت فتيس عربية {plate} كانت يوم {date}، ومعاد تغيير زيت الفتيس الجاي قرّب تقريبًا. …» (and the
  no-plate form). Own oil uses the same wording as a sale of its kind.
- Home's card is unchanged apart from the row text.

### Adding an own-oil reminder

- The list's app bar gains «تذكير جديد», which pushes `/new-reminder` (`NewReminderView`,
  `NewReminderCubit`, no `extra`). The screen mirrors 03 and the old-debt screen's customer block:
  - the customer, picked or typed (`AppAutocompleteField` over `getCustomers`; a new name creates one),
  - the phone (`PhoneField`, optional, with the contact picker; a matched customer brings theirs),
  - the plate (autocomplete with the customer's earlier plates and their pills, as on 03),
  - the kind (`CustomSegmentedControl`: «زيت ماتور» | «زيت فتيس», engine first),
  - «يوم التغيير» (today by default; `showDatePicker`, a year back to today),
  - `ReminderChoices` without its switch (always on), counted from the change day.
  The reminder may land in the past (a change entered late from paper): it is then simply overdue and
  lists first, which is what the seller wants for a car that is already due; the screen shows the
  computed date with its due text («المعاد عدّى من …») so it is never a surprise. No floor at today, so
  `ReminderPick` and `ReminderChoices` stay as 03 and 08 use them.
  «حفظ» writes through `SalesRepository.addReminder(ReminderDraft)` in one transaction (customer,
  phone, replace, insert), then pops back to the list with a snackbar.
- 07 (the customer statement) gains «ضيف تذكير», which pushes `/new-reminder` with the customer's id in
  `extra`: the customer is preselected, bringing his phone and his earlier plates (owner's call: an own-oil
  customer is usually a regular). The list's «تذكير جديد» pushes it with no `extra`.
- 02's «معادهم للتغيير» row **always shows** (it is the way to the list, where «تذكير جديد» lives); its
  count badge shows only while something is due, as today.

## Constraints

- MVVM, the widget kit, `context.l10n`, Arabic first (`.claude/rules/*`). WhatsApp text is always Arabic.
- No comments in code; no redundant type annotations.
- The shop is live: one `onUpgrade` step for schema 3 shared with the supplier tables, a migration test,
  restore for version-1 and version-2 copies.

## Left to the builder

- Whether `OilKind` detection is one `visitOf(kind:)` or two functions; whether `changed_on` is filled
  in SQL or Dart during migration.
- Exact ARB keys and English strings.
- Whether `ReminderTarget` dispatches own-oil vs sale saves in the cubit or the repository.

## Out

- A third kind; editing an own-oil reminder's customer, car or change day (remove and add again);
  reminders for a voided sale.
