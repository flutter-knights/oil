# Variant B: sales-tab segment, one-tap send

Skills invoked: frontend-design:frontend-design, impeccable, design:ux-copy, uxkin:no-ui-slop, audit-suite:make-interfaces-feel-better, unslop-anything. Mode: Operate (counter, 5 to 20 second gaps), brand fixed, so boldness is spent in one place: the single green WhatsApp action on every row.

## Plan (frontend-design step 1)

- Colour: page grey050, white cards, blue700 ink; amber for قرّب/متأخر; green700 only on the WhatsApp action (tonal green050 button) and WhatsApp's own header in the chat state. Nothing else new.
- Type: Cairo only. Row title semi 14, plate and oil 12, one quiet meta line 12. Status is a word in a badge, never colour alone; متأخر also gets the 4 px amber rail the sales rows already use.
- Layout: 02 gets one segmented control under the app bar: «الفواتير | معادهم للتغيير 7». The day navigator and the three metric tiles belong to «الفواتير» only. The due list has one row type: [body][send 48][⋮ 48]. Groups under the live rows collapse: «اتفكّروا من قريب», «من غير رقم», «قديم». 08 gets one strip above the preview: the estimate sentence plus 3 | 4 | 6 month chips.
- Principles: one tap from row to WhatsApp; WhatsApp's composer is the confirmation; the app says «فتحنا واتساب» and «اتفكّر», never «اتبعت»; every exit has an undo.

```
02, segment 2                         08
[ المبيعات        مصروف  بيع جديد ]   [ فاتورة 1068        share  void ]
[ الفواتير | معادهم للتغيير (7) ]    [ التغيير الجاي حوالين 11 يونيو   ]
[ search ]                            [ 3 شهور | 4 شهور | 6 شهور ✓    ]
معاده ومتأخر (4)  ظبّط القاعدة         [ A5 preview ............      ]
| name      badge     [wa] [⋮]        [ دي اللي العميل هيستلمه (note) ]
| plate · oil                          [ chat bubble: PDF + caption     ]
| من 6 شهور · الميعاد حوالين 5 ديسمبر  [ ابعت على واتساب ]  [ تمام ]
قرّب (3) ...  اتفكّروا (2) >  من غير رقم (2) >  قديم (38) >
```

## Review against the brief (step 2)

| Check | Verdict | Change made |
|---|---|---|
| Distinct from home card / by-car / morning queue | Yes: lives in 02, no route, no home content, inline send | none |
| Discoverability is B's named risk | A segment alone is easy to ignore | count badge on the segment AND a count badge on the bottom-nav sales icon (the shell, not home) |
| One-tap send of unedited text is B's named risk | WhatsApp's composer shows the text before send | caption under the list header says so, and the rule sheet shows the exact message |
| First-run flood | would open on hundreds | first-run ladder card with real numbers + «ابدأ من النهارده» with undo; 15 rows cap |
| Day navigator label | direction says «النهارده» but the day navigator moves to other days, where the label would lie | first segment reads «الفواتير» |
| Generic risk (identical cards, tinted icon squares) | rows carry no leading icons; only the WhatsApp action is tinted | none |
| Cash sale has no phone or plate (contract 6.1) | B would list nobody | dependency noted: 03 asks plate and phone on a cash sale with engine oil (not redrawn here) |

## Iteration log

- Iter 1. Saw: all nine states render with no overflow; rows carried a ⋮ beside the send, so the body shrank and wrapped at 1.3x; the 08 chat bubble ran under the footer; the first-run, no-phone and rule sheets fit; probe flagged two contrast pairs (green mark on green tint 4.47, grey on blue tint 4.22). Changed: dropped the ⋮ (a tap on the row body opens the exits sheet, long-press the same; saves 54 px of body width); compacted 08's mini invoice and shortened its note so the whole caption shows above the footer; the caption mark now uses on-surface ink; first-run helper text uses on-surface; removed the extra «قرّب» row from no-phone so both no-phone rows show above the sheet; added a tenth state `exits` (the row sheet) because the brief asks where «غيّر خلاص» lives.
- Iter 2. Saw (1.3x text scale): the rule sheet was taller than the frame, so its header was cut and its children shrank; 08's caption scrolls under the footer at 1.3x (it scrolls in the real preview area too); everything else survives; `--full` for list, first-run and sent shows no clipped text; probe: 0 contrast failures, 0 tap targets under 48 px, 0 overflow on all ten states. Changed: `.sheet` is a scrolling sheet (max height frame minus 48, children `flex: none`), matching a `DraggableScrollableSheet` in Flutter.
- Iter 3 not needed: nothing left that a render shows.

## Settled tensions (B's way)

| Tension | Decision |
|---|---|
| First-run flood | Callout ladder with real numbers: 300 customers = 158 without a phone + 123 older than 90 days + 19 due in the last 90 days; 15 shown; «ابدأ من النهارده» skips the 19 (undo); «اشتغل عليهم» keeps them. Nobody gets anything unless the seller taps. |
| No-phone customers | Own group «بدون تليفون» with its own count, never inside the segment badge; row action «زوّد رقمه» opens a sheet (field + contact picker button, `ContactPhoneButton`). |
| Two cars | One row per plate, each with its own date; «عنده عربيتين» marks them. |
| «غيّرته في مكان تاني» | Tap the row (or long-press) opens the exits sheet: «غيّر خلاص» (restarts the clock today), «فكّرني بعدين» (أسبوعين or شهر), «العربية اتباعت» (stop the plate), «تعديل الرقم». Each runs at once with an undo snackbar; no confirm dialog. |
| Where the rule is edited | «ظبّط القاعدة» in the due list header opens a sheet: months per oil class and the two windows, all steppers, each a proposal with «رجّع المقترح»; one sentence says two visits on the same car replace the default. |
| How the app records a reminder | On the WhatsApp tap the app opens WhatsApp and writes `{plate: openedAt}` to a HydratedCubit; the row says «اتفكّر 11 ديسمبر» and stays put for the undo window, then sorts into «اتفكّروا من قريب». The words «اتبعت» never appear. |
| One-tap text the seller did not edit | The text lands in WhatsApp's composer (state reminder-chat), flagged «واتساب، مش التطبيق»; the seller can edit it there and taps send. The list hint says so. |
| Discoverability | Count on the segment, count dot on the bottom-nav sales icon, nothing on home. |
| At the sale (A) | 08: one strip above the preview, sentence plus «3 | 4 | 6 شهور» chips (default preselected and marked «مقترح»); the caption's new sentence names a month, never a day; the choice is for this car and sale. |

## Outcome check against jobs.md

| Outcome | Result |
|---|---|
| Home to a sent reminder in at most 3 taps | sales tab, «معادهم للتغيير», row WhatsApp, WhatsApp send: 4 taps from home, 3 once on the sales tab (a re-visit stays on the segment). Misses the 3-tap-from-home target by one; B's price for not touching home. |
| Row sends in 1 tap, no sheet | yes |
| 4 rows and the count above the fold on 360x640 | yes at 390x844 with search; not measured at 360x640, where the search bar costs one row |
| 08 line above the fold, 0 taps | yes (strip, then the caption in the chat annotation) |
| Row says name, plate, last change in words, status word | yes; plus the estimate month for the seller |
| Never «فاتك», «اتأخرت», km | yes |
| Day one cap 15 and «و N كمان», «قديم» hidden, «ابدأ من النهارده», no bulk send | yes |
| No phone, two cars, already changed, reminded already, snooze | yes (no-phone, list rows, exits, sent) |

## Self-score (brief rubric, 1 to 5)

| Criterion | Score | Note |
|---|---|---|
| Hierarchy and scannability | 4 | one green action per row, one status word, rail only on متأخر; rows are 4 lines at 1x |
| Brand consistency | 5 | kit tones only; WhatsApp header uses success ink |
| RTL correctness | 4 | plates and oil names in bdi; send glyph is not mirrored |
| Accessibility | 4 | probe: 0 contrast fails, 0 targets under 48 px; status never colour alone |
| Density for a busy shopkeeper | 4 | four rows plus count visible; 1.3x shows 2.5 rows |
| Flutter implementation cost | 3 | needs a Badge on the nav, a snackbar action, a sheet-stack and a new read |
| Perf risk | 4 | one `.get()` over history on open and resume, no stream |

## Flutter mapping

| Piece | Widget |
|---|---|
| Segment «الفواتير | معادهم للتغيير 7» | `CustomSegmentedControl<SalesTab>` with a `Badge` label on the second segment; `SalesView` body switches between `_SalesDay` and a new `DueListView` |
| Nav count | `NavigationDestination(icon: Badge(label: Text('7'), child: Icon(...)))` in `CustomBottomNavBar` |
| Due row | `AppListTile(title, badge: CustomBadge, subtitle, meta, trailing: CustomIconButton(style soft, tone success, AppIcons.whatsapp))`, `onTap` opens `showAppBottomSheet` |
| Groups | `SectionHeader(title, badge)` + `DividedList`; collapsed groups `ExpansionTile` |
| Rule sheet | `showAppBottomSheet` over a `ListView` of rows with a stepper (two `CustomIconButton`s) |
| 08 strip | `CalloutPanel(tone: info, title, icon: AppIcons.droplet, child: ChoiceChips)` above `PdfPreview` |
| Caption | one ARB key `whatsappNextOilChange(plate, month)` appended to `InvoiceText.whatsappMessage` |
| Phone sheet | `AppBottomSheet` + `CustomTextInput` + `ContactPhoneButton` |
| First-run | `CalloutPanel(info)` with a `DividedList` ladder and two `CustomElevatedButton`s, hidden once either is tapped (HydratedCubit `startedOn`) |
| Undo | `CustomSnackBar` gains an optional `action` |
| New AppIcons | droplet e0b4, phone-off e138, clock e087, sliders e29a (shared with settings), check e06c |
