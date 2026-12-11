# Oil-change reminder, phase 1

The shop changes the oil itself, so an invoice with engine oil is the change. The owner chose two parts
together: (A) the invoice and its WhatsApp message say roughly when the next change is due, (B) a list of
who is due, from which the seller opens WhatsApp with a reminder. This is phase 1 of the plan in
`oil-design-audit/docs/design-audit/customers/oil-change-reminder/final-spec.md` (design: `final-reminder.html`).

The app has real users: nothing here changes the database, adds a column or touches a Drive copy.

## Decisions

- **D1. A visit** is a live sale (`voidedAt` null) whose engine oil adds up to 3 to 12 litres. Engine oil is a
  product with a grade, not a gear oil, ATF, grease or similar (by words) and not a gear viscosity
  (75W-90, 80W-90, 85W-140: first or second SAE number of 70 or more); a grade with no SAE number counts.
  Used oil, pieces and filters store an empty grade, so they never count. A trade container (10 L or more) is
  skipped. `lib/features/products/model/oil_change.dart` holds this as pure functions over
  `({brand, grade, name, sizeMl, byLiter, qty})`.
- **D2. The estimate** is in months, never km. By the winter number of the grade of the line with the most
  litres: 0W and 5W six months, 10W four, 15W, 20W and 25W three, no SAE number four. A car with two or
  more visits uses its own median gap of the last three, ignoring gaps under 21 days, kept between 60 and 240
  days. Dates add months with the `DateTime(y, m + n, d)` constructor, the day clamped to the month's end,
  never a `Duration` (Egypt keeps summer time).
- **D3. Status** from the due date and today, in calendar days (`statusOn`, never a `Duration`): «قرّب» from 14
  days before, «معاده» on the day, «متأخر» for the 90 days after; beyond that nothing is listed.
- **D4. The key** is the car: `(identity, plate)`, `identity` being the WhatsApp number when there is one,
  else the customer. A visit with no plate joins the customer's only known plate, or stays plate-less when he
  has none or several. Cash sales store no plate today, so such a customer is one plate-less key; that is
  what phase 2's capture on 03 will improve.
- **D5. A at the sale.** `Invoice.nextOilChange(today)` reads only the invoice's own lines and date; null when
  it is voided, holds no visit, or the date is already past. `InvoiceCubit` takes a clock and puts the date in
  `InvoiceLoaded.nextChange`; 08 shows a callout «معاد التغيير الجاي يوم {day month} تقريبًا» above the footer, and the
  WhatsApp caption gets one more plain line after the balance line, «معاد تغيير الزيت الجاي في شهر {month}
  تقريبًا، نشوفك بالسلامة», with the month alone (an estimate is never a day). No setting turns it off: the wording is
  the default, as for the balance line. The PDF is unchanged.
- **D6. B the list.** `lib/features/reminders/`: `RemindersCubit` (a `HydratedCubit`, app-scoped like
  `MessageSettingsCubit`, provided on home's branch and the route) holds `startedOn` and, per key, the log:
  `openedAt`, `count`, `snoozeUntil`, `stoppedAt`, `clockFrom`. Only the log is persisted; the rows are
  computed from one read of sales, lines, products and customers (`RemindersLocalDataSource`, `.get()`, no
  history-wide `.watch()`), reloaded on start, on resume and on a debounced change of those tables.
- **D7. Silent cutoff.** `startedOn` is the first open minus 30 days; a car whose due date is before it is
  never listed, so the first day shows no flood. The list says so in one line.
- **D8. Reminded and exits.** A key reminded (WhatsApp opened) in the last 14 days moves to «اتفكّروا قريب»,
  greyed; after two reminders for the same last visit it is not listed again. «غيّرها عند حد تاني» starts its
  clock from today, «فكّرني بعد أسبوعين» hides it for 14 days, «العربية دي مش هترجع» stops it until a newer
  visit. Each acts at once and offers «تراجع». A newer visit resets the log for that key.
- **D9. Sending.** The row's WhatsApp button builds the message in Arabic (first reminder, or the second one
  with its exit line after a first) and calls `sendTextOnWhatsapp`, a new `sendText` on the existing
  channel: `ACTION_SEND text/plain`, WhatsApp Business then WhatsApp, the `jid` extra, falling back to
  `wa.me/<number>?text=`. WhatsApp shows the text in its own composer and the seller taps send. The app
  records «opened» and says «فتحنا واتساب لـ {name}», never «اتبعت».
- **D10. Entry.** Home shows a card «معادهم للتغيير» under the metric tiles when anyone is listed: a count,
  the first three, «عرض الكل» to `/oil-reminders`. No new tab, nothing on 02 or 06.
- **D11. A customer with no phone** is listed under «بدون تليفون» with no send.

## Out (phase 2 or later)

03's phone and plate on a cash sale, «زوّد رقمه», the first-run callout and folded group, urgency chips,
an editable rule screen, a nav badge, notifications, the queue, per-car pages, any schema change.
