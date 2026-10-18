# WhatsApp — Design

**Date:** 2026-10-17
**Status:** Approved 2026-10-17 (the brief's decisions, and every open question settled with its recommended answer, as
the user authorized). Builder-checked 2026-10-17. Its answers and calls are marked "builder check" where they land.
**Revised 2026-10-18** after the user's review: the button now sends a PDF into the chat. See "Revision 2026-10-18: the
PDF goes to the chat" at the end. Superseded text stays here as history, marked in place with a pointer.
**Builder-checked 2026-10-18** against the code at `eae4bdf` by a fresh reader: the revision's confirmations and fixes
are marked "**Builder check (2026-10-18)**" where they land.
**Issue:** #29 · branch `29-whatsapp-send-a-customer-their-balance-or-invoice-07-08` · PR → `main`, reviewed merged with
#26, #27 and #28 on `test`
**Source design:** none. No frame draws a WhatsApp action; it sits on frames 07 (customer statement) and 08 (invoice)
**Builds on:** `2026-10-09-debts-and-collections-design.md` (D8, D12), `2026-10-08-invoice-design.md` (D4, D6),
`2026-10-09-settings-design.md` (D2, D6)

## Intent

Let the seller send a customer what they owe, or their invoice's figures, on WhatsApp in one tap: the app opens the
customer's chat with the message written, and the seller presses send.

**Is it worth building?** Yes. The shop already asks for a phone on every آجل sale, and a balance reminder is the most
common thing a seller would send next. It costs one tap, adds no package (url_launcher is already a dependency), adds
no table and no Cubit, and sends nothing the seller does not send themselves.

**Success:**

- 07 for a customer with a usable phone shows «واتساب» beside «اتصال». Tapping it opens WhatsApp on that customer's chat
  with «أهلًا يا أحمد سعيد / معاك محل الجنزوري للزيوت / المتبقي عليك 1,300 ج.م / شكرًا لتعاملك معانا» ready to send.
- 08 for a sale whose customer has a usable phone shows «واتساب»; the message carries the invoice's number and totals.
  This includes 08 opened straight after saving on 03.
- «01012345678» opens the chat with `201012345678`.
- With no usable phone, no action shows. With no WhatsApp installed, wa.me opens in the browser.
- The message is Arabic in the English UI too.
- `flutter analyze` and `flutter test` are clean, CI is green, and both actions work on an Android phone. The phone run
  is the user's, on `test` after the merge: the plan builds no APK and runs no device (the brief).

> **Superseded 2026-10-18:** the wa.me, browser and phone-gating bullets above. The revision's Success list replaces
> them.

## Scope

> **Superseded in part 2026-10-18:** In loses `whatsappUri` and `AppIcons.message` (D23). Out loses "Attaching the
> PDF" (D11) and "A manifest change" (D14). The revision's Out list replaces this one.

**In:** `whatsappNumber` and `whatsappUri`; `AppIcons.message`; the customer's phone on `Invoice`; the two messages
and their helpers; the actions on 07 and 08; strings in both languages; rule and doc updates; tests.

**Out:**
- Attaching the PDF to the chat. That needs an unofficial intent; «مشاركة» already offers WhatsApp as a share target.
  **Superseded by D11.**
- The WhatsApp Business API, and sending without the seller's tap.
- Bulk or scheduled reminders.
- Sending from the debts list (06).
- Editing the message inside the app. WhatsApp lets the seller edit it before sending.
- Repairing typed numbers beyond D2: «+20 010…» or a 10-digit «10…» with its 0 dropped.
- Any country's local form other than Egypt's mobile.
- Storing the phone a sale was made with: an invoice uses the customer's current phone.
- Editing a customer's phone (no frame).
- A manifest change (D1). **Superseded by D14.**

## Decisions

### D1 — wa.me through `launchExternalUri`, no manifest change

> **Superseded by D11 and D14 (2026-10-18).** Its package-visibility finding still stands and D12 relies on it.

The action calls the existing `launchExternalUri(context, uri)` (`core/presentation/utils/url_launching.dart`) with
`https://wa.me/<digits>?text=<message>`. No new package.

The brief said Android 11+ needs an https VIEW `<queries>` entry *if* `launchExternalUri` calls `canLaunchUrl`. The
code shows it does not:
- `launchExternalUri` calls only `launchUrl(uri, mode: LaunchMode.externalApplication)`.
- In url_launcher_android 6.3.33 (the locked version), `launchUrl` in external mode is a plain
  `activity.startActivity(ACTION_VIEW)`. Package visibility does not filter that call; it filters only
  `resolveActivity`, which `canLaunchUrl` uses and which nothing in the app calls.

So `AndroidManifest.xml` is unchanged. The existing `tel` entry is not needed by `launchUrl` either. It stays, since
removing it is not this feature's work.

### D2 — Phone to WhatsApp digits

> **Amended by D15 (2026-10-18):** `whatsappNumber` is unchanged, but step 6's null no longer hides the action. It
> sends without a chat, and WhatsApp asks which one.

`String? whatsappNumber(String? phone)` in `lib/core/utils/whatsapp.dart`. It is pure and reads no l10n:

1. null → null.
2. Drop every character that is not 0–9. This removes spaces, dashes, brackets, dots and `+`.
3. A leading `00` is the international prefix and is dropped. «0020…» → «20…», and «00966…» → «966…».
4. An Egyptian mobile in local form, exactly 11 digits starting `01`, becomes `20` plus the 10 digits after the 0.
5. Anything else non-empty passes through. «+201012345678» is already `201012345678` after step 2.
6. Nothing left → null, and the action hides.

**My call:** step 3 drops any leading `00`, not only `0020`. It is the same one rule and serves a foreign customer too.

Stored phones are already ASCII: 03's field passes `DigitsInputFormatter.asciiDigits`, and it is the only writer. So
step 2 does not normalize Arabic-Indic digits.

Numbers WhatsApp will reject still pass through, and WhatsApp says so itself. Examples: «0223456789», «+20 010…»
(Out), a mistyped «0101234567». The app does not judge which numbers are on WhatsApp.

### D3 — The URL

> **Superseded by D11 (2026-10-18):** `whatsappUri` and every wa.me link are removed (D23).

`Uri whatsappUri(String number, String text)` in the same file returns
`Uri.parse('https://wa.me/$number?text=${Uri.encodeComponent(text)}')`.

It does not use `Uri.https(…, {'text': …})`, because `queryParameters` writes a space as `+`. wa.me's documented form
is percent-encoding (`%20`, with `%0A` for a new line). Both 07 and 08 call it, so the encoding is written once.
`Uri.encodeComponent` also encodes `&`, `#`, `+`, `?`, `=` and `%`, so a name holding one arrives whole.

**Answered (builder check):** the wa.me address is a literal inside `whatsappUri`, not in
`core/network/api_constants.dart`. That rule is for an `ApiClient`'s endpoints (architecture.md), and 07 already builds
its `tel:` URI inline.

### D4 — Always Arabic, through the PDF's lookup, not through `pdfText`

> **Amended by D21 (2026-10-18):** the rule stands for the messages, which are now the PDFs' captions. Its code-review
> note no longer applies: 08's message now opens with a greeting, so its shop name is isolated like 07's. The
> statement PDF goes through `pdfText`, as the invoice does (D17).

The message is customer-facing, so it is Arabic whatever the app's language. It is built from
`lookupAppLocalizations(const Locale('ar'))`, the same lookup `InvoiceView` hands `buildInvoicePdf` (invoice D4). No
literal is hard-coded.

The brief said "pdfText or its sibling". The code says `pdfText` must not touch a chat message. `pdfText` works around
glyphs that Cairo lacks in a PDF. It turns an isolated «ي» into «ى» and drops every tashkeel mark. WhatsApp draws text
with the phone's own fonts, so «الجنزوري» would arrive spelled «الجنزورى». The sibling the brief means is the Arabic
lookup itself.

Inside the message:
- **Names:** the customer's name and the shop's name go through `AppFormat.isolate`, following localization.md's rule
  for user text in a composed string. The spreadsheets keep the marks for the same reason. WhatsApp lays text out with
  the platform's Unicode bidi, which honours U+2068/2069, and a chat has no missing-glyph problem. **Code review:** the
  invoice messages' shop name is the whole of their first line, and bidi skips an isolate's contents when it picks a
  line's direction, so that line would fall back to left to right. 08 passes the shop name bare; 07 keeps both marks.
- **Money:** amounts go through `AppFormat.money`, followed by «ج.م», as the invoice prints them.
- **The invoice number:** a bare int, as `invoiceTitle` prints it.

### D5 — One key per whole message

> **Amended by D21 (2026-10-18):** one key per whole message still holds, and so do the separate cash and آجل keys.
> The messages are now one line each, with no `\n`.

Each message is one ARB string, with its lines joined by `\n` inside it. A translator sees the whole message, as each
`collectionSaved*` key holds one whole sentence (debts spec).

A cash invoice and a آجل invoice are two keys, not one key with optional lines. A throwaway `flutter gen-l10n` run on
Flutter 3.44.6, in a scratch project, emitted the `\n` and an `int` placeholder cleanly.

### D6 — Statement (07)

> **Superseded in part by D15, D16, D21 and D22 (2026-10-18):** "after the dial" stands. The look, the hide-at-0 call,
> the phone gating and what it sends are replaced.

- **Where:** a `CustomIconButton` in `AppScaffold.actions`, after the dial.
- **Look:** default style (soft, info), as the dial is. The tooltip «واتساب» is its label.
- **When it shows:** the statement is loaded, `whatsappNumber(customer.phone)` is not null, and
  `statement.remaining` is above 0.
- **My call:** it hides at 0, as «تسجيل دفعة» does (debts D6). Otherwise a statement whose last invoice was just paid
  off would offer to send «المتبقي عليك 0 ج.م». 07 is reached only from 06, which lists debtors, so it hides only after
  a collection clears the customer while 07 is open.
- **What it sends:** the statement's balance, the same figure as «المتبقي عليه».
- **Phones with no digits:** the dial shows for any non-null phone, as it does today, and WhatsApp shows only for a
  usable one. A stored «-» dials and offers no WhatsApp.
- **Spacing (my call, builder check):** both buttons sit straight in `actions`, with no `Row`. Each `CustomIconButton`
  keeps Material's padded 48 × 48 tap target, so the two 36-pixel buttons stand 12 pixels apart. On `main`, 07 and 08
  already pass `expectMeetsGuidelines` at 320 × 640 and 1.3× text in both languages (a throwaway test checked this), so
  the new button only has to keep that.

### D7 — Invoice (08)

> **Superseded in part by D15, D20 and D21 (2026-10-18):** `Invoice.customerPhone` and the finding that every sale has
> a customer stand. The app-bar place, "when it shows", the PDF-error call, the messages and "the PDF still goes
> through «مشاركة»" are replaced.

**The brief does not match the code.** The brief says "a cash sale with no customer shows none". Every sale has a
customer:
- `sales.customer_id` is NOT NULL;
- 03 requires a name for cash too;
- `NewSaleState.match` matches an existing customer by folded name whatever the payment mode, and `_validate` saves
  `customerId: state.match?.id` for both modes.

A cash sale never *saves* a phone (`_customerId` writes one only when `isDebt`). But a cash sale to a customer that 03
matched, whose phone an earlier آجل sale saved, does carry that phone. The code wins: the action shows on any sale,
cash or آجل, whose customer has a usable phone. In practice that means every آجل sale with a phone, and a cash sale
only to such a returning customer.

- **Data:** `Invoice` gains `String? customerPhone`. `getInvoice` already joins `customers`, so it reads the column
  without a new query. The phone is the customer's current one, not a snapshot: a later sale that updates it changes
  which chat an old invoice opens, and that is the right chat.
- **Where:** `AppScaffold.actions`, the same button as 07's. `FormFooter` holds only a primary and a secondary, which
  are «طباعة» and «مشاركة», and 07 already puts customer contact in the app bar.
- **When it shows:** the invoice is loaded and `whatsappNumber(invoice.customerPhone)` is not null. While loading or
  on error nothing shows, because the phone is not known yet. **My call (builder check):** it shows whatever state the
  PDF preview is in, including its error view, because the message reads the invoice, not the PDF.
- **Cash message:** the shop's name, «فاتورة 1065», «الإجمالي: 1,300 ج.م» and the thanks line.
- **آجل message:** the same, plus «المدفوع: …» and «الباقي آجل: …». These print even when nothing was paid or nothing
  remains, as the PDF prints them (invoice D6), with the PDF's labels.
- **No line items.**
- **The PDF:** the PDF itself still goes through «مشاركة», which offers WhatsApp.

### D8 — The shop's name

> **Extended by D17 (2026-10-18):** it stands. The statement PDF's header reads the same `ShopSettings`, on the same
> tap.

The message names the shop as the invoice header does: `context.read<SettingsCubit>().state.settings?.shopName`, or
`ar.appTitle` («محل الجنزوري للزيوت») while settings have not loaded (settings D6).

It is read inside the tap handler, not in `build`, so a test that does not tap needs no `SettingsCubit`. Nothing edits
settings while 07 or 08 is open, because both cover the tab bar.

This adds one import edge: debts → settings, which is `SettingsCubit` in `StatementView`. It follows the one-way order
home → debts → sales → products → settings, and settings D2's exception ("any view may read an app-scoped Cubit").
Sales already imports it in `InvoiceView`.

### D9 — The icon

> **Superseded by D22 (2026-10-18):** the WhatsApp logo from Font Awesome's brands font replaces `AppIcons.message`.

`AppIcons.message`, Lucide `message-circle`, codepoint `0xe116` from `lucide_icons_flutter` 3.1.20's
`assets/codepoints.json`, as theming.md requires.

The glyph already ships: `assets/fonts/Lucide.ttf` is byte-identical to that package's `lucide.ttf`. So this adds no
brand asset, no icon package and no font. The brief allowed "an existing AppIcons or Material chat icon". No existing
entry means a message (`phone` dials, `share` is «مشاركة»), and theming.md forbids `Icons.*`, so the codepoint becomes
one `static const` entry.

The name follows its meaning, as theming.md asks, not the brand. The entry sits right after `phone`, here and in
`app_icons_test`'s list, so #28's likely appended scan icon does not conflict.

### D10 — Failure

> **Superseded by D11–D13 (2026-10-18):** no browser is involved any more. The share sheet is the fallback.

- **No WhatsApp:** wa.me opens in the browser, which offers to install WhatsApp. That is acceptable and needs no
  handling.
- **Nothing can open the link:** the native `launchUrl` catches `ActivityNotFoundException` and returns false, and
  url_launcher_android's Dart side then throws `PlatformException(ACTIVITY_NOT_FOUND)`. `launchExternalUri`'s
  `catchError` turns that into the generic error, as it does for the dial (debts D8).

## Base (`lib/core/`, `lib/app/`)

> **Superseded in part 2026-10-18:** `whatsappUri` and `AppIcons.message` go. See the revision's Base and Kit change.

- **`lib/core/utils/whatsapp.dart`** (new):

  ```dart
  final _nonDigits = RegExp(r'\D');

  String? whatsappNumber(String? phone) {
    if (phone == null) return null;
    var digits = phone.replaceAll(_nonDigits, '');
    if (digits.startsWith('00')) digits = digits.substring(2);
    if (digits.length == 11 && digits.startsWith('01')) {
      return '20${digits.substring(1)}';
    }
    return digits.isEmpty ? null : digits;
  }

  Uri whatsappUri(String number, String text) =>
      Uri.parse('https://wa.me/$number?text=${Uri.encodeComponent(text)}');
  ```

  The pattern is a top-level `final`, as `pdf_text.dart` keeps its patterns.
- **`lib/app/theme/app_icons.dart`** — `static const IconData message = IconData(0xe116, fontFamily: _family);` after
  `phone`.

### Kit changes

None. `CustomIconButton` and `AppScaffold.actions` draw both buttons as they stand.

## Customer statement (07) — `lib/features/debts/`

> **Superseded 2026-10-18:** see the revision's "Statement (07)". This section's view code builds wa.me.

- **`view/widgets/debt_text.dart`** — `StatementText` gains:

  ```dart
  String whatsappMessage(AppLocalizations ar, String shopName) =>
      ar.whatsappStatement(
        AppFormat.isolate(customer.name),
        AppFormat.isolate(shopName),
        AppFormat.money(remaining),
      );
  ```

- **`view/statement_view.dart`** — `actions` becomes the dial as today, then:

  ```dart
  if (state is StatementLoaded && state.statement.remaining.piasters > 0)
    if (whatsappNumber(phone) case final number?)
      CustomIconButton(
        icon: AppIcons.message,
        tooltip: l10n.whatsapp,
        onTap: () => _sendWhatsapp(context, number, state.statement),
      ),
  ```

  **Simplify:** the number is bound by the inner `if`, where it is used, not by a `build` local.

  A private top-level `_sendWhatsapp(BuildContext context, String number, Statement statement)`, beside `_record`,
  does three things:
  - takes `final ar = lookupAppLocalizations(const Locale('ar'));`;
  - reads the shop name (D8);
  - calls `launchExternalUri(context, whatsappUri(number, statement.whatsappMessage(ar, shopName)))`.

  New imports: `core/utils/whatsapp.dart`, `l10n/gen/app_localizations.dart`,
  `settings/view_model/settings_cubit.dart`, `model/statement.dart`.

No Cubit, state, repository or data-source change in debts.

## Invoice (08) — `lib/features/sales/`

> **Superseded in part 2026-10-18:** `Invoice.customerPhone` and its read stand. The message helper changes (D21), and
> the action moves to the footer (D20). See the revision's "Invoice (08)".

- **`model/invoice.dart`** — `Invoice` gains `final String? customerPhone;` (an optional named constructor parameter,
  after `customerName`), and `props` includes it.
- **`data/sales_local_data_source.dart`** — `getInvoice` reads `customerPhone: saleRow.readTable(customers).phone`.
  The query is unchanged.
- **`view/widgets/sale_text.dart`** — a new `extension InvoiceText on Invoice`:

  ```dart
  String whatsappMessage(AppLocalizations ar, String shopName) => isDebt
      ? ar.whatsappDebtInvoice(
          shopName,
          id,
          AppFormat.money(total),
          AppFormat.money(paid),
          AppFormat.money(remaining),
        )
      : ar.whatsappInvoice(shopName, id, AppFormat.money(total));
  ```

  It goes in `sale_text.dart`, not `view/invoice/invoice_text.dart`, because every helper there returns text already
  passed through `pdfText` (D4). `sale_text.dart` gains `import '../../model/invoice.dart';`. The name follows the
  `<Model>Text` convention (`SaleSummaryText`, `StatementText`). It clashes with nothing, because `invoice_text.dart`
  declares only top-level functions.
- **`view/invoice_view.dart`** — `AppScaffold` gains:

  ```dart
  actions: [
    if (state case InvoiceLoaded(:final invoice))
      if (whatsappNumber(invoice.customerPhone) case final number?)
        CustomIconButton(
          icon: AppIcons.message,
          tooltip: l10n.whatsapp,
          onTap: () => _sendWhatsapp(number, invoice),
        ),
  ],
  ```

  **My call (builder check):** there is no outer `invoice` local. The body's `InvoiceLoaded(:final invoice)` case
  would shadow it. **Simplify:** the pattern's `invoice` lives only in the action's `if`, so it shadows nothing. It
  replaces a `number` local that tested `state is InvoiceLoaded` a second time. The shape reads like 07's: the state,
  then the number.

  `_sendWhatsapp(String number, Invoice invoice)` is a State method: the Arabic lookup, the shop name (D8), then
  `launchExternalUri(context, whatsappUri(number, invoice.whatsappMessage(ar, shopName)))`.

  New imports: `core/utils/whatsapp.dart`, `core/presentation/utils/url_launching.dart`,
  `core/widgets/custom_icon_button.dart`, `../model/invoice.dart`, `widgets/sale_text.dart`.

`InvoiceCubit`, `InvoiceState`, the repository and the PDF are unchanged. The PDF never prints the customer's phone
(frame 08's note).

## Strings

> **Superseded in part 2026-10-18:** `whatsapp` stays. The three messages' copy and placeholders change (D21). See the
> revision's Strings for the full list.

Four new keys, Arabic template with descriptions, and English. The three messages are sent only in Arabic (D4), but
every key has both languages.

**Placement:** the keys go right after `callCustomer`, not at the end of the files. In `app_ar.arb` that means after
the `@callCustomer` entry, and in `app_en.arb` after the `"callCustomer": "Call",` line. That keeps them clear of the
keys #26, #27 and #28 append. Anchor on those entries, not on line numbers, which the siblings shift.
`flutter gen-l10n` regenerates `lib/l10n/gen/`.

**Placeholder order is binding (answered, builder check).** gen-l10n gives a method its positional parameters in the
order its `placeholders` map declares them. `collectionSavedClosedOne(String amount, int number)` is one example. Almost
every argument is a `String`, so a swapped name and shop would compile without a warning. Declare them in the
helpers' call order:
- `whatsappStatement(name, shop, amount)`;
- `whatsappInvoice(shop, number, total)`;
- `whatsappDebtInvoice(shop, number, total, paid, remaining)`.

A scratch run of `flutter gen-l10n` on Flutter 3.44.6 confirmed three things:
- a JSON `\n` in the ARB comes out as a `\n` escape in the Dart literal;
- the parameters follow the declared order, and the five-parameter method wraps one parameter per line;
- `dart format --set-exit-if-changed` leaves the generated output unchanged.

| Key | Arabic | English |
|---|---|---|
| `whatsapp` | واتساب | WhatsApp |
| `whatsappStatement` | أهلًا يا {name}\nمعاك {shop}\nالمتبقي عليك {amount} ج.م\nشكرًا لتعاملك معانا | Hello {name}\nThis is {shop}\nYou owe {amount} EGP\nThank you for your business |
| `whatsappInvoice` | {shop}\nفاتورة {number}\nالإجمالي: {total} ج.م\nشكرًا لتعاملك معانا | {shop}\nInvoice {number}\nTotal: {total} EGP\nThank you for your business |
| `whatsappDebtInvoice` | {shop}\nفاتورة {number}\nالإجمالي: {total} ج.م\nالمدفوع: {paid} ج.م\nالباقي آجل: {remaining} ج.م\nشكرًا لتعاملك معانا | {shop}\nInvoice {number}\nTotal: {total} EGP\nPaid: {paid} EGP\nLeft to pay: {remaining} EGP\nThank you for your business |

**Descriptions:**
- `whatsapp`: "Tooltip of the button that opens the customer's WhatsApp chat with a ready message (07, 08)".
- `whatsappStatement`: "WhatsApp message from a customer's statement, always sent in Arabic: a greeting with their
  name, the shop's name, what they owe now".
- `whatsappInvoice`: "WhatsApp message for a cash invoice, always sent in Arabic: the shop, the invoice number, the
  total".
- `whatsappDebtInvoice`: "WhatsApp message for a آجل invoice, always sent in Arabic: the shop, the number, the total,
  what was paid and what remains".

**Placeholders:** `name`, `shop`, `amount`, `total`, `paid` and `remaining` are `String`; `number` is `int`, as in
`invoiceTitle`. The strings carry examples: «أحمد سعيد», «محل الجنزوري للزيوت», «1,300». `number` carries none, as no
`int` placeholder in `app_ar.arb` does (builder check).

**Copy:**
- **Voice:** «معاك …» is how an Egyptian shop introduces itself on the phone. «المتبقي عليك» is the second person of
  07's «المتبقي عليه».
- **The figure lines** take a colon. A chat has no columns to separate a label from its figure, and the PDF lays them
  out as separate pieces instead.
- **The thanks line** is «شكرًا لتعاملك معانا», the colloquial singular of the PDF's «شكرًا لتعاملكم معنا»: one person
  reads a chat.

**Reused:** `appTitle` (the shop name's fallback), `genericError` (through `launchExternalUri`). The message keys
spell «الإجمالي», «المدفوع», «الباقي آجل» and «ج.م» out rather than composing `total`, `invoicePaid`,
`newSaleRemaining` and `currencySymbol` (D5).

## Rules and docs

> **Superseded in part 2026-10-18:** see the revision's Rules and docs. It rewrites the wa.me lines these rows added.

| File | Change |
|---|---|
| `CLAUDE.md` | Built gains a WhatsApp bullet after the `url_launcher` one. 07 and 08 open the customer's WhatsApp chat through wa.me with a ready Arabic message, where the customer has a usable phone. `whatsappNumber`/`whatsappUri` live in `core/utils/whatsapp.dart`, `Invoice.customerPhone` is the customer's current phone, and the bullet links the spec and plan. The debts bullet's "Debts imports Sales' `Customer`" adds "and reads the app-scoped `SettingsCubit` for 07's WhatsApp message". The `url_launcher` line reads "for 07's dial and the WhatsApp actions". It says wa.me needs no `<queries>` entry, because `launchUrl` starts the activity without resolving it first. The settings bullet's "so 09, home's hero and the invoice header read one stream" adds "and the WhatsApp messages on 07 and 08". **Not built yet** gains a sentence: WhatsApp sends text only, the PDF still goes through «مشاركة», and nothing sends from 06, in bulk or on a schedule (WhatsApp spec Out). The issue list gains "issue #29 WhatsApp". The opening paragraph and the first sentence of "Current state" stay as they are, because they list features and #27 edits the same lines |
| `architecture.md` | "Debts imports only sales' `Customer`" becomes "Debts imports sales' `Customer`". The "Settings is the leaf…" paragraph adds debts after sales: "debts imports only `SettingsCubit` (in `StatementView`, for the WhatsApp message's shop name)" |
| `state-management-patterns.md` | "so 09, home's hero and the invoice share one stream" adds "and the WhatsApp messages on 07 and 08" (builder check: the spec missed this line) |
| `localization.md` | A new section, "The WhatsApp messages", after "The spreadsheets". The messages are always Arabic through `lookupAppLocalizations(const Locale('ar'))`. They never pass `pdfText`, which would misspell «ي» as «ى» in a chat. They keep `AppFormat.isolate` around names, as the spreadsheets do. Money is `AppFormat.money` and «ج.م». Each message is one key with `\n` lines |

`theming.md` needs no change: it lists no icon by name, and its codepoint rule is followed. `widgets.md` and the
gallery need none either. No kit widget changes, the gallery shows no icon set, and `gallery_coverage_test` checks kit
files only. No test scans imports, so the new debts → settings edge breaks none (builder check).

## Testing

> **Superseded in part 2026-10-18:** the `whatsappUri`, wa.me-URL and `AppIcons.message` assertions go. See the
> revision's Testing and Phone checks.

Test paths mirror `lib/`. `test/support/sales.dart`'s `sampleInvoice` gains `String? customerPhone` (default null, as
`sampleCustomer`'s phone is), so every existing invoice test is unchanged.

**Pumps:** `statement_view_test`'s `pump` wraps its child in a `MultiBlocProvider` that adds
`BlocProvider<SettingsCubit>.value(value: FakeSettingsCubit(SettingsLoaded(settings: sampleSettings())))`, as
`invoice_view_test`'s `pump` already does. The test's inline `GoRouter` (the invoice-tap test) and `app_router_test`
(which provides `sl<SettingsCubit>()`) never tap WhatsApp and stay as they are.

**Launches:** `invoice_view_test` gains the `plugins.flutter.io/url_launcher` mock that `statement_view_test` already
has.

**URL assertions:** they decode rather than compare percent-encoded Arabic. `final url = Uri.parse(launches.single
.arguments['url'] as String);` then check `url.host` (`wa.me`), `url.path` (`/201012345678`) and
`url.queryParameters['text']` against the expected message.

**Exact strings (builder check):** the helper tests and the view tests compare the whole message with `equals`, never
`contains`. That is how a swapped placeholder shows up (Strings).

**"After the dial" (my call, builder check):** the test reads the tooltips of the `CustomIconButton`s inside the
`AppBar` in tree order and expects `['اتصال', 'واتساب']`. Tree order is the logical order `Directionality` lays out,
so the assertion holds in both languages without measuring positions.

| Test | Asserts |
|---|---|
| `test/core/utils/whatsapp_test.dart` (new) | `whatsappNumber`: «01012345678», «010 1234 5678», «010-1234-5678», «(010) 1234.5678», «+201012345678», «+20 101 234 5678» and «00201012345678» all give `201012345678`; «+966501234567» and «00966501234567» give `966501234567`; «0223456789», «02234567890», «0101234567» and «1012345678» pass through; null, «», «-», «+» and «00» give null. `whatsappUri('201012345678', 'أهلًا يا علي\nشكرًا')`: the raw string starts `https://wa.me/201012345678?text=`, contains `%20` and `%0A` and no `+`; `queryParameters['text']` gives back the message exactly. `whatsappUri('20100', 'زيت & فلتر #1 + 50% ?=')` round-trips exactly too, and nothing after `?text=` is a raw `&`, `#`, `+`, `?` or `=` |
| `test/features/sales/model/invoice_test.dart` (extended) | `sampleInvoice(customerPhone: '01012345678')` is not equal to `sampleInvoice()`, so `props` carries the phone |
| `test/app/theme/app_icons_test.dart` (extended) | `(AppIcons.message, 0xe116)`, listed after `phone` |
| `test/features/debts/view/widgets/debt_text_test.dart` (extended) | In `StatementText`, `whatsappMessage(ar, 'زيوت التحرير')` for «أحمد سعيد» owing 1,300 is exactly `'أهلًا يا ⁨أحمد سعيد⁩\nمعاك ⁨زيوت التحرير⁩\nالمتبقي عليك 1,300 ج.م\nشكرًا لتعاملك معانا'`; an amount with piasters prints «1,300.50» |
| `test/features/sales/view/widgets/sale_text_test.dart` (extended) | A new `InvoiceText` group. A cash invoice gives the four-line message with «الإجمالي: 3,090 ج.م» and no «المدفوع». A part-paid آجل invoice gives six lines with «المدفوع: 1,000 ج.م» and «الباقي آجل: 2,090 ج.م». An unpaid آجل invoice still prints «المدفوع: 0 ج.م». The shop name and the number are bare («فاتورة 1065») |
| `test/features/sales/data/sales_local_data_source_test.dart` (extended) | `getInvoice` carries the customer's phone for a آجل sale saved with one, and null for a customer without. A cash sale to a matched customer whose phone an earlier آجل sale saved carries it. After a later آجل sale updates the phone, the older invoice reads the new one |
| `test/features/debts/view/statement_view_test.dart` (extended) | Loading shows no «واتساب». With «01012345678», «واتساب» shows after «اتصال». A tap launches wa.me `/201012345678` with the Arabic message naming «زيوت التحرير». In English the tooltip is «WhatsApp» and the text is still the Arabic message. With `SettingsLoading` the message names «محل الجنزوري للزيوت». Customer «+20 101 234 5678» opens `/201012345678`. No phone shows neither button, and phone «-» shows the dial but no «واتساب». Remaining 0 (all invoices paid off) shows no «واتساب». A `false` reply shows the error snackbar. The existing 320 × 640, 1.3× test (whose customer has «01012345678» and owes) shows both buttons and gains `expectMeetsGuidelines`, which the file does not call today, in both languages |
| `test/features/sales/view/invoice_view_test.dart` (extended) | Loading and error show no «واتساب». A آجل invoice whose customer has «01012345678» shows it, and a tap launches `/201012345678` with the six-line message naming «زيوت التحرير». A cash invoice with a phone sends the four-line message. No phone shows none, and print and share stay. In English the text stays Arabic. With `SettingsLoading` the message falls back to «محل الجنزوري للزيوت». The 320-wide, 1.3× test pumps an invoice whose customer has «01012345678», so the button draws, and gains `expectMeetsGuidelines` |

**Before the PR:** `flutter analyze`, `flutter test`, `dart format`, and a whole-branch review with its report in
`docs/review/`. Then the user runs it on an Android phone in both languages, on `test` after the merge. No plan task
builds an APK or runs a device (the brief). The phone run covers:
- 07 for a debtor typed as «010…» opens their chat with the message;
- 08 opened from 07, from 02 and straight after saving a آجل sale on 03;
- a cash sale to a new customer shows no «واتساب»;
- the message reads right to left with its line breaks, 08's shop line included, in a WhatsApp set to English too;
- with WhatsApp disabled, the browser opens wa.me.

## Review focus

> **Superseded in part 2026-10-18:** items 2 and 4 describe wa.me and the phone gating. See the revision's Risks and
> Phone checks.

1. **The number:** «01…» becomes «201…», and «+20 …» and «0020…» arrive as «20…». Spaces and dashes are gone. An
   empty or digit-less phone hides the action and never opens `wa.me/`.
2. **The encoding:** spaces are `%20` and new lines `%0A`, never `+`. Arabic arrives whole in WhatsApp.
3. **The language:** the message is Arabic in the English UI, and «الجنزوري» keeps its dotted «ي» (no `pdfText`).
4. **When the action shows:** 07 needs a usable phone and something owed. 08 needs a usable phone, and a cash sale
   qualifies too (D7).
5. **The shop name:** the stored name, or `appTitle` before settings load, read on tap.

## Risks

> **Superseded in part 2026-10-18:** the wa.me risk. See the revision's Risks.

- **WhatsApp's handling of wa.me** cannot run in tests. The channel mock covers the URL, and the phone run covers the
  app link and the browser fallback.
- **Isolation marks in a chat:** U+2068/2069 are invisible in WhatsApp on current Android and iOS. A very old recipient
  phone might show them. If the phone run shows them, drop `AppFormat.isolate` from 07's helper; the tests pin them.
- **Numbers WhatsApp rejects** (D2) show WhatsApp's own "not on WhatsApp" or "invalid number" screen, not an app error.
- **Merging with #26–#28 on `test`:**
  - `app_ar.arb`, `app_en.arb` and `lib/l10n/gen/` will likely conflict, because all four branches add keys. Resolve
    the ARB files, then rerun `flutter gen-l10n` rather than hand-merging the generated files.
  - `AppIcons` and `app_icons_test` take #28's icon beside this one.
  - `sales_local_data_source.dart` changes only `getInvoice` here.
- **An invoice uses the customer's current phone** (D7). A phone changed by a later sale sends an old invoice to the new
  number, which is the intended chat.
- **A silent placeholder swap** (Strings) compiles, because the arguments are all `String`s. Only the exact-string
  tests catch it.
- **The phone run is still owed.** No test opens WhatsApp. The user's run on `test` is the only check of the app link,
  the browser fallback and the bidi in a real chat.

## Invented or flagged

For the user and the design owner:

> **Answered 2026-10-18 by the user's review.** Items 1 (D22, D16, D20), 2 (D21), 3 (D16: at 0 it sends the full
> statement), 4 (D15), 5 (D21: «المدفوع» leaves the message), 6 (D22) and 7 (D14) are superseded. Items 8, 9 and 10
> stand.

1. **No frame draws the action.** Flagged for the user: which icon, where, and in what style? Chose Lucide
   `message-circle` (not WhatsApp's logo) as a default soft/info `CustomIconButton` in the app bar, after the dial on 07
   and alone on 08. Reason: it matches 07's dial, and it leaves `FormFooter` to print and share (D6, D7, D9).
2. **The three messages' wording is invented** (Strings). Flagged for the user: is the wording right? Chose
   «أهلًا يا … / معاك … / المتبقي عليك … ج.م / شكرًا لتعاملك معانا», with colons on the invoice figures and the
   singular thanks line. Reason: it is the app's Egyptian voice, and one person reads a chat. Someone who will send
   these should read them.
3. **07 hides the action when nothing is owed** (D6). Flagged for the user: should 07 offer WhatsApp at a zero
   balance? Chose to hide it, as «تسجيل دفعة» hides. Reason: «المتبقي عليك 0 ج.م» gives the customer nothing to act on.
4. **08 shows it on a cash sale** whose customer 03 matched, with a phone an earlier آجل sale saved (D7). Flagged for
   the user: should a cash invoice offer WhatsApp? Chose yes, whenever the customer has a usable phone. Reason: in the
   code every sale has a customer, and the brief's own rule is "a customer with a phone". The brief assumed a cash sale
   has no customer.
5. **An unpaid آجل invoice's message says «المدفوع: 0 ج.م»**, as the PDF prints it (D7).
6. **A new `AppIcons.message` entry** (D9). Flagged for the user: may the feature add an icon entry, when the brief
   said "existing or Material"? Chose the new entry. Reason: theming.md forbids `Icons.*`, and no existing entry means
   a message. The glyph is already in the vendored font, so no asset, font or package is added.
7. **No manifest change:** the brief's condition is false in the code (D1).
8. **`pdfText` is not used** (D4). Flagged for the user: must the messages go through `pdfText`, as the brief said?
   Chose the Arabic lookup without `pdfText`. Reason: `pdfText` would spell «الجنزوري» «الجنزورى» in a chat.
9. **Only Egypt's local mobile form is converted** (D2). «+20 010…» and a number missing its 0 pass through and
   WhatsApp rejects them; any leading `00` is dropped (my call).
10. **The feature is worth building** (Intent): one tap on data the shop already collects, no package, low risk.

## Revision 2026-10-18: the PDF goes to the chat

**Why.** The user reviewed #29 on 2026-10-18 and made these decisions (binding):

1. The button sends a PDF with a short message straight into the customer's chat. WhatsApp opens on the chat with the
   file attached and the message ready, and the seller taps send. The user accepts that this uses an unofficial
   Android route. When it cannot work (neither app is installed, or the launch fails), the system share sheet opens
   with the same PDF and message.
2. With both WhatsApp and WhatsApp Business installed, it uses Business; otherwise whichever is installed.
3. 07 asks which to send:
   - «الفواتير اللي عليه»: every invoice still owed, with its lines, what was paid and what remains, then the total
     remaining.
   - «كشف حساب كامل»: every invoice, paid-off ones marked, then the payments with their dates and the totals.

   At a zero balance it sends the full statement without asking. The message greets the customer by name, names the
   shop and says what remains: «أهلًا يا أحمد، ده كشف حسابك عند محل الجنزوري. المتبقي عليك 450 ج.م».
4. 08: the shop has no printer, so «طباعة» goes. «واتساب» takes its place in the footer and sends the PDF the screen
   previews with a short message: the number, the total, and what remains when آجل. «مشاركة» stays. The app-bar icon
   goes.
5. The icon is the real WhatsApp logo, in green. Vendor Font Awesome Free's brands font with its licence, as Lucide is
   vendored. The green is `AppTone.success` (`green700`).
6. The statement PDF is always Arabic, through `pdfText`, and A5. It has the invoice's header, never splits a line,
   and its later pages carry a small header and repeat the column band.
7. Still out: sending without the seller's tap, the Business API, bulk or scheduled reminders, sending from 06, and an
   image instead of a PDF.

Everything below was checked against the code at `2802825`. **Code wins** marks each place where the code overrode
the brief's technical direction. **My call** marks the calls made here, each with its reason. D1–D10 stay above as
history, and the ones this revision replaces carry a pointer.

### Success

- 08's footer shows «واتساب» (the WhatsApp logo, green) and «مشاركة», and the app bar shows no action. Take a آجل
  invoice 1065 whose customer has «01012345678». A tap on «واتساب» opens WhatsApp Business (or WhatsApp) on
  `201012345678`'s chat, with «فاتورة 1065.pdf» attached and «أهلًا يا أحمد سعيد، دي فاتورتك رقم 1065 من محل الجنزوري
  للزيوت. الإجمالي 1,300 ج.م، والباقي عليك 450 ج.م» as its caption. The PDF is the one the screen previews. The seller
  taps send.
- 07 for a customer who owes 450 shows the green button after «اتصال». A tap asks «تبعت إيه على واتساب؟», and either
  answer sends its PDF with «أهلًا يا أحمد سعيد، ده كشف حسابك عند محل الجنزوري للزيوت. المتبقي عليك 450 ج.م». At 0 the
  tap sends the full statement at once, with «… حسابك خالص».
- A customer with no usable phone still gets the button, and WhatsApp asks which chat.
- With neither app, the share sheet opens with the same PDF and message.
- The PDFs and the messages are Arabic in the English UI too.
- `flutter analyze` and `flutter test` are clean, and the phone checks below pass on the user's phone, on `test` after
  the merge.

### D11 — A native share intent carries the PDF into the chat

Supersedes D1, D3 and D10.

There is one `MethodChannel`, `com.flutterknights.oil/whatsapp`. Its method `sendFile` takes `{path, text, phone}`,
where `phone` is `whatsappNumber`'s digits or null. It returns `true` once an activity has started and `false`
otherwise. `MainActivity` builds:

- `Intent.ACTION_SEND` with type `application/pdf`;
- `EXTRA_STREAM`: a `FileProvider` content URI for the file (D14);
- `EXTRA_TEXT`: the message, which WhatsApp shows as the document's caption;
- `jid` = `<digits>@s.whatsapp.net`, only when there are digits. This extra is the unofficial part: WhatsApp reads it
  to open that chat instead of its picker. Without it, WhatsApp shows its own chat picker;
- `FLAG_GRANT_READ_URI_PERMISSION`.

It then starts the intent per D12. Any exception returns `false`, so Dart never sees a native error.

**My call:** the channel name carries the app id, as plugins namespace theirs (`plugins.flutter.io/…`). The brief's
`oil/whatsapp` was an example.

**My call:** the method takes a file path, not bytes. Dart already writes files through `path_provider`, which leaves
the Kotlin only an intent to build.

### D12 — WhatsApp Business first, chosen by launching

The Kotlin starts the same intent with `setPackage("com.whatsapp.w4b")`, then with `setPackage("com.whatsapp")`, and
stops at the first that starts. If neither starts it returns `false`, and D13 takes over.

**Code wins:** the direction asked for an installed check backed by `<queries>` `<package>` entries. Launching in
order needs neither:
- Package visibility filters what an app can ask about other apps (`getPackageInfo`, `resolveActivity`,
  `queryIntentActivities`). It does not filter `startActivity`.
- Android's package-visibility guide says an app may start another app's activity with an implicit or explicit
  intent, whether or not it can see that app. D1 relied on the same fact for `launchUrl`.
- Launching also skips a Business app that is installed but disabled. An installed check would pick it and then fail.

So `<queries>` is unchanged. If the phone run shows the share sheet while WhatsApp is installed, the fix is the two
`<package>` entries (Risks).

### D13 — The fallback is the share sheet, with the same file and text

The share sheet opens when the channel answers `false` or `null`, or throws a `PlatformException` or a
`MissingPluginException`. It goes through share_plus with
`ShareParams(files: [XFile(path, mimeType: 'application/pdf')], text: message)`. The seller can pick WhatsApp there,
or anything else.

Some failures come before the channel: the PDF future throws, or the file write fails. These, and a share that
throws, show `genericError`, as `launchExternalUri` does. A dismissed share sheet says nothing.

### D14 — The file and its provider

- **Where.** The PDF is written to `<getTemporaryDirectory()>/whatsapp/<name>.pdf`, which is Android's cache folder.
  One `androidx.core.content.FileProvider` serves it: authority `${applicationId}.whatsapp`, not exported, with grants
  on. Its paths file exposes only `cache-path` `whatsapp/`.
  **My call:** the PDF gets a folder of its own, because backup keeps its `VACUUM INTO` snapshot and its downloads in
  the same temporary folder. The provider can serve nothing outside `whatsapp/`.
- **Names.** **My call:**
  - «فاتورة 1065.pdf» is `ar.invoiceTitle(id)` plus `.pdf`;
  - «الفواتير المفتوحة 18-10-2026.pdf» and «كشف حساب 18-10-2026.pdf» are the statement PDF's title (D17), a space,
    and `AppFormat.fileDate(today)`.

  Reason: WhatsApp shows the customer the file's name, and the export already names its files in Arabic with Latin
  digits. A send with the same name overwrites the file. Nothing deletes it: Android reclaims its cache when space
  runs low, and a PDF is about 200 KB (two Cairo weights).
- **«مشاركة»'s name. My call:** «مشاركة» on 08 takes the same «فاتورة 1065.pdf». It was `invoice-1065.pdf`. Reason:
  one document gets one name, whichever button sent it.
- **No Gradle change.** `androidx.core:core` 1.13.1 is on the app's compile classpath: the Flutter embedding's POM
  lists it at compile scope (engine `83675ed…`, Flutter 3.44.6). So `MainActivity` can import `FileProvider`. No
  plugin declares the plain class: `printing` and `share_plus` declare their own subclasses (`PrintFileProvider`,
  `ShareFileProvider`), so the manifest merger sees no clash.

  **Builder check (2026-10-18):** `flutter pub` adds nothing — `FileProvider` is an AndroidX class, not a Dart
  package, and the feature adds no pub dependency at all. The no-Gradle-change claim first compiles on the user's
  phone; if `MainActivity` cannot resolve `FileProvider`, the one-line fix is `implementation("androidx.core:core:1.13.1")`
  in `android/app/build.gradle` (Risks).

### D15 — The button shows once the screen has loaded, phone or not

Amends D2 (step 6). Supersedes D6's and D7's "when it shows".

07 shows it once the statement has loaded, and 08 once the invoice has loaded. A usable phone (D2) opens that
customer's chat. With none, the intent goes without `jid`, and WhatsApp asks which chat. `whatsappNumber` is
unchanged; a null now means "no chat", not "no button".

**My call**, following the direction's "the phone digits or null". Reasons:
- With «طباعة» gone, 08's footer needs a primary that is always there.
- A cash sale saves no phone (D7), so most cash invoices would lose the button.
- آجل does not require a phone (`NewSaleCubit._validate`).
- WhatsApp's own picker covers the rest, and both screens follow one rule.

### D16 — Statement (07): which statement, and when it asks

- **Place:** still after the dial in `AppScaffold.actions` (D6).
- **Look:** `CustomIconButton(icon: AppIcons.whatsapp, style: CustomIconButtonStyle.filled, tone: AppTone.success)`
  (D22). The tooltip is «واتساب». The button is disabled (`onTap: null`) while a send is in progress (D19).
- **The question:** when something is owed, `showStatementSendSheet(context)` returns `bool?`: `false` for
  «الفواتير اللي عليه», `true` for «كشف حساب كامل», and `null` when dismissed, which sends nothing. It lives in
  `lib/features/debts/view/widgets/statement_send_sheet.dart`. It is built from the kit as backup's copies sheet is:
  `showAppBottomSheet` + `AppBottomSheet(title: «تبعت إيه على واتساب؟», icon: AppIcons.whatsapp, tone:
  AppTone.success)` over a `DividedList` of two title-only `AppListTile`s. No kit change.
  **My call:** `bool?`, as `showFoundCopiesSheet` returns; titles only, as the copies sheet's rows are. The two labels
  are the user's own.
- **Zero balance:** when `statement.remaining.isZero`, the tap sends the full statement without asking. This
  supersedes D6's hide-at-0 call. 07 opens only from 06's debtors, so this happens after a collection clears the
  customer while 07 is open.
- **Scope. Code wins:** "every invoice" means every آجل invoice. `_ledger()` joins only `is_debt` sales, so a cash
  sale has never been on a statement and is not in its PDF.
- **Flow:**
  1. The tap opens the sheet, or skips it at 0.
  2. `StatementCubit.send(full:)` reads the invoices (D19).
  3. The view's listener builds the PDF (D17) and calls `sendOnWhatsapp`.
  4. The listener calls `done()`.

### D17 — The statement PDF

`buildStatementPdf(Statement statement, List<Invoice> invoices, AppLocalizations ar, {required bool full, required
DateTime today, required ShopSettings? shop})` lives in `lib/features/debts/view/statement/statement_pdf.dart`, as
the invoice's lives in `sales/view/invoice/`.

It is always Arabic: the listener hands it `lookupAppLocalizations(const Locale('ar'))`. Every string goes through
`pdfText` by way of the parts' text piece. The page, the fonts, the header, the band, the line rows and the totals rows
are the invoice's (D18).

**Page 1, top to bottom:**
1. The invoice's header: the shop's name, then the phone and address it has, or `appTitle` while settings load (D8).
2. A rule, then the title, in bold: «الفواتير المفتوحة» (`openInvoicesHeader`) or «كشف حساب» (`statementTitle`).
3. The invoice's field pair: «العميل» with the customer's name, and «التاريخ» with `AppFormat.numericDate(today)`. No
   phone: the PDF never prints the customer's phone, as on 08.
4. The grey column band: «الصنف», «الكمية», «السعر», «الإجمالي».

**Each invoice**, the open ones in open mode or all of them in full mode, oldest first by date, then by number:
- A heading row of separate pieces:
  - «فاتورة 1065» in bold;
  - its date (`numericDate`);
  - «لوحة …» (`plateLabel`) when it has a plate;
  - «خالصة» (`saleBadgePaidOff`) in green when nothing remains.

  The heading and the first line are one `pw.Inseparable`, so a heading never ends a page alone.
- Its lines, each with its hairline in a `pw.Inseparable`, drawn by the invoice's line row.
- Three rows at the line size (10), as one `pw.Inseparable`: «الإجمالي» (ink), «المدفوع» (green) and «الباقي آجل»
  (red).

**Payments (full mode only):** the «سجل الدفعات» heading (`paymentsHeader`), then one row per payment, oldest first:
its date (`numericDate`) and its amount with «ج.م». The heading and the first row are one `pw.Inseparable`.
**Builder check (2026-10-18):** `statement.payments` is newest-first (`_fold` sorts descending, and
`Statement.lastPaymentAt` reads `payments.first`), so `buildStatementPdf` iterates `statement.paymentsOldestFirst`
(the model getter that reverses them) to print them oldest-first. `statement_test` pins the getter's order.

**The closing totals**, one `pw.Inseparable`, at the invoice's total sizes:
- open mode: «إجمالي المتبقي», red, bold 14;
- full mode: «إجمالي الفواتير» (ink, 12), «إجمالي المدفوع» (green, 12), then «إجمالي المتبقي» (red, bold 14).

They are sums of `total`, `paid` and `remaining` over `invoices`. The remaining sum equals `statement.remaining`.

**Later pages and the end:** each later page has a small grey header, then the band again. The header is the title,
a «·» and the customer's name, as separate pieces under localization.md's mixed-text rule. The last page ends with
«شكرًا لتعاملكم معنا» (`invoiceThanks`).

**My calls:**
- **The plate in each heading.** 07's paid-off rows show it, آجل requires one, and it is how the shop and a driver
  tell invoices apart.
- **Full mode is oldest first, with «خالصة» inline.** A statement reads as a ledger, and the user asked for paid-off
  invoices to be "marked".
- **A payment is its date and amount only.** Each invoice already shows what it was paid, and the user asked for "the
  payments with their dates".
- **Per-invoice rows at the line size.** The closing totals stand out above them.

**Builder check (2026-10-18):** each invoice's «الإجمالي»/«المدفوع»/«الباقي آجل» come from `getInvoice`, whose `paid`
is the live `_paid()` subquery (`SUM(payment_allocations.amount)`) — the same sum `_Ledger.paid` uses — so the
per-invoice figures and `Σ remaining` equal 07's `statement.remaining`, including an invoice collected after its sale.
A Review Focus test pins this.

### D18 — The shared PDF parts stay in sales, and debts imports them

The invoice's private building blocks move unchanged from `invoice_pdf.dart` to a new
`lib/features/sales/view/invoice/pdf_parts.dart`. They become public, with a `pdf` prefix:
- the Cairo document;
- the A5 `MultiPage` frame: margins, RTL, a later-page header the caller passes above the band, and the thanks footer
  on the last page;
- the shop header, the band, the line row and the totals row;
- the text piece (today's `_text`: `pdfText`, the Latin direction and the alignment);
- the field, the pair, the rule, the `Inseparable` wrapper and the colours.

`buildInvoicePdf` keeps only the invoice's own body. `invoice_pdf_test` must pass unchanged, which pins the move.
`pdf_text.dart` and `invoice_text.dart` stay where they are. The names are the plan's to settle.

**My call (builder check 2026-10-18):** the moved text piece must not be named `pdfText` — `pdf_text.dart` already
exports `pdfText`. The plan names it `pdfPiece` and prefixes the rest with `pdf` (`pdfDocument`, `pdfFrame`, `pdfShopHeader`,
`pdfBand`, `pdfLineRow`, `pdfTotalRow`, `pdfField`, `pdfPair`, `pdfRule`, `pdfInseparable`, the colours).
`pdf_parts.dart` imports `invoice_text.dart` for the line-cell helpers (`invoiceLineName` …), which stay put.

**My call:** the parts stay in sales, and architecture.md names one new import edge: debts imports `pdf_parts.dart`,
in `statement_pdf.dart` only. Reasons:
- The line row reads sales' `InvoiceLine`, and the header reads settings' `ShopSettings`. Core may import no feature,
  so moving them to core would mean rewriting each over strings.
- Debts → sales is already the allowed direction.

This is the one place a feature imports another's view code other than a text helper, and the rule says so.

theming.md's document-builder exception moves from `invoice_pdf.dart` to `pdf_parts.dart`, which now converts the
`AppColors` both PDFs use. `statement_pdf.dart` uses its colours and converts none.

### D19 — Each invoice's lines come from `getInvoice`, read on tap through `StatementCubit`

`DebtInvoice` carries no lines, and a view may not read a repository.

- **Constructor:** `StatementCubit` takes `SalesRepository sales` beside its `DebtsRepository`. DI registers
  `StatementCubit(repository: sl(), sales: sl())`, as `NewSaleCubit` takes two features' repositories.
- **State:** `StatementLoaded` gains:
  - `send` (`StatementSend { idle, inProgress, ready, failed }`);
  - `full`;
  - `invoices` (`List<Invoice>`, `const []`);
  - `sendFailure`;
  - an `isSending` getter, true for `inProgress` and `ready`.

  A statement emission keeps the held fields, as `ProductsCubit` keeps `write`.
- **`send({required bool full})`** follows `ExportCubit`'s pattern. state-management-patterns.md says a result that
  ends in a slow view side effect keeps the Cubit busy until the view says it is done. It:
  1. does nothing unless the state is loaded and not sending;
  2. emits `inProgress`;
  3. reads `sales.getInvoice(id)` for each invoice in D17's order;
  4. emits `failed` with the first `Left`'s failure, or else `ready` with the `Invoice`s and `full`.
- **`done()`** returns to `idle` and drops the invoices.
- **The view:** `StatementView` wraps its builder in a `BlocListener` on `send`. On `ready` it builds the PDF, calls
  `sendOnWhatsapp`, then calls `done()`. On `failed` it shows `sendFailure.localized(l10n)`.
- **The order:** `Statement` gains `allInvoices`, the open and paid-off invoices oldest first by `createdAt`, then by
  id. It is full mode's order.

  **Builder check (2026-10-18):** `statement.open` is already ascending by `(createdAt, id)` (the ledger orders
  `sales.createdAt`, `sales.id` ascending and `_fold` keeps that order), so `send(full: false)` reads `statement.open`
  as-is; `paidOff` is descending, so `allInvoices` merges both and re-sorts ascending. A `statement_test` pins the sort.

**My call:** one `getInvoice` per invoice, not a new debts query. Reasons:
- `getInvoice` is the existing, tested read of an invoice's lines, total, paid and plate.
- A debts query would have to copy its row mapping, because a data source may not import another feature's.
- It runs once per send, not on every emission.

Cost: two queries per invoice, on Drift's background isolate.

**Rejected:**
- Lines on `DebtInvoice`, filled by `watchStatement()`. 06, home and the export would carry a field only 07 fills, and
  07 would read every line on every emission.
- A lines join in `_ledger()`. It would multiply the allocation rows that `_Ledger.add` sums.

### D20 — Invoice (08): «واتساب» replaces «طباعة»

Supersedes D7's place and its PDF-error call. It also retires the invoice spec's «طباعة».

- **The footer:** `FormFooter`'s primary is «واتساب» (`AppIcons.whatsapp`, `primaryTone: AppTone.success`, D22). The
  secondary is «مشاركة», as today.
- **The tap:**

  ```dart
  sendOnWhatsapp(
    context,
    pdf: _pdf!,
    fileName: '${ar.invoiceTitle(widget.id)}.pdf',
    text: invoice.whatsappMessage(ar, shopName),
    phone: invoice.customerPhone,
  )
  ```

  It passes the same `_pdf` future the preview draws and «مشاركة» shares, so the bytes are identical.
- **My call:** a `_sending` flag in `_InvoiceViewState` feeds `FormFooter.isLoading`. «واتساب» shows a spinner and
  «مشاركة» is disabled until the send returns. Reasons: the file write and the launch are async, so a second tap
  would send twice. `InvoiceView` is already stateful and holds `_pdf`, and the kit already draws this state.
- **A failed PDF:** if the preview shows its error view, the tap shows `genericError` (D13).
- **The app bar:** the WhatsApp action goes, and `actions` is empty again.
- **Printing:** `Printing.layoutPdf` and `_print` go. `printing` stays a dependency for `PdfPreview` and «مشاركة»'s
  `Printing.sharePdf`. **Code wins:** the direction named share_plus only for the fallback. «مشاركة» does not move to
  it.

### D21 — The messages

Supersedes D5's `\n` lines, D7's message bullets and the old copy in Strings. Amends D4.

- **Shape:** one key per whole message (D5 stands), one line each, as in the user's example. A caption under a
  document reads as one or two sentences.
- **07:** when something is owed, `whatsappStatement(name, shop, amount)`. At zero, `whatsappStatementSettled(name,
  shop)`. Both statement modes send the same message.
  **My call:** a zero balance gets its own key. Reason: «المتبقي عليك 0 ج.م» asks the customer for nothing, and the PDF
  marks every invoice «خالصة».
- **08:** a cash invoice sends `whatsappInvoice(name, number, shop, total)`. A آجل invoice sends
  `whatsappDebtInvoice(name, number, shop, total, remaining)`, even when nothing remains (D7's rule). «المدفوع» leaves
  the message: the user listed the number, the total and what remains, and the PDF has the rest.
  **My call:** 08's message greets the customer and names the shop, in 07's form. Reasons: both screens speak with one
  voice, and the chat may come from the seller's own number, so the shop names itself.
- **Isolation:** both names in every message go through `AppFormat.isolate`. Every message starts with «أهلًا», so
  bidi settles on right to left before it reaches an isolate. D4's note about 08's bare shop name no longer applies.
- **Unchanged from D4:** never through `pdfText`; money is `AppFormat.money` plus «ج.م»; the placeholder order is the
  sentence order, which is the helpers' call order.

### D22 — The icon: Font Awesome Free's WhatsApp glyph, white on success green

Supersedes D9.

- **The font:** vendor `webfonts/fa-brands-400.ttf` from `@fortawesome/fontawesome-free` 6.7.2, byte-identical, at
  `assets/fonts/fa-brands-400.ttf`. It is 210,792 bytes, SHA-256
  `808443ae6c8204395add8543da8a90a60b9376fb0f87ed8e8ea37d109596d805`. `pubspec.yaml` declares the family
  `FontAwesomeBrands` with that one asset.
- **The licence:** the same package's `LICENSE.txt` ships as `assets/fonts/FONT_AWESOME_LICENSE.txt` (SHA-256
  `9b914eae88817d63b576eab5aafde7068c7a1abae125d7cdfb034f1da43a9afc`), listed under `flutter: assets:`.
  `registerLicenses()` adds it as the package `Font Awesome`, as it adds Lucide.
- **The entry:** `static const IconData whatsapp = IconData(0xf232, fontFamily: 'FontAwesomeBrands');` sits after
  `phone`, in place of `message`. `0xf232` is `.fa-whatsapp` in 6.7.2's `css/brands.css`.
- **Builder check (2026-10-18), verified against the pinned source**
  (`cdn.jsdelivr.net/npm/@fortawesome/fontawesome-free@6.7.2`): `fa-brands-400.ttf` is 210,792 bytes with SHA-256
  `808443ae…596d805`, `LICENSE.txt` is SHA-256 `9b914eae…43a9afc`, and `css/brands.css` has
  `.fa-whatsapp { --fa: "\f232"; }`. All three match this decision. The plan re-checks the hash when it vendors the
  file and stops on a mismatch.
- **The version. My call:** 6.7.2 is the last 6.x on npm; the latest release is 7.3.1. The user asked for a pinned
  6.x. The font is under OFL 1.1. The licence's brand clause allows a logo only to represent its own product, which a
  "send on WhatsApp" button does. Release builds subset the font to the one glyph, as they do Lucide.
- **The green. My call:** the WhatsApp control is filled `AppTone.success`: a `green700` fill with the glyph and label
  in white (`onSolid`). Contrast is 5.0:1, already pinned by `app_tone_test`.
  - 07 uses `CustomIconButton(style: filled, tone: success)`.
  - 08 needs `FormFooter` to gain `primaryTone`, this revision's one kit change.

  Reasons: both screens share one look; a white logo on green is how WhatsApp's own icon and buttons draw it; and 08
  keeps a filled primary over a ghost secondary. The literal alternative is a `green700` glyph on a light control:
  outlined with the success tone on 07 (no kit change), and a tonal primary on 08 (two new `FormFooter` parameters).
  Flagged.
- **The sheet:** its header icon is `green700` on `green050`, because `SheetHeader` draws `tone.colors.color` on
  `tone.colors.container`.
- **The gallery. Code wins:** `gallery_view.dart`'s footer sample uses `AppIcons.print`. It becomes «واتساب» with
  `primaryTone: AppTone.success`, plus «مشاركة». That shows the new parameter and frees `print`.

### D23 — What goes

- `whatsappUri`, its tests, and wa.me everywhere.
- `AppIcons.message` (D22) and `AppIcons.print` (the gallery was its last user), with their `app_icons_test` rows.
- 08's app-bar action.
- «طباعة»: `_print`, `Printing.layoutPdf`, the `invoicePrint` key (Arabic, English and generated), and
  `invoice_view_test`'s print tests and its `printPdf` mock branch.
- `url_launcher` for WhatsApp, including `invoice_view_test`'s `url_launcher` mock. `launchExternalUri` stays for
  07's dial, and `url_launcher` stays a dependency.
- `whatsappDebtInvoice`'s `paid` placeholder.

**Stays:** `whatsappNumber`, `Invoice.customerPhone`, `printing`, and D8's shop-name read.

### Android

- **`android/app/src/main/kotlin/com/flutterknights/oil/MainActivity.kt`.** It is not unit-tested (Phone checks), so
  its exact shape is here:

  ```kotlin
  package com.flutterknights.oil

  import android.content.Intent
  import androidx.core.content.FileProvider
  import io.flutter.embedding.android.FlutterActivity
  import io.flutter.embedding.engine.FlutterEngine
  import io.flutter.plugin.common.MethodChannel
  import java.io.File

  class MainActivity : FlutterActivity() {
      override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
          super.configureFlutterEngine(flutterEngine)
          MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "com.flutterknights.oil/whatsapp")
              .setMethodCallHandler { call, result ->
                  when (call.method) {
                      "sendFile" -> result.success(
                          runCatching {
                              sendFile(
                                  call.argument<String>("path")!!,
                                  call.argument<String>("text")!!,
                                  call.argument<String>("phone"),
                              )
                          }.getOrDefault(false),
                      )
                      else -> result.notImplemented()
                  }
              }
      }

      private fun sendFile(path: String, text: String, phone: String?): Boolean {
          val intent = Intent(Intent.ACTION_SEND)
              .setType("application/pdf")
              .putExtra(Intent.EXTRA_STREAM, FileProvider.getUriForFile(this, "$packageName.whatsapp", File(path)))
              .putExtra(Intent.EXTRA_TEXT, text)
              .addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
          if (phone != null) intent.putExtra("jid", "$phone@s.whatsapp.net")
          return listOf("com.whatsapp.w4b", "com.whatsapp").any { app ->
              runCatching { startActivity(Intent(intent).setPackage(app)) }.isSuccess
          }
      }
  }
  ```

  `any` stops at the first package that starts. `runCatching` turns `ActivityNotFoundException`, a
  `SecurityException` and `getUriForFile`'s `IllegalArgumentException` into `false`. `packageName` equals
  `applicationId`, because the build sets no suffix. `startActivity` moves `EXTRA_STREAM` into `ClipData` for
  `ACTION_SEND`, so the read grant reaches WhatsApp.
- **`AndroidManifest.xml`:** a `<provider>` inside `<application>`. `<queries>` is unchanged (D12).

  ```xml
  <provider
      android:name="androidx.core.content.FileProvider"
      android:authorities="${applicationId}.whatsapp"
      android:exported="false"
      android:grantUriPermissions="true">
      <meta-data
          android:name="android.support.FILE_PROVIDER_PATHS"
          android:resource="@xml/whatsapp_paths" />
  </provider>
  ```

- **`android/app/src/main/res/xml/whatsapp_paths.xml`** (new): `<paths>` with one
  `<cache-path name="whatsapp" path="whatsapp/" />`.
- **Gradle:** no change (D14).

### Base (`lib/core/`, `lib/app/`, `pubspec.yaml`)

- **`lib/core/presentation/utils/whatsapp_sending.dart`** (new), beside `url_launching.dart`. It sits there because it
  shows a snackbar and reads l10n, which `core/utils/` never does.

  ```dart
  Future<void> sendOnWhatsapp(
    BuildContext context, {
    required Future<Uint8List> pdf,
    required String fileName,
    required String text,
    String? phone,
  })
  ```

  It:
  1. reads `context.l10n.genericError` before any await;
  2. creates `<temp>/whatsapp/` and writes `await pdf` to `fileName` in it;
  3. calls `sendFile` with `whatsappNumber(phone)`;
  4. on anything but `true` (D13), shares the file and text through share_plus;
  5. catches anything thrown and shows `genericError` while mounted.

  **My call:** it takes the PDF as a future, so 08 passes its `_pdf` and 07 passes `buildStatementPdf(…)`, and a PDF
  that fails lands in the same error path.
- **`lib/core/utils/whatsapp.dart`:** `whatsappUri` goes, and `whatsappNumber` stays.
- **`lib/app/theme/app_icons.dart`:** a second family constant, `_brands = 'FontAwesomeBrands'`; `whatsapp` replaces
  `message`, and `print` goes.
- **`lib/app/config/licenses.dart`:** `registerLicenses()` also yields `FONT_AWESOME_LICENSE.txt` as `Font Awesome`.
- **`pubspec.yaml`:** the `FontAwesomeBrands` family and the licence asset (D22).
- **`test/support/pump_app.dart`:** `loadAppFonts()` also loads `FontAwesomeBrands`, so the gallery and widget tests
  draw the real glyph, as they draw Lucide's.

### Kit change

`FormFooter` gains `final AppTone? primaryTone`, which it passes to the primary `CustomElevatedButton`'s `tone`. A
filled button with a tone already fills `solid` under `onSolid`. The kit's three steps for a change apply:
- widgets.md's catalogue line adds `primaryTone`;
- the gallery's footer sample uses it (D22);
- `form_footer_test` pins it.

Nothing else in the kit changes. `CustomIconButton`'s filled style with a tone, `AppBottomSheet`, `DividedList` and
`AppListTile` draw the rest as they stand.

### Statement (07): `lib/features/debts/`

- **`model/statement.dart`:** `allInvoices` (D19).
- **`view_model/statement_state.dart`:** `StatementSend`, plus `StatementLoaded`'s `send`, `full`, `invoices`,
  `sendFailure` and `isSending`, all in `props` (D19).
- **`view_model/statement_cubit.dart`:** the `sales` field, `send({required bool full})`, `done()`, and the held
  fields kept across statement emissions (D19).
- **`debts_di.dart`:** `StatementCubit(repository: sl(), sales: sl())`.
- **`view/statement_view.dart`:**
  - the green button after the dial (D16);
  - the tap: the sheet, or nothing to ask at 0, then `send(full:)`;
  - the `BlocListener` (D19). On `ready` it reads the Arabic lookup, the shop (`SettingsCubit`, D8) and the title,
    then calls `sendOnWhatsapp(context, pdf: buildStatementPdf(…), fileName: '$title ${AppFormat.fileDate(today)}.pdf',
    text: statement.whatsappMessage(ar, shopName), phone: statement.customer.phone)` and then `done()`.

  The `url_launching` import stays for the dial, and the `whatsapp.dart` import goes.
- **`view/widgets/statement_send_sheet.dart`** (new): `showStatementSendSheet` (D16).
- **`view/widgets/debt_text.dart`:** `StatementText.whatsappMessage(ar, shopName)` picks `whatsappStatement` or
  `whatsappStatementSettled` by `remaining.isZero`, with both names isolated.
- **`view/statement/statement_pdf.dart`** (new): `buildStatementPdf` (D17).

It imports:
- sales' `model/invoice.dart`, `data/sales_repository.dart` (in the Cubit) and `view/invoice/pdf_parts.dart`;
- settings' `model/shop_settings.dart`.

### Invoice (08): `lib/features/sales/`

- **`view/invoice/pdf_parts.dart`** (new) and **`view/invoice/invoice_pdf.dart`:** the move (D18).
- **`view/invoice_view.dart`:** the footer, `_sendWhatsapp` and `_sending` (D20); «مشاركة»'s file name (D14); no
  `actions`; no `_print`. The imports of `whatsapp.dart`, `url_launching.dart` and `custom_icon_button.dart` go, and
  `app_tone.dart` and `whatsapp_sending.dart` come in.
- **`view/widgets/sale_text.dart`:** `InvoiceText.whatsappMessage(ar, shopName)` takes the new copy and placeholders
  (D21), with the customer's name and the shop isolated.

`InvoiceCubit`, its state, the repository and `getInvoice` are unchanged.

### Strings

The Arabic template (with descriptions) and English. The three message keys and the PDF's totals are customer-facing
and only ever used in Arabic, but every key has both languages. New keys go right after `whatsappDebtInvoice`, which
keeps them beside the WhatsApp keys and clear of #26–#28's appends. Run `flutter gen-l10n` afterwards.

| Key | Arabic | English | Change |
|---|---|---|---|
| `whatsapp` | واتساب | WhatsApp | description only |
| `whatsappSendTitle` | تبعت إيه على واتساب؟ | What to send on WhatsApp? | new |
| `whatsappSendOpen` | الفواتير اللي عليه | Invoices still owed | new |
| `whatsappSendFull` | كشف حساب كامل | Full statement | new |
| `whatsappStatement` | أهلًا يا {name}، ده كشف حسابك عند {shop}. المتبقي عليك {amount} ج.م | Hello {name}, here is your statement at {shop}. You owe {amount} EGP | copy |
| `whatsappStatementSettled` | أهلًا يا {name}، ده كشف حسابك عند {shop}. حسابك خالص | Hello {name}, here is your statement at {shop}. Your account is settled | new |
| `whatsappInvoice` | أهلًا يا {name}، دي فاتورتك رقم {number} من {shop}. الإجمالي {total} ج.م | Hello {name}, here is your invoice {number} from {shop}. Total {total} EGP | copy, placeholders |
| `whatsappDebtInvoice` | أهلًا يا {name}، دي فاتورتك رقم {number} من {shop}. الإجمالي {total} ج.م، والباقي عليك {remaining} ج.م | Hello {name}, here is your invoice {number} from {shop}. Total {total} EGP, and you still owe {remaining} EGP | copy, placeholders |
| `statementTotalInvoices` | إجمالي الفواتير | Invoices total | new |
| `statementTotalPaid` | إجمالي المدفوع | Total paid | new |
| `statementTotalRemaining` | إجمالي المتبقي | Total left to pay | new |
| `invoicePrint` | طباعة | Print | removed |

**Placeholder order is binding.** It is the sentence order:
- `whatsappStatement(name, shop, amount)`, unchanged;
- `whatsappStatementSettled(name, shop)`;
- `whatsappInvoice(name, number, shop, total)`;
- `whatsappDebtInvoice(name, number, shop, total, remaining)`.

`number` is an `int` with no example; the rest are `String`s with the examples «أحمد سعيد», «محل الجنزوري للزيوت» and
«1,300».

**Descriptions:**
- `whatsapp`: "The WhatsApp button: the tooltip of 07's app-bar button and the label of 08's footer button".
- `whatsappSendTitle`: "Title of 07's sheet that asks what to send on WhatsApp".
- `whatsappSendOpen`: "07's WhatsApp sheet: a PDF of the invoices still owed, with their lines, what was paid and
  what remains".
- `whatsappSendFull`: "07's WhatsApp sheet: a PDF of every invoice, paid-off ones too, and every payment".
- `whatsappStatement`: "Caption of the statement PDF sent on WhatsApp, always Arabic: a greeting with the customer's
  name, the shop, what they owe now".
- `whatsappStatementSettled`: "Caption of the statement PDF sent on WhatsApp when nothing is owed, always Arabic".
- `whatsappInvoice`: "Caption of a cash invoice's PDF sent on WhatsApp, always Arabic: a greeting, the number, the
  shop, the total".
- `whatsappDebtInvoice`: "Caption of a آجل invoice's PDF sent on WhatsApp, always Arabic: as for cash, plus what
  remains".
- `statementTotalInvoices`, `statementTotalPaid` and `statementTotalRemaining`: "The statement PDF's closing totals
  (always Arabic): every invoice's total / everything paid / everything left to pay".

**Copy:**
- **«أهلًا يا {name}، ده كشف حسابك عند {shop}. المتبقي عليك {amount} ج.م»** is the user's example. The invoice
  sentence follows it in the same voice: «دي فاتورتك رقم … من …», and «من», not «عند», because an invoice comes from
  the shop.
- **«والباقي عليك»** is the second person of the PDF's «الباقي آجل».
- **«حسابك خالص»** echoes 07's «خالصة».
- **The sheet:** «تبعت إيه على واتساب؟» is the app's Egyptian voice addressing the seller, as «حاول تاني» does.
- **The PDF titles** reuse `openInvoicesHeader` and `statementTitle`.

**Reused:** `statementTitle`, `openInvoicesHeader`, `invoiceCustomer`, `invoiceDate`, `invoiceTitle`, `plateLabel`,
`saleBadgePaidOff`, `saleLineProduct`, `saleLineQuantity`, `invoicePrice`, `total`, `invoicePaid`, `newSaleRemaining`,
`paymentsHeader`, `currencySymbol`, `invoiceThanks`, `invoiceShare`, `appTitle` and `genericError`.

### Rules and docs

These are the implementation's edits. This commit changes the spec only.

| File | Change |
|---|---|
| `CLAUDE.md` | **The WhatsApp bullet** is rewritten. 07 and 08 send a PDF with a short Arabic caption into the customer's chat through `sendOnWhatsapp` (`core/presentation/utils/whatsapp_sending.dart`) and `MainActivity`'s `com.flutterknights.oil/whatsapp` channel: `ACTION_SEND` with a `FileProvider` URI and WhatsApp's `jid` extra, Business first, falling back to the share sheet. 07 asks which statement (open or full) unless nothing is owed, and `buildStatementPdf` (`debts/view/statement/`) uses the invoice's `pdf_parts.dart`. The icon is Font Awesome's. **The invoice bullet** reads "previews it, shares it and sends it on WhatsApp, the same bytes", with no print. **The `url_launcher` bullet** says "for 07's dial", without the wa.me sentence. **The share_plus line:** "in `export_card.dart` and `whatsapp_sending.dart`". **The debts bullet:** `StatementCubit` reads `SalesRepository.getInvoice` for 07's PDF, and debts imports sales' `Invoice`, `SalesRepository` and `pdf_parts.dart`. **The fonts bullet:** Font Awesome Free 6.7.2's brands font is vendored for one glyph, with its licence. **Not built yet:** "WhatsApp sends text only…" becomes "WhatsApp sends from 07 and 08 only: nothing from 06, in bulk, on a schedule or without the seller's tap (WhatsApp spec, Revision Out)". "Thermal printing stays deferred" becomes "08 does not print: the shop has no printer" |
| `architecture.md` | **Imports across features:** debts imports sales' `Customer` and `Invoice` and `SalesRepository` (in `StatementCubit`). As the one exception for view code, it also imports `view/invoice/pdf_parts.dart`, in `statement_pdf.dart` only (D18). "A ViewModel may take several features' repositories" adds `StatementCubit`. **The settings paragraph:** debts imports `SettingsCubit` (07's message and PDF header) and `ShopSettings` (`statement_pdf.dart`) |
| `state-management-patterns.md` | **The `ExportCubit` paragraph** adds `StatementCubit.send`, the same shape: `StatementLoaded.send`, the listener's send from `ready`, then `done()`, with statement emissions keeping the held fields. **The `SettingsCubit` line's** "the WhatsApp messages on 07 and 08" adds "and the statement PDF's header" |
| `localization.md` | **"The invoice PDF"** becomes "The invoice and statement PDFs": the statement is always Arabic too, follows the same rules, and its later pages' header is the title, «·» and the name as pieces. The `pdfText` path is unchanged. **"The WhatsApp messages"** is rewritten: they are the PDFs' captions, Arabic through the lookup and never `pdfText`; every message opens with «أهلًا», so both names keep their isolates; a zero balance has its own key; cash and آجل are two keys. The `whatsappUri` bullet and the bare-shop note go |
| `theming.md` | **Fonts:** Font Awesome Free 6.7.2's `fa-brands-400.ttf` is vendored, byte-identical, for the one WhatsApp glyph, with `FONT_AWESOME_LICENSE.txt` registered as Lucide's licence is. **Icons:** every codepoint comes from Lucide except `AppIcons.whatsapp`, which is Font Awesome's `whatsapp` (`0xf232`). **The document builders:** `pdf_parts.dart` replaces `invoice_pdf.dart` as the file that converts `AppColors` for both PDFs |
| `widgets.md` | **The catalogue:** `FormFooter` adds `primaryTone`. **Tone meanings:** a new row, "WhatsApp: 07's button, 08's «واتساب» and the send sheet's icon" → `success` |

### Testing

Test paths mirror `lib/`.

**The file write is real.** `sendOnWhatsapp` writes the file before it calls the channel. So every test that reaches
the channel, the success case included, mocks path_provider (`mockShare` in `test/support/export.dart` does it), and
settles with `settleShare`'s loop of real time in `tester.runAsync` and `pump`. That loop waits until the WhatsApp
channel or the share has a call.

**Builder check (2026-10-18):** `mockShare`/`settleShare` cover path_provider and the share channel only; the native
`com.flutterknights.oil/whatsapp` channel is mocked nowhere. The plan adds a `mockWhatsapp` helper (new
`test/support/whatsapp.dart`) that records every `sendFile` call and returns a configurable reply (`true`, `false`, or
a thrown `PlatformException`/`MissingPluginException`). Success-path tests pass the helper's calls list to
`settleShare`; fallback tests pass the share calls list. The `com.whatsapp.w4b`/`com.whatsapp` choice and the real
`jid`/caption behaviour stay phone checks.

**Exact strings:** messages compare with `equals`, never `contains`, as before. Isolation marks are written as
`⁨` and `⁩`.

| Test | Asserts |
|---|---|
| `test/core/presentation/utils/whatsapp_sending_test.dart` (new) | **A `true` reply:** one `sendFile` call. Its `path` ends `/whatsapp/فاتورة 1065.pdf` and the file holds the bytes, its `text` is exact, its `phone` is `201012345678`, and nothing is shared. **No usable phone:** a null phone or «-» sends `phone: null`. **Fallback:** a `false` reply, a `PlatformException` and no handler (`MissingPluginException`) each share `paths` [that file] with `mimeTypes` [`application/pdf`] and the text. **Errors:** a `pdf` future that throws, or a share that throws, shows «حصلت مشكلة، حاول تاني», and a throwing PDF makes no channel call. **Overwrite:** a second send under the same name overwrites the file |
| `test/core/utils/whatsapp_test.dart` | The `whatsappNumber` group is unchanged; the `whatsappUri` group goes |
| `test/app/theme/app_icons_test.dart` | The Lucide list loses `print` and `message`. A separate test pins `AppIcons.whatsapp`: codepoint `0xf232`, family `FontAwesomeBrands`, no package, and it does not mirror in Arabic |
| `test/app/config/licenses_test.dart` | A `Font Awesome` entry whose text contains `SIL Open Font License, Version 1.1`; Lucide's entry stays |
| `test/core/widgets/form_footer_test.dart` | `primaryTone: AppTone.success` fills the primary `green700` with a white label and icon; without it, the primary keeps the theme's colour |
| `test/features/debts/model/statement_test.dart` (new or extended) | `allInvoices` merges open and paid-off invoices oldest first, and by id within the same second |
| `test/features/debts/view_model/statement_cubit_test.dart` | **Open:** `send(full: false)` reads the open invoices in order, then emits `inProgress`, then `ready` with them and `full` false. **Full:** `send(full: true)` reads every invoice oldest first. **Failure:** a `Left` emits `failed` with its failure and reads no further. **Busy:** a send while `inProgress` or `ready` reads nothing. **Done:** `done()` returns to `idle` with no invoices. **Emissions:** a statement emission during a send keeps `send`, `full` and `invoices`. **Closed:** after `close`, a send emits nothing |
| `test/features/debts/view/widgets/statement_send_sheet_test.dart` (new) | The title and the two rows in both languages. Each row pops `false` or `true`; dragging the sheet away returns null. `expectMeetsGuidelines` in both languages |
| `test/features/debts/view/widgets/debt_text_test.dart` | `whatsappMessage(ar, 'زيوت التحرير')` for «أحمد سعيد». Owing 1,300 gives exactly `'أهلًا يا ⁨أحمد سعيد⁩، ده كشف حسابك عند ⁨زيوت التحرير⁩. المتبقي عليك 1,300 ج.م'`; with piasters, «1,300.50». At zero it gives `'أهلًا يا ⁨أحمد سعيد⁩، ده كشف حسابك عند ⁨زيوت التحرير⁩. حسابك خالص'` |
| `test/features/sales/view/widgets/sale_text_test.dart` | **Cash:** exactly `'أهلًا يا ⁨أحمد سعيد⁩، دي فاتورتك رقم 1065 من ⁨زيوت التحرير⁩. الإجمالي 3,090 ج.م'`. **Part-paid آجل:** the same, then `، والباقي عليك 2,090 ج.م`. **Fully paid آجل:** still `، والباقي عليك 0 ج.م`. No «المدفوع» |
| `test/features/debts/view/statement/statement_pdf_test.dart` (new) | It reads page boxes, colours, sizes and text objects, as `invoice_pdf_test` does. **Open mode:** two open invoices make one A5 page that draws green (paid), red (remaining) and one 14-point total. **Full mode:** for a statement with a paid-off invoice and payments, it draws more text than open mode of the same statement. **Many lines:** the PDF runs onto more A5 pages, each later page with the grey header (`grey500`) and the band (`grey050`). **Totals:** the closing totals never split across pages, as the invoice's "keep the three totals on one page" test checks. **No shop:** the header is the invoice's fallback |
| `test/features/sales/view/invoice/invoice_pdf_test.dart` | Unchanged and passing; it pins the move to `pdf_parts.dart` |
| `test/features/debts/view/statement_view_test.dart` | **The button:** the fake Cubit records `send(full:)` and `done()` and pushes states. «واتساب» is the filled success button after «اتصال» (tooltips in tree order). It shows with no phone and with «-», and loading and error show none. **Sending:** while `isSending` the button is disabled. **Choosing:** owing, a tap opens the sheet; «الفواتير اللي عليه» sends `send(full: false)`, «كشف حساب كامل» sends `send(full: true)`, and dismissing sends nothing. At zero a tap sends `send(full: true)` with no sheet. **`ready`, open, today 18 Oct 2026:** `sendFile` with a path ending «/whatsapp/الفواتير المفتوحة 18-10-2026.pdf», the exact message naming «زيوت التحرير», and phone `201012345678`, then `done()`. **`ready`, full:** «كشف حساب 18-10-2026.pdf». **At zero:** the settled message. **No phone:** `phone: null`. **English UI:** the sheet reads «What to send on WhatsApp?», «Invoices still owed» and «Full statement», while the file name and the message stay Arabic. **`SettingsLoading`:** the message names «محل الجنزوري للزيوت». **`failed`:** the failure's localized message, and nothing is sent. **A `false` reply:** the share opens with the same file and text. **Layout:** at 320 × 640 and 1.3× text, in both languages, both buttons show and `expectMeetsGuidelines` passes |
| `test/features/sales/view/invoice_view_test.dart` | **Footer:** «واتساب» is the primary, with `AppIcons.whatsapp` on `green700`, and «مشاركة» the secondary. No «طباعة» and no `AppIcons.print`; the app bar has no action; loading and error show no footer. **آجل, «01012345678»:** a tap on «واتساب» calls `sendFile` with a path ending «/whatsapp/فاتورة 1065.pdf» whose bytes equal the previewed PDF and «مشاركة»'s, with the exact آجل message and phone `201012345678`. **Cash:** the cash message. **No phone:** `phone: null`. **While sending:** «واتساب» spins and «مشاركة» is disabled; afterwards both are enabled. **A failed PDF:** the error snackbar, with no channel call. **A `false` reply:** the share opens with the file and text. **«مشاركة»** shares «فاتورة 1065.pdf». **English:** the label is «WhatsApp» and the message stays Arabic. **Settings loading:** «محل الجنزوري للزيوت». **Layout:** 320 wide at 1.3×, `expectMeetsGuidelines` |
| `test/app/gallery/gallery_view_test.dart` | Unchanged and passing with the new footer sample |

**By eye:** no test sees a dropped glyph (localization.md). Render each statement mode with `pdftoppm` and look at it
before the PR.

### Phone checks

These are the user's, on `test` after the merge. The plan builds no APK and runs no device (the brief), so these are
also the first time the Kotlin and the manifest compile.

1. **Build:** `flutter run` compiles `MainActivity.kt` and merges the manifest without errors. In a release build the
   WhatsApp glyph still draws, so the font subset kept it.
2. **Both apps:** on 08, a آجل invoice whose customer has «010…» opens WhatsApp Business on that chat. «فاتورة
   1065.pdf» is attached and the message is its caption. Send delivers both, and the PDF opens and matches the
   preview.
3. **Business disabled** (Settings → Apps → Disable): the same opens in WhatsApp.
4. **WhatsApp disabled, Business enabled:** it opens in Business.
5. **Both disabled:** the share sheet opens with the PDF and the message.
6. **No phone** (a cash invoice to a new customer): WhatsApp opens its chat picker with the document. After a chat is
   picked, the caption is there.
7. **A number not on WhatsApp** (for example «0223456789»): note what WhatsApp shows. The app shows nothing.
8. **07 owing:** the sheet works in both languages, and each option sends its PDF. Open both PDFs and check that they
   are A5 and the Arabic is shaped, with:
   - the header;
   - each invoice's lines, what was paid and what remains;
   - in the full one, «خالصة» on paid-off invoices and the payments with their dates;
   - the totals.
9. **07 at zero:** after a collection clears the balance, a tap shows no sheet and sends the full statement with «…
   حسابك خالص».
10. **A long statement:** later pages carry «كشف حساب · name» and the band, and no line or invoice heading is split.
11. **The caption** reads right to left with no visible marks around the names, in a WhatsApp set to English too.
12. **Again:** back out of WhatsApp without sending, then send again. The same chat opens, and the file is
    overwritten.
13. **«مشاركة»** still shares «فاتورة 1065.pdf».
14. **The unofficial parts:** if WhatsApp ignores `jid` (it shows the picker even with a phone) or drops the caption,
    write it down.

### Out

This replaces the Out list above.

- Sending without the seller's tap, and the WhatsApp Business API.
- Bulk or scheduled reminders, and sending from 06.
- An image instead of a PDF.
- Printing: the shop has no printer.
- Cash sales on a statement (D16).
- Choosing between WhatsApp and Business per send (D12 picks).
- A period for the statement: it covers everything to date.
- Which invoices each payment went to, in the PDF.
- Knowing whether the seller pressed send.
- Cleaning old PDFs out of the cache folder (D14).
- As before: repairing typed numbers beyond D2, any local form but Egypt's mobile, storing the phone a sale was made
  with, and editing a customer's phone.

### Risks

- **The unofficial route.** `jid` is not a documented WhatsApp extra. If WhatsApp ignores it, the picker opens. The
  send still works, and no fallback runs, because the launch succeeded. If WhatsApp drops `EXTRA_TEXT` on a document,
  the PDF arrives without its caption. Only the phone run can see either.
- **The first compile is the user's.** CI runs analyze and test and builds no APK, and the plan builds none. A Kotlin
  error or a manifest-merge error first appears at the user's `flutter run` on `test`.
- **Package visibility (D12).** If the reading is wrong, every send opens the share sheet. The fix is `<queries>`
  `<package>` entries for both apps.
- **One read per invoice (D19).** A customer with very many آجل invoices waits longer for the full statement. The
  button stays disabled meanwhile.
- **The band over payments.** A later page that holds only payments still repeats the band, whose columns the
  payment rows do not use. Accepted.
- **The trademark.** The logo is Meta's. Font Awesome's licence covers the font, and its brand clause allows the use
  D22 makes.
- **Isolation marks in a caption.** The old Risks entry still applies. The tests pin the marks.
- **Merging with #26–#28 on `test`:**
  - These files will likely conflict: `AppIcons` and `app_icons_test`, the ARBs and `lib/l10n/gen/`, `pubspec.yaml`
    (fonts and assets), the gallery, `FormFooter`, and `AndroidManifest.xml`, where #28's scanner may add a camera
    permission.
  - Resolve the ARBs, then rerun `flutter gen-l10n`.

### Flagged for the user

**Builder check (2026-10-18):** a fresh reader kept every recommended option below under the user's standing
pre-approval — #1 the filled white-on-green button, #2 the button shows without a phone, #3 «حسابك خالص» at zero, #4
08's greeting-and-shop caption, #5 the Arabic file names, #6 the statement-PDF layout, #7 no `<queries>` entries — and
confirmed #8 and #9. The items are left as written below for the user's eye.

1. **The green** (D22). Chose a filled green control with the logo in white, on both screens. The alternative is a
   green logo on a light control. Which does the user mean by "in green"?
2. **The button without a phone** (D15). It shows, and WhatsApp asks which chat. Hide it instead?
3. **At zero** (D21): «… حسابك خالص» instead of «المتبقي عليك 0 ج.م». Is that wording right?
4. **08's message** (D21) greets the customer and names the shop, beyond the number, total and remaining the user
   listed, and drops «المدفوع». Is that right?
5. **File names** (D14). The files are named in Arabic, and «مشاركة»'s file is renamed from `invoice-1065.pdf` to
   «فاتورة 1065.pdf».
6. **The statement PDF** (D16, D17):
   - the plate in each heading;
   - payments shown as date and amount only;
   - full mode oldest first, with «خالصة» inline;
   - cash sales not on it, which the code decides.
7. **No `<queries>` entries** (D12), against the brief's direction. The phone run decides.
8. **The first compile** of `MainActivity.kt` and the manifest happens on the user's machine.
9. **The version:** Font Awesome 6.7.2 is pinned, as asked, although 7.x is current.
