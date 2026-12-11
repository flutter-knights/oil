# Variant D «Ageing first»: iterations

Skills invoked: `frontend-design:frontend-design` (plan, then review against the brief, below),
`design:ux-copy` (message, labels, rule, snackbar), `uxkin:no-ui-slop` (work from the kit, every state,
check the render). UXKIN reference tools are not connected; not needed, the prior art is in research.md.

## Plan (frontend-design pass 1)

- **Colour:** the fixed palette only. Blue600 fills (selected segment, «تسجيل دفعة»), red700 for every
  amount owed, amber700 (warning, the آجل tone) for debt age at 30+ days, green700/green050 for every
  WhatsApp control and the bubble, grey500 for meta. No new `--p-*`.
- **Type:** Cairo only. Name semi 15, amount bold 15/22/30 with «ج.م» at half size, meta regular 12, group
  header bold 14.
- **Layout:** 06 keeps hero, «مديونية قديمة», search. New: `CustomSegmentedControl` «حسب المبلغ | حسب القِدم»
  under the hero (amount stays the default), and a caption row «مرتبين من الأعلى مديونية» + warning badge
  «5 محتاجين تذكير». Each row: name + amount, phone + invoice count, age (+ last reminder when there is one),
  and a trailing 48px WhatsApp icon button: soft green when due, plain grey when not (still tappable).
  Under «حسب القِدم»: one `DividedList` per bucket with a header (bucket, count, total).
- **Due rule** (proposal, derived only from data): oldest open invoice ≥ 30 days AND no reminder in 7 days.
  Bucketed by the customer's oldest open invoice, so a customer sits in exactly one group.
- **07:** the hero gains an age strip («أقدم فاتورة من 47 يوم» + date, «لسه ما اتفكّرش») and the button row
  becomes two halves, «تسجيل دفعة» | «فكّره» (the same pair home already uses for its quick actions). The
  app-bar WhatsApp stays the PDF sheet; the reminder sheet can attach the كشف, so the roles merge in one flow.
- **Composer:** `AppBottomSheet` over 06: tone segment «خفيف | بالتاريخ» (بالتاريخ by default for a due
  customer), the message in a green050 bubble, a switch «ابعت كشف الحساب معاه», an honest hint (WhatsApp opens,
  you press send), footer «افتح واتساب» (success) + «إلغاء».
- **Home:** merge with «أكتر ناس عليهم فلوس» instead of adding a card: one card «فلوس محتاجة تتلم», header
  trailing a compact segment «الأقدم | الأكبر». «الأكبر» is today's top-three card, unchanged. «الأقدم» lists the
  three oldest due with a remind button. Same height as today's card (+ ~12px), so home gets no taller.
  Default segment: «الأقدم» when anyone is due, «الأكبر» when nobody is, so a quiet day looks like today.

## Review against the brief (frontend-design pass 2)

- Generic-default check: a "reminders" feature tends to grow a bell icon, red "overdue" stamps and a
  dashboard tile with a big number. Dropped all three: no bell, no red on age (amber, the آجل tone), no new
  metric tile on home; the merge keeps home's height.
- Middle-dot chains: kept only where the app already composes real meta (`debtorSubtitle`); age and reminder
  sit on their own line with an icon instead of a third dot.
- One bold thing: the green remind button that only lights up on due rows. Everything else stays the
  existing ledger.
- Risks from the task: amount order stays default and one tap away (segment); home replaces nothing
  («الأكبر» is the old card, one tap) and does not grow.

## Iterations
- **Iter 1** (all 7 states, exit 0): layout held, the RTL phone line was checked on a crop. Seen: «ج.م» touched
  the number (2px gap); the merged home card's rows were 64px, so the card was ~25% taller than today's
  «أكتر ناس عليهم فلوس». Also seen and kept: the snackbar covers the nav, which is where `CustomSnackBar`
  draws it (root overlay, bottom 16).
- **Iter 2** (all 7 at 1×, due + composer at 1.3×, both exit 0): money gap 4px; home-card rows padding-block
  4px, so header 48 + 3 rows of 56 ≈ today's card. At 1.3× the age line wraps under the phone line, the sheet
  scrolls its body and keeps the footer, and the group header keeps count + total on one line. No third pass
  needed.

## Known trade-offs (for the decision)

- 07 now shows two green WhatsApp controls: the app bar's (PDF sheet, unchanged) and the hero's «فكّره». They
  do different things, and the reminder sheet can attach the كشف. Removing one would drop an existing element.
- The status bar above home's blue hero is grey in the mockup only (template chrome); the app paints it blue.
- An opening debt (حسن علي) has no «فاتورة» in its age line: «من 120 يوم». The date message should read
  «حسابك القديم من 12 أغسطس» for it (a second ARB string).
- The reminder is logged when the app hands off to WhatsApp, because it cannot know whether the seller pressed
  «إرسال». A wrong log costs one 7-day skip at most. An «تراجع» on the snackbar would need a kit change, so it
  is left out.
