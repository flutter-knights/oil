# Code review — oil-change reminder, seller-set (final)

Branch `oil-change-reminder` against `main` (b912659), at 0b7f41d. `/code-review xhigh` found three
issues it graded important. One is fixed; two are what the spec chose and stay as they are.

The whole-branch review that ran before it, with three area reviewers and adversarial verification,
fixed DATA-1, R1 and F1 and several minors in 8df8189..0b7f41d. The ledger keeps that history.

| # | Finding | Outcome |
| --- | --- | --- |
| 1 | A cash oil change clears the customer's pending reminders on every car | By design (spec D4) |
| 2 | «ضيف تذكير» on an older invoice replaces the newer sale's reminder | By design (spec D4) |
| 3 | Antifreeze or a fully named transmission fluid sold in 3 L or more counts as an oil change | Fixed |

## 1. A cash oil change clears every car of that customer

`sales_local_data_source.dart:294`. A cash sale stores no plate. `sameCar` treats a missing plate as
any car, so `_clearCar(customerId, null, …)` marks every unsent reminder of the customer as cleared,
even with the switch off.

**Outcome: by design.** Spec D4: "The same car is the same customer with plates that match … or where
either plate is null or empty." 03 stores a plate only on آجل, so a cash sale cannot tell cars apart.
The alternative, where a missing plate matches only another missing plate, has its own failure. A
customer with one car who pays cash and later آجل with a plate would be listed twice. Nothing is
deleted. `cleared_by` keeps every row, a void brings it back, and 08 can set it again.

## 2. Setting a reminder on an older invoice replaces the newer one

`invoice.dart:89`. When a later oil change has cleared invoice A's reminder, 08 shows «من غير تذكير» on
A and offers «ضيف تذكير». Saving clears the newer sale's reminder.

**Outcome: by design.** Spec D4: "No date or invoice number is compared: the seller's latest action is
the truth." The spec's Tests list it too: "a reminder set on an older invoice replaces the car's newer
unsent one". The seller chooses it with a tap and a save. The newer reminder is cleared, not deleted,
and its own 08 sets it back.

## 3. Antifreeze and transmission fluids counted as an oil change

`oil_change.dart:23`. `_notEngine` had no antifreeze words, and a name like «Automatic Transmission
Fluid» or «Transmax» contains neither `atf` nor `dexron`. Either one, sold in 3 L or more with any
grade text, made `visitOf` return a visit. The sale then counted as an oil change and quietly cleared
the car's real reminder.

**Outcome: fixed.** `_notEngine` now has antifreeze, coolant and transmission words in English and
Arabic, matched on the folded label, with a test for each. A stricter rule, that the grade must look
like a viscosity, was not taken: it could stop real oil changes from offering a reminder.
