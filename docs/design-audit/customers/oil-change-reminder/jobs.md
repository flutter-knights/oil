# Oil-change reminder: personas, jobs, outcome expectations

Skills ux-superpowers:persona-builder, :jobs-to-be-done and :user-journey are not in the available skill list, so they were skipped; the method is applied by hand below.
Sources: `contract.md`; main's `home_view.dart` (two quick actions, debts and customers tiles, top debtors, today, profit, low stock, all in one scroll); `invoice_view.dart` (preview, «واتساب» in the footer sends PDF plus caption through `sendOnWhatsapp`, `InvoiceText.whatsappMessage` builds the caption: greeting, invoice number, shop, total, remaining when a debt).

## Personas

**P1. Hagg Ahmed, the owner (55), at the counter.** Changes the oil himself in the bay beside the counter. Hands oily, phone on the counter, a queue of 2 to 4 cars. Reads Arabic fluently, types little, knows his regulars by plate and face. Wants customers to come back before the engine suffers, and his bay to stay busy on slow days (Friday evening, mid-month). Looks at the phone in 5 to 20 second gaps. Fear: sending something that looks silly or pushy to a good customer.

**P2. Mahmoud, the helper (24).** Rings up sales, fast on the phone, does not know every customer. Handles the invoice screen all day, so he is the one who sees the sale caption. Not allowed to change prices; follows what the screen shows. Risk: sends a reminder to someone the owner just served, or taps the wrong row because he does not know the history.

**P3. Eng. Khaled, the customer (38).** Gets a WhatsApp from the shop number after the sale and, months later, again. Likes being remembered, hates being nagged or told he is late. He may have changed the oil elsewhere last week, sold the car, or drives a second car the shop never saw. Replies by voice note or one word. Counts time in months and in «عدّاد», not in dates he cannot verify.

## Jobs, ranked by frequency

1. Daily, many times. When I finish an oil-change invoice, I want the WhatsApp message to say roughly when the next change is due, so I can set the customer's expectation without a second message. (P2, P1)
2. Daily. When I open the app between customers, I want to see at a glance who is due or close to due, so I can decide in seconds whether it is worth a message. (P1)
3. Daily, 5 to 15 times. When I pick a due customer, I want WhatsApp to open on his chat with a short Arabic message already written, so I can send it with one tap. (P1, P2)
4. Daily. When a customer is on the list but I know he already came or called, I want to dismiss him in one tap, so I never message him by mistake. (P2, P1)
5. Weekly. When a customer replies "I changed it elsewhere" or "later", I want to push his next date out and have the app remember it, so I do not ask him again next week. (P1)
6. Weekly. When a due customer has no phone, I want to add the number from the list or know he cannot be reached, so I do not waste time on a dead row. (P2)
7. Per sale. When a customer has two cars, I want each plate to have its own next date, so I never tell the Corolla owner about the Hyundai. (P1)
8. Rare. When a car is sold or the customer is lost, I want to stop reminders for that plate for good, so he is not bothered and my list stays clean. (P1)

## Outcome expectations (judges score against these)

Speed and reach
- From home to a sent reminder: at most 3 taps (open the reminders list from home, tap the customer's send, tap WhatsApp's own send). If home shows the first 3 due rows, 2 taps.
- A due-customer row sends in 1 tap; no confirmation sheet before WhatsApp opens. The seller's tap on WhatsApp's send is the confirmation.
- Time per customer: 10 seconds or less from reading the row to WhatsApp open. A queue gap of 2 minutes clears 10 customers.
- Visible without scrolling on a 360x640 dp phone: the list header, the count of who is due, and at least the first 4 rows with name, plate, how late in words, and a send button of 48 dp or more.
- On invoice 08, the next-change line sits above the fold in the preview area and adds 0 taps; the invoice send stays at 1 tap.

Content
- Every row says: name, plate, last change in words («من 5 شهور»), status word. No raw dates as the main label, no km, no jargon.
- The estimate is always worded as «تقريبًا / حوالين», never a fixed day. Statuses: قرّب, معاده, متأخر. Never «فاتك» or «اتأخرت».
- The WhatsApp text is Arabic, 2 to 3 short lines, carries the shop name, the plate and the last change date, and never mentions money owed unless the debt line is already part of the invoice caption.
- Text and labels at the app's smallest size stay at AA contrast; touch targets 48 dp.

Day one (history of hundreds)
- The list never opens with hundreds of rows. Cap what is shown at 15 plus a counter «و 140 كمان». Order: closest to due first, then newest visit.
- Customers more than 3 months past due are hidden by default as «قديم»; nothing in the list shames them.
- Customers whose estimate came only from the default interval (one visit) rank under those with their own habit.
- One action, «ابدأ من النهارده», marks the whole old backlog as skipped in 1 tap, with an undo; the seller is never forced to work the backlog.
- No bulk send. Each message is its own tap.

Edge cases
- No phone: row shows «من غير رقم» and a «زوّد رقمه» action instead of send; he is counted separately so the list count does not lie.
- Two cars: two rows, one per plate, each with its own date; a plate beats the customer name as the row key.
- Customer already changed it: «غيّر خلاص» removes the row and restarts his clock from today (an estimate, since no sale exists); the next real sale replaces it.
- Reminded already: a row sent in the last 14 days shows «اتبعتله من 3 أيام» in the quiet color and sorts to the bottom; send stays possible but takes 1 extra tap on the row.
- Snooze: «بعدين» offers 2 weeks or 1 month, in 2 taps.

## Failure moments to prevent

| Moment | Prevention |
|---|---|
| Reminding someone twice | Row shows who and when it was sent; a sent row leaves the due group for 14 days; the app only knows WhatsApp opened, so the label says «فتحت واتساب» not «اتبعتت». |
| Reminding someone who just changed the oil | A new live oil sale on the plate resets everything, including snoozes; a sale made during the same session removes the row without a refresh. |
| Reminding a sold car | «العربية اتباعت» stops a plate for good (Job 8); one tap, undoable from the plate's row in the stopped list. |
| A wrong estimate sounding like a promise | Wording «تقريبًا»; the sale caption gives a month, not a day; no number of km; a 1-visit customer's date is marked as a rough default, his own gap only when he has 2 or more visits. |
| A top-up counted as a change | Visits are 3 L or more of non-used oil; a 1 L top-up never starts a clock. |
| A voided sale or old debt counted | Both excluded; a voided invoice removes the plate's date. |
| The helper sends to the wrong person | Row shows name and plate together; the WhatsApp text starts with the customer's name so a wrong chat is visible before send. |
| The seller thinks the app sent it | The footer says «افتح واتساب»; never a green "sent" state. |

## Journey in one line each

1. Sale: pick oil lines, save, invoice 08 shows «الفيس الجاي تقريبًا شهر 6», WhatsApp caption repeats it.
2. Quiet moment: open home, see «3 معادهم»; tap in.
3. Row: read, tap send, WhatsApp opens with text, tap send there, come back, row greys to «فتحت واتساب».
4. Reply days later: «بعدين» or «غيّر خلاص»; the row leaves the list.
