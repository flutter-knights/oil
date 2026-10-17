# WhatsApp — Design

**Date:** 2026-10-17
**Status:** Approved 2026-10-17 (the brief's decisions, and every open question settled with its recommended answer, as
the user authorized). Builder-checked 2026-10-17. Its answers and calls are marked "builder check" where they land.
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

## Scope

**In:** `whatsappNumber` and `whatsappUri`; `AppIcons.message`; the customer's phone on `Invoice`; the two messages
and their helpers; the actions on 07 and 08; strings in both languages; rule and doc updates; tests.

**Out:**
- Attaching the PDF to the chat. That needs an unofficial intent; «مشاركة» already offers WhatsApp as a share target.
- The WhatsApp Business API, and sending without the seller's tap.
- Bulk or scheduled reminders.
- Sending from the debts list (06).
- Editing the message inside the app. WhatsApp lets the seller edit it before sending.
- Repairing typed numbers beyond D2: «+20 010…» or a 10-digit «10…» with its 0 dropped.
- Any country's local form other than Egypt's mobile.
- Storing the phone a sale was made with: an invoice uses the customer's current phone.
- Editing a customer's phone (no frame).
- A manifest change (D1).

## Decisions

### D1 — wa.me through `launchExternalUri`, no manifest change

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

`Uri whatsappUri(String number, String text)` in the same file returns
`Uri.parse('https://wa.me/$number?text=${Uri.encodeComponent(text)}')`.

It does not use `Uri.https(…, {'text': …})`, because `queryParameters` writes a space as `+`. wa.me's documented form
is percent-encoding (`%20`, with `%0A` for a new line). Both 07 and 08 call it, so the encoding is written once.
`Uri.encodeComponent` also encodes `&`, `#`, `+`, `?`, `=` and `%`, so a name holding one arrives whole.

**Answered (builder check):** the wa.me address is a literal inside `whatsappUri`, not in
`core/network/api_constants.dart`. That rule is for an `ApiClient`'s endpoints (architecture.md), and 07 already builds
its `tel:` URI inline.

### D4 — Always Arabic, through the PDF's lookup, not through `pdfText`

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

Each message is one ARB string, with its lines joined by `\n` inside it. A translator sees the whole message, as each
`collectionSaved*` key holds one whole sentence (debts spec).

A cash invoice and a آجل invoice are two keys, not one key with optional lines. A throwaway `flutter gen-l10n` run on
Flutter 3.44.6, in a scratch project, emitted the `\n` and an `int` placeholder cleanly.

### D6 — Statement (07)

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

The message names the shop as the invoice header does: `context.read<SettingsCubit>().state.settings?.shopName`, or
`ar.appTitle` («محل الجنزوري للزيوت») while settings have not loaded (settings D6).

It is read inside the tap handler, not in `build`, so a test that does not tap needs no `SettingsCubit`. Nothing edits
settings while 07 or 08 is open, because both cover the tab bar.

This adds one import edge: debts → settings, which is `SettingsCubit` in `StatementView`. It follows the one-way order
home → debts → sales → products → settings, and settings D2's exception ("any view may read an app-scoped Cubit").
Sales already imports it in `InvoiceView`.

### D9 — The icon

`AppIcons.message`, Lucide `message-circle`, codepoint `0xe116` from `lucide_icons_flutter` 3.1.20's
`assets/codepoints.json`, as theming.md requires.

The glyph already ships: `assets/fonts/Lucide.ttf` is byte-identical to that package's `lucide.ttf`. So this adds no
brand asset, no icon package and no font. The brief allowed "an existing AppIcons or Material chat icon". No existing
entry means a message (`phone` dials, `share` is «مشاركة»), and theming.md forbids `Icons.*`, so the codepoint becomes
one `static const` entry.

The name follows its meaning, as theming.md asks, not the brand. The entry sits right after `phone`, here and in
`app_icons_test`'s list, so #28's likely appended scan icon does not conflict.

### D10 — Failure

- **No WhatsApp:** wa.me opens in the browser, which offers to install WhatsApp. That is acceptable and needs no
  handling.
- **Nothing can open the link:** the native `launchUrl` catches `ActivityNotFoundException` and returns false, and
  url_launcher_android's Dart side then throws `PlatformException(ACTIVITY_NOT_FOUND)`. `launchExternalUri`'s
  `catchError` turns that into the generic error, as it does for the dial (debts D8).

## Base (`lib/core/`, `lib/app/`)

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

1. **The number:** «01…» becomes «201…», and «+20 …» and «0020…» arrive as «20…». Spaces and dashes are gone. An
   empty or digit-less phone hides the action and never opens `wa.me/`.
2. **The encoding:** spaces are `%20` and new lines `%0A`, never `+`. Arabic arrives whole in WhatsApp.
3. **The language:** the message is Arabic in the English UI, and «الجنزوري» keeps its dotted «ي» (no `pdfText`).
4. **When the action shows:** 07 needs a usable phone and something owed. 08 needs a usable phone, and a cash sale
   qualifies too (D7).
5. **The shop name:** the stored name, or `appTitle` before settings load, read on tap.

## Risks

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
