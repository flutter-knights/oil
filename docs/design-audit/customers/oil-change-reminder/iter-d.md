# Variant D, "Morning queue": iteration log

Skills invoked: frontend-design:frontend-design, impeccable, design:ux-copy, uxkin:no-ui-slop, audit-suite:make-interfaces-feel-better, unslop-anything. Mode: Operate (brand fixed, tokens fixed, light only). UXKIN MCP tools not connected; no references fetched.

## Plan (frontend-design, before coding)

- Color: the app's own. Page `grey050`, cards `white` + `grey200` hairline, blue600 only for the one primary fill, blue700 ink. Amber (`warning`) for «قرّب / معاده / متأخر» badges (with an icon and a word each). Tonal green (`green050` fill, `green700` ink) on the WhatsApp action only. No proposals (`--p-*`) needed.
- Type: Cairo only. One big moment per screen: home's hero line («النهارده كلّم 6 عملاء», bold 24) and the queue card's customer name (bold 24). Everything else semi 14 / regular 12.
- Layout concept: the queue is a stack of one-customer cards that pops from home; a plain overview (the list) holds the whole picture so the queue never has to.

```
home 01                 queue card                      overview (list)
[blue header]           [<-  الطابور     2 من 6  ⋮]     [<- تذكير الزيت   rules]
[بيع جديد | دفعة]        [=====-----] progress           [search name/plate]
[HERO LINE 24 bold]     [badge  معاده         ⋮]         [today's 6, rows, start]
[progress 0 من 6]       [Name 24 bold][plate]           [كمان بعدين: counts]
[ابدأ | شوف الكل]        [last change / next due]        [متأخر expanded]
[tiles ...]             [the message that will go]      [قديم 45 collapsed]
                        ---- footer ----
                        [واتساب tonal green, 56]
                        [بعدين (أسبوع)] [غيّر عند حد تاني]
```

- Principles: (1) one decision per screen: send, later, or other; (2) the app never says it sent anything; (3) the queue is paced, not exhaustive (daily cap 8, owner-set), which also answers WhatsApp's report risk; (4) a whole-picture screen is always one tap away, so a modal flow is never the only door.

## Review of the plan against the brief (before coding)

| Check | Finding | Change |
|---|---|---|
| Generic default? A white-card list with a green button is the default reminder app. | The card-stack-of-one is the point of D, but the "big name + three buttons" is the Tinder-queue cliché. | Keep it a card, not swipe (no gesture, no Dismissible: swipe-to-send is unsafe per research §4). Put the message preview and the basis line on the card so it is a decision card, not a profile. |
| Home hero competes with «بيع جديد» (filled blue). | Two filled blue buttons on one screen. | Hero's button is tonal; hero sits under the two quick actions. |
| Queue hides the picture. | Counter named in brief. | Hero has «شوف الكل»; queue's app bar has the overview; the overview has search by name or plate, counts of «الأسبوع الجاي / متأخر / قديم / بدون تليفون», and rows that open the queue at that customer. |
| «غيّر عند حد تاني» = stop reminding this car (brief) vs jobs.md «غيّر خلاص» = restart the clock. | Both are one tap. | The card action restarts his clock from today (an estimate) and leaves the queue: it IS "stop reminding for this cycle". Permanent stop (car sold) lives in the card's ⋮, undoable. Flagged in contract_deviations. |
| Honest sent state. | «اتبعت» banned. | Badge «اتفكّر» + «واتساب اتفتح النهارده 10:12 ص», never "sent"; snackbar «اتفكّر …» + «تراجع». |
| Green everywhere. | Brief: tonal green on WhatsApp only. | «اتفكّر» is info (blue) tone; success tone appears only on WhatsApp buttons. 08's footer «واتساب» stays the shipped filled green because it is host UI. |
| Real numbers on first run. | 300 old customers. | 82 have a phone (آجل only today), 14 fall in the last 3 months; 8 a day; older 68 under one «قديم» line. |

## Iterations


1. First full render (11 states, sheet + 4 full-height + 1.3x on entry/list/queue). Saw: the snackbar covered `sent`'s footer; steppers read [+][n][-] in the rule screen; list rows broke their second line into floating words because a flex container split text and `<bdi>` into items; invoice paper was cut through a text line; the seller's outgoing bubble sat on the wrong side of the chat; no horizontal overflow, Cairo loaded, 1.3x survives (the queue card scrolls, its footer stays). Changed: snackbar lifted above the footer, [-][n][+], `.sub2`/`.more`/estimate line to block text, paper height to a clean cut, outgoing bubble to the end side.
2. Probe + copy pass (`probe.mjs --probes core`). Saw: contrast failures on the home backup pill (3.45, my translucent fill; the shipped chip is blue700), the tonal green label (4.47, green700 on green050) and the highlighted caption sentence (4.47). Changed: pill to `--c-primary-ink`; the WhatsApp tonal button follows the kit rule (green icon, dark label); the highlight keeps its tint with dark ink. Copy: hid every «اتبعت» (the chat note now says «لسه ما راحتش لحد ما تدوس…»), added «تقدر تعدّلها في واتساب» under the message and a one-line footer caption saying what «غيّر عند حد تاني» does, the caption sentence now reads «وتغيير زيت عربية … الجاي تقريبًا حوالين يونيو».
3. Verification. Probe: no contrast or tap-target failure left except the disabled «احفظ الرقم» (3.9, disabled controls are exempt and it enables on a valid number); no hex outside the template's `:root` and chrome; 1.3x on entry, list, queue, rule, invoice has no overflow or clipped text; every state renders. Stopped at 3 iterations.

## Decisions on the shared tensions

| Tension | D's answer |
|---|---|
| First-run flood | One screen before the queue ever opens, real numbers: 300 customers, 82 with a number, 218 cash buyers without one (they appear when 03 takes a number), a cutoff the owner picks (3 months = 14 people, 6 = 31, 1 year = 56, today only = 0). Default 3 months, 6 a day, so the 14 clear in 3 days; the 68 older sit under one «قديم» row. |
| No phone | Stays in the queue in due order as a card with «بدون تليفون», no WhatsApp action, a phone field with the contact picker and «احفظ الرقم»; the overview counts them separately. |
| Two cars | One key per plate: two rows, each with its own date; the row of the car in the queue names the other one («وعنده عربية تانية ر ط س 9001 معادها فبراير»); the message always names the plate. |
| «Already changed it» | «غيّر عند حد تاني» (one tap, leaves the queue, clock restarts from today as an estimate, a real sale replaces it); car sold or lost = «وقّف التذكير» inside the card's ⋮ (not drawn open). |
| Where the rule is edited | «قواعد التذكير», a sliders button on the overview's app bar. Proposals per viscosity group with steppers, queue size, «قرّب» window, «قديم» age, and the sentence about own history after two visits. |
| How a reminder is recorded | A HydratedCubit map keyed by plate: opened (date), snoozed until, restarted from. WhatsApp opening is all that is known, so the card says «اتفكّر» and «واتساب اتفتح»; snackbar «تراجع» removes the entry. Never «اتبعت». |
| Risk 1: the queue hides the picture | The overview is one tap from home («شوف الكل») and from the queue's app bar; it counts the next days, the late, no-phone and «قديم», expands a bucket in place, and searches by name or plate. |
| Risk 2: a modal flow is slow for one customer | Search in the overview and tapping a row opens the queue on that customer, so one lookup is search, tap, send. |

## Self-score (1 to 5)

| Criterion | Score | Note |
|---|---|---|
| Hierarchy and scannability | 4 | One big line on home, one big name on the card; the card holds eight facts and a message, dense but ordered. |
| Brand consistency | 5 | Tokens only; kit shapes; tonal green only on WhatsApp actions; 08 stays as shipped plus one callout. |
| RTL correctness | 4 | Logical properties, bdi on every Latin run and plate, back chevron to the right; plates read as the app writes them. |
| Accessibility | 4 | 48px targets, no colour-only status (icon plus word), AA after iteration 2; the disabled button is the one exception. |
| Density fit for a busy shopkeeper | 3 | Two minutes for ten customers holds only if the queue is used; a one-off lookup costs a search. |
| Flutter implementation cost (5 = cheapest) | 3 | New: a queue screen with state, a cubit with a pager, a hydrated log, a native text send; everything visual is kit. |
| Perf risk (5 = safest) | 4 | One `getOilVisits()` read on open and resume; no history-wide stream. |

## Flutter widget mapping

| Piece | Widgets |
|---|---|
| Home hero | `CardContainer` + `Text(TS.bold24)`, `LinearProgressIndicator`, `CustomElevatedButton(tonal, xl)`, `CustomElevatedButton(text, compact)`; own small cubit under a `BlocProvider` in the home branch |
| Overview 06-style list | `AppScaffold` (actions: `CustomIconButton soft` for the rules), `AppSearchBar`, `DividedList` + `SectionHeader(badge)`, `AppListTile(badge, meta)`, count rows as `AppListTile(trailing: Text)` or `ExpansionTile` |
| Queue | `AppScaffold`, a `PageView`-free single card driven by `QueueCubit(index)`, `CustomBadge`, `AppListTile`-like fact rows, `FormFooter` replaced by a three-button bottom bar (`CustomElevatedButton` tonal success + two ghost) |
| Sent | same card, `CustomSnackBar` with an action (the kit snackbar gains an action) |
| No phone | `CustomTextInput` + `ContactPhoneButton`, filled `CustomElevatedButton` |
| First run | `AppScaffold`, `SectionCard`, `RadioListTile`-style rows (a kit radio is not in the catalogue; four rows are the second user after none, so feature-local), `CalloutPanel` |
| Rule | `DividedList`, `QuantityStepper(unit)`, `CalloutPanel`, `FormFooter` |
| 08 | `CalloutPanel(info)` with `ChoiceChips`, `FormFooter(caption:)` |
| WhatsApp | text-only send: a new `sendTextOnWhatsapp` beside `sendOnWhatsapp` (native `ACTION_SEND text/plain`, or `wa.me` through `launchExternalUri`) |
| New `AppIcons` | `droplet e0b4`, `car e1d5`, `phoneOff e138`, `list e106`, `sliders e29a`, `clock e087`, `triangleAlert e193` |
