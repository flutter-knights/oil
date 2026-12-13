# Code review — reminder-kinds-suppliers-pdf-merge

`/code-review high main...HEAD` at efacd9b, after the subagent-driven task reviews, the
three-way whole-branch review and its fix wave (F1–F15) had all come back clean. Four findings,
all important, all fixed in the commit that follows this report.

| # | File | Finding | Decision |
|---|------|---------|----------|
| 1 | `lib/features/sales/data/sales_local_data_source.dart:382` | An own-oil reminder saved with no plate replaces every live reminder of that kind on all the customer's cars: `sameCar` treats an empty plate as any car. A fleet owner's car reminders vanish when the seller leaves «رقم اللوحة» empty on «تذكير جديد». | Fix: an own-oil reminder with a blank plate replaces only that customer's same-kind reminders that also have no plate. |
| 2 | `lib/features/sales/view_model/new_reminder_cubit.dart:117` | «ضيف تذكير» from 07 sends `state.match?.id`, the first customer whose folded name matches, so two customers whose names fold alike get mixed up and the reminder (and its WhatsApp) goes to the wrong one. | Fix: keep the preset customer id while the name field still holds that customer's name; look up by name only after it is edited. |
| 3 | `lib/features/products/model/oil_change.dart:46` | A bare 70–250 number reads as a gear grade, so ISO VG hydraulic, compressor and industrial oils (`ISO 100`, `VG 220`) without a hydraulic word get a «فتيس» card and, on a plated آجل sale, clear the car's real gearbox reminder. | Fix: ISO, VG and compressor/industrial words join `_otherFluid`, so such a product is neither kind. |
| 4 | `lib/features/products/model/oil_change.dart:54` | An older used-oil product (its real size kept, a gear word in its name) counts as a gearbox oil change, since `OilLine` does not carry `usedOil`. | Fix: `OilLine` carries `usedOil`, and a used product is neither engine nor gear oil. |

No finding was rejected.
