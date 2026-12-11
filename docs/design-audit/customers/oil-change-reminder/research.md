# Oil-change reminder: research

Scope: engine-oil service reminder for one Egyptian shop that changes the oil itself. Written 2026-12-11 from web searches and fetches; every URL below was returned by a search or fetched. Where a source was only a search snippet or a vendor blog, it says so. **Every figure in section 6 is a proposal for the owner to confirm.** Contract with the app's data limits: `contract.md` (same folder).

## 1. Intervals, severe service, mileage

| Source | Normal | Severe / hot-dusty | Quality |
|---|---|---|---|
| [Ford owner manual, special operating conditions](https://www.fordservicecontent.com/Ford_Content/vdirsnet/OwnerManual/Home/Content?variantid=2999&languageCode=en&countryCode=USA&Uid=G1627843&ProcUid=G1627846&userMarket=usa&div=f&vFilteringEnabled=False&buildtype=web) | by indicator | dusty/sandy, off-road, long idling, heavy commercial use: 8,000 km or 6 months. Middle East / North Africa climates: 8,000 km with API SM/SN oil, 4,800 km without | manufacturer |
| [Kia Al Jabr (Gulf distributor, two V6 petrol engines only)](https://www.kia.com/aljabr/ar/discover-kia/ask/how-often-should-i-change-the-oil-in-a-car.html) | 10,000 km or 12 months | 5,000 km or 6 months | manufacturer, narrow |
| [Mobil FAQ](https://www.mobil.com/en/lubricants/for-personal-vehicles/auto-care/all-about-oil/motor-oil-faqs), [calendar](https://www.mobil.com/en/lubricants/for-personal-vehicles/auto-care/vehicle-maintenance/car-care-calendar) | example 6 months or 6,000 mi; says follow the manual's severe schedule; trips under 10 mi count as severe | no figure of its own | oil maker |
| [MySyara UAE guide](https://shop.mysyara.com/guides/engine-oil-change-interval-uae) | mineral 5,000 km, blend 7,500, full synthetic 10,000 | the same figures are for the hot climate | retailer |
| [Egypt retailer guide](https://www.getradingeg.com/engine-oil-master-guide-in-egypt) | synthetic 10-15,000 km "ideal" | Egypt counts as severe: change synthetic every 7-8,000 km | retailer, treat with caution |
| Generic web (search digest of vendor blogs) | mineral 5-7,000 km / 6 mo; semi 7-10,000 / 9 mo; synthetic 10-15,000 / 12 mo | severe is 40-50% shorter | blogs, rule of thumb |

Findings:
- No manufacturer publishes "mineral vs semi vs synthetic" months. Months by type is a rule of thumb. Manufacturers publish km and months per engine, "whichever first", with a severe schedule of roughly half.
- Egypt qualifies as severe on three counts in the sources: heat, dust, stop-and-go. Ford's own Middle East line is 8,000 km; Kia's severe is 5,000 km / 6 months. The time cap exists because oil ages even unused.
- **Monthly mileage in Cairo: no Egyptian survey found.** Anchors only: a Cairo EV article assumes 60 km a day, about 1,800 km a month ([Sayarat El Yom](https://sayaratelyoum.com/tklfh-tshghyl-alsyarh-alkhrbaeyh-fy-msr/)); Gulf forum posters say 2,000-3,000 km normal ([haraj forum](https://montada.haraj.com.sa/28158/%D8%A7%D9%84%D9%85%D8%B9%D8%AF%D9%84-%D8%A7%D9%84%D8%B7%D8%A8%D9%8A%D8%B9%D9%8A-%D9%84-%D9%85%D9%85%D8%B4%D9%89-%D8%A7%D9%84%D8%B3%D9%8A%D8%A7%D8%B1%D9%87-%D9%81%D9%8A-%D8%A7%D9%84%D8%B4%D9%87%D8%B1-/)); a UK study via a Q&A site gives about 830. Treat 800-3,000 as the honest range, 1,000-1,500 as the central guess. A taxi or microbus is far above it.
- Cairo traffic explains short-trip wear: [TomTom 2025](https://www.tomtom.com/traffic-index/city/cairo/) puts a 10 km trip at 22 min and rush-hour speed at 23 km/h.
- Egyptian sticker habit (windshield or door-frame sticker with next km and often a date): **not verified**. An Arabic search found only general advice (owner's manual first, "whichever comes first", [Syarah](https://syarah.com/carsguide/when-change-new-car-oil/) style guides). I could not cite a source. Ask the owner what his own sticker says; if it already carries a date, the message should echo that date, not invent a second one.
- Consequence for the app: with no km, months is a proxy for km and is wrong for heavy drivers. The customer's own gap between visits is the best correction.

## 2. How shops and software remind

| Who | What the source says | Quality |
|---|---|---|
| Jiffy Lube, Valvoline | Email / text / app reminder keyed to the last visit; windshield sticker with mileage and date frame. No lead-time number published | third-party blogs ([1](https://lubricarjiffylube.blogspot.com/2024/09/when-should-i-get-oil-change.html?m=1), [2](https://www.ridecheckpro.com/service-chains-reporting-carfax/)) |
| [Tekmetric](https://www.tekmetric.com/feature/automated-reminders) | Text, email or both; timing "fully configurable"; post-visit check-ins ("How's it running?"), declined-work and maintenance reminders. No snooze or mark-done described | vendor page |
| Shopmonkey | Automated appointment reminders and two-way SMS on the cheapest plan | pricing page via search |
| Garage Hive, Drivvo, Fuelio | Nothing usable found | gap |
| [Carfax Car Care](https://support.carfax.ca/en/support/solutions/17000083125) | Dashboard of what is due; interval editable. A review reports a partner shop's change not syncing, so the app still said "start tracking" | help page + review |
| [UK DVSA MOT reminder](https://www.gov.uk/get-stop-view-mot-reminder) | Text or email one month before; stop by reply, link or web | government |
| [Ainora garage templates](https://ainora.lt/blog/car-service-reminder-message-templates) | Service due: text 2-3 weeks before; **two messages then stop** per reason; one 160-char segment; order: shop, car, what and why, a one-word reply, a way to stop; no prices or urgency; "working defaults, not research" | vendor blog |
| [30/60/90-day texts](https://trustedlocalauto.com/blog/auto-repair-shop-crm-30-60-90-day-text-reminders) | Three texts after the last visit: a check-in, an interval nudge, a direct reminder | vendor blog |
| [OkCredit](https://okcredit.in/payment-reminder-app), Khatabook | The shopkeeper opens one customer and taps send; the message goes from the shopkeeper's own WhatsApp. Closest model to ours | vendor pages |
| [WATI](https://www.wati.io/en/blog/reminder-whatsapp-message/) | Reasonable hours, spaced out to avoid fatigue | vendor blog |

- **Return-rate evidence is weak.** Figures like "15-25% better return", "up to 30% of lapsed customers" and "45-65% capture" are unsourced vendor claims. Do not design to them or quote them to the owner; measure instead (see 7, T10).
- **Snooze and "done elsewhere" controls: no source describes them.** The four variants must invent them; label that as design judgement, not evidence.
- Pattern across sources: remind before the due date (2-4 weeks, or one month), one follow-up, then stop; keep it short; say who is writing, which car, what and why.

## 3. WhatsApp

- **Documented text route:** [click to chat](https://faq.whatsapp.com/en/general/26000030): `https://wa.me/<number>?text=<urlencoded>`, number in international format with no zeros, brackets or dashes; `wa.me/?text=` opens the chat picker. The text only fills the box; the sender still presses send. `whatsappNumber` already yields `201…` digits.
- **Design finding:** a text-only send can ride `wa.me` through `launchExternalUri` (url_launcher is already a dependency) with no new native code. The existing `ACTION_SEND` + `jid` route is an extra WhatsApp does not document in anything I found; the contract's native `sendText` is the second choice, `wa.me` the safer first.
- **Policy:** Meta's opt-in rules ([getting opt-in](https://developers.facebook.com/documentation/business-messaging/whatsapp/getting-opt-in)) govern the Business **Platform** (API, templates). A seller tapping send from his own phone is not that channel. The rule that does apply is the [terms and messaging guidelines](https://www.whatsapp.com/legal/messaging-guidelines): bulk and automated messaging are prohibited, accounts reported repeatedly are banned, and [WhatsApp warns](https://faq.whatsapp.com/361005896189245/) that frequent broadcasts invite reports. Our case (existing customer, one message at a time, a human tap) is inside it. Opt-in via the invoice itself: the customer received the invoice on WhatsApp, which is a thread he already opened. Still, each text should let him say "stop".
- Meta's 140-character prefill limit applies to managed `wa.me/message/<code>` links only, not to `?text=`; keep messages short anyway (section 5).
- Egyptian wording norms: the app's own captions already set the voice, «أهلًا يا {name}، دي فاتورتك رقم {number} من {shop}». Keep it: Egyptian colloquial (دلوقتي، الجاي، تنوّرنا), name with «يا», no formal «نود إفادتكم», no emoji, no exclamation marks, no price, no "late".
- Bidi: wrap the name, shop and plate in `AppFormat.isolate` as the invoice caption does; a plate mixes letters and Latin digits and scrambles otherwise.

## 4. Material 3 and RTL for a "due soon" list

The m3.material.io pages returned no body text to the fetch tool, so the list guidance below is design judgement, not quoted guideline.
- Material's [bidirectionality page](https://m2.material.io/go/design-bidirectionality) lists numbers and phone numbers as not mirrored; [Wikimedia Codex](https://doc.wikimedia.org/codex/latest/style-guide/bidirectionality.html) says keep phone numbers and digits left-to-right in RTL. Dates need care when mixed with Arabic words; use the app's `AppFormat` (Latin digits) and isolate.
- Due list: two-line rows (plate and name; last change and due), one trailing status word, status never by colour alone, 48 dp targets, filter chips for «متأخر · قرّب» instead of tabs, sorted most-due first, a count on the entry point, an empty state that says what to do.
- Safe one-tap: the send button opens WhatsApp with the text filled in; WhatsApp's own send is the confirmation, so it cannot send by accident. Avoid swipe-to-send. Any "done / not him / stop" needs an undo snackbar, not a confirm dialog.
- Do not say «اتبعت». Say «فتحنا واتساب» or show "last opened" from the local log.

## 5. Message drafts (Egyptian Arabic; examples use «أحمد», plate «أ ب ج 1234», last change 15 يونيو)

Counts are Unicode characters including tashkeel / excluding it, measured with a script.

**A. Line appended to the invoice caption** (78 / 76; the caption's own first sentence is 77, so the whole message is about 160)
> زيت عربية أ ب ج 1234 اتغيّر يوم 15 يونيو، وتغييره الجاي تقريبًا حوالين ديسمبر.

**B. First reminder** (148 / 143)
> أهلًا يا أحمد، معاك محل الجنزوري للزيوت. آخر مرة غيّرنا زيت عربية أ ب ج 1234 كانت يوم 15 يونيو، ومعاد التغيير الجاي قرّب تقريبًا. تنوّرنا في أي وقت.

**C. Second reminder, one only** (148 / 144)
> أهلًا يا أحمد، تذكير بسيط من محل الجنزوري للزيوت: آخر تغيير زيت لعربية أ ب ج 1234 كان يوم 15 يونيو. لو غيّرته في مكان تاني، قولّنا ومش هنفكّرك تاني.

Each carries plate and last date; none carries price, "late" or a deadline. C is the only one with an exit line. All three are drafts for the owner's ear; he should say them aloud once.

## 6. Proposed defaults (all PROPOSALS for the owner to confirm)

Basis: severe-service km (about 5,000-8,000) divided by about 1,200 km a month (Cairo guess) and capped by the manufacturers' 6-month severe time limit.

| Item | Proposal | Why |
|---|---|---|
| Visit counts as a change | a live sale with 3 L or more of non-used oil | a 1 L top-up must not start a clock; the shop sells top-ups |
| Full synthetic (0W, 5W; 5W-30, 5W-40) | **6 months** (about 6,000-7,000 km) | Kia severe 6 mo; retailer 7-8,000 km |
| Semi-synthetic (10W-30, 10W-40) | **4 months** (about 5,000 km) | blends 5-7,500 km |
| Mineral (15W-40, 20W-50) | **3 months** (about 4,000 km) | Ford 4,800 km floor; hot-climate retailer figure 5,000 km |
| Unknown grade or text | **4 months** | the middle |
| His own gap | median of his gaps on that plate, clamped to 2-8 months, from two visits | beats any default for taxis and for the lightly used |
| «قرّب» starts | 14 days before | UK DVSA one month and shop blogs 2-3 weeks; counter shop, so shorter |
| «معاده» | on the date | |
| «متأخر» | from 14 days after | |
| «اتأخر جدًا» (drop from the list) | 90 days after the date | it is no longer a reminder, it is a lost customer |
| Messages per due date | **two, then stop** | Ainora and the fatigue note; keep one in the invoice |
| First reminder | at «قرّب» (14 days before) | |
| Second reminder | 14 days or more after the first, never before the date has passed | |
| Hours | the seller chooses; no scheduler exists | |

Caveat on the grade rule: viscosity is not oil type (a 5W-30 can be semi, a 10W-40 can be synthetic). It is a stand-in until the owner says whether his brand or product name carries «سينثتيك» or «نصف صناعي».

## 7. Design tensions the four variants must settle

- **T1 Where it lives:** five tabs are taken. A home card, an entry in Customers/Debts, a new route from home's pill? Home already has «قرب يخلص» and «أكتر ناس عليهم فلوس» to learn from.
- **T2 Row unit:** the car or the customer? Two cars means two dates.
- **T3 Estimate honesty:** «حوالين ديسمبر» vs an exact date; show the basis («على حسب مرّاته اللي فاتت» vs the default) or hide it.
- **T4 Send honesty and the log:** open WhatsApp is not delivered, and the "last opened" log is a HydratedCubit lost on reinstall, so it can repeat a nudge. How loud is that?
- **T5 Exits:** «غيّره في مكان تاني», «مش هو» (wrong person), snooze, stop for this car. None has precedent in the sources; keep each one tap with undo.
- **T6 Is it a change?** The 3 L rule will misfire on a top-up or a multi-car sale. Can the seller fix it, and where is that fix stored, given schema v1?
- **T7 No phone:** show him with «زوّد رقمه» or hide him; he is still a visit.
- **T8 At the sale:** the line in the caption and on 08; can the seller turn it off for one sale, and does the customer see a month or a date? Does the PDF carry it (the shop prints no invoices)?
- **T9 Volume:** a shop may have hundreds due. Sort, filter and a daily "today's few" so he does not send twenty in a row and attract reports.
- **T10 Proof:** no source gives a trustworthy return rate; the screen could count «رجعوا بعد التذكير» from later sales on the same plate, which needs no new data.
- **T11 Seller alert:** no notification permission today; the list must work as a pull, with a badge as the only push.

## 8. Do and don't

Do:
- Say plate and last change date in every message; one fact each.
- Say «تقريبًا» and give a month, not a day.
- Send at most two per due date; the first at «قرّب», the second no earlier than two weeks later.
- Let the seller read and edit the text in WhatsApp before sending.
- Put the shop name first in reminders, and the same voice as the invoice caption.
- Keep customers with no phone visible.

Don't:
- Don't write km, "late", "overdue", a price or a discount.
- Don't say «اتبعت»; the app only knows WhatsApp opened.
- Don't schedule, auto-send or bulk-send; it breaks WhatsApp's terms and the hard limit.
- Don't count a void, an old debt, used oil or a lone filter as a visit.
- Don't import debts from sales; the reader lives in sales or a new feature.
- Don't show the interval's source («مبني على سينثتيك») as a fact; it is a guess from the grade text.
- Don't quote vendor return rates to the owner.

## 9. Gaps

No Egyptian mileage survey; no Egyptian sticker source; no Garage Hive, Drivvo, Fuelio, Zoko or respond.io material; no manufacturer figure for "mineral vs synthetic" months; no source for snooze or "done elsewhere" controls; M3 list guideline pages did not load; WhatsApp's `jid` extra undocumented in anything I found.
