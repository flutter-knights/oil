# Flutter-implementation judgement: oil-change reminder (A at the sale + B later list)

Skills: flutter-build-responsive-layout, flutter-apply-architecture-best-practices, design:design-handoff, mattpocock-skills:codebase-design.
Read: brief, jobs, contract, research, mobile-reference, iter-a..d, 4 plain sheets + 4 `--sheet-ts` (8 image reads), code at /Users/sameh/Documents/flutter_projects/oil (main = 5e47aea, #48). Probe `core` run on `list` and `entry` of each variant.
Naming clash: the task's "A and B" (at the sale / later list) vs the variants a-d. Variants are named "variant x" below.

## Scores (1-5, 5 = best / cheapest / safest)

| Variant | hier | brand | rtl | a11y | density | jobs_fit | flutter_cost | perf |
|---|---|---|---|---|---|---|---|---|
| a Home card + due list | 4 | 5 | 4 | 4 | 4 | 5 | 4 | 4 |
| b Sales-tab segment | 4 | 4 | 4 | 4 | 4 | 3 | 3 | 3 |
| c By car | 4 | 4 | 4 | 3 | 3 | 2 | 2 | 4 |
| d Morning queue | 4 | 4 | 4 | 4 | 3 | 3 | 3 | 4 |

Builders self-scored brand 5 / jobs n/a; I took brand 4 off b, c, d for a new element each (nav badge, gauge, 24 px hero) that the kit lacks.

## Measured defects (evidence, not opinion)

| Variant | Defect | Evidence |
|---|---|---|
| all | No raw hex, no «اتبعت», no km | grep: 0 hex outside `:root` (my first 17 hits were `&#9646;` entities), 0 «اتبعت», 0 km |
| all | 48 px floor unproven | CSS declares 40 px boxes (a:6, b:4, c:2, d:2); probe threshold is 44 and found none under it, so 40-47 px is unverified. Flutter: use `CustomIconButton` (48) |
| a | Rows are 3 text lines (~100 px), 4 rows above the fold at 390x844; 1.3x shows 3 | `a--sheet`, `a--sheet-ts` list |
| a | Rule editor is a whole screen (stepper rows) for constants nobody has asked to change | `a--rule`; defer |
| b | 08 chips «3 / 4 / 6 شهور» set a per-sale interval the list cannot see unless stored | iter-b: "the choice is for this car and sale"; needs a persisted override map |
| b | 1.3x: rule sheet taller than the frame; 08 caption scrolls under the footer | iter-b iteration 2 |
| b | Home to send is 4 taps (jobs.md wants at most 3) | iter-b outcome table |
| b | Nav badge needs the count while on any tab: app-scoped read at launch and every resume, plus a change to `CustomBottomNavBar` (const destinations, no `Badge`) | `custom_bottom_nav_bar.dart` |
| c | «فات 3.5 من 2.5 شهر» is on every row: exact figure plus the word jobs.md bans («فاتك/اتأخرت» family) | grep: 16+ occurrences of «فات N»; `c--sheet-ts` |
| c | The plate is the row title, but a cash sale stores plate null (contract 6.1); most rows would be nameless | contract §3, §6.1 |
| c | 12 px gauge words are the smallest text; probe `tapTargets.checked = 0` on list (rows are not controls) | probe output |
| d | Home hero «النهارده كلّم 6 عملاء» (bold 24) plus progress pushes the metric tiles down; at 1.3x it takes the first screen | `d--sheet-ts` entry |
| d | At 1.3x the queue card's message preview is cut by the 3-button footer | `d--sheet-ts` queue |
| d | Disabled «احفظ الرقم» contrast 3.9 (builder admits it) | iter-d |

## Seven questions

1. Composer: not needed. WhatsApp shows the prefilled text in its own composer and the seller edits and taps send there; all four drop it. Cost saved: a screen, a cubit state, edit-field tests.
2. First run: a's silent cutoff (`startedOn`) plus one folded «قبل ما نبدأ · N» line with undo. Zero decisions and no new widget; d's radio screen and c's 3/6/12 control need counts for every option and a kit radio that does not exist.
3. Cheapest to reach: a (home card, send in the card, 1 tap from the landing screen; 2 with the list). Least forgotten: b's nav badge (the sales tab is open all day) but it costs an app-scoped read and a kit change. d needs a ritual, c is a small pill.
4. Caption sentence: helps, as one month-level sentence from the shop's own voice (the reason he returns); noise only when it follows a debt total. Cheapest correct form: one suffix key after the 4 captions, omitted for voided, back-dated, non-oil. If a debt caption feels like a collector's close, move it before the balance in phase 2.
5. Rule edit: phase 1 constants in `oil_change.dart`. Phase 2 a pushed screen from the list's sliders icon, stored in the reminders hydrated cubit; not Settings (schema v1, `SettingsView` imports no feature). b's sheet is equal; per-sale chips (b) and per-plate stepper (c) are rejected.
6. Two cars and no phone: a (a row per plate, «بدون تليفون» group counted apart with «زوّد رقمه»). c is best at two cars only if plates exist; they do not on cash sales. d keeps phoneless cards in the queue, which breaks its 10-second flow.
7. Cut for two days: rule screen, «زوّد رقمه» sheet, first-run callout (keep the silent cutoff), filter chips, «اتفكّروا» group (sort to bottom with a badge), snooze choice (one fixed 2 weeks), 03 cash capture, nav badge, `PlateChip` as a kit widget.

## Architecture decisions (all variants share these)

- **Where the visit read lives.** New `lib/features/reminders/` with its own `data/reminders_local_data_source.dart` (one join: sales, customers, sale_lines, products; voidedAt null, sizeMl > 0, grade != '', rows with lines only). Precedent: debts owns `_ledger()` over tables sales created; sales never imports debts. Contract §4.9 put the read in `SalesLocalDataSource` (567 lines already). Either works; separate feature wins on locality and keeps `SalesRepository` untouched. Imports: reminders -> sales (Customer, Invoice), products, settings; home -> reminders; sales -> products only.
- **Estimate = one deep pure module**, `lib/features/products/model/oil_change.dart`: `isEngineOil`, `litres`, `isVisit` (3 to 12 L), `intervalMonths(grade)`, `ownGapMonths(visits)`, `addMonths` (the `DateTime(y, m + n, d)` clamp, never `Duration`), `status(due, today)`. Interface is primitives (brand, grade, name, sizeMl, unit, qty), so `InvoiceLine` and the drift rows both feed it with no mapping layer. Tested by tables, no DB.
- **First-run cutoff.** `startedOn` stored in the hydrated log; anything whose window ended before it is "قبل ما نبدأ" (counter, undo). Zero decisions, no radio screen.
- **Reminder log.** One `RemindersCubit extends HydratedCubit` (the BackupCubit shape): persists only `entries {key: openedAt, snoozeUntil, stopped, clockFrom}` and `startedOn`; the computed list is not in `toJson`. Registered `registerLazySingleton(..)..load()`, provided with `BlocProvider.value` in the home branch and on the route, not in `OilApp` (CLAUDE.md names three app-scoped cubits; this is a fourth, update that line). Reloads on start, `AppLifecycleListener.onResume` (HomeView already has one for `refreshDay`) and a debounced `db.tableUpdates` on sales/sale_lines/customers, so a new sale drops the row. `.get()` once, never a history-wide `.watch()`.
- **HomeCubit** stays at seven streams. The card reads `RemindersCubit` through its own `BlocBuilder`.
- **Native sendText.** `MainActivity.kt`: add `"sendText"` beside `"sendFile"`, sharing the intent launcher (w4b, then whatsapp, `jid` extra); Dart `sendTextOnWhatsapp` in `core/presentation/utils/whatsapp_sending.dart` returns a bool, logs `openedAt` only on true, falls back to `launchExternalUri(wa.me/<n>?text=)`. Risk: `jid` on a text-only SEND is undocumented (research §3); the fallback is the documented route. Test on the shop's phone first.
- **Invoice caption (PR #48 pattern).** #48 added `Invoice.owed` filled in `getInvoice`, and a 4-way switch over four ARB keys. Do not make it eight. Add one ARB key `whatsappNextOilChange(month)` and append: `final next = nextOilChange(now); return next == null ? base : '$base ${ar.whatsappNextOilChange(AppFormat.month(next))}'`. No plate param in phase 1 (cash has none). `Invoice.nextOilChange` reads only `lines` and `createdAt`; null when voided, back-dated past, or no engine oil. Tests: the four existing captions with and without the sentence, voided, 2 L top-up, 75W-90, back-dated.
- **Routing.** `AppRoutes.oilRemindersPath = '/oil-reminders'`, a top-level `GoRoute` like `/profits`, page through `_page(state, child)`; no `extra`.

## Recommended base: variant a. Widget tree (effort per piece)

Home (`features/home/view/home_view.dart`, S): after the two metric tiles, `if (reminders.isNotEmpty)` -> `RemindersCard`:
`DividedList(header: SectionHeader(title «معادهم للتغيير», badge: CustomBadge(count), trailing: CustomElevatedButton(text, compact) «عرض الكل» -> push /oil-reminders))` of up to 3 `AppListTile(title: name, subtitle: plate + «من 6 شهور», badge: CustomBadge(status), trailing: CustomIconButton(soft, success, AppIcons.whatsapp), showChevron: false)`. Model: `low_stock_card.dart`, `top_debtors_card.dart`.
List `/oil-reminders` (`features/reminders/view/reminders_view.dart`, M): `AppScaffold(title, subtitle: today, body)`; summary `Text`; `ChoiceChips` (الكل · قرّب · معاده · متأخر, phase 2); `DividedList` of `ReminderTile`; `SectionHeader` + `DividedList` for «بدون تليفون» (`CustomBadge` noPhone, no send) and «اتفكّروا قريب»; folded «قبل ما نبدأ · N» `ExpansionTile` + «ابدأ من النهارده» `CustomElevatedButton(ghost)`; `CustomEmptyView` empty; `CustomErrorView` error; `ScrollableCenter` loading. Rows are `AppListTile`, so 1.3x text wraps (no fixed heights); title/subtitle in `Flexible`, never `SizedBox(height)`.
Row sheet (`showAppBottomSheet`, S): `AppListTile`s «غيّر خلاص», «بعدين» (`ChoiceChips` أسبوعين · شهر), «العربية اتباعت»; each acts at once and shows an undo snackbar.
`PlateChip` (new, feature-local, S): `DecoratedBox` + `Text(TS.semi12)` inside `AppFormat.isolate`; promote to the kit only if a second feature uses it.
08 (`invoice_view.dart`, S): `FormFooter(caption: Row(Icon(AppIcons.droplet), Text(...)))` when `invoice.nextOilChange(now) != null`; the PDF is untouched.
New: `RemindersCubit` + state (M), `RemindersRepository`/data source (M), `oil_change.dart` (M), `reminders_di.dart` (S), `sendText` (S), ARB keys + `AppFormat.month` (S), 4 `AppIcons` entries (droplet e0b4, phoneOff e138, clock e087, sliders e29a) (S), `CustomSnackBar` optional `action` (S, shared by every variant).
Deferred: rule screen (`AppScaffold` + `DividedList` of `AppListTile(trailing: QuantityStepper)` + `FormFooter`), «زوّد رقمه» sheet (`AppBottomSheet` + `CustomTextInput` + `ContactPhoneButton`).

Other variants, one line each:
- b: `SalesView` cannot import reminders (reminders imports sales: cycle), so the router fills a `dueSegment` slot as `SettingsView(extraCards:)` does; plus nav `Badge` (app-scoped read) and 08 chips with a stored per-invoice override: A + about 1.5 days.
- c: new `CustomPainter` gauge with a tick, a car page, a per-plate interval map, three cubits; A + about 3 days, and the plate key is empty for cash sales.
- d: queue cubit with index, daily counters and progress, a radio first-run screen (no kit radio), a home hero replacing a metric; the overview underneath is variant a's list, so A + about 2 days.

## Two-phase plan

| Phase | Day | Scope |
|---|---|---|
| 1 (2 days) | 1 | `oil_change.dart` + table tests; ARB key, `AppFormat.month`, caption suffix + `Invoice.nextOilChange` + tests; 08 footer caption (part A, useful to every customer, needs no phone); `sendText` Kotlin + Dart + channel test |
| 1 | 2 | data source + repository + in-memory-db tests; `RemindersCubit` (hydrated log, silent `startedOn` cutoff, reload on resume/table change) + cubit tests; home card; `/oil-reminders` list with the row sheet and undo; DI, route, widget tests |
| 2 (about 4 days) | 3 | 03: phone and plate on a cash sale holding engine oil (extract the plate/phone fields from «بيانات الآجل»; flip `new_sale_cubit_test.dart:257`; `sales_local_data_source.dart:211`), without it only past آجل customers are listed |
| 2 | 4 | «زوّد رقمه» sheet + `SalesLocalDataSource.setCustomerPhone` (sales owns `customers`); first-run callout and the folded group with undo; ChoiceChips filter |
| 2 | 5-6 | rule screen + stored config in the hydrated cubit (not Settings: schema v1, not in Drive copies); nav-bar badge only if the owner misses the home card |

Phase 1 ships a working A and a working B for the customers who already have a phone; phase 2 day 3 is what makes B useful at scale.

## Tests each needs (variant a)

Pure: grade table (5W-30, 20W-50, HX7 no SAE, 5W-30 inside `HX7 5W-30`, 75W-90 gear, ATF word), 2 L vs 4 L vs 13 L, month clamp (31 Jan + 1), DST months, own-gap median with a 20-day gap ignored. Data source: voided, old debt (no lines), used oil, piece, two plates one customer, two customers one number. Cubit: fixed `now`, mocked repository, log round trip through hydrated storage, undo, cutoff, sale during session removes the row. Widgets (`testApp`, `expectMeetsGuidelines`, 1.3x `textScaler`): home card hidden when empty and capped at 3, list states, no-phone row has no send, send calls the mocked `com.flutterknights.oil/whatsapp` channel. Existing: `home_strings_test` for the new strings, `invoice` caption tests, router/DI test.
