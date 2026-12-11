# reminder — variant B «Triage on 06» — iterations

Skills invoked: `frontend-design:frontend-design`, `design:ux-copy`, `uxkin:no-ui-slop` (no UXKIN MCP connected; worked from the kit).

## Plan (frontend-design pass 1)

- **Colour:** fixed brand only. Page grey050, cards white, amount red700 (unchanged), reminder/WhatsApp green700 on green050 (the app's WhatsApp tone), debt age 30+ days amber700 (warning = آجل's tone, so "old آجل" reads as آجل), primary blue600 for the selected chip and «تسجيل دفعة».
- **Type:** Cairo only, the `TS` scale: bold22 title, bold15 row name, semi12 meta, regular12 captions; money frame xl hero, md row.
- **Layout (06):**
  ```
  [المديونيات ............ + مديونية قديمة]
  [hero: إجمالي الديون 35,920 | عدد العملاء 8]
  [search]
  [chips: الكل 8 · محتاجين تذكير 5 · اتفكّروا 1]   ← ChoiceChips, wrap
  [caption: order line (الكل) / rule line (محتاجين تذكير)]
  [row: name+badge / phone · N فواتير / ⏱ age · ✓ reminded   | amount
                                                              | [فكّر] ]  ← only due rows
  ```
- **07:** the hero card gains one reminder strip between the amount and «تسجيل دفعة»: status on the start, the same «فكّر» button on the end. App-bar WhatsApp (the PDF) stays; the composer links across to it, so the two WhatsApp roles meet in one place.
- **Principles:** the boldness is in one place, the due chip + its count; everything else is today's 06. Rows never jump under the thumb: a reminded row stays in «محتاجين تذكير» marked done until the filter is re-entered. One extra tap max: «فكّر» → preview sheet → «افتح واتساب».

## Review against the brief (pass 2)

- Generic default would be a red "متأخر" banner + bell icon + a «فكّر الكل» CTA. Cut: red stays for the amount only, no banner (the chip count is the signal), no bulk send (rule 3).
- The rule line first read «مستحق التذكير…» (stiff). Changed to plain Egyptian: «بيظهر هنا اللي أقدم فاتورة عليه عدّت 30 يوم، ومحدش فكّره آخر 7 أيام».
- Trailing button + amount side by side squeezed names at 1.3×. Changed to a stacked trailing column (amount over button) so «الكل» rows keep their amount where it is today and only due rows grow.
- Chevron dropped on all rows (the trailing column replaces it); the whole row still opens 07.

## Copy (design:ux-copy)

| element | copy |
|---|---|
| chips | «الكل» · «محتاجين تذكير» · «اتفكّروا» (count pill each) |
| rule line | «بيظهر هنا اللي أقدم فاتورة عليه عدّت 30 يوم، ومحدش فكّره آخر 7 أيام» |
| row age | «أقدم فاتورة من 47 يوم» / «مديونية قديمة من 120 يوم» |
| row reminded | «اتفكّر امبارح» / «اتفكّر من 9 أيام» / «اتفكّر النهارده» |
| button | «فكّر» (row), «فكّره» (07) |
| sheet | title «تذكير بالفلوس», note «بتتفتح في واتساب وانت اللي بتدوس إرسال، وتقدر تعدّل فيها هناك», primary «افتح واتساب», link «ابعت كشف الحساب PDF بدالها» |
| no phone | «مفيش تليفون متسجل لمحل البركة. واتساب هيفتح جهات الاتصال، اختار المحل منها.» |
| snackbar | «اتسجل تذكير ورشة الحاج مجدي» + «تراجع» |
| empty | «مفيش حد محتاج تذكير دلوقتي» + the rule + the next one due |

## Iterations
- **Iter 1** (all 7 states + due/composer @1.3×, exit 0): rows were ~96px (Cairo's tall default line-height) → set 1.45 on name/sub/status, rows now ~64px plain / ~76px due. The due rule read as one grey run → bolded «30 يوم» and «7 أيام» so the two conditions scan. At 1.3× the sheet subtitle «ورشة الحاج مجدي ·» orphaned its middle dot when the phone wrapped → name and phone are now two wrapping spans with a gap, no dot. Chips wrap to two lines at 1.3× as `ChoiceChips` does; kept.
- **Iter 2** (all 7 states exit 0; due/composer @1.3× exit 0): the sheet subtitle now wraps cleanly at 1.3×, the bubble and both footer actions stay on screen. The `sent` snackbar floats over the 4th row's «فكّر» for its 4 s, as Flutter's floating snackbar would; accepted, since the reminded row stays in place (marked «اتفكّر النهارده» / «اتبعت») and nothing shifts under the thumb. No further change; stopped at 2 of 3 iterations.
