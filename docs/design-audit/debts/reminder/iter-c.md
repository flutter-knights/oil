# variant C «جولة التذكير» — iterations

Skills invoked: `frontend-design:frontend-design` (plan → review below), `design:ux-copy` (message, labels,
summary, empty rule), `uxkin:no-ui-slop` (every state designed, kit-first, rendered check). UXKIN MCP tools not
connected; worked from the app's own screens.

## Plan (frontend-design)

- **Colour:** fixed tokens only. Page grey050, cards white + grey200. Money danger (red700). WhatsApp = success
  (green700 fill, green050 bubble). Ageing signal = warning ink (amber700) on 06 rows only. Primary blue for the
  entry button and progress bar. No `--p-*`.
- **Type:** Cairo 400–700, TS scale (bold22 titles, bold15 names, regular12 meta, money frame 22/11 on the card).
- **Layout:** one pushed route, one `ReminderCard`, one `FormFooter`:
  ```
  [→  تذكير المتأخرين                ]
  [ 2 من 5                 فاضل 3   ]
  [██████░░░░░░░░░░░░░░░░░░░░░░░░░░] LinearProgressIndicator
  [✓مجدي][●الأمل][حسن علي][عم سعيد][البركة]   queue pills (status, not steps)
  [ ✓ ورشة الحاج مجدي اتسجّل … تراجع ]       only after a WhatsApp return
  ┌ ReminderCard ─────────────────────┐
  │ name                   2,640 ج.م  │
  │ phone / «بدون تليفون»              │
  │ ◷ أقدم فاتورة من 64 يوم (7 أكتوبر)  │
  │ 🔔 آخر تذكير من 9 أيام              │
  │ ┌ الرسالة (green050 bubble) ─────┐ │
  │ └────────────────────────────────┘ │
  └────────────────────────────────────┘
  [ ابعت على واتساب  (green, 48) ]  FormFooter primary
  [ تخطي ]                           FormFooter secondary
  ```
  Alignment: start-aligned (right) text everywhere; only the end summary's counts are side by side.
- **Principles:** the queue is the memory (who is done is always on screen); the message is shown before
  WhatsApp opens; nothing pretends to send by itself; leaving is always one back tap and the round waits.

## Review against the brief (what I changed)

- First instinct was numbered step circles «1 2 3 4 5» → that is the `01/02` tell and hides who is who.
  Changed to name pills with a status (done / now / waiting / skipped): data, not decoration.
- First instinct for the end was a big centred success illustration → changed to a ledger summary (two counts,
  the amount asked for, who was skipped and why) with a way back to 06.
- Dropped A's tone switch: the message picks its draft by rule (first reminder = light; after one = with the
  date). One less control per card; the seller can still edit the text inside WhatsApp.
- Round order = 06's order (largest amount first), phoneless debtors last, so the one that needs WhatsApp's
  picker never interrupts the fast taps.
- WhatsApp cannot tell the app the message was sent. On return the card is counted as sent, and a slim line
  offers «تراجع» for the times the seller backed out of WhatsApp.

## Data (beyond contract.md — proposals)

- `lastRemindedAt` per customer: app-scoped `HydratedCubit` (`ReminderLog`), as contract §3 suggests.
- The open round: `ReminderRound {ids, statuses, index}` in the same hydrated cubit, so a round left half-way
  resumes; 06's entry then reads «كمّل التذكير (فاضل 3)».
- Due rule (fixed N = 30, 7-day quiet): derived from `open.first.createdAt` and `lastRemindedAt`.
- Text-only send: `sendText` on the WhatsApp channel (contract §3). Message copy = research.md drafts.

## Iterations
1. **Iter 1** (all 7 states, exit 0): layout holds; money frame reads «12,400 ج.م» in RTL; queue pills wrap to two
   lines cleanly. Seen: the 3-line clamped bubble on 07 and no-phone leaked half of a 4th line into its padding.
   Changed: clamp moved to an inner span so the padding stays clean.
2. **Iter 2** (`due`, `composer` at 1.3×, exit 0): nothing clips; the footer keeps both buttons, the card scrolls
   under it; the queue wraps to three lines and stays readable. Seen: the shop's phone inside the bubble broke
   across two lines at 1.3× («010» / «1234 5678»). Changed: phones and amounts inside the bubble and row
   subtitles never wrap (`white-space: nowrap` on their `<bdi>`; in Flutter, `AppFormat.isolate` + a
   non-breaking space join).
3. **Iter 3** (all 7 states at 1×, `due`/`composer` at 1.3×, both exit 0): the phone stays whole at 1.3×; the
   07 bubble now ends on a clean «…» at three lines; no clipping, no horizontal overflow. No further change.

## Self-score

| hierarchy | brand | RTL | a11y | density | Flutter cost | perf |
|---|---|---|---|---|---|---|
| 4 | 5 | 5 | 4 | 4 | 3 | 5 |

a11y −1: the queue pills are display-only (28px, not targets) and the plate pills on 07 lean on `ChoiceChips`'
own 48px target. Cost −2: one new route, a hydrated round, `sendText` on the channel and a resume hook on
`AppLifecycleListener`.

## Kit mapping

06: `AppScaffold` + `CustomElevatedButton(compact)` «مديونية قديمة», `SectionCard` hero + `MoneyText(xl, danger)`,
entry = `CalloutPanel(tone: warning, icon: bell, actions: [CustomElevatedButton filled])` (due-empty: the same
panel, neutral, `success` icon, no action), `AppSearchBar`, `DividedList` of `DebtorTile` with `AppListTile.meta`
(age in warning ink / «اتفكّر …» in grey), `CustomBottomNavBar`.
Round (`/reminder-round`): `AppScaffold` + `LinearProgressIndicator` + a `Wrap` of status `CustomBadge`s (queue),
the slim undo line = `CalloutPanel(tone: success)` with a text `CustomElevatedButton` «تراجع», one feature-local
`ReminderCard` (`SectionCard` → name/phone/`MoneyText(lg)`, fact rows, green bubble `Container`), no-phone =
`CalloutPanel(tone: warning)`, `FormFooter(primaryTone: success, primaryIcon: whatsapp, secondaryLabel: «تخطي»)`.
Summary: `SectionCard` + two `MetricTile(style: tinted)` + `DividedList` of `AppListTile`s + `FormFooter`.
07: unchanged app bar (call, green WhatsApp → PDF sheet), hero, then `ReminderCard(compact: true)` (no name row,
3-line clamp, green `CustomElevatedButton(tone: success)` «ابعت التذكير على واتساب»).
New `AppIcons`: `bell` (e059), `clock` (e087). New `AppTone` use: none.
