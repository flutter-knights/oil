# Invoice — Design

**Date:** 2026-10-08
**Status:** Draft for review
**Issue:** #14 · branch `14-invoice-preview-print-and-share-a-sale-08` · PR → `main`
**Source design:** row 7 PDF ("الصف 7 · الأبسط + الآجل + سعر الصنف"), frame 08 (the invoice), with 02 and 03 for
how it is reached and 11 for the rules
**Builds on:** `2026-10-08-sales-and-expenses-design.md` (D1, D3, D4, D10)

## Intent

Give every saved sale its invoice: an A5 PDF the shop can look at, print and send to the customer. It closes the
gap #12 left open on purpose: 03's button returns to «حفظ وإصدار الفاتورة», and 02's invoice rows open something.

**Success:**

- Saving a sale on 03 opens that sale's invoice; back from it lands on the sales tab.
- Tapping an invoice row on 02 opens its invoice.
- The invoice screen shows the PDF as it will print. «طباعة» opens Android's print dialog on A5 and «مشاركة» opens
  the share sheet with the PDF attached.
- The printed Arabic loses no letter: «الجنزوري», «مجدي» and «علي» print whole.
- `flutter analyze` and `flutter test` are clean, CI is green, a local `flutter build apk --debug` succeeds, and the
  flow works on an Android phone.

## Scope

**In:** the invoice read and its models; the new sale's id carried to 03; `InvoiceCubit`; the invoice screen (08)
and its route; the PDF builder and the PDF text rule; opening 08 after a save and from 02's rows;
`AppListTile(showChevron:)`; `AppFormat.numericDate`; the `pdf` and `printing` packages; strings; rule and doc
updates; tests.

**Out:** the shop's phone and address (Settings, 09); thermal printing (frame 11, «مؤجّل»); an English invoice;
editing or voiding a sale; debts, home, settings, Excel, backup.

## Decisions

### D1 — One PDF, previewed

The user chose one builder over a Flutter-drawn paper plus a separate PDF. `buildInvoicePdf` makes the A5 PDF;
the screen shows it through `printing`'s `PdfPreview`; print and share hand over the same bytes. What the screen
shows is what prints, and the layout is written once.

### D2 — `pdf` and `printing`

`pdf` 3.13.1 and `printing` 5.15.1, as the kit spec chose. A dry run on Flutter 3.44.6 adds them and their
dependencies without changing any existing package (`meta` stays at 1.18.0). `printing` covers preview
(`PdfPreview`), print (`Printing.layoutPdf`, Android's print service) and share (`Printing.sharePdf`), so
`share_plus` is not added. On Android it needs minSdk 21 and compileSdk 34, inside Flutter's defaults. CI builds no
APK, so the last task runs `flutter build apk --debug` locally to prove the Gradle side.

`printing`'s public library does not export its platform interface, and importing `package:printing/src/…` breaks
the `implementation_imports` lint; tests therefore mock its method channel, `net.nfet.printing`.

A spike (a throwaway Dart package outside the repo, rendered with `pdftoppm`) showed `pdf` shapes Arabic with
Cairo, and found the gaps D3 handles. Its table came out mirrored: `pw.Table` places its columns left to right
whatever the page's direction, so the invoice builds its table from right-to-left rows.

### D3 — One text rule for what Cairo cannot draw in a PDF

`pdf` shapes Arabic into presentation forms and draws each with the font's glyph. Cairo, the app's font, lacks
U+FEF1 (the isolated «ي») and U+FC5E–FC63 (the shadda-with-vowel forms `pdf` composes), and has no glyph for the
U+2068/2069 isolation marks `AppFormat.isolate` adds. Every string reaches the PDF through one pure function,
`pdfText(String)`:

1. it drops U+2068 and U+2069;
2. it drops every Arabic mark (U+064B–U+0652), rather than only the pairs Cairo lacks;
3. it turns «ي» (U+064A) into «ى» (U+0649) where the shaper would isolate it: the next character is not in
   U+0622–U+064A (a letter or tatweel; the marks are already gone), and the one before is ء ا أ إ آ د ذ ر ز و ؤ ة
   or is not in U+0621–U+064A.

The user chose rule 3 over vendoring a fallback font. On paper the letter keeps its dots: `pdf` draws an isolated
«ى» (U+FEEF) with Cairo's «ي» glyph, so «الجنزوري» prints as written. A lone «ى» the user typed prints dotted the
same way («هدى» prints «هدي»); that is accepted. «علي», «الباقي» and «سايب» never reach rule 3, because their «ي»
joins.

### D4 — Always Arabic

The user chose an Arabic invoice whatever the app's language: the shop's customers read Arabic and frame 08 draws
only Arabic. The builder takes `lookupAppLocalizations(const Locale('ar'))`; the screen around it follows the app's
language as every screen does.

### D5 — The shop's name only

The user chose to print «محل الجنزوري للزيوت» alone for now. Frame 08's phone and address line is a placeholder,
and the store-info row that edits them belongs to Settings (09).

### D6 — What the invoice shows

As frame 08, with the sales spec's decisions kept:

- **Header block:** four grey labels, each above its value, in two rows of two — «فاتورة رقم» / «1065» at the start
  and «التاريخ» / «25/09/2026» at the end; then «العميل» / «محمد فتحي» at the start and «رقم اللوحة» / «ن ص ق 7310» at the
  end. No «#» (sales D10). The date is numeric (`AppFormat.numericDate`, Latin digits). The plate pair appears only
  when the sale has a plate (a آجل sale always has one).
- **Table:** the header band «الصنف · الكمية · السعر · الإجمالي» on grey, then one row per line, divided by
  hairlines. A container line: «Mobil Super 5W-30 — 4 لتر» and «2 جركن» (or «عبوة» for 1 L or less); a litre line:
  «Castrol GTX 20W-50 — سايب» and «6 لتر». The price is the agreed price per unit; the table's prices and line totals
  are bare numbers. No list price, discount, cost or phone (frame 08's note).
- **Totals:** «الإجمالي» in bold. A آجل invoice adds «المدفوع» (green) and «الباقي آجل» (red), even when nothing was
  paid; a cash invoice shows the total only. Each total's amount is followed by «ج.م». The colours are the app's
  `green700` and `red700`; paper is not the app's tone system, and frame 08 draws them so.
- **Foot:** «شكرًا لتعاملكم معنا» (its tanween dropped by D3's rule 2).

### D7 — Reaching the invoice

- **After saving (03):** the button reads «حفظ وإصدار الفاتورة» again. `NewSaleState` gains `int? savedId`, set
  together with `status: saved` from `add`'s id. The listener calls
  `context.pushReplacement(AppRoutes.invoicePath, extra: state.savedId)`, so back from the invoice lands on 02. The
  save snackbar is dropped: the invoice opening is the confirmation.
- **From 02:** an invoice row opens its invoice. Frame 02 draws these rows without a chevron, so `AppListTile`
  gains `showChevron` (default `true`).
- **The route:** `AppRoutes.invoicePath = '/invoice'`, a flat root route covering the tab bar, with the sale id as
  an `int` in `state.extra`. A missing or wrong `extra` redirects to the sales tab, the flow's origin.

### D8 — The kit's button order

`FormFooter` puts its primary button at the start. «طباعة» is the primary and takes the start; frame 08 draws it at
the end, and the kit's order is kept, as 03c orders its buttons.

## Base and kit

- `AppFormat.numericDate(DateTime)` — `dd/MM/yyyy` with Latin digits, the `en` pattern pinned; it takes no
  language.
- `AppListTile(showChevron:)` — `true` keeps today's behaviour; `false` hides the chevron and keeps the row
  tappable. Its `widgets.md` line, a gallery entry and a test.
- `pubspec.yaml`: `pdf: ^3.13.1`, `printing: ^5.15.1`.

## Invoice data (`lib/features/sales/`)

- **`model/invoice.dart`:**
  - `InvoiceLine(name?, brand, grade, sizeMl, unit, qty, unitPrice)` with `total` (as `SaleLine.total`: `unitPrice ×
    qty` for containers, `unitPrice × qty ~/ 1000` for litres) and `count` (`qty` for containers, `qty ~/ 1000`
    for litres, as `SaleLine.count`).
  - `Invoice(id, createdAt, customerName, plate?, isDebt, total, paid, lines)` with `remaining`
    (`isDebt ? total − paid : 0`, sales D3).
- **`SalesLocalDataSource.getInvoice(int id)`** — the sale and its customer with Σ allocations for `paid` (the
  correlated subquery `watchDay` uses), then its lines joined to their products, in insertion order. An unknown id
  throws (Drift's `getSingle`).
- **`SalesRepository.getInvoice(int id)`** — `guard(() => local.getInvoice(id))`.
- **`NewSaleCubit`** — `submit()` keeps `add`'s id: `state.copyWith(status: NewSaleStatus.saved, savedId: id)`.
- **`sales_di.dart`** registers `InvoiceCubit` as a factory.

## Invoice screen (08)

The route builds `BlocProvider(create: (_) => sl<InvoiceCubit>()..load(id), child: InvoiceView(id: id))`.

- **`InvoiceCubit({required this.repository})`** — `load(int id)`: `InvoiceLoading`, then `InvoiceLoaded(invoice)`
  or `InvoiceError(failure)`; `if (isClosed) return;` after the await. Read-only, so no write status.
- **`InvoiceView({required int id})`**, a `StatefulWidget`:
  - `AppScaffold(title: «فاتورة 1065», subtitle: «معاينة PDF · A5»)` in every state, with the back button.
  - Loading: a spinner. Error: `CustomErrorView` whose retry calls `load(id)`.
  - Loaded: on the first `InvoiceLoaded` the State starts one `Future<Uint8List>` from
    `buildInvoicePdf(invoice, ar)` and keeps it. `PdfPreview(build: _layout, useActions: false,
    initialPageFormat: PdfPageFormat.a5, scrollViewDecoration: BoxDecoration(color: <the page colour>))`, where
    `_layout` is a State method returning that future; a method tear-off compares equal, so a rebuild does not
    re-raster. `useActions: false` removes the package's whole toolbar (print, share, format, orientation, debug).
  - Footer, only when loaded: `FormFooter` with «طباعة» (primary, `AppIcons.print`) and «مشاركة» (secondary,
    `AppIcons.share`). Print calls `Printing.layoutPdf(onLayout: _layout, name: 'فاتورة 1065',
    format: PdfPageFormat.a5)`; share calls `Printing.sharePdf(bytes: await _pdf, filename: 'invoice-1065.pdf')`. A
    failure in either shows `CustomSnackBar.showError` with the generic error; the catch is untyped, because
    `layoutPdf` completes with a `String` error.

## The PDF (`lib/features/sales/view/invoice/`)

- **`pdf_text.dart`** — `pdfText(String)` (D3).
- **`invoice_text.dart`** — the invoice's strings as pure helpers taking `AppLocalizations`: the line label's pieces
  (the product name, or brand and grade; then «— 4 لتر» for a container line or «— سايب» for a litre line), the
  quantity («2 جركن», «2 عبوة», «6 لتر»), the money. Each returns text already passed through `pdfText`.
- **`invoice_pdf.dart`** — `Future<Uint8List> buildInvoicePdf(Invoice invoice, AppLocalizations ar)`: loads Cairo
  regular and bold from the bundled assets, lays the invoice out on `PdfPageFormat.a5` with 1 cm margins,
  right-to-left, and returns `doc.save()`. An ordinary sale fits one page; a long one continues on further A5 pages
  (`pw.MultiPage`), because a single `pw.Page` drops what does not fit without an error. Each line row (with its
  hairline) and the totals block (rule, «الإجمالي», «المدفوع», «الباقي آجل») are wrapped in `pw.Inseparable`, so a
  page break never splits them, and pages after the first carry a small grey «فاتورة {id}» header and repeat the
  table's header band. In this order: the shop name, a rule, the header block, the table, a rule, the totals, the
  thank-you (D6), which ends the last page. A label that mixes Latin and Arabic, and each amount with «ج.م», is laid
  out as separate pieces in a right-to-left row, not left to `pdf`'s bidi.

## Strings

New keys, Arabic template with descriptions and English (the PDF uses only the Arabic, but every key has both):
«فاتورة {number}», «معاينة PDF · A5», «طباعة», «مشاركة», «فاتورة رقم», «التاريخ», «العميل», «السعر», «المدفوع»,
«سايب», «شكرًا لتعاملكم معنا».

Reused: `appTitle` (the shop name), `total`, `saleLineProduct` («الصنف»), `saleLineQuantity` («الكمية»),
`newSalePlate` («رقم اللوحة»), `newSaleRemaining` («الباقي آجل»), `currencySymbol`; the quantities use
`saleLineJerrycans`, `saleLineBottles` and `shortageLitres`, which keep the digit, and `shortageLitres` also gives
the size piece «4 لتر».

Changed: `newSaleSave` becomes «حفظ وإصدار الفاتورة»; `newSaleSaved` is removed with its snackbar.

## Rules and docs

| File | Change |
|---|---|
| `CLAUDE.md` | Current state: the invoice is built; `pdf` and `printing` are dependencies |
| `widgets.md` | `AppListTile(showChevron:)` |
| `routing-and-navigation.md` | `/invoice` is the first route with an `extra` id; a bad `extra` redirects to the flow's origin tab |
| `localization.md` | `pdfText` and why the PDF needs it |
| `docs/review/2026-10-03-row-7-widget-audit.md` | `AppListTile(showChevron:)` and the numeric date in the `AppFormat` row marked built |
| `docs/superpowers/specs/2026-09-26-design-system-and-app-patterns-design.md` | the invoice is a PDF builder, not the `InvoicePaper` widget |

## Testing

| Test | Asserts |
|---|---|
| `test/core/utils/app_format_test.dart` | `numericDate` gives «25/09/2026» with Latin digits |
| `test/core/widgets/app_list_tile_test.dart` | `showChevron: false` hides the chevron and keeps the tap and its semantics |
| `test/features/sales/view/invoice/pdf_text_test.dart` | a «ي» after each of ء ا أ إ آ د ذ ر ز و ؤ ة, before «،», and on its own becomes «ى»; «علي», «الباقي», «سايب», «ـي» and «ىي» unchanged; marks and isolation marks dropped; Latin untouched |
| `test/features/sales/view/invoice/invoice_text_test.dart` | container and litre label pieces and quantities, a named and an unnamed product, a bottle, money with and without «ج.م» |
| `test/features/sales/view/invoice/invoice_pdf_test.dart` | a cash and a آجل invoice each build a one-page A5 PDF (`%PDF` header; page size read back) without throwing; the font assets load |
| `test/features/sales/data/sales_local_data_source_test.dart` (extended) | `getInvoice` for a cash, a part-paid and an unpaid آجل sale: customer, plate, lines with their products in order, `paid`, `remaining`; an unknown id throws |
| `test/features/sales/data/sales_repository_test.dart`, `sales_di_test.dart` (extended) | `getInvoice` through `guard`; the factory |
| `test/features/sales/view_model/new_sale_cubit_test.dart` (updated) | `saved` carries the new id |
| `test/features/sales/view_model/invoice_cubit_test.dart` | Loading → Loaded, Error, retry, closed before the read lands |
| `test/features/sales/view/invoice_view_test.dart` | a mock handler on `net.nfet.printing` (`printingInfo` reports raster, print and share; `printPdf` and `sharePdf` recorded; the preview's 300 ms debounce pumped): the preview calls the builder once; «طباعة» and «مشاركة» pass the invoice's bytes and A5; a print or share failure shows the snackbar; error and retry; ar and en at 320 × 640 and 1.3× text |
| `test/features/sales/view/new_sale_view_test.dart` (updated) | saving replaces 03 with the invoice for the new id |
| `test/features/sales/view/sales_view_test.dart` (updated) | an invoice row opens its invoice; no chevron |
| `test/app/routes/app_router_test.dart` (updated) | `/invoice` covers the bar; a missing `extra` lands on the sales tab |

One plan step renders a sample invoice to PNG with `pdftoppm` for the implementer and the reviewer to look at: the
order of mixed labels, the right-to-left table, «الجنزوري» whole, the colours.

Before the PR: `flutter analyze`, `flutter test`, `flutter build apk --debug`, a whole-branch review with its
report in `docs/review/`, and a run on an Android phone: save a cash and a آجل sale and open each invoice, print to
a PDF printer, share to another app, open an older invoice from 02.

## Risks

- **`pdf`'s bidi:** mixed Latin and Arabic in one string can come out in the wrong order; labels and amounts are
  built from pieces and the sample render checks them.
- **Missing glyphs beyond D3:** any other character Cairo lacks drops silently. The rule covers every gap the spike
  and the spec review found (U+FEF1, U+FC5E–FC63); the render is the check.
- **Android only on a device:** the print dialog and the share sheet cannot run in tests; the phone run covers them.
- **Font loading:** `rootBundle` reads Cairo for each build; tests need the fonts registered as assets (they are).
