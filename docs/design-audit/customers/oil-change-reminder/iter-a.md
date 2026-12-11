# Variant A — «معادهم للتغيير»: home card and due list

Skills invoked: frontend-design:frontend-design, impeccable, design:ux-copy, uxkin:no-ui-slop, audit-suite:make-interfaces-feel-better, unslop-anything (ux-superpowers and design-critique not used).

Scene: Saturday 12 December 2026, 5:40 pm, the owner between two cars, phone on the counter. Mode: Operate (scan, one tap, back to work).

## Plan (frontend-design, before coding)

- Colour: only the app's tokens. Blue is the app (hero, count, links). Amber (warning tone) is the only status colour: قرّب = soft, متأخر = solid. معاده = info blue. Tonal green (success container + 700 ink) appears only on the WhatsApp action. Nothing else is green or red.
- Type: Cairo. Row title semi 14, meta regular 12, badge semi 11, card header bold 15. No new sizes.
- The one memorable thing: the plate. A hairline plate chip (letters then digits, as the app writes it) is the row's identity in the home card, the list, the invoice message and the chat. The seller knows cars by plate, and a two-car customer reads as two rows without any extra label.
- Layout: the new home card is a normal `DividedList` (same as «قرب يخلص»), placed straight under the two metric tiles so it is above the fold; the due list is a pushed `AppScaffold` screen: sliders action, one summary line, urgency chips, one white card of rows, no-phone and already-reminded groups at the bottom. The send action is a 48 px tonal green icon button at the row's end; the row body opens the actions sheet.

```
home                       list                         08
[hero]                     [<  معادهم للتغيير   ⚙]      [<  فاتورة 1078      share void]
[بيع جديد][تسجيل دفعة]     6 تقدر تفكّرهم · 1 من غير…   [ PDF preview ]
[tile][tile]               (الكل)(قرّب)(معاده)(متأخر)   ──────────────
[معادهم للتغيير  6  عرض]   ┌ name        [badge]  [wa]  ( droplet التغيير الجاي حوالين يونيو )
 name · plate · معاده  [wa]│ plate · من 6 شهور          [ واتساب ]  [ تمام ]
 ...3 rows                 │ المعاد حوالين …
[أكتر ناس…][...]           └ …
```

## Review against the brief (what the plan would have been by default, and the revision)

| Default I would reach for | Why it is a tell here | Revision |
|---|---|---|
| Big «6» hero number with a droplet in a tinted square on the home card | stat-hero + icon-square, and home already has two big tiles | plain `DividedList` card with a count badge, as «قرب يخلص» does |
| Status as coloured dots or a coloured left rail | colour alone | a word badge with an icon (قرّب, معاده, متأخر) |
| A tinted circle behind every row's icon | icon-in-square on every row | no leading icon; the plate chip is the leading identity; the only icon is the WhatsApp action |
| Green everywhere for «go» | dilutes the one real green | green only on the send action; the invoice line and the chat note stay blue/neutral |
| In-app message composer before sending | a step the brief says WhatsApp already provides | none: WhatsApp shows the text, the seller taps send there |
| Home card below the 3-row list (contract's suggestion) | lands under the fold on today's home (about 650 px down) | placed under the tiles; deviation noted below |

## Tensions, settled this variant's way

| Tension | Decision |
|---|---|
| First-run flood | Startup cutoff = the day of first open. Main list = only قرّب and معاده (6). Anyone whose window ended before today sits under one collapsed line «قبل ما نبدأ · 81», shown 15 at a time, newest first, never in the home count. One tonal action «ابدأ من النهارده» drops them with an undo snackbar. 300 customers with oil invoices = 87 with a phone + 213 without; 6 now + 24 late (15 to 90 days) + 57 older = 87. |
| No phone | Stays in the list in its own group at the bottom, «بدون تليفون», counted apart, no send; «زوّد رقمه» opens a sheet with the phone field and the contact button. Needs a new write of `customers.phone` (no schema change). |
| Two cars | One row per plate, each with its own date; the plate chip is the key. |
| «غيّرت عند غيركم» | Row tap opens a sheet: «غيّر خلاص» (clock restarts today, an estimate), «بعدين» (أسبوعين / شهر), «العربية اتباعت» (stops that plate), each with a snackbar undo. |
| Where the rule is edited | A pushed «قاعدة التذكير» screen from the list's sliders action (not Settings: Settings has nowhere to store it at schema v1). Values live in the same HydratedCubit as the reminder log. |
| How a reminder is recorded | A HydratedCubit map keyed by plate (else customer): `openedAt`, `snoozeUntil`, `stopped`, `clockFrom`. On return from WhatsApp the row reads «اتفكّر النهارده» and drops to the bottom; snackbar «فتحنا واتساب لـ …» with «تراجع». Never «اتبعت». |
| Estimate honesty | Seller's list: «المعاد حوالين 14 ديسمبر» and a small «على مرّاته» or «تقدير عام». Customer text: a month only. |

## Iterations


- Iteration 1 (sheet of 10 states, entry and list single): the home card sits above the fold under the tiles, rows read well; list rows were 100 px with «آخر تغيير من …» wrapping, no visible affordance for the row's sheet, probe found contrast 4.47 on the green «اتفكّر» badge, 4.31 on the chat time and 3.9 on the PDF footnote, and chips at 40 px. Changed: «غيّر من 6 شهور» (shorter), a chevron after the send button as the kit's `AppListTile` does, «اتفكّر» badge made neutral (the only green stays on the send action), time and footnote inks raised, chips 48 px, counts in words («واحد», «اتنين»).
- Iteration 2 (invoice --full, chat, first-run singles; 1.3x sheet of entry, list, sent, first-run): invoice paper clipped its thank-you line, the seller's own old bubble sat on the customer's side, the first-run callout was five lines and its tonal «ابدأ من النهارده» vanished on the blue tint. Changed: paper spacing, outgoing bubble to the other side (mirrored WhatsApp), callout cut to two short paragraphs, the button made `ghost`. 1.3x text survives: no clipping, rows wrap, send stays 48 px, nothing overflows.
- Iteration 3 (rule and no-phone singles, final sheet): rule rows crushed their examples beside a 170 px stepper. Changed: the example sits under the title row for the four oil rows; the two window rows keep it inline. no-phone, actions, empty and sent read as intended. No render problems, probe: no contrast failures left, no tap target under 44 px.

Checked by rendering: all ten states at 1x, four at 1.3x, invoice full length, probe (contrast, tap targets, RTL). Not checked: real WhatsApp prefill behaviour, a 360x640 device (the list fits four rows under the header by measure, not by render), animations (none designed).

## States

entry, list, invoice, reminder-chat, sent, no-phone, empty, first-run, rule, plus `actions` (the row sheet that answers «غيّرت عند غيركم»).

## Data used (all as of Saturday 12 December 2026)

| Key | Plate | Last change | Oil | Rule | Status |
|---|---|---|---|---|---|
| خالد منصور | ح د ر 3306 | 27 سبتمبر | Helix HX7 10W-40 | own gap of 2.5 months (25 أبريل, 10 يوليو, 27 سبتمبر), default 4 would say 27 يناير | معاده النهارده |
| أحمد سعيد | س ب ع 2190 | 14 يونيو | Mobil Super 5W-30 | 6 | قرّب |
| مجدي فتحي | أ ن ر 1122 | 15 يونيو | Mobil 1 5W-30 | 6 | قرّب |
| مجدي فتحي | ب ص ك 7745 | 2 سبتمبر | Castrol GTX 20W-50 | 3 | معاده |
| محمد عبد الله | ق ن م 5471 | 5 سبتمبر | Castrol GTX 20W-50 | 3 | معاده |
| حسن إبراهيم | ص ع ف 8830 | 10 يوليو | Total Quartz 10W-40 | 4 | متأخر |
| سيد رمضان | ط ر س 6009 | 20 أغسطس | Castrol 15W-40 | 3 | متأخر, no phone |
| منى عادل | ل م ن 4418 | 20 يونيو | Mobil Super 5W-30 | 6 | قرّب, اتفكّر 9 ديسمبر |

First-run timeline note: the list state is some days after the feature shipped (حسن and سيد became late after the cutoff); on ship day itself they would sit under «قبل ما نبدأ», which is what the first-run screen shows (6 in the main list, 81 folded, 300 = 87 with a phone + 213 without).

## Self-score (brief rubric, 1 to 5)

| Criterion | Score | Why |
|---|---|---|
| Hierarchy and scannability | 4 | name, one status word, plate, last change, estimate; green only on the action. Three lines per row cost density |
| Brand consistency | 5 | kit shapes only, tokens only, no new colours |
| RTL correctness | 4 | plates, phone, grades and amounts isolated with `bdi`; back chevron points right; the compose bubble side follows mirrored WhatsApp |
| Accessibility | 4 | probe: no contrast failure, no target under 44 px; every status has a word and an icon; sheet rows 60 px |
| Density for a busy shopkeeper | 4 | 4 rows under the header at 360x640, 2 taps from home to WhatsApp's send; a long list needs scrolling |
| Flutter implementation cost | 4 | all kit widgets; new: a plate chip, the oil rule screen, a send-text native intent or `wa.me` |
| Perf risk | 4 | one history read on open and resume, never a history-wide stream; 15-row cap and the folded backlog |

## Flutter widget mapping

| Piece | Widget |
|---|---|
| Home card | `DividedList(header: SectionHeader(title, badge: CustomBadge(warning), trailing: CustomElevatedButton(text, compact) «عرض الكل»))` of `AppListTile`s with `CustomBadge` next to the title, `trailing: CustomIconButton(soft, success, AppIcons.whatsapp)`, `showChevron: false`; placed in `_HomeBody` after the tiles row, shown only when `remindable.isNotEmpty`; `OilRemindersCubit` under its own `BlocProvider`, reloaded on open and in the existing `AppLifecycleListener.onResume` |
| Plate chip | small new widget in the kit (`PlateChip`): `DecoratedBox` + `Text(TS.semi12)` inside `AppFormat.isolate` |
| List screen `/oil-reminders` | `AppScaffold(title, subtitle, actions: [CustomIconButton(sliders)])`; summary `Text`; `ChoiceChips` (الكل · قرّب · معاده · متأخر); `DividedList` of rows; `SectionHeader` + `DividedList` for «من غير تليفون» and «اتفكّروا قريب»; first run adds a `CalloutPanel(info, actions)` and `bottomBar` with the folded «قبل ما نبدأ» tile |
| Row sheet | `showAppBottomSheet` + `AppListTile`s; «بعدين» uses `ChoiceChips` (أسبوعين · شهر) |
| Add number | `AppBottomSheet` + `CustomTextInput` + `ContactPhoneButton` + `FormFooter` |
| Snackbar with undo | `CustomSnackBar` with an action |
| Empty | `CustomEmptyView(title, message, action: ghost button)` + one `AppListTile` |
| Rule screen | `AppScaffold` + `CalloutPanel` + `SectionCard`s with rows of `QuantityStepper`; `FormFooter(secondary: رجّع المقترحات, primary: حفظ)` dirty-gated; values and the reminder log in one `HydratedCubit` |
| 08 | `FormFooter(caption: Row(Icon(droplet), Text))` under the unchanged `PdfPreview`; the sentence from an `InvoiceText` helper, appended to each of the four captions through one new ARB key |
| Send | `sendText(number, text)` through `MainActivity` (`ACTION_SEND text/plain` + `jid`), or `launchExternalUri(wa.me/<n>?text=)`; returns a `bool`, logged as `openedAt` |
