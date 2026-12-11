# Payment reminder (تذكير بالفلوس): contract

Source of truth: main's code at `/Users/sameh/Documents/flutter_projects/oil/lib` (deaf33d, after #47).
This worktree's own `lib/` is pre-#26 and stale, so **never read it**.

## 1. What the app has today

| Where | What it shows / does | Code |
|---|---|---|
| 06 «الديون» tab | Hero card: «إجمالي الديون» (danger money xl) and «عدد العملاء». `AppSearchBar` «ابحث بالاسم أو التليفون أو اللوحة». Caption «مرتبين من الأعلى مديونية». A `DividedList` of `DebtorTile`s: name, «بدون تليفون» neutral badge when no phone, subtitle «{phone} · {N فواتير}», trailing danger `MoneyText` sm. App-bar button «مديونية قديمة» (compact elevated, plus icon). Empty: «مفيش ديون». | `debts/view/debts_view.dart`, `widgets/debtor_tile.dart` |
| 07 statement | App bar: the customer's name, phone as the subtitle, «اتصال» icon (only with a phone), a filled green WhatsApp icon. Hero card: «المتبقي عليه» (danger money xxl), «N فواتير مفتوحة», «آخر دفعة {day}», full-width «تسجيل دفعة». Open-invoice cards (plate pills when 2+ plates), «فواتير خالصة», «الدفعات». The WhatsApp sheet «تبعت إيه على واتساب؟»: «الفواتير اللي عليه», a «فواتير عربية …» row per plate, «كشف حساب كامل». Each option sends a PDF plus an Arabic caption into the customer's chat. | `debts/view/statement_view.dart`, `widgets/statement_send_sheet.dart` |
| Home 01 | «أكتر ناس عليهم فلوس»: the top three debtors. The backup pill. | `features/home/` |
| WhatsApp plumbing | `sendOnWhatsapp(pdf, fileName, text, phone)` → `MainActivity` `sendFile` (`ACTION_SEND application/pdf` + `jid`, WhatsApp Business first, then WhatsApp, then the share sheet). With no phone, WhatsApp's own contact picker. **There is no text-only send.** `url_launcher` is a dependency (07's dial). | `core/presentation/utils/whatsapp_sending.dart` |

## 2. Data per debtor (`Statement`)

`customer {id, name, phone?}`. `open: [DebtInvoice {id, createdAt, plate, isOpening, total, paid, latest}]`,
oldest first. `paidOff`. `payments [{amount, createdAt, source, isVoided, allocations}]`. Derived values:
`remaining`, `lastPaymentAt`, `openPlates`, `remainingOn(plate)`. An open invoice's age is
`today − createdAt`; the oldest open invoice is `open.first`. Settings: `shopName`, `phone?`, `address?`.

## 3. Gaps a reminder needs (state every "no" plainly in the design)

| Need | Today | What it would take |
|---|---|---|
| When a customer was last reminded | **No.** Nothing records a send. | A new table means schema v2, a migration and a restore change, and it breaks the shop's Drive copies. Leaner: an app-scoped `HydratedCubit` holding `customerId → lastRemindedAt`. It survives restarts and is lost on reinstall, which is fine for a reminder log. |
| Who is "due" | **No** due date or credit term on any invoice or customer. | A rule from data that already exists: the oldest open invoice is N days old (N = 30 suggested), and the customer was not reminded in the last 7 days. N stays a fixed value at first; a setting can come later. |
| A text-only WhatsApp message | **No.** Only PDFs go out. | A `sendText` method on the same channel (`ACTION_SEND text/plain` + `jid`), or `https://wa.me/<number>?text=` through `url_launcher`. Either way the seller still taps «إرسال» inside WhatsApp. |
| Sending on its own, on a schedule, or in bulk | **Impossible.** There is no WhatsApp Business API and no server. Every message needs the seller's tap in WhatsApp. | At most the app can line people up and open each chat in turn. A local notification would need `flutter_local_notifications` plus the notification permission, which the app does not ask for today. |
| How the customer can pay (InstaPay / Vodafone Cash) | **No.** Settings has a name, phone and address only. | A new settings field means a schema change. Until then a reminder can offer only the shop's phone, or «عدّي علينا». |
| A debtor with no phone | Exists: the «بدون تليفون» badge. | Sending opens WhatsApp's picker; 03, 06 and 07 have no edit-phone screen. |

## Binding data rules for designers

1. Draw only fields that exist: name, phone or «بدون تليفون», remaining, open invoice count, oldest open
   invoice date, plates, last payment date, and the shop's name and phone.
2. "Last reminded" (`آخر تذكير …`) and a "due" marker are **new**. Label them as the proposal, and derive
   "due" only from invoice age and the last reminder.
3. No auto-send, no scheduled send, no "send to all at once". A batch must still open WhatsApp once per
   customer with the seller tapping «إرسال».
4. No payment link and no InstaPay number in the message, unless a variant marks it as a future option
   that needs a setting.
5. The reminder message is always Arabic, Egyptian register, polite, never shaming. It carries the amount
   with «ج.م» and the shop's name, and may name the oldest invoice's date. Copy in the voice of the
   existing captions: «أهلًا يا {name}، ده كشف حسابك عند {shop}. المتبقي عليك {amount} ج.م».
6. Keep every existing 06/07 element (hero, search, order caption, tiles, «مديونية قديمة», call, the
   WhatsApp PDF sheet, «تسجيل دفعة», open invoices, plate pills, history). Rearrange them if needed, but
   drop none silently.
