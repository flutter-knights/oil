# Overnight report — 2026-10-31

Branch `overnight/cost-validation-e2e-backup`, on top of `main` (`bf6bbeb`), open as PR #44. Nothing is merged; `main`
is untouched. You committed your own `analysis_options.yaml` and `pubspec.lock` (`21c8c00`), and CI (Flutter 3.44.6)
passed on it.

**After the PR opened:**
- Review round 4 covered the whole PR, and round 5 covered what followed. Both are in the code-review report.
- You asked for backup feedback. Home's pill now says «في انتظار النسخ» while saved changes wait and «بيتنسخ…» while
  uploading. The card adds «في تغييرات لسه ما اتنسختش». A linked install backs up 30 seconds after its last change.
  The waiting label first read «مستني النسخ»; you asked for more generic wording and chose «في انتظار النسخ».
- The full suite is 1890 green. The installed APK is `6522d2c`. On it, the new جرد flow and two product flows pass.
  The only change after it is that label.

## What you asked for

1. **Cost may not exceed the selling price.** Built on 05 (new product), edit and restock.
2. **Test the whole app with Maestro.** An e2e suite under `.maestro/`, run on the emulator. Results are below.
3. **Automatic backup.** Backups were already automatic once linked, but nothing told you when they weren't. Home now
   always says where backup stands. A scheduled daily copy while the app is closed is a question for you (see Q3).

## Commits

| commit | what |
|---|---|
| `4d9d28a` | Cost validation on 05, edit and restock: «التكلفة أعلى من سعر البيع» |
| `c382825` | Dates keep Latin digits on Flutter 3.47 (your local SDK), which had broken 48 tests |
| `3636a4a` | Home's backup pill: «فعّل النسخ», «النسخ واقف» or «آخر نسخة …», and a tap opens Settings |
| `a920030` | Code-review fixes: the pill always shows, failed only while changes wait, a restore clears it |
| `8681e1d` | Simplify: `Product.costAboveWith`, leaner tests, the simplify report |
| `841aa75` | The Maestro e2e suite: 240 flows over 14 areas, shared helpers, a README |
| `7bad9d7` | The code-review report |
| `8a98428` | Fix found by Maestro: تعديل showed a saved 1,200 as «1200» |
| `fed7238` | E2E batch 1 results: flow fixes, progress log, evidence |
| `13208c2`, `c0f66c3`, `3546db1`, `2a8b253`, `d1fa993`, `f779a1e`, `87d2668`, `4976ae6`, `6939c61` and the last commit | This report (the last commit also adds round 3 to both review reports) |
| `5bcb774` | Fix found by Maestro: 05 saved a second active product with the same brand, grade and size |
| `f98c4d8` | E2E batch 2 results: flow fixes, progress log, evidence |
| `37f7ab1` | 05's banner offers no stopped twin of an active product, which «تفعيل المنتج» would have duplicated |
| `d3ba604` | E2E batch 3 results: stress on the device |
| `deeacaf` | Second code review: 05's duplicate error clears when the brand, grade or size changes; one shared identity key; 05 seeds its threshold grouped |
| `021023d` | The second code-review round, appended to the code-review report |
| `edcbbca` | Fixes found by Maestro: 05 and تعديل refuse a selling price of 0, and no number field takes more than nine digits (an 18-digit amount had saved as 0.84 ج.م) |
| `7d99b2e` | E2E batch 4 results: flow fixes for the docked keyboard, progress log, evidence |
| `84d9daf` | The shared e2e helpers survive a docked keyboard (00-smoke passes again on the new APK) |
| `a47c041` | E2E batch 5 results: the input fixes hold on the device, 07's sale-line helper uses the shared one |
| `ee576fb` | Five reruns after batch 5, all pass |
| `6fa7662` | The e2e report, with the progress log folded in |
| `217f4b5` | Fix found by reading the code: تعديل refused every save of a product whose stopped twin exists |
| `c5cbc09` | The twin fix's e2e flow and evidence, and both reports brought up to date |
| `ff7bcad` | Third code review: litre fields cap at nine digits too; تعديل checks the identity only when it changed |
| `3b8ec7f` | Third simplify pass: one millilitres reader, one active-identity set, `costAbove` compared in doubles |

Full suite 1863 green and `flutter analyze` clean at `3b8ec7f`, on your local Flutter 3.47.8. Every app commit up to
`217f4b5` went through `/code-review` and `/simplify`. Round 3's own fixes (`ff7bcad`) went through the simplify pass;
the simplify pass itself (`3b8ec7f`) has tests and device runs but no further review.
The installed debug APK is `3b8ec7f`. On it, the product flows that touch the late fixes pass: 00-smoke's products, the
twin flows, a litre-size cost check, توريد with loose litres, جرد and a litre-price تعديل (logcat streamed, clean).
On `217f4b5` before it, 00-smoke and 04's five تعديل flows passed.

## Cost validation: how it behaves

- **05 (new product):** the error goes on «التكلفة» when the cost is above the container price, or above the litre price
  × the size. Equal is allowed. Used oil is never checked. Changing a price, the size, the cost or the sale mode clears it.
- **Edit:** the cost isn't on that screen, so only a price you change is checked against the stored cost, and the error
  sits on that price. A product already priced below its cost stays editable as long as you don't touch the price.
- **Restock:** a new cost above the current price is refused. Leaving the seeded cost as it is never is.

## Decisions I made for you (check these)

- **Restock refuses a pricier delivery.** If the supplier raised the cost above your selling price, you must raise the
  price in تعديل first, then restock. The alternative is a warning with «كمّل برضه». Tell me if you'd prefer that.
- **Edit never shows the cost**, so its error («التكلفة أعلى من سعر البيع» under a price) names a number you can't see
  on that screen.
- **On 05 the error doesn't say which price failed** when both prices are shown.
- **The backup pill always shows**, so the blue hero on home is 18 dp taller (86 → 104 dp) for its 48 dp tap target.
- **Pill copy is short**, «فعّل النسخ» and «النسخ واقف», because the longer copy wrapped under «محل الجنزوري للزيوت» on a
  360 dp phone.
- **A selling price of 0 is refused everywhere a price is typed**, used oil included, since 03b already refuses to
  sell a line at 0. A cost of 0 still saves. On تعديل this also holds an older product saved at 0 before tonight: it
  must get a real price before anything else on it can be saved.
- **No number field takes more than nine digits** (999,999,999), litre fields included (their nine digits are before
  the point). Whole numbers read through `wholeNumber` and litres through `millilitres`, both in `DigitsInputFormatter`,
  sharing one cap. Typing is not blocked; save shows «رقم مش صحيح», as 20 digits already did. On 07b and 03 that also
  replaces "more than what's owed" for a ten-digit amount.
- **The Settings card and the home pill disagree on purpose** after a failed run with nothing unsaved: the card says the
  last try failed, the pill keeps «آخر نسخة …» because that copy still holds everything.

## Flags

- **SDK mismatch.** Your machine runs Flutter 3.47.8; CI and CLAUDE.md pin 3.44.6. Your uncommitted `pubspec.lock`
  bumps intl to 0.20.3 from that. The date fix (`useNativeDigits = false`) is a no-op on 3.44.6, so it is safe on both.
  CI passed on `21c8c00`, and its test now fails without the fix on either version.

## Questions (from the backup spec)

1. Is the Google Cloud OAuth client set up for the APK the shop runs (debug or release SHA-1)? Without it nothing
   automatic can start.
2. Do you want a one-time "turn on automatic backup?" question after the first sale (Option D)?
3. Is a daily copy while the app is closed (Option B, WorkManager) worth a new native package? It needs testing on the
   shop's phone.
4. Should `linked` turn true only after the first successful upload? Today it turns true before; the pill covers it.

## Question (from the duplicate-product fix)

5. 05 and تعديل now refuse two active products with the same brand, grade and size, but «تفعيل» still doesn't check.
   If you stop Mobil 5W-30 4 L, add it again as a new product, then reactivate the old one from 04's ⋮ or from
   تعديل, you get two active twins. This was already the case before this branch. Should «تفعيل» refuse it, warn,
   or let it through? Two related fixes are in (`217f4b5`, `ff7bcad`): تعديل checks the brand, grade and size only
   when one of them changed, and only against active products. So both twins stay editable, and تعديل can no longer
   lock a product out of every save. Only «تفعيل» can still make two active twins.

## Question (from the stress run)

6. Should the app be locked to portrait? Nothing breaks sideways, but every screen was designed portrait, and the
   pinned headers and footers leave little room in landscape. One line in the manifest
   (`android:screenOrientation="portrait"`) locks it. Two earlier reviews fixed landscape layout bugs (home's hero, the
   export grid), so I left the choice to you.

## Question (from the e2e report)

7. Should a litre field (الحجم, لتر سايب) refuse a typed comma? Today «4,5» saves as 45 L, because every number field
   treats a comma as a thousands separator and drops it (`.claude/rules/localization.md`, "only `٫` and `.` mark a
   decimal"). That rule is deliberate: reading a comma as a decimal point turned a typed 1,300 into 1.30. But a litre
   field never groups thousands, so a comma there can only be a mistake. The older design-system spec still says a
   comma is a decimal point; one of the two should change. I changed nothing.

## E2E with Maestro

The suite is in `.maestro/`; its README says how to run it. It drives a debug APK of this branch on one emulator (a
Pixel, Android 17), one flow at a time, each starting with the app data cleared.

A flow takes 2 to 5 minutes, mostly creating products and sales through the screens, so all 242 would need about 12
hours. Each area runs its most valuable flows first, inside a time box. Every flow that didn't run is listed, never
dropped silently.

**Where it stands:** of 242 flows, 121 pass at their latest run and 121 were not run for time. None fails, none is
blocked, and no bug is open. The full results, every flow not run, and how to run the rest are in
`docs/review/2026-10-31-e2e-report.md`.

| area | flows | pass | not run |
|---|---|---|---|
| 00 smoke | 4 | 4 | |
| 01 shell and language | 13 | 13 | |
| 02 products (oil) | 20 | 10 | 10 |
| 03 pieces and used oil | 15 | 4 | 11 |
| 04 cost validation | 18 | 18 | |
| 05 توريد, تعديل, جرد, إيقاف | 26 | 6 | 20 |
| 06 new sale | 18 | 14 | 4 |
| 07 آجل and debts | 22 | 12 | 10 |
| 08 void | 10 | 10 | |
| 09 expenses, profits, home | 21 | 7 | 14 |
| 10 settings | 22 | 5 | 17 |
| 11 export and share | 18 | 5 | 13 |
| 12 backup card | 8 | 6 | 2 |
| 13 input robustness | 27 | 7 | 20 |

A pass counts on the APK of the batch where the flow last ran. Flows that passed in batches 1 and 2 were not rerun on
the later APKs. What changed since is the 0-price and nine-digit refusals (`edcbbca`) and the تعديل twin fix
(`217f4b5`), each covered by unit tests and by the flows that caught them. The e2e report checks that no earlier pass
depends on any of them.

The table below is per batch, so a flow rerun later appears in more than one row.

| batch | area | flows | pass | bug | blocked | not run |
|---|---|---|---|---|---|---|
| 1 (04:45–07:20) | 00 smoke | 4 | 4 | | | |
| 1 | 04 cost validation | 18 | 17 | 1, fixed | | |
| 1 | 06 new sale | 18 | 9 | | 1 | 8 |
| 1 | 07 آجل and debts | 22 | 7 | | 1 | 14 |
| 1 | 08 void | 10 | 7 | | 2 | 1 |
| 2 (07:42–09:05) | 02 products (oil) | 19 | 2 | 1, fixed | | 16 |
| 2 | 05 توريد, تعديل, جرد, إيقاف | 26 | 6 | | | 20 |
| 2 | 09 expenses, profits, home | 21 | 7 | | | 14 |
| 2 | 03 pieces and used oil | 15 | 4 | | | 11 |
| 2 | 10 settings | 22 | 5 | | | 17 |
| 4 (10:13–11:36) | 02 products (oil), the rest | 16 | 3 | 1, fixed | 1 | 11 |
| 4 | 07 آجل and debts, the rest | 15 | 4 | | 1 | 10 |
| 4 | 13 input robustness | 27 | 2 | 4 flows, 2 bugs, fixed | | 21 |
| 4 | 12 backup card | 8 | 3 | | | 5 |
| 5 (12:10–13:45) | 02 products (oil), reruns and the rest | 13 | 3 | | | 10 |
| 5 | 13 input robustness, reruns and the rest | 25 | 4 | | | 21 |
| 5 | 08 void, the leftovers | 3 | 3 | | | |
| 5 | 12 backup card, offline | 5 | 3 | | | 2 |
| 5 | 06 new sale, the rest | 9 | 5 | | | 4 |
| 5 | 07 آجل and debts, the rest | 11 | | | 1 | 10 |
| 5 | 11 export and share | 18 | 5 | | | 13 |
| 5 | 01 shell and language | 13 | 11 | | | 2 |

Four bugs found, all fixed with unit tests, and every flow that caught one passes on a rebuilt APK:

- **تعديل showed a saved 1,200 as «1200»**, ungrouped, unlike 05 and توريد (`8a98428`). Every other screen that writes
  a number into a field (05's threshold, توريد, جرد, 03b's price, 07b's amount) already grouped it.
- **05 saved a second active Mobil 5W-30 4 L**, and a third typed «mobil 5w30», as separate rows that split one oil's
  stock and sales (`5bcb774`). تعديل already refused that. 05 now refuses it under «اللزوجة» with «فيه منتج بنفس
  الماركة واللزوجة والحجم»; a stopped match still only offers «تفعيل المنتج».
- **05 saved a product whose only selling price was 0** (medium, `edcbbca`), which the sale sheet then refused to sell
  at its list price. 05 and تعديل now refuse a 0 price with «رقم مش صحيح».
- **An 18-digit amount saved as 0.84 ج.م** (low, older than this branch, `edcbbca`): an expense of
  184,467,440,737,095,517, a sale line at that price and a collection all wrapped around to 84 piasters, and a 17-digit
  price on 05 went negative so the error blamed the cost. Every number field now refuses more than nine digits.

One more bug, found by reading the code after the run and then reproduced on the device:

- **تعديل refused every save of a product whose stopped twin exists** (medium, older than this branch, `217f4b5`).
  Stop Shell HX7 4 L, add it again through «لا، منتج جديد», and the new product could never be saved on تعديل, not even
  for a price change: «فيه منتج بنفس الماركة واللزوجة والحجم» under «اللزوجة». تعديل now refuses only an active twin,
  as 05 does. The new flow `02/edit-beside-stopped-twin-saves` fails on `edcbbca` and passes on `217f4b5`
  (`docs/review/2026-10-31-e2e/02-products-oil-edit-locked-by-stopped-twin.png`).

The third review round then fixed three more, each with tests (`ff7bcad`, `3b8ec7f`; round 3 in the code-review and
simplify reports). Litre fields had no nine-digit cap. The stopped twin was still locked on تعديل. And `costAbove`
could still overflow with a nine-digit litre price over a huge container.

Other findings:

- **Blocked:** none was an app bug, and every blocked flow passes on rerun. Two had wrong selectors, one hit the time
  box in its last step, and 07's debt search failed three times while seeding (the keyboard over the save button, then
  a blind tap that closed the sale sheet). That last one passes since 07's sale-line helper calls the shared one.
- **Flows that checked nothing:** on 05 a field's error is its own node, so the per-field «مطلوب» checks written for a
  second line matched nothing and passed anyway. Batch 2 caught it, rewrote the shared check and reran the flow. The
  other 02 flows check field errors through that same helper, so they get the fix.
- **Cost validation:** every 05, edit and restock case behaves as specified on the device, including the litre price
  compared per container.
- **Logcat:** no Flutter exception, overflow, crash or ANR was seen. Logcat was streamed through every run of 06, 07
  and 08 and checked after every run of batch 2. For 00 and 04 it was read only after the run, and the 2 MiB buffer had
  rolled over, so most of their flows have no logcat coverage.
- **Home's backup pill on the device:** a clean install reads «فعّل النسخ», and a tap opens Settings at the backup card.

**Batch 3** (stress, 09:20–10:15): no crash, ANR, Flutter exception or overflow anywhere.

| check | result |
|---|---|
| Large text 1.3× and 1.5× | Every screen wraps, nothing is clipped. At 1.5× «جراكن مقفولة» wraps on 05 and drops its field one line below its neighbours (cosmetic, beyond the 1.3× target) |
| Landscape | Works but is cramped: 02's list gets about 60 dp under the pinned search, 07b's chips start half under «تأكيد الدفعة» until scrolled (see Q6) |
| Process death | Language, data and the backup state survive a kill; a sale killed mid-way saves nothing |
| Offline «نسخ دلوقتي» | «مفيش نت…» within a second, no hang |
| Dark mode | The app keeps its light theme and stays readable |
| Monkey, 5 seeds × 3,000 events | No crash or ANR. It voided sales and switched the language on its own, and nothing broke |

**Batch 4** (10:13–11:36, table above): 05's duplicate rules hold on the device, partial and oldest-first collections
and the down-payment rule pass, and the backup card behaves with no account linked. The emulator's keyboard now docks a
full number pad, which hid 05's lower fields from the shared seeding helpers; those helpers now scroll to each field and
drop the keyboard before saving. The blocked flows failed while seeding, not in the app. The emulator has real Google
accounts signed in, so «نسخ دلوقتي» opens Play's account picker; the flows close it and never link an account.

**Batch 5** (12:10–13:45, on `edcbbca`) found no bug:

- **The input fixes hold on the device.** A 0 selling price on 05, an 18- or 20-digit expense, sale line, collection or
  down payment, and a 17-digit price on 05 each get «رقم مش صحيح» and save nothing. 1,250,000 still saves exactly.
- **All 10 void flows pass.**
- **The backup card offline:** «نسخ دلوقتي» and «استرجاع نسخة» say «مفيش نت…» every tap. An unlinked install with a
  change waiting makes no backup on resume or on a cold restart.
- **Export and share:** each opens Android's chooser with the right file name, and the buttons come back afterwards.
  WhatsApp isn't installed, so «واتساب» falls back to the chooser with the PDF and the caption.
- **Shell and language:** all 13 pass: tabs keep their state, English flips the layout and survives a relaunch, and
  back from every pushed screen lands where it should (from the invoice, it skips 03).

After batch 5 I reran five leftovers by hand, and all passed: 07's debt search (blocked three times), the down-payment
rule after the helper change, 03's down payment refusing 18 and 20 digits, and the last two shell flows.

**Not testable on this emulator:**
- **Linking Google Drive.** Real accounts are signed in, and linking one would upload to that Drive. The flows close
  Play's account picker and never pick an account.
- **WhatsApp.** It isn't installed; only the fallback to the chooser is checked.
- **The camera barcode scanner.** The emulator can't scan; the flows type the barcode instead.
- **Where a shared file lands.** The flows check that the chooser opens with the right file, never past it.
- **The phone dialer from 07.** Its flow is among those not run.

**Device quirks:**
- Gboard docks a full number pad over the lower half of the screen; the shared helpers scroll past it.
- Gboard sometimes collapses into a floating voice toolbar that swallows typing. Force-stopping Gboard clears it, and
  the reruns did that before each flow.

12's flows seed through `.maestro/helpers/13-input-robustness/seed_shell.yaml`, so keep that helper if you prune 13.

Seen once, not reproduced: the first launch right after reinstalling the debug APK stayed white for over a minute, and
every launch after it was normal.

## Review reports

- `docs/review/2026-10-31-e2e-report.md` (the full e2e results, with the progress log as an appendix)
- `docs/review/2026-10-31-overnight-code-review.md`
- `docs/review/2026-10-31-overnight-simplify.md`
