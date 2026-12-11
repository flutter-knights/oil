# Oil-change reminder, set by the seller

The shop changes the oil itself, so a sale with engine oil is an oil change. The seller sets when the
next change is due while making the sale; the app shows that date on the invoice and its WhatsApp message,
lists who is due, and opens WhatsApp with a reminder.

This replaces this branch's first design, which never shipped: the app guessed who was due from the
history (median gaps between visits, cars keyed by phone and plate, a hydrated log per car, a cutoff,
second reminders, exits). It was large (about 6,200 lines) and guessed with data the shop does not have:
a cash sale stores no phone and no plate.

## Why

The seller knows the car and the oil: he sees the odometer and knows whether this oil lasts 5,000 or
10,000 km. A date he picks is better than one the app infers, and needs no history.

## Goals

- On 03, a sale that is an oil change offers a reminder behind a switch, off by default; turned on, it is
  already set from the oil's grade, and one more tap changes it.
- 08 and its WhatsApp caption show the date; 08 adds, changes or drops it, and adds the customer's phone.
- A list, on home and on its own screen, of reminders coming due; each is sent once, from WhatsApp.
- The live shop (1.0.2+3, schema 1) updates in place with every row kept, and every Drive copy it already
  has still restores.

## Non-goals

- Anything inferred from history: rhythms, car keys, a cutoff, a second reminder, snooze, «غيّرها عند حد تاني».
- Kilometres. Notifications. Sending without the seller's tap. A reminder on a sale with no oil change.
- Editing the sale itself (corrections spec Out stays). The invoice PDF does not change.

## Anti-goals

- A slower sale: a sale without a reminder needs no tap, and the phone is never required.
- Reminders nobody asked for: the switch starts off, so a walk-in under a stand-in name never adds one.
- An existing Drive copy that no longer restores, or an update that asks the shop to clear its data.

## Approaches

1. **A `reminders` table** (picked). One row per sale's reminder. The upgrade only creates a table, so no
   existing table changes; restore leaves the table empty for an older copy. Reminders travel with the
   Drive copy and follow their sale through a void.
2. **Two columns on `sales`.** As safe for Drive, but it alters the table every screen reads, and restore
   would have to copy rows column by column for older copies. More change for nothing gained.
3. **App storage beside the database** (a hydrated map by sale id, as the first design kept its log). No
   upgrade, but reminders are not in the Drive copy, and a copy restored from another phone has other sale
   ids, so reminders would point at the wrong sales. Rejected.

## Decisions

### D1. The table and the upgrade

`lib/core/database/tables/reminders_table.dart`, `Reminders` (`ReminderRow`): `id` autoincrement,
`sale_id` integer, unique, references `sales`; `remind_on` dateTime, the due day at local midnight;
`sent_at` dateTime, nullable. A sale has at most one reminder; dropping one deletes its row.

`schemaVersion` becomes 2. `onUpgrade` creates `reminders` when `from < 2` and does nothing else.
`onCreate` and `beforeOpen` are unchanged. This is the app's first upgrade: CLAUDE.md's "the schema stays at
version 1 until the first release" becomes "the shop is live: a schema change is an `onUpgrade` step, and
restore accepts every older copy".

### D2. Restore

`BackupLocalDataSource._check` accepts a copy whose `user_version` is 1 or 2; above the app's version it is
still `IncompatibleBackupFailure`. A table the copy lacks (only `reminders`, in a version-1 copy) is skipped
by the column check and by the copy loop, so it stays empty after the `DELETE`. Every other step is
unchanged. A version-2 copy on a version-1 app is refused as today, with the "another version" copy.

### D3. On 03 (new sale)

When the lines make an oil change (`visitOf` in `products/model/oil_change.dart`, unchanged: 3 to 12 litres of
engine oil, no trade container), a switch row «فكّرني بتغيير الزيت» sits between the lines and the payment,
**off by default**. Turned on, the choices open under it:

```
فكّرني بتغيير الزيت                                    [ ●]
[أسبوعين] [شهر] [شهرين] [3 شهور] [●4 شهور] [6 شهور] [📅 اختار يوم]
معاد التغيير الجاي: يوم 11 أبريل تقريبًا
```

- **The switch** is the app's second feature to draw one, so per `widgets.md` the switch row joins the kit
  (a switch tile built from `AppListTile` with the trailing `Switch` under `MergeSemantics`, as 05 draws it),
  with its gallery section and guideline test, and 05's two rows move onto it.
- The choices are the kit's `ChoiceChips` (they wrap) and a tonal `CustomElevatedButton` with
  `AppIcons.calendar` that opens `showDatePicker`, from the day after the sale's day to a year after it (the
  old-debt form's precedent).
  A picked day deselects the chips and the button reads the day («📅 20 مارس»).
- Turned on, the choice starts at `intervalMonths` of the visit's grade (3, 4 or 6 months) and follows the lines
  until the seller picks one; then it stays. Turned off and on again, it keeps the last choice.
- The date counts from the sale's day (`soldAt`, else now): «أسبوعين» is the day plus 14 and the months go
  through `addMonths`, both with the `DateTime` constructor, never a `Duration`.
- When the lines stop being an oil change the section goes and nothing is saved.
- **The phone.** On a cash sale with a reminder set, when the matched customer has no phone or the customer
  is new, the same phone field as the debt panel's (`CustomTextInput` with `ContactPhoneButton`) shows under
  the date, optional, with «من غير رقم مش هنقدر نبعتله تذكير». On آجل the debt panel's field serves; there is
  never a second one. `SaleDraft` carries the phone when the sale is آجل or a reminder is set, and
  `_customerId` already writes a given phone onto an existing customer.

### D4. Saving

`SaleDraft` gains `remindOn` (`DateTime?`) and `isOilChange`. `SalesLocalDataSource.add`, in its transaction:
when `isOilChange`, it deletes the same car's other unsent reminders; then, when `remindOn` is set, it inserts
the reminder.

**One unsent reminder per car; the last one set wins.** The same car is the same customer with plates that
match (`SearchText.fold`, so spacing does not matter), or where either plate is null or empty. Every write of
a reminder, from 03 or from 08's sheet, deletes the car's other unsent reminders first, and an oil change on
03 with the switch off deletes them too. No date or invoice number is compared: the seller's latest action is
the truth. So a customer who comes back is never reminded of the old change, a car never lists twice, and a
fleet owner's other cars keep theirs when their plates tell them apart.

**A customer is the typed name.** The owner confirmed that anyone the shop will remind is entered under his
own name; a stand-in name («كاش», «زبون») is for a walk-in who gets no reminder, and the switch stays off. So
the phone stays on the customer, not on the reminder.

### D5. On 08 (the invoice)

`Invoice` gains `isOilChange` and the reminder (`remindOn`, `sentAt`). For a live oil-change invoice, above the
footer:

```
معاد التغيير الجاي: يوم 11 أبريل تقريبًا   · اتبعت      [تعديل]
```

or «من غير تذكير» with «ضيف تذكير» when it has none. «اتبعت» shows once it was sent. A voided invoice shows
neither. Both buttons open `showReminderSheet` (`sales/view/widgets/`): the same switch and choices as 03
(preselected from the stored date: the chip whose date equals it, else the day button; «ضيف تذكير» opens it
on, at the grade's months), the switch off to drop it, the phone
field when the customer has no number, and «حفظ». It writes through `SalesRepository.setReminder(saleId,
remindOn)` (null deletes; a new date clears `sent_at`, so it can list again) and
`setCustomerPhone(customerId, phone)`. The sheet's day picker, like 03's on a back-dated sale, runs from the day
after the sale's day to a year after it.

The WhatsApp caption keeps its balance line and adds, when the invoice has a reminder whose day is today or
later, «معاد تغيير الزيت الجاي يوم {day month} تقريبًا، نشوفك بالسلامة»; a day already past adds nothing. The first design's `Invoice.nextOilChange`, the clock in
`InvoiceCubit`, and the note «العميل هيشوفها في الرسالة … من غير يوم» go.

### D6. The list

`SalesRepository.watchReminders()` streams every unsent reminder (`sent_at` null) of a live sale (`voided_at`
null) as `Reminder` (`sales/model/reminder.dart`): sale id, customer id, name, phone, plate, the sale's day,
the oil's label (`sizedTitle` of the visit's main line), `remindOn`.

`RemindersCubit` keeps the reminders due within 3 days (`remindOn` on or before today plus 3, in calendar days),
from an injected clock, and moves `today` on resume as `HomeCubit.refreshDay` does. It stays app-scoped
(registered and provided in `OilApp`, as the first design wired it), but watches this stream and is no longer
a `HydratedCubit`. A reminder past its day stays until it is sent or dropped.

```
معادهم للتغيير
أحمد سعيد                المعاد بكره            [واتساب]
Castrol 10W-40 · فاتورة 1078 · ق ط ر 1234
محمود علي                المعاد عدّى من 5 أيام  [واتساب]
── من غير رقم ──
حسن علي                  المعاد النهارده        [زوّد رقمه]
```

- Rows with a phone first, oldest due first; then «من غير رقم».
- «واتساب» builds `reminderMessageFirst` (or `…NoPlate`) in Arabic, calls `sendTextOnWhatsapp`, then
  `markSent`. The row leaves; a snackbar «فتحنا واتساب لـ {name}» offers «تراجع» (clears `sent_at`).
- «زوّد رقمه» and a long press's «غيّر المعاد» open `showReminderSheet`; a long press's «شيل» deletes the
  reminder, with «تراجع» putting it back.
- The status reads «المعاد النهارده», «المعاد بكره», «المعاد بعد {n} أيام» or «المعاد عدّى من {n} يوم», with
  ICU plurals.
- A sent reminder is not listed again. To remind again, the seller sets a new date from the invoice (08).

**Home.** A card «معادهم للتغيير» under the metric tiles that counts and shows only reminders with a phone, the
ones that can be sent: their count, the first three rows with their «واتساب», and «عرض الكل» pushing
`/oil-reminders`. With none it is hidden, even while «من غير رقم» rows wait on the list screen, so unsendable
rows never pin the card to home. Home does not import a sales view:
`HomeView` takes the card through its constructor and the router's home branch passes it, as
`SettingsView(extraCards:)` takes backup's and export's.

### D7. Where it lives

Inside `lib/features/sales/`: a reminder belongs to a sale, is written in the sale's transaction, and 08's
sheet is the list's sheet, so a separate feature would import sales and be imported back. Reads and writes
go in `SalesLocalDataSource` and `SalesRepository`; `RemindersCubit` in `sales/view_model/`; `RemindersView`,
`RemindersCard`, `ReminderTile`, `showReminderSheet` and `reminder_text.dart` in `sales/view/`.
`lib/features/reminders/` goes.

### D8. What the first design leaves

Kept: `isEngineOil`, `visitOf`, `intervalMonths` and `addMonths` (`oil_change.dart`, with the grade-reading fix),
`sendTextOnWhatsapp` and `MainActivity`'s `sendText`, `CustomSnackBar`'s `actionLabel`/`onAction`, `CustomBadge`'s
text wrapping, the list screen, card and row visuals, the «تقريبًا» wording, and `reminderMessageFirst` and
`…NoPlate`.

Removed: `buildReminders`, `ReminderEntry` and the hydrated log, `nextChange` and the own-rhythm code,
`statusOn`/`OilStatus` and their constants, the exits sheet, the second message and its rule, the read of
every oil visit, and the strings only they used.

## Constraints

- The shop is live on schema 1; the update must keep every row and every Drive copy restorable.
- Dates with the `DateTime` constructor, never a `Duration` (Egypt keeps summer time).
- The rules in `.claude/rules/`; the kit only; every string localized, the customer-facing text always Arabic.
- `.claude/rules/widgets.md` gains the snackbar action; CLAUDE.md is updated for the reminder and the upgrade.

## Tests that hold the promises

- **Upgrade:** a database written by schema 1, with rows in every table, opens at 2 with every row kept and
  an empty `reminders`. Dump schema 1 with `drift_dev schema dump` before the table set changes.
- **Restore:** a version-1 copy restores with no reminders; a version-2 copy brings its reminders back; a
  version-3 copy is refused.
- **03:** the switch off by default and nothing saved while off, the preselection by grade once on, a picked
  choice that stays, the day picker, the phone field only when
  needed and never required, and a save that writes the reminder and clears the same car's other unsent one
  (another car of the same customer keeps its own).
- **08's sheet:** a reminder set on an older invoice replaces the car's newer unsent one, as the rule says.
- **08:** the row and its states, the sheet's writes, and the caption line.
- **List:** the 3-day window, the order and the no-phone group, send with undo, drop with undo, a voided sale
  never listed; home's card hidden while only «من غير رقم» rows wait.
- The Maestro flows over 03 and 08 still pass.

## Left to the builder

The exact layout inside the kit, the Cubit's state shape, the names of repository methods beyond those given,
and the snackbar's duration.
