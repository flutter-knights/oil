# Payment reminder: research, jobs, references

## Jobs (the shop owner, at the counter, one phone)

1. **Get paid without an awkward face-to-face ask.** A polite WhatsApp nudge with the exact amount is easier
   than a phone call. Workshops (ورش) buying on آجل are the main debtors.
2. **Know who to chase today.** 06 sorts by size of debt, but the urgent ones are the *old* debts and the
   people who stopped paying. Size alone hides a 40-day-old 600 ج.م debt under a fresh 5,000 ج.م one.
3. **Not nag.** Seeing "reminded 3 days ago" stops a second message the same week. Two helpers on one
   phone must not both send one.
4. **Do several in one sitting.** At month end, remind 6–10 people in a row without hunting each one down.
5. **Back it up when asked.** When a customer replies «كام بالظبط؟», send the كشف حساب PDF that 07
   already makes.

## Prior art

- **Khatabook** (India, a shop ledger): a «Remind» button on the customer's ledger sends WhatsApp, SMS or
  a link from the merchant's own phone. Server-side auto-reminders go out daily, weekly, monthly or on a
  due date. Users cite reminders plus payment links as the reason they get paid.
- **OkCredit**: a manual reminder from the customer's account, plus auto-reminders once a due date is set
  on the customer. A «month-end» one-tap reminder goes to everyone. One merchant: «once they see the
  message, they usually turn up within 3–5 days».
- **Vyapar / TallyPrime**: receivable *ageing* (0–30, 31–60, 60+ days) decides who gets reminded first.
- What we can't copy: server-side auto-sending and payment links. oil has no server and no WhatsApp
  Business API. We can copy the per-customer remind button, the ageing triage, the month-end round, and
  the "last reminded" memory.

## Do / don't

- **Do** put the reminder where the seller already looks at a debtor: the 06 row and 07's header.
- **Do** show the message before WhatsApp opens. It goes out in the shop's name, so the seller should see
  the tone and the amount.
- **Do** age the debt («أقدم فاتورة من 42 يوم»). It is the signal that's missing today.
- **Do** remember the last reminder per customer, and show it everywhere that customer appears.
- **Don't** shame («متأخر», red "overdue" stamps in the message). Keep red for the amount, as the app does.
- **Don't** promise automation the app can't do («هيتبعت لوحده»).
- **Don't** add a third WhatsApp button next to the existing one on 07 without merging their roles.
- **Don't** bury the reminder in a menu: reminding is the main job of 06 once a week.

## Message drafts (Egyptian register, always Arabic)

- **Light** (first time): «أهلًا يا {name}، إزيك؟ بنفكّرك بس إن حسابك عندنا في {shop} {amount} ج.م. لما
  تعدّي علينا تبقى تسدّد. شكرًا ليك.»
- **With the date** (later): «أهلًا يا {name}، حسابك عندنا في {shop} {amount} ج.م، وأقدم فاتورة من {date}.
  يا ريت تعدّي تسدّد الأسبوع ده. شكرًا.»
- Optional ending when the shop has a phone: «ولو عندك سؤال كلّمنا على {phone}.»

## Directions (structurally different)

- **A — On the customer (07 first).** One «فكّره» action on 07 opens a composer sheet: a message preview, a
  tone switch (خفيف / بالتاريخ) and an "attach the كشف" option, then WhatsApp. 06 rows only show
  «اتفكّر من 3 أيام». *Risk to counter:* it gives no help deciding *who* to remind.
- **B — Triage on 06.** 06 gets filter chips «الكل / محتاجين تذكير (5) / اتفكّروا». A debtor is due when the
  oldest open invoice is 30+ days old and he wasn't reminded in 7 days. Each due row carries a trailing
  green «فكّر» button that sends the default text. *Risk:* the rule must be explainable at a glance; a
  one-tap send without a preview.
- **C — The reminder round (batch).** «فكّر المتأخرين (5)» on 06 opens a full-screen round, one debtor per
  card: the message preview, «ابعت وكمّل» (opens WhatsApp; on return, the next card), «تخطي», «2 من 5»,
  and an end summary. *Risk:* coming back from WhatsApp, interruptions, more build.
- **D — Ageing first.** 06's list regroups by debt age («أكتر من شهرين / من شهر لشهرين / أقل من شهر»),
  each group with its total. The reminder sits inside each row's swipe or menu, plus a home card
  «فلوس محتاجة تتلم» with the oldest three. *Risk:* it changes 06's known order (by amount) and makes
  home denser.
