---
description: Localization rules — Arabic primary, gen-l10n, RTL and directional widgets
paths: ["lib/**/*.dart", "lib/l10n/**/*.arb"]
---

# Localization

Ported from `wakil/mobile/.claude/rules/localization.md` on 2026-09-26 and adapted: oil
generates with **`flutter gen-l10n`**, not `flutter_intl`/`intl_utils`. The RTL and directional
sections carry over unchanged — they are framework facts, not tooling choices.

- Arabic is the primary locale. RTL support is required, not optional.
- Every user-facing string is localized. **Inside a `build` method, use `context.l10n.key`.**
- `lib/l10n/arb/app_ar.arb` is the template and carries the `@key` descriptions.
  `app_en.arb` carries translations only.
- Regenerate with `flutter gen-l10n` after editing an ARB file. Generated output under
  `lib/l10n/gen/` **is committed**, so `flutter analyze` is clean on a fresh clone.
- Pure-Dart values a Cubit emits (`FieldError`, `Failure`) are localized by
  extensions in `lib/core/presentation/utils/enum_localization.dart` with the signature
  `String localized(AppLocalizations l10n)` — never a global accessor.
- The debug-only gallery's sample data is the one exemption from "every string is localized";
  its kit labels still come from l10n.

## Why oil has no `S.current` hazard

Wakil's rule spends most of its length on `S.of(context)` versus `S.current`, because
`flutter_intl` exposes a global `S.current` that registers no `Localizations` dependency. A
`const` page builder short-circuits `Element.updateChild`, so `S.current` text freezes in the
old language until something else rebuilds it.

**`gen-l10n` exposes no global equivalent**, so that entire bug class is unreachable here by
construction. `AppLocalizations.of(context)` — wrapped as `context.l10n` — always takes the
dependency. Do not add a global string accessor to "make it convenient"; that would reintroduce
exactly the hazard wakil had to document its way around.

The underlying framework fact still matters when you reach for `const`: an `InheritedWidget`
dependency is what crosses the `const` barrier, because `InheritedElement.notifyClients` marks
dependents dirty directly instead of walking the tree.

- Never build a `late final` config from localized strings in `initState` — it is assigned once
  and can never re-localize. Use a getter so labels are composed on access.
- Strings needed outside a widget (a Cubit, `core/utils`, a `Failure`) must be passed a
  `BuildContext`-derived value by the caller, or the Cubit emits a key and the View resolves it.
  A Cubit must not import `AppLocalizations` — see `architecture.md`.

## RTL

- `EdgeInsetsDirectional`, not `EdgeInsets`, whenever a value differs per side.
- `PositionedDirectional`, not `Positioned` with `left`/`right`.
- `AlignmentDirectional.centerStart`, not `Alignment.centerLeft`.
- Write children in **logical order, never visual order.** A Figma export lists RTL rows
  right-to-left because that is paint order; transcribing that into Dart double-flips it and
  reverses the row in English. Write Home first and let `Directionality` do the rest.

## Directional icons mirror themselves

Icons come from `AppIcons`, whose directional entries (`back`, `forward`) set
`matchTextDirection: true`, so they flip under RTL; `test/app/theme/app_icons_test.dart` pins it.

**NEVER** wrap one in a
`Directionality.of(context) == TextDirection.rtl ? chevron_left : chevron_right` ternary — that
double-flips it and points the arrow the wrong way in Arabic. Never use `AppIcons.forward` for
back navigation.

## Numbers and dates

All number and date formatting goes through `core/utils/app_format.dart`. No screen calls
`NumberFormat` or `DateFormat` directly.

The design renders Arabic month and day names with **Latin** digits (`12,400`,
`الجمعة 25 سبتمبر 2026`). `intl` alone resolves `ar` to the `latn` numbering system, but from
Flutter 3.47 `GlobalMaterialLocalizations` loads its own Arabic date symbols, whose digits are
Arabic-Indic, so every `AppFormat` date builds its `DateFormat` with `useNativeDigits = false`
(`_latin`); `app_format_test.dart` loads Flutter's symbols first to pin it. `AppFormat` pins an explicit
`EEEE d MMMM y` pattern — the `yMMMMEEEEd` skeleton inserts a comma the design does not have.

- Every amount goes through `AppFormat.money(Money)` (`MoneyText` does it). A negative carries
  U+200E so its sign stays on the left in RTL.
- A sale's date on a statement card or a paid-off row is `AppFormat.dayMonthYear`
  («12 سبتمبر 2026»). A payment's day, and a sale's day on 07b's rows, go through
  `relativeDay(l10n, languageCode, day, today:)` in `core/presentation/utils/relative_day.dart`:
  «النهارده», «امبارح», else `AppFormat.dayMonth` («15 سبتمبر»). 02's `DayNavigator` and the
  debts screens share it; it sits beside `enum_localization.dart` because it reads
  `AppLocalizations`, which `core/utils/` never imports.
- A reminder's due day and a supplier's day go through `AppFormat.dayMonthFrom(day, languageCode, from:)`,
  which adds the year when the day falls in another year than `from`: the change day on 03 and the sheet,
  the sale's day on 08, today in the caption and on suppliers. So a «سنة» reminder never reads like today.
- A period on «الأرباح» is worded by `ProfitPeriodText`
  (`lib/features/profits/view/widgets/profit_text.dart`):
  - a day as 02's navigator words it;
  - a week or a month as `periodRange` of `AppFormat.dayMonth` and `AppFormat.dayMonthYear` of its
    last day («19 سبتمبر – 25 سبتمبر 2026»), titled «الأسبوع ده», «الشهر ده», «أسبوع 12 سبتمبر» or
    `AppFormat.monthYear` («أغسطس 2026»).

  Both pieces are Arabic words with Latin digits, so the range needs no isolation marks.
- A backup's time is `relativeDay` and `AppFormat.time` joined by `backupWhen`
  (`lib/features/backup/view/widgets/backup_text.dart`): «النهارده 2:14 م». Home's pill shows the
  time alone for a backup today («آخر نسخة 2:14 م»), else the relative day. Drive file names use
  `AppFormat.fileStamp` (`yyyy-MM-dd_HH-mm-ss` in UTC, Latin digits) and are never shown.
- Wrap user or brand text inside a composed string in `AppFormat.isolate` — `Castrol GTX 20W-50`
  inside `… — 4 لتر` renders scrambled in RTL without it.
- Numeric input goes through `DigitsInputFormatter` (`CustomNumericInput` does it); search and
  autocomplete go through `DigitsInputFormatter.normalizeDigits`. #2's no-transliteration rule
  covers output only.
- Matching typed text against names folds both sides with `SearchText.fold`: digits to ASCII,
  Latin to lower case, أ/إ/آ/ٱ to ا, ى/ئ to ي, ؤ to و, ة to ه; tashkeel, tatweel, spaces and
  dashes dropped. `AppAutocompleteField.matches` does it.
- On input a comma groups thousands, exactly as `AppFormat` displays it; only `٫` and `.` mark
  a decimal. Mapping `,` to a decimal point turns a typed `1,300` into `1.30`.
- A whole-number field groups thousands while it is typed («1,000»); a decimal field does not. A
  Cubit reads the text with `DigitsInputFormatter.wholeNumber`, never `int.tryParse`, and a litre
  field with `millilitres`, never `double.tryParse`; both are null past nine whole digits, so a
  typed amount never overflows `Money`'s piasters and a typed litre count never overflows millilitres. An input
  formatter only sees typing, so a value a Cubit writes into a controller goes in through
  `DigitsInputFormatter.grouped`. A phone number is text and is never grouped. A number picked from the
  contacts is also written into its controller, past the formatters, so it goes through `contactPhone`
  first: ASCII digits only, `+20` read as the leading `0`.
- A barcode is text too: ASCII digits through `DigitsInputFormatter.asciiDigits`, laid out left to
  right, never grouped, and compared exactly after a trim, never folded with `SearchText`, so a
  hand-typed «٦٢٢١٢٣٤٥٦٧٨٩٠» matches a scanned «6221234567890».
- A numeric field lays out left-to-right, so a trailing `.` stays after the number in Arabic.
- Counts use ICU plurals with all six Arabic categories (`=0`, `one`, `two`, `few`, `many`,
  `other`): "فاتورتين", "3 فواتير", "11 فاتورة".

## The invoice and statement PDFs

The invoice is always Arabic: the screen hands `buildInvoicePdf` the result of
`lookupAppLocalizations(const Locale('ar'))`, whatever the app's language. Its dates are
`AppFormat.numericDate` («25/09/2026»). The statement PDF (`buildStatementPdf`, built on the same
`pdf_parts.dart`) is always Arabic the same way and follows every rule below; its later pages'
header is the title, a «·» and the customer's name as separate pieces, under the mixed-text rule.

`pdf` shapes Arabic into presentation forms and draws Cairo's glyph for each, and Cairo lacks
some: the isolated «ي» (U+FEF1), the shadda-with-vowel ligatures (U+FC5E–FC63) and the
U+2068/2069 marks `AppFormat.isolate` adds. A missing glyph drops without an error, so every
string reaches the PDF through `pdfText` (`lib/features/sales/view/invoice/pdf_text.dart`). It
drops U+2068/2069, drops every Arabic mark (U+064B–U+0652), and turns a «ي» the shaper would
isolate into «ى». `pdf` draws an isolated «ى» with Cairo's dotted «ي» glyph, so «الجنزوري» and
«مجدي» print as written.

- Never hand a `pw.Text` a string that skipped `pdfText`. It is idempotent, so a piece that
  already went through it can pass again.
- With the isolation marks gone, `pdf`'s bidi can reorder mixed Latin and Arabic. Lay a mixed
  label («Mobil Super 5W-30 — 4 لتر») and an amount with «ج.م» out as separate `pw.Text` pieces
  in a right-to-left `pw.Row`. The header's contact line does so too: the stored phone, a «·»
  padded like `pdfLineRow`'s «—», and the stored address are separate pieces, and the phone, which
  has no Arabic letter, comes first, at the right. Only the address is a `pw.Flexible`: `pdf`'s
  `Flex` splits the free width evenly between flexible children, so a flexible phone would cut
  the address to half the line. A long address wraps under itself. The name above the line is
  the stored one, as typed; `appTitle` prints only while `SettingsCubit` has not loaded.
- A piece with no Arabic letter takes `textDirection: pw.TextDirection.ltr`; otherwise a Latin
  name that wraps prints its lines in reverse order. It also takes `textAlign: pw.TextAlign.right`,
  so its wrapped lines align to the cell's start edge like the Arabic ones. The shop's name in the
  header is the one exception: it passes `align: pw.TextAlign.center`, so every line of a name
  that wraps is centred, Arabic or Latin.
- `pw.Table` places its columns left to right whatever the page's direction; only `pw.Row` and
  the other `Flex` widgets flip. Build a right-to-left table from rows.
- The layout is a `pw.MultiPage`. Wrap each line row (with its hairline) and the totals block in
  `pw.Inseparable`: a bare `pw.Column` still splits across a page break in `pdf` 3.13.1. Pages
  after the first carry a small grey «فاتورة {id}» header so a continuation sheet is identifiable,
  and repeat the grey column band under it, so their number columns stay labelled.
- No test sees a dropped glyph. When the invoice gains text, render a sample with `pdftoppm` and
  look at it.

## The spreadsheets

The export's `.xlsx` files are always Arabic too: `ExportCard` hands `exportFile` the result of
`lookupAppLocalizations(const Locale('ar'))`, so headers, sheet names and file names stay Arabic
in the English UI. A file name is the button's label and a period in Latin digits:
`AppFormat.fileMonth` for the month files («الأرباح_سبتمبر_2026.xlsx») and `AppFormat.fileDate`
for the snapshots («المخزون_25-09-2026.xlsx»; a file name cannot hold «/»).

- Unlike the PDF, text cells keep `AppFormat.isolate`'s U+2068/2069: excel_plus has no per-cell
  reading order, and a right-to-left cell shows «Mobil Super 5W-30 — 4 لتر» as «لتر Mobil Super
  5W-30 — 4» without them.
- Dates are date cells formatted `dd/mm/yyyy`, so a sheet sorts and filters by them; «الوقت» is
  text from `AppFormat.time`. Money is a number in pounds, `#,##0`, or `#,##0.00` when it has
  piasters.
- Every sheet is right to left (`isRTL`).

## The WhatsApp messages

07's and 08's WhatsApp messages are the caption under the PDF, customer-facing, so they are always
Arabic too: the send handler takes `lookupAppLocalizations(const Locale('ar'))` whatever the app's
language, and `StatementText.whatsappMessage` and `InvoiceText.whatsappMessage` build the text. The
oil-change reminder's message is the same: `ReminderText.message` (`sales/view/widgets/reminder_text.dart`)
takes the Arabic `AppLocalizations` from `sendReminder`, and 08's caption adds its reminder line,
`whatsappNextChange`, through `InvoiceText.whatsappMessage`. The reminder names the day of the last
change («يوم 29 نوفمبر», `AppFormat.dayMonth`), never a distance; 08's line gives the due day, always with «تقريبًا».

- They never pass through `pdfText`. WhatsApp draws with the phone's own fonts, so nothing is
  missing, and `pdfText` would spell «الجنزوري» «الجنزورى».
- Both names, the customer's and the shop's, keep `AppFormat.isolate`'s U+2068/2069, as the
  spreadsheets do. Every caption opens with «أهلًا», so bidi settles on right to left before it
  reaches an isolate, and no name needs to go bare. Money is `AppFormat.money` followed by «ج.م».
- Each caption is one key, one sentence. A statement at a zero balance has its own key
  (`whatsappStatementSettled`), and a cash and a آجل invoice are two keys. The `placeholders`
  order is the generated method's parameter order, so it matches the helper's call.
