# reminder — variant A «على العميل (07 الأول)» — iterations

Skills invoked: `frontend-design:frontend-design` (plan + review below), `design:ux-copy` (message, labels,
snackbar, empty rule), `uxkin:no-ui-slop` (existing system first, every state, check the render). UXKIN MCP
tools not connected; not needed (prior art is in research.md).

## Plan (frontend-design pass 1)

- **Colour:** fixed brand, no new tokens. Blue600 primary for «تسجيل دفعة»; green700/green050 only on the one
  WhatsApp control and the composer (bubble = green050, the WhatsApp outgoing-bubble cue); amber700 only on a
  row's age when that debtor is due; red700 only on money.
- **Type:** Cairo, the app's `TS` steps (bold22 app bar, bold18 sheet title, semi15 row title, regular12 meta).
- **Layout:** 06 stays the real 06 (hero, search, caption, `DividedList`), rows gain an `AppListTile.meta`
  third line: clock + «أقدم فاتورة من N يوم» (amber when due) and bell + «اتفكّر …» (grey) when reminded.
  The caption row gains one text button that flips the order to «الأقدم فاتورة» (the `due` view, no new
  screen) plus a one-line `CalloutPanel` that states the rule and the count.
  07: the app-bar WhatsApp icon moves into the hero as the half-width tonal-green «فكّره» beside «تسجيل دفعة»
  (still ONE WhatsApp control); hero meta gets «آخر تذكير» under «آخر دفعة».
  Flow: «فكّره» → the existing sheet «تبعت إيه على واتساب؟» with a new first row «تذكير بالحساب» (recommended)
  above «الفواتير اللي عليه» / plate rows / «كشف حساب كامل» → composer sheet.
- **Principle:** the one bold thing is the message bubble — the seller sees exactly what goes out in the
  shop's name before WhatsApp opens. Everything else stays the app's quiet ledger.

## Review against the brief (pass 2)

- First idea was a third green «فكّره» icon in the app bar next to WhatsApp → the research forbids it; merged
  into one hero button instead, the app bar keeps only «اتصال».
- First idea for `due` was a filter chip row → that is direction B; A uses a sort flip on the existing caption.
- A «مطلوب الدفع» red stamp on rows → shaming tell; age is amber text, never a badge, never red.
- Snackbar «اتبعت التذكير…» is written on return from WhatsApp; the app can't confirm the send (stated in the
  composer caption: «دوس إرسال من هناك»).

## Data rules

- Due = oldest open invoice ≥ 30 days AND not reminded in the last 7 days (contract §3). **Proposal.**
- «آخر تذكير» / «اتفكّر …» = **proposal**: an app-scoped `HydratedCubit` map `customerId → lastRemindedAt`.
- Attach-PDF ON reuses today's `sendOnWhatsapp` (PDF + caption); OFF needs the new text-only `sendText`.

## Iterations
- **Iter 1** — all 7 states render, exit 0. Saw: 06 rows read well (amber age only on the 5 due rows, grey
  bell for «اتفكّر …»), 07 hero carries «تسجيل دفعة» + «فكّره» as one action row, composer bubble is the focal
  point. At 1.3× the phone in the sheet subtitle split over two lines. → `bdi[dir=ltr]` nowrap; sheet-header
  WhatsApp glyph sized/coloured explicitly.
- **Iter 2** — composer at 1×: bubble, tone switch and green footer read in the right order; the phone stays on
  one line. Saw: the PDF name reordered to «pdf.10-12-2026 …», and «ابعت الكشف معاها» drew grey because
  `.switchrow span` also caught the text column. → the date and extension in one LTR `bdi`; the selector narrowed to
  `.tx > span`.
- **Iter 3 (final)** — all 7 states at 1× plus list and composer at 1.3×, exit 0 on both runs. The PDF name reads
  «الفواتير المفتوحة 10-12-2026.pdf» and the switch title is dark. No further changes.

## Not drawn (fixed state list)

- Step between 07 and the composer: the existing `showStatementSendSheet` «تبعت إيه على واتساب؟», with a new
  first row «تذكير بالحساب» (subtitle «رسالة قصيرة بالمبلغ», a «مقترح» success badge) above «الفواتير اللي عليه»,
  the plate rows and «كشف حساب كامل». With nothing owed, «فكّره» reads «واتساب» and sends the full statement, as now.
