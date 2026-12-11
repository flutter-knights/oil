# Variant C "By car" - iteration log

Skills invoked: frontend-design:frontend-design, impeccable, design:ux-copy, uxkin:no-ui-slop, audit-suite:make-interfaces-feel-better, unslop-anything.
Host screens drawn from main's code (`home_view.dart`, `invoice_view.dart`, `form_footer.dart`), not the stale before images: home has the two quick actions, two metric tiles, top debtors, the three-row list and low stock; 08 has the share and void icons, the PDF preview and the «واتساب» / «تمام» footer.

## Plan (frontend-design, before coding)

Mode: Operate. Brand fixed, so the plan spends its freedom on one memorable element and on structure.

- Colour: only `--c-*`. Blue fill for a car still on track, `--c-warning-ink` fill for قرّب / معاده / متأخر, `--c-success-*` only on the WhatsApp action, grey track.
- Type: Cairo. Plate is the title of every row (bold 1rem), owner and oil one step down, gauge words 0.75rem.
- Layout: the car is the unit. Home gets one small pill. The pill opens a cars list in three phases (معادها / لسه بدري / قديم). A row = plate, owner and oil, a thin gauge with its words, and a 48px send button. Row body opens the car page. 08 gets a car card (estimate plus interval stepper) above the preview, and the caption carries the month.
- Memorable thing: the gauge. A 6px track that runs to 1.5x the interval, a tick at the due point, the fill crosses the tick when the car is late. The words say the same thing: «فات 5.5 من 6 شهور». Nothing else on the screen is decorated.
- Principles: one gauge grammar on list, car page and 08; every status is a word first, colour second; the app records only «فتحنا واتساب».

```
home   [hero][بيع جديد|تسجيل دفعة][tiles][ (droplet) عربيات معادها (5) > ]  <- the only new thing
list   [bar: تغيير الزيت | sliders][5 تقدر تفكّرهم · 1 بدون تليفون][seg معادها|لسه بدري|قديم]
       row: PLATE ..................... [badge]      [wa]
            owner . oil
            [=====|==  ] فات 3.5 من 2.5 شهر
car    [bar PLATE/owner][gauge card + stepper][owner+call][history x3][exits x3][footer: افتح واتساب]
```

## Review against the brief (what read like a default, and the change)

| Plan part | Smelled like | Changed to |
|---|---|---|
| Cars list as rows of "name + status chip + chevron" | a CRM contact list, exactly the risk named in the direction | Default view is only the cars that are due; the rest sits one segment away. No avatars, no search, no tags, no notes field. The rule line at the foot says the list is built from invoices, nothing to maintain. |
| Gauge as a plain progress bar | decoration | The tick at the due point makes it carry information (late = the fill passes the tick). Words repeat it. |
| Pill on home as a banner card | a promo card in a work screen | One 48px pill that hugs its text, warning tone, count inside. No icon tile, no gradient. |
| Statuses as 4 coloured chips | colour carries meaning | Badge text is the status, the gauge words give the number, the tick gives the position. Colour is a third signal. |
| Interval stepper on 08 and on the car page | feature creep | Same widget in the same words on both; stored per plate in a HydratedCubit map (declared in contract deviations). |

Decisions on the shared tensions (my way):
- First-run flood: the day it ships, the app only treats the last 3 months as actionable (owner picks 3 / 6 / 12 with the live count under each), older cars fold under one «قديم» line, and «ابدأ من النهارده» skips all of it with undo. Cap 15 rows plus a counter.
- No phone: row keeps its place, send button is replaced by «زوّد رقمه» which opens a sheet (field plus the contact picker). Counted apart in the header.
- Two cars: a plate is the row key, so one owner is two rows and the car page links his other car.
- «I already changed it»: car page, «غيّرها في مكان تاني». The clock restarts from today as an estimate, undo in the snackbar; the next real sale replaces it.
- Where the rule is edited: one screen behind the list's sliders button; the per-car stepper overrides it for one plate. Proposals show «مقترح», edited rows show «معدّل» and a reset.
- How the app records a reminder: only «اتفكّر» + the date (the app knows WhatsApp opened, nothing more), with «تراجع». The row drops to the bottom group for 14 days.

## Iteration 1

Saw (full sheet, 10 states, no render problems printed):
- 08 and the car page: the paper preview and cards were squeezed because the scroll column shrank its children.
- List: the no-phone row's longer oil name wrapped under the wider «زوّد رقمه» button, and the row grew.
- Rule: «المقترح 4» wrapped to an orphan «4» beside the 168px stepper.
Changed: `.pg > * { flex: none }`; oil line on a row is one line with an ellipsis; the no-phone row uses «Shell HX7 10W-40»; the «المقترح» note is its own line; stepper value narrowed to 58px.

## Iteration 2

Saw (1.3x sheet of entry and list, then full-length 08 and car page):
- At 1.3x the layout holds, but the oil name (an LTR run) was clipped from its start by the ellipsis inside an RTL line.
- The stepper read + value - in RTL; the app's `QuantityStepper` forces LTR (- value +). Its label «مدة التغيير للعربية دي» wrapped with an orphan «دي».
- Phone number sat on the wrong edge (`dir=ltr` on the span).
- 08's paper preview was cut mid-row.
Changed: the oil line wraps instead of ellipsising; steppers are `direction: ltr` with - first; label is «المدة للعربية دي»; phone isolated with `bdi` only; paper preview shows the lines and the total; the estimate row on the car page reads «المعاد · حوالين … · تقدير مش تاريخ أكيد».

## Iteration 3

Saw (sheet of all 10 states, probe `rtl,core` on every state, then `sent` alone):
- `sent`: the snackbar covered the new «اتفكّروا» group, and the sent row's gauge had turned blue (a sent car is still قرّب).
- First-run counts read «11 معاد زيتها» with no noun; the summary line used a middle-dot between two facts.
- Probe: no tap-target or contrast findings; the plural and bidi hits are false positives (counts followed by a noun inside `bdi`).
Changed: `sent` shows the list scrolled (three rows, then the group, clear of the snackbar); sent row keeps the warning gauge and only its badge changes; first-run lines read «11 عربية معاد زيتها قرّب أو عدّى / منهم 9 تقدر تفكّرهم و2 بدون تليفون»; the summary uses a gap, not a dot. Hex appears only in `:root` and the template's own toolbar. 1.3x run on entry, list, sent, car and rule printed no problems.

Image reads used: 11 of 14.

## Self-score (brief rubric, 1 to 5)

| Criterion | Score | Why |
|---|---|---|
| Hierarchy and scannability | 4 | Plate is the row title, status is a word, the gauge adds position; the list carries 5 rows above the fold. Rows are 3 text lines plus a gauge, which is the densest of any direction. |
| Brand consistency | 5 | Only `--c-*`, kit shapes, Lucide plus the one Font Awesome glyph, no new colour. |
| RTL correctness | 4 | Chevrons mirrored, steppers LTR like `QuantityStepper`, plates and oils in `bdi`; the gauge fills from the start edge. |
| Accessibility | 4 | 48px targets everywhere checked, 700 inks on tints, status never by colour alone. The 12px gauge words are the smallest text. |
| Density fit for a busy shopkeeper | 3 | Home to a sent reminder is 2 taps (pill, row's send) then WhatsApp's own send, but the screen asks for reading: three lines per car. |
| Flutter implementation cost (5 = cheapest) | 2 | The heaviest direction: new `features/reminders` with a list cubit, a car cubit, a rule cubit, three HydratedCubit maps, the gauge, a car page, plus an `Invoice` field and a native `sendText`. |
| Perf risk (5 = safest) | 4 | One `.get()` over invoices at load and resume; the list is at most 15 rows. |

Risk named in the direction (a CRM nobody asked for): countered by showing only due cars by default, no search, no notes, no editable owner; the car page exists because a plate is the only honest key, and it earns its place by holding the stepper, the history and the three exits.

## Flutter mapping

| Design piece | Widget |
|---|---|
| Home pill | `ActionChip`/`InkWell` in a `DecoratedBox` (pill radius), a `CustomBadge`-style count, shown only when the count is above 0; pushes `/oil-reminders` |
| Cars list screen | `AppScaffold` (title, subtitle, actions: `CustomIconButton` sliders to `/oil-rule`), `CustomSegmentedControl` (three segments with a count line), `DividedList` of `CarTile` |
| `CarTile` (new, feature-local) | an `AppListTile`-shaped row: plate `Text`, `CustomBadge`, owner and oil `Text`, gauge, trailing `CustomIconButton(soft, success, AppIcons.whatsapp)`; the body `InkWell` opens the car page |
| Gauge | a small `CustomPainter` or a `Stack` of two `FractionallySizedBox`es plus a 2px tick (`LinearProgressIndicator` cannot draw the tick); width = `min(elapsed / (1.5 * interval), 1)` |
| Car page | `AppScaffold`, `SectionCard`s, `QuantityStepper` for the interval (step 0.5 month), `AppListTile`s for history and the three exits, `FormFooter(primaryTone: success, primaryIcon: whatsapp)` |
| 08 car card | a `CalloutPanel` (info tone, `child:` the gauge and the stepper) above the `PdfPreview`, in the same `Column` as the voided callout |
| Chat bubble on 08 | not drawn in the app; it is the `InvoiceText.whatsappMessage` caption with one suffix key |
| No-phone sheet | `showAppBottomSheet` + `CustomTextInput` + `ContactPhoneButton` + `CustomElevatedButton(tone: success)` |
| First-run panel | a `SectionCard` at the top of the list, `CustomSegmentedControl` for 3 / 6 / 12 months |
| Empty | `CustomEmptyView(icon: droplet, action:)` |
| Rule screen | `AppScaffold` + `DividedList`s of `AppListTile(trailing: QuantityStepper)`, `CustomBadge` for «مقترح» / «معدّل», a neutral `CalloutPanel` |
| Snackbar with undo | `CustomSnackBar` with an action |
| Icons new to `AppIcons` | `droplet e0b4`, `car e1d5`, `phone-call e134`, `rotate-ccw/refresh-cw e145`, `clock e087`, `x e1b2`, `send e152`, `contact e09c` (already there) |
