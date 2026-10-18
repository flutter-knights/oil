# WhatsApp PDF-to-chat Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Turn #29's wa.me text link into a PDF sent straight into the customer's WhatsApp chat: 08 sends the invoice
it previews, and 07 asks «الفواتير اللي عليه» or «كشف حساب كامل» and sends that statement PDF, each with a short Arabic
caption, with the system share sheet as the fallback.

**Architecture:** MVVM per `.claude/rules/architecture.md`. One `MethodChannel('com.flutterknights.oil/whatsapp')` fires
an `ACTION_SEND application/pdf` intent (a `FileProvider` URI, the caption as `EXTRA_TEXT`, the digits as a `jid`), and a
core helper `sendOnWhatsapp` writes the bytes, calls the channel and shares on failure. The invoice's PDF building blocks
move to a public `pdf_parts.dart` that debts' new `buildStatementPdf` reuses. `StatementCubit` gains an export-style send
state machine and reads each invoice's lines through `SalesRepository.getInvoice`.

**Tech Stack:** Flutter 3.44.6, Dart 3.12.2, flutter_bloc 9, drift 2.35.1, pdf 3.13.1, printing 5.15.1, share_plus 13.3.1,
path_provider 2.1.6, intl, mocktail 1.0.5. No new pub dependency. Font Awesome Free 6.7.2's brands font is vendored as an
asset.

**Spec:** `docs/superpowers/specs/2026-10-17-whatsapp-design.md` — the D11–D23 "Revision 2026-10-18" section and its
"Builder check (2026-10-18)" notes. D1–D10 are the superseded #29 base, already on this branch.

## Global Constraints

- No comments and no doc comments in any file you write (global CLAUDE.md). Leave existing comments alone.
- No redundant type annotations; annotate fields, return types and parameters only.
- No new pub dependency and no schema change (`AppDatabase` stays at version 1, so `build_runner` does not run). The
  only new asset is the vendored Font Awesome brands font.
- Captions and PDFs are always Arabic, built from `lookupAppLocalizations(const Locale('ar'))` whatever the app's
  language. Captions never pass through `pdfText`; the statement PDF does, as the invoice PDF does. Names go through
  `AppFormat.isolate`; money is `AppFormat.money` with «ج.م» (spec D4, D21).
- The WhatsApp control is a filled `AppTone.success` (`green700` fill, white glyph and label): 08 through
  `FormFooter.primaryTone`, 07 through `CustomIconButton(style: filled, tone: success)`, the sheet through its tone
  (spec D22).
- Every new or changed string goes in `lib/l10n/arb/app_ar.arb` (with its `@` description) and `app_en.arb`, then
  `flutter gen-l10n`; the generated `lib/l10n/gen/` is committed. New keys go right after `whatsappDebtInvoice`,
  anchored on that entry, never at the end (keeps clear of #26–#28's appends).
- Tests compare whole captions with `equals`, never `contains` (spec Testing). Isolation marks are written as
  `⁨`/`⁩` escapes, not literal characters: the analyzer flags a literal bidi code point with
  `text_direction_code_point_in_literal`.
- No task builds an APK or runs a device, and none runs `flutter clean`/`flutter build` or copies the repo (disk is
  nearly full). `MainActivity.kt`, the manifest provider and `whatsapp_paths.xml` first compile on the user's phone;
  they are covered by the phone checks, not by any automated test (spec "Phone checks").
- Run `dart format` on touched files before each commit. Each commit message ends with `Refs #29`, then, as its very
  last line, `Co-Authored-By: Claude Opus 4.8 <noreply@anthropic.com>`.
- Baseline on this branch: `flutter analyze` clean, `flutter test` 1356 passing, `dart format` clean.

## Review Focus

1. **An invoice collected after its sale.** The statement PDF's per-invoice «المدفوع»/«الباقي آجل» and the closing
   «إجمالي المتبقي» show the current figures and equal 07's balance, because `getInvoice.paid` is the live `_paid()`
   allocations sum (spec D17 builder check). Pinned by a `getInvoice`-after-collection data-source test in Task 6, and
   by Task 6's statement-totals test.
2. **A statement long enough to overflow A5.** Later pages carry the grey «title · name» header and the column band
   again, and no line or invoice heading splits across a page. Pinned in Task 6.
3. **A customer or shop name with bidi-weak characters.** The caption keeps each name whole inside its isolate and
   still reads right-to-left, because every caption opens with «أهلًا» before any isolate. Pinned in Tasks 9 and 10.
4. **A send with no usable phone** («-» or null). `sendFile` receives `phone: null`, WhatsApp opens its own chat
   picker, and the button still shows (spec D15). Pinned in Tasks 7, 9 and 10.
5. **A channel that answers `false`, `null` or throws** (neither WhatsApp installed, or a native failure). The share
   sheet opens with the same file and caption; a second tap cannot fire while the first send is in flight. Pinned in
   Tasks 7, 9 (the `_sending` spinner) and 10 (the `isSending` disable).

---

## File map

| File | Responsibility |
|---|---|
| `assets/fonts/fa-brands-400.ttf`, `assets/fonts/FONT_AWESOME_LICENSE.txt` (new), `pubspec.yaml` | the vendored brand font and its licence |
| `lib/app/theme/app_icons.dart`, `lib/app/config/licenses.dart`, `test/support/pump_app.dart` | `AppIcons.whatsapp`; the licence; the test font |
| `lib/core/widgets/form_footer.dart`, `lib/app/gallery/gallery_view.dart` | `FormFooter.primaryTone`; the gallery sample |
| `lib/features/sales/view/invoice/pdf_parts.dart` (new), `invoice_pdf.dart` | the shared PDF building blocks |
| `lib/features/debts/model/statement.dart` | `Statement.allInvoices` |
| `lib/features/debts/view_model/statement_{cubit,state}.dart`, `debts_di.dart` | the send state machine |
| `lib/features/debts/view/statement/statement_pdf.dart` (new) | `buildStatementPdf` |
| `lib/core/presentation/utils/whatsapp_sending.dart` (new), `test/support/whatsapp.dart` (new) | `sendOnWhatsapp`; `mockWhatsapp` |
| `android/.../MainActivity.kt`, `AndroidManifest.xml`, `res/xml/whatsapp_paths.xml` (new) | the native send |
| `lib/features/debts/view/widgets/statement_send_sheet.dart` (new) | 07's send-choice sheet |
| `lib/features/sales/view/{invoice_view.dart,widgets/sale_text.dart}` | 08's footer and caption |
| `lib/features/debts/view/{statement_view.dart,widgets/debt_text.dart}` | 07's button, sheet, listener and caption |
| `lib/core/utils/whatsapp.dart` | drop `whatsappUri`, keep `whatsappNumber` |
| `lib/l10n/arb/*`, `CLAUDE.md`, `.claude/rules/*.md` | strings and docs |

---

### Task 1: Vendor the Font Awesome brands font and `AppIcons.whatsapp`

**Files:**
- Create: `assets/fonts/fa-brands-400.ttf`, `assets/fonts/FONT_AWESOME_LICENSE.txt`
- Modify: `pubspec.yaml`, `lib/app/theme/app_icons.dart`, `lib/app/config/licenses.dart`, `test/support/pump_app.dart`
- Test: `test/app/theme/app_icons_test.dart`, `test/app/config/licenses_test.dart`

**Interfaces:**
- Consumes: nothing.
- Produces: `static const IconData whatsapp = IconData(0xf232, fontFamily: _brands);` with `static const _brands =
  'FontAwesomeBrands';` in `AppIcons` (`message` and `print` stay until Task 11). The `pubspec.yaml` font family
  `FontAwesomeBrands` → `assets/fonts/fa-brands-400.ttf`, and the licence asset under `flutter: assets:`.

- [ ] **Step 1: Vendor and verify the font (TDD exception: binary asset)**

Download into a scratch dir, verify, then copy in. Stop on any mismatch.

```bash
curl -fsS https://cdn.jsdelivr.net/npm/@fortawesome/fontawesome-free@6.7.2/webfonts/fa-brands-400.ttf -o /tmp/fa.ttf
shasum -a 256 /tmp/fa.ttf   # must be 808443ae6c8204395add8543da8a90a60b9376fb0f87ed8e8ea37d109596d805
wc -c < /tmp/fa.ttf         # must be 210792
curl -fsS https://cdn.jsdelivr.net/npm/@fortawesome/fontawesome-free@6.7.2/LICENSE.txt -o /tmp/fa-license.txt
shasum -a 256 /tmp/fa-license.txt   # must be 9b914eae88817d63b576eab5aafde7068c7a1abae125d7cdfb034f1da43a9afc
```

Copy the `.ttf` to `assets/fonts/fa-brands-400.ttf` and the licence to `assets/fonts/FONT_AWESOME_LICENSE.txt`.

- [ ] **Step 2: Write the failing tests**

`app_icons_test.dart`: remove `(AppIcons.message, 0xe116)` and `(AppIcons.print, 0xe141)` from `_codepoints` **only in
Task 11**; for now leave `_codepoints` as is and add a standalone test:

```dart
  test('the WhatsApp icon is Font Awesome’s brand glyph, not a Lucide one', () {
    expect(AppIcons.whatsapp.codePoint, 0xf232);
    expect(AppIcons.whatsapp.fontFamily, 'FontAwesomeBrands');
    expect(AppIcons.whatsapp.fontPackage, isNull);
    expect(AppIcons.whatsapp.matchTextDirection, isFalse);
  });
```

`licenses_test.dart`: add, beside the Lucide test:

```dart
  test('the Font Awesome licence is registered', () async {
    LicenseRegistry.reset();
    registerLicenses();
    final entries = await LicenseRegistry.licenses.toList();
    final fa = entries.firstWhere((e) => e.packages.contains('Font Awesome'));
    expect(fa.paragraphs.map((p) => p.text).join(), contains('SIL Open Font License, Version 1.1'));
  });
```

- [ ] **Step 3: Run them to verify they fail**

Run: `flutter test test/app/theme/app_icons_test.dart test/app/config/licenses_test.dart`
Expected: FAIL to compile — `whatsapp` is not defined on `AppIcons`; no `Font Awesome` licence entry.

- [ ] **Step 4: Implement**

- `pubspec.yaml`: add the `FontAwesomeBrands` family with the one asset, and
  `assets/fonts/FONT_AWESOME_LICENSE.txt` under `flutter: assets:` beside the Lucide licence.
- `app_icons.dart`: add `_brands` and `AppIcons.whatsapp` after `phone`.
- `licenses.dart`: `registerLicenses()` yields a second `LicenseEntryWithLineBreaks(const ['Font Awesome'], …)` loading
  `FONT_AWESOME_LICENSE.txt` through `AssetsDir.fontsDir`.
- `pump_app.dart`: in `loadAppFonts()`, add a `FontLoader('FontAwesomeBrands')..addFont(rootBundle.load(
  AssetsDir.fontsDir('fa-brands-400'.ttf)))` and `await` it alongside Cairo and Lucide.

- [ ] **Step 5: Run them to verify they pass**

Run: `flutter test test/app/theme/app_icons_test.dart test/app/config/licenses_test.dart && flutter analyze`
Expected: PASS; `No issues found!`

- [ ] **Step 6: Commit**

```bash
dart format lib/app/theme/app_icons.dart lib/app/config/licenses.dart test/support/pump_app.dart test/app/theme/app_icons_test.dart test/app/config/licenses_test.dart
git add assets/fonts/fa-brands-400.ttf assets/fonts/FONT_AWESOME_LICENSE.txt pubspec.yaml lib/app/theme/app_icons.dart lib/app/config/licenses.dart test/support/pump_app.dart test/app/theme/app_icons_test.dart test/app/config/licenses_test.dart
git commit -m "WhatsApp: vendor Font Awesome's brand glyph for the button

Refs #29

Co-Authored-By: Claude Opus 4.8 <noreply@anthropic.com>"
```

---

### Task 2: `FormFooter.primaryTone`

**Files:**
- Modify: `lib/core/widgets/form_footer.dart`, `lib/app/gallery/gallery_view.dart`, `.claude/rules/widgets.md`
- Test: `test/core/widgets/form_footer_test.dart`

**Interfaces:**
- Consumes: `AppIcons.whatsapp` (Task 1); `CustomElevatedButton`'s existing `tone` (filled + tone → `solid`/`onSolid`).
- Produces: `final AppTone? primaryTone;` on `FormFooter`, forwarded to the primary `CustomElevatedButton`'s `tone`.

- [ ] **Step 1: Write the failing test**

```dart
  testWidgets('primaryTone fills the primary green with a white label and icon', (tester) async {
    await tester.pumpWidget(_host(FormFooter(
      onPrimary: () {}, primaryLabel: 'واتساب', primaryIcon: AppIcons.whatsapp,
      primaryTone: AppTone.success, onSecondary: () {}, secondaryLabel: 'مشاركة',
    )));
    final button = tester.widget<CustomElevatedButton>(find.widgetWithText(CustomElevatedButton, 'واتساب'));
    expect(button.tone, AppTone.success);
  });
```

Match the file's existing host/pump helper. If `form_footer_test.dart` does not yet exist, create it with the project's
widget-test scaffolding (`testApp`/`loadAppFonts` from `test/support/pump_app.dart`).

- [ ] **Step 2: Run it to verify it fails**

Run: `flutter test test/core/widgets/form_footer_test.dart`
Expected: FAIL — no named parameter `primaryTone`.

- [ ] **Step 3: Implement**

Add `final AppTone? primaryTone;` (after `isLoading`), take it in the constructor, and pass `tone: primaryTone` to the
primary `CustomElevatedButton`. `gallery_view.dart`: change the footer sample at the `AppIcons.print`/`'طباعة'` footer to
`primaryLabel: 'واتساب'`, `primaryIcon: AppIcons.whatsapp`, `primaryTone: AppTone.success`, keeping its «مشاركة»
secondary. `widgets.md`: add `primaryTone` to the `FormFooter` catalogue line and a tone-meaning row "WhatsApp → `success`".

- [ ] **Step 4: Run tests to verify they pass**

Run: `flutter test test/core/widgets/form_footer_test.dart test/app/gallery/ && flutter analyze`
Expected: PASS; `gallery_view_test` and `gallery_coverage_test` still pass; `No issues found!`

- [ ] **Step 5: Commit**

```bash
dart format lib/core/widgets/form_footer.dart lib/app/gallery/gallery_view.dart test/core/widgets/form_footer_test.dart
git add lib/core/widgets/form_footer.dart lib/app/gallery/gallery_view.dart .claude/rules/widgets.md test/core/widgets/form_footer_test.dart
git commit -m "Kit: FormFooter gains a tone for the primary button

Refs #29

Co-Authored-By: Claude Opus 4.8 <noreply@anthropic.com>"
```

---

### Task 3: Extract the invoice PDF's building blocks to `pdf_parts.dart`

**Files:**
- Create: `lib/features/sales/view/invoice/pdf_parts.dart`
- Modify: `lib/features/sales/view/invoice/invoice_pdf.dart`
- Test: `test/features/sales/view/invoice/invoice_pdf_test.dart` (unchanged; it pins the move)

(theming.md's document-builder note moves to Task 12 with the other rule edits.)

**Interfaces:**
- Consumes: nothing new.
- Produces, all public in `pdf_parts.dart` (the text piece is **not** `pdfText`, which `pdf_text.dart` owns):
  - `Future<pw.Document> pdfDocument()` — the Cairo-themed document.
  - `void pdfPage(pw.Document doc, {required AppLocalizations ar, required pw.Widget laterHeader, required
    List<pw.Widget> Function(pw.Context) build})` — adds the shared A5 RTL `MultiPage`: page 1 has no header, later pages
    show `laterHeader` then `pdfBand(ar)`, the last page footers `ar.invoiceThanks`.
  - `pw.Widget pdfShopHeader(AppLocalizations ar, ShopSettings? shop)` — the centred name and the phone/address row.
  - `pw.Widget pdfBand(AppLocalizations ar)`, `pw.Widget pdfLineRow(AppLocalizations ar, InvoiceLine line)`,
    `pw.Widget pdfTotalRow(AppLocalizations ar, String label, Money amount, {required PdfColor color, bool bold = false})`.
  - `pw.Widget pdfPiece(String text, {double size = 10, bool bold = false, PdfColor? color, pw.TextAlign? align})`,
    `pw.Widget pdfField(String label, String value, {bool end = false})`, `pw.Widget pdfPair(pw.Widget start, pw.Widget?
    end)`, `pw.Widget pdfRule()`, `pw.Widget pdfInseparable(List<pw.Widget> children)`.
  - The colours `pdfInk`, `pdfMuted`, `pdfHairline`, `pdfBandColor`, `pdfPaid`, `pdfOwed` (the current `_ink`/`_muted`/
    `_hairline`/`_band`/`_paid`/`_owed`, renamed; `_band` becomes `pdfBandColor` so it does not clash with `pdfBand`).
  - `pdf_parts.dart` imports `invoice_text.dart` for the line-cell helpers (`invoiceLineName` etc.); they stay put.

- [ ] **Step 1: Run the existing PDF test to capture green**

Run: `flutter test test/features/sales/view/invoice/invoice_pdf_test.dart`
Expected: PASS now. This test is the move's oracle; it must still pass after Step 2 unchanged.

- [ ] **Step 2: Move the blocks (refactor, no behaviour change)**

Cut the private helpers and consts listed under Interfaces from `invoice_pdf.dart` into `pdf_parts.dart`, renaming each
to its public name. In `invoice_pdf.dart`, `buildInvoicePdf` keeps only the invoice body: `final doc = await
pdfDocument();` then `pdfPage(doc, ar: ar, laterHeader: pdfPiece(ar.invoiceTitle(invoice.id), size: 9, color: pdfMuted),
build: (context) => [ … the existing body, now calling the public blocks … ]);` and `return doc.save();`. The body's
shop header becomes `pdfShopHeader(ar, shop)`.

- [ ] **Step 3: Run to verify unchanged**

Run: `flutter test test/features/sales/view/invoice/ && flutter analyze`
Expected: PASS, byte-identical output; `No issues found!`

- [ ] **Step 4: Commit**

```bash
dart format lib/features/sales/view/invoice/pdf_parts.dart lib/features/sales/view/invoice/invoice_pdf.dart
git add lib/features/sales/view/invoice/pdf_parts.dart lib/features/sales/view/invoice/invoice_pdf.dart
git commit -m "Invoice PDF: move the shared building blocks to pdf_parts

Refs #29

Co-Authored-By: Claude Opus 4.8 <noreply@anthropic.com>"
```

---

### Task 4: `Statement.allInvoices`

**Files:**
- Modify: `lib/features/debts/model/statement.dart`
- Test: `test/features/debts/model/statement_test.dart` (create if absent)

**Interfaces:**
- Consumes: `DebtInvoice` (`id`, `createdAt`), `Statement.open`/`paidOff`.
- Produces: `List<DebtInvoice> get allInvoices` — `open` and `paidOff` merged, ascending by `createdAt` then `id`.

- [ ] **Step 1: Write the failing test**

```dart
  test('allInvoices merges open and paid-off, oldest first and by id within a second', () {
    final a = sampleDebtInvoice(id: 1, createdAt: DateTime(2026, 10, 1));
    final b = sampleDebtInvoice(id: 2, createdAt: DateTime(2026, 10, 1));
    final c = sampleDebtInvoice(id: 3, createdAt: DateTime(2026, 10, 2));
    expect(
      sampleStatement(open: [c], paidOff: [b, a]).allInvoices.map((i) => i.id),
      [1, 2, 3],
    );
  });
```

- [ ] **Step 2: Run to verify it fails**

Run: `flutter test test/features/debts/model/statement_test.dart`
Expected: FAIL — `allInvoices` is not defined.

- [ ] **Step 3: Implement**

`List<DebtInvoice> get allInvoices => [...open, ...paidOff]..sort((a, b) { final t = a.createdAt.compareTo(b.createdAt);
return t != 0 ? t : a.id.compareTo(b.id); });`

- [ ] **Step 4: Run to verify it passes**

Run: `flutter test test/features/debts/model/statement_test.dart`
Expected: PASS.

- [ ] **Step 5: Commit**

```bash
dart format lib/features/debts/model/statement.dart test/features/debts/model/statement_test.dart
git add lib/features/debts/model/statement.dart test/features/debts/model/statement_test.dart
git commit -m "Statement: allInvoices, every invoice oldest first

Refs #29

Co-Authored-By: Claude Opus 4.8 <noreply@anthropic.com>"
```

---

### Task 5: `StatementCubit` send state machine

**Files:**
- Modify: `lib/features/debts/view_model/statement_state.dart`, `lib/features/debts/view_model/statement_cubit.dart`,
  `lib/features/debts/debts_di.dart`
- Test: `test/features/debts/view_model/statement_cubit_test.dart`

**Interfaces:**
- Consumes: `SalesRepository.getInvoice(int) → Future<Either<Failure, Invoice>>`; `Statement.open`/`allInvoices` (Task
  4).
- Produces:
  - `enum StatementSend { idle, inProgress, ready, failed }`.
  - `StatementLoaded` gains `send` (default `idle`), `full` (default `false`), `invoices` (`List<Invoice>`, `const []`),
    `sendFailure` (`Failure?`), `bool get isSending => send == StatementSend.inProgress || send == StatementSend.ready`,
    a `copyWith`, and all four in `props`.
  - `StatementCubit({required DebtsRepository repository, required SalesRepository sales, DateTime Function() now})`,
    plus `Future<void> send({required bool full})` and `void done()`.

- [ ] **Step 1: Write the failing tests**

A `MockSalesRepository extends Mock implements SalesRepository`. `blocTest` cases:

```dart
// open: send(full:false) → [inProgress, ready] with statement.open’s invoices, full false; getInvoice per open id, in order.
// full: send(full:true)  → reads statement.allInvoices oldest-first.
// failure: a Left → [inProgress, failed] with that failure; no further getInvoice.
// busy: send while inProgress or ready reads nothing and emits nothing.
// done: done() → back to idle with const [] invoices and null sendFailure.
// kept: a watch() emission mid-send keeps send, full and invoices.
// closed: after close(), send emits nothing.
```

Assert emitted states with `isA<StatementLoaded>().having((s) => s.send, 'send', …)` and verify `getInvoice` call order
with mocktail `verifyInOrder`.

- [ ] **Step 2: Run to verify they fail**

Run: `flutter test test/features/debts/view_model/statement_cubit_test.dart`
Expected: FAIL — no `send`, `done`, `sales`, or the new `StatementLoaded` fields.

- [ ] **Step 3: Implement**

- `statement_state.dart`: the enum, the fields, `copyWith`, `isSending`, `props`.
- `statement_cubit.dart`: add `final SalesRepository sales;`. In `watch`'s `emit`, when the previous state is a
  `StatementLoaded`, carry its `send`, `full`, `invoices`, `sendFailure` onto the new one (spec D19). `send` follows
  `ExportCubit`: return unless `state is StatementLoaded && !isSending`; emit `inProgress`; read `getInvoice(id)` for
  `full ? state.statement.allInvoices : state.statement.open`, in order, folding the first `Left` to `failed`; guard
  with `isClosed` and a re-check that the state is still the sending `StatementLoaded` between awaits; else emit `ready`
  with the `Invoice`s and `full`. `done()` emits `copyWith(send: idle, invoices: const [], sendFailure: null)`.
- `debts_di.dart`: `StatementCubit(repository: sl(), sales: sl(), …)`.
- **Keep every caller green** (making `sales` required breaks them): `statement_cubit_test`'s `setUp` adds a
  `MockSalesRepository` and passes `sales:`; the `_FakeStatementCubit` in `statement_view_test` gains stub members
  `sales` (throws `UnimplementedError`), `send` (no-op) and `done` (no-op). Task 10 swaps those stubs for recorders.

- [ ] **Step 4: Run to verify they pass**

Run: `flutter test test/features/debts/ && flutter analyze`
Expected: PASS (the existing `statement_view_test` stays green via the fake's stubs); `No issues found!`

- [ ] **Step 5: Commit**

```bash
dart format lib/features/debts/view_model/statement_state.dart lib/features/debts/view_model/statement_cubit.dart lib/features/debts/debts_di.dart test/features/debts/view_model/statement_cubit_test.dart test/features/debts/view/statement_view_test.dart
git add lib/features/debts/view_model/statement_state.dart lib/features/debts/view_model/statement_cubit.dart lib/features/debts/debts_di.dart test/features/debts/view_model/statement_cubit_test.dart test/features/debts/view/statement_view_test.dart
git commit -m "StatementCubit: an export-style send state machine

Refs #29

Co-Authored-By: Claude Opus 4.8 <noreply@anthropic.com>"
```

---

### Task 6: `buildStatementPdf`

**Files:**
- Create: `lib/features/debts/view/statement/statement_pdf.dart`
- Modify: `lib/l10n/arb/app_ar.arb`, `lib/l10n/arb/app_en.arb` (then `flutter gen-l10n`)
- Test: `test/features/debts/view/statement/statement_pdf_test.dart`,
  `test/features/sales/data/sales_local_data_source_test.dart` (Review Focus 1)

**Interfaces:**
- Consumes: `pdf_parts.dart` (Task 3); sales' `Invoice`/`InvoiceLine`; settings' `ShopSettings`; `Statement`
  (`customer`, `open`, `allInvoices`, `payments`).
- Produces: `Future<Uint8List> buildStatementPdf(Statement statement, List<Invoice> invoices, AppLocalizations ar,
  {required bool full, required DateTime today, required ShopSettings? shop})`.

- [ ] **Step 1: Add the new PDF strings**

Insert after `whatsappDebtInvoice`'s `@` block in `app_ar.arb`, and after the matching `app_en.arb` line:

```json
"statementTotalInvoices": "إجمالي الفواتير",
"@statementTotalInvoices": { "description": "The statement PDF's closing total of every invoice (always Arabic)" },
"statementTotalPaid": "إجمالي المدفوع",
"@statementTotalPaid": { "description": "The statement PDF's closing total of everything paid (always Arabic)" },
"statementTotalRemaining": "إجمالي المتبقي",
"@statementTotalRemaining": { "description": "The statement PDF's closing total of everything left to pay (always Arabic)" }
```

English: `"statementTotalInvoices": "Invoices total"`, `"statementTotalPaid": "Total paid"`,
`"statementTotalRemaining": "Total left to pay"`. Run `flutter gen-l10n`.

- [ ] **Step 2: Write the failing tests**

Read page boxes, colours, sizes and text objects as `invoice_pdf_test` does:

```dart
// open mode: two open invoices → one A5 page; draws pdfPaid (green), pdfOwed (red) and a 14-pt «إجمالي المتبقي».
// full mode: a statement with a paid-off invoice and payments draws more text than open mode of the same statement,
//   shows «خالصة» (pdfPaid) and the payments oldest-first (reversed from statement.payments).
// totals: the closing «إجمالي المتبقي» equals Σ remaining over the passed invoices; full mode also sums invoices/paid.
// many lines (Review Focus 2): runs onto more A5 pages; each later page draws the grey header (pdfMuted) and the band
//   (pdfBandColor); no totals block or invoice heading splits across a page.
// no shop: the header is the invoice fallback (ar.appTitle).
```

Also add to `sales_local_data_source_test.dart` (Review Focus 1): a آجل sale, then a collection on the same `db` (via the
debts data source, or by inserting a `payments` + `payment_allocations` row), then `getInvoice(id).paid` equals the
collected amount and `remaining` drops. `getInvoice` is unchanged; this pins the live-`_paid()` property the statement
relies on.

- [ ] **Step 3: Run to verify they fail**

Run: `flutter test test/features/debts/view/statement/statement_pdf_test.dart`
Expected: FAIL — `buildStatementPdf` is not defined.

- [ ] **Step 4: Implement**

`buildStatementPdf`: `final doc = await pdfDocument();` then one `pdfPage` whose `laterHeader` is a `pw.Row` of pieces
(`full ? ar.statementTitle : ar.openInvoicesHeader`, «·», `statement.customer.name`) and whose `build` lays out, top to
bottom: `pdfShopHeader(ar, shop)`; `pdfRule()`; the bold title; `pdfPair(pdfField(ar.invoiceCustomer,
statement.customer.name), pdfField(ar.invoiceDate, AppFormat.numericDate(today), end: true))`; `pdfBand(ar)`; then for
each invoice in `invoices` (already in the caller's order — `open` or `allInvoices`): an `pdfInseparable` heading
(«فاتورة {id}» bold, its `numericDate`, `plateLabel`, and «خالصة» in `pdfPaid` when `remaining.isZero`) joined to its
first line, each `pdfLineRow` with its hairline in an `pdfInseparable`, then an `pdfInseparable` of three
`pdfTotalRow`s (`ar.total`/ink, `ar.invoicePaid`/`pdfPaid`, `ar.newSaleRemaining`/`pdfOwed`) at size 10; then, in full
mode, `ar.paymentsHeader` and one row per payment in `statement.payments.reversed` (date + amount, spec D17 builder
check); then the closing totals in one `pdfInseparable` — open mode: «إجمالي المتبقي» (`statementTotalRemaining`,
`pdfOwed`, bold 14); full mode: `statementTotalInvoices` (ink 12), `statementTotalPaid` (`pdfPaid` 12),
`statementTotalRemaining` (`pdfOwed`, bold 14), each summed over `invoices`.

- [ ] **Step 5: Run to verify they pass; eyeball a render**

Run: `flutter test test/features/debts/view/statement/ test/features/sales/data/sales_local_data_source_test.dart && dart format --output=none --set-exit-if-changed lib/l10n/gen && flutter analyze`
Expected: PASS; format exits 0; `No issues found!` Then render both modes with `pdftoppm` and check the Arabic is shaped
(spec "By eye").

- [ ] **Step 6: Commit**

```bash
dart format lib/features/debts/view/statement/statement_pdf.dart test/features/debts/view/statement/statement_pdf_test.dart test/features/sales/data/sales_local_data_source_test.dart
git add lib/l10n lib/features/debts/view/statement/statement_pdf.dart test/features/debts/view/statement/statement_pdf_test.dart test/features/sales/data/sales_local_data_source_test.dart
git commit -m "Statement PDF: the open and full statements, always Arabic

Refs #29

Co-Authored-By: Claude Opus 4.8 <noreply@anthropic.com>"
```

---

### Task 7: `sendOnWhatsapp` and the `mockWhatsapp` helper

**Files:**
- Create: `lib/core/presentation/utils/whatsapp_sending.dart`, `test/support/whatsapp.dart`
- Test: `test/core/presentation/utils/whatsapp_sending_test.dart`

**Interfaces:**
- Consumes: `whatsappNumber` (`core/utils/whatsapp.dart`); `getTemporaryDirectory` (path_provider); `SharePlus`/
  `ShareParams`/`XFile` (share_plus, as `export_card.dart` uses them); `context.l10n.genericError`; `CustomSnackBar`.
- Produces:
  - `Future<void> sendOnWhatsapp(BuildContext context, {required Future<Uint8List> pdf, required String fileName,
    required String text, String? phone})`.
  - `List<MethodCall> mockWhatsapp({bool reply = true, PlatformException? error, bool missing = false})` in
    `test/support/whatsapp.dart`, mocking `MethodChannel('com.flutterknights.oil/whatsapp')`: it records each call,
    throws `error` when set, answers with no handler when `missing`, else returns `reply`. Tears the handler down.

- [ ] **Step 1: Write the failing tests**

Use `mockShare` (path_provider + share) and `mockWhatsapp` together, settling with `settleShare`:

```dart
// true reply: one sendFile call; its path ends '/whatsapp/فاتورة 1065.pdf' and the file holds the bytes; its text is
//   exact; its phone is '201012345678'; nothing is shared.
// no usable phone: phone '-' or null → sendFile phone is null.
// fallback: a false reply, a PlatformException, and missing handler each share [that file] with mimeType
//   'application/pdf' and the text.
// errors: a pdf future that throws, or a share that throws, shows «حصلت مشكلة، حاول تاني»; a throwing pdf makes no
//   channel call.
// overwrite: a second send under the same name overwrites the file.
```

Pass the `mockWhatsapp` calls list to `settleShare` on the success path, the `mockShare` calls list on the fallback
path.

- [ ] **Step 2: Run to verify they fail**

Run: `flutter test test/core/presentation/utils/whatsapp_sending_test.dart`
Expected: FAIL — `sendOnWhatsapp` and `mockWhatsapp` are not defined.

- [ ] **Step 3: Implement**

`sendOnWhatsapp`: read `context.l10n.genericError` first; then, in a `try`, `await pdf`, write the bytes to
`<getTemporaryDirectory()>/whatsapp/<fileName>` (create the dir), invoke
`MethodChannel('com.flutterknights.oil/whatsapp').invokeMethod<bool>('sendFile', {path, text, phone:
whatsappNumber(phone)})`; on anything but `true` (false/null/`PlatformException`/`MissingPluginException`) share the
file and text through share_plus; `catch` anything and, when `context.mounted`, show `genericError` via `CustomSnackBar`.
`mockWhatsapp` mirrors `mockShare`'s structure (`setMockMethodCallHandler` + `addTearDown`).

- [ ] **Step 4: Run to verify they pass**

Run: `flutter test test/core/presentation/utils/whatsapp_sending_test.dart && flutter analyze`
Expected: PASS; `No issues found!`

- [ ] **Step 5: Commit**

```bash
dart format lib/core/presentation/utils/whatsapp_sending.dart test/support/whatsapp.dart test/core/presentation/utils/whatsapp_sending_test.dart
git add lib/core/presentation/utils/whatsapp_sending.dart test/support/whatsapp.dart test/core/presentation/utils/whatsapp_sending_test.dart
git commit -m "WhatsApp: send a PDF through a native intent, share on failure

Refs #29

Co-Authored-By: Claude Opus 4.8 <noreply@anthropic.com>"
```

---

### Task 8: The native send (Android) and the send-choice sheet

**Files:**
- Create: `android/app/src/main/res/xml/whatsapp_paths.xml`,
  `lib/features/debts/view/widgets/statement_send_sheet.dart`
- Modify: `android/app/src/main/kotlin/com/flutterknights/oil/MainActivity.kt`,
  `android/app/src/main/AndroidManifest.xml`, `lib/l10n/arb/app_ar.arb`, `app_en.arb` (then `flutter gen-l10n`)
- Test: `test/features/debts/view/widgets/statement_send_sheet_test.dart`

**Interfaces:**
- Consumes: `showAppBottomSheet`/`AppBottomSheet` (tone, icon, child), `DividedList`, `AppListTile` (title-only, `onTap`);
  `AppIcons.whatsapp`; the three sheet strings.
- Produces: `Future<bool?> showStatementSendSheet(BuildContext context)` — `false` for «الفواتير اللي عليه», `true` for
  «كشف حساب كامل», `null` on dismiss.

- [ ] **Step 1: Kotlin and manifest (TDD exception: phone checks, no automated test)**

Write `MainActivity.kt`, the `<provider>` in `AndroidManifest.xml` and `whatsapp_paths.xml` exactly as the spec's
"Android" section gives them (the `com.flutterknights.oil/whatsapp` channel, the `ACTION_SEND` intent with the
`FileProvider` URI and `jid`, `com.whatsapp.w4b` then `com.whatsapp`; the authority `${applicationId}.whatsapp` over
`cache-path whatsapp/`). `<queries>` is unchanged (spec D12). These compile first on the user's phone (phone checks 1–7).

- [ ] **Step 2: Add the sheet strings**

Insert after the new Task-6 keys: `whatsappSendTitle` («تبعت إيه على واتساب؟» / "What to send on WhatsApp?"),
`whatsappSendOpen` («الفواتير اللي عليه» / "Invoices still owed"), `whatsappSendFull` («كشف حساب كامل» / "Full
statement"), each with the spec's description. Run `flutter gen-l10n`.

- [ ] **Step 3: Write the failing sheet test**

```dart
// title and the two rows show, in both languages.
// tapping «الفواتير اللي عليه» pops false; «كشف حساب كامل» pops true; dragging the sheet away returns null.
// expectMeetsGuidelines in both languages.
```

- [ ] **Step 4: Run to verify it fails**

Run: `flutter test test/features/debts/view/widgets/statement_send_sheet_test.dart`
Expected: FAIL — `showStatementSendSheet` is not defined.

- [ ] **Step 5: Implement the sheet**

`showStatementSendSheet` returns `showAppBottomSheet<bool>(context, builder: …)` with `AppBottomSheet(title:
l10n.whatsappSendTitle, icon: AppIcons.whatsapp, tone: AppTone.success, child: DividedList(children: [AppListTile(title:
l10n.whatsappSendOpen, onTap: () => Navigator.pop(sheetContext, false)), AppListTile(title: l10n.whatsappSendFull, onTap:
() => Navigator.pop(sheetContext, true))]))`, mirroring `showFoundCopiesSheet`.

- [ ] **Step 6: Run to verify it passes**

Run: `flutter test test/features/debts/view/widgets/statement_send_sheet_test.dart && flutter analyze`
Expected: PASS; `No issues found!`

- [ ] **Step 7: Commit**

```bash
dart format lib/features/debts/view/widgets/statement_send_sheet.dart test/features/debts/view/widgets/statement_send_sheet_test.dart
git add android/app/src/main/kotlin/com/flutterknights/oil/MainActivity.kt android/app/src/main/AndroidManifest.xml android/app/src/main/res/xml/whatsapp_paths.xml lib/l10n lib/features/debts/view/widgets/statement_send_sheet.dart test/features/debts/view/widgets/statement_send_sheet_test.dart
git commit -m "WhatsApp: the native intent and 07's send-choice sheet

Refs #29

Co-Authored-By: Claude Opus 4.8 <noreply@anthropic.com>"
```

---

### Task 9: Invoice (08) sends the PDF

**Files:**
- Modify: `lib/features/sales/view/invoice_view.dart`, `lib/features/sales/view/widgets/sale_text.dart`,
  `lib/l10n/arb/app_ar.arb`, `app_en.arb` (then `flutter gen-l10n`)
- Test: `test/features/sales/view/invoice_view_test.dart`, `test/features/sales/view/widgets/sale_text_test.dart`

**Interfaces:**
- Consumes: `sendOnWhatsapp` (Task 7); `FormFooter.primaryTone` (Task 2); `AppIcons.whatsapp` (Task 1);
  `Invoice.customerPhone`; `InvoiceText.whatsappMessage`.
- Produces: the reworked `InvoiceText.whatsappMessage(AppLocalizations ar, String shopName)` and footer.

- [ ] **Step 1: Change the invoice-caption strings**

In `app_ar.arb`/`app_en.arb`, change `whatsappInvoice` to placeholders `(name, number, shop, total)` and copy «أهلًا يا
{name}، دي فاتورتك رقم {number} من {shop}. الإجمالي {total} ج.م» ("Hello {name}, here is your invoice {number} from
{shop}. Total {total} EGP"); change `whatsappDebtInvoice` to `(name, number, shop, total, remaining)` and «… الإجمالي
{total} ج.م، والباقي عليك {remaining} ج.م» ("… Total {total} EGP, and you still owe {remaining} EGP"); drop
`whatsappDebtInvoice`'s `paid` placeholder; update `whatsapp`'s description (spec D21). **Remove `invoicePrint`** (ar,
en). Run `flutter gen-l10n`.

- [ ] **Step 2: Write the failing tests**

`sale_text_test.dart` — rewrite the `InvoiceText` group to the new copy (exact `equals`, isolate marks as escapes):

```dart
// cash: 'أهلًا يا ⁨أحمد سعيد⁩، دي فاتورتك رقم 1065 من ⁨زيوت التحرير⁩. الإجمالي 3,090 ج.م'
// part-paid آجل: the same, then '، والباقي عليك 2,090 ج.م'
// fully paid آجل: '، والباقي عليك 0 ج.م'; no «المدفوع» anywhere.
```

`invoice_view_test.dart` — **delete** the now-dead scaffolding and tests, or `flutter analyze` fails on unused code: the
`_launcher` const and its `launches` list/setup/handler, the `case 'printPdf'` branch and every `lastCall('printPdf')`
assertion, the `invoice-1065.pdf` filename assertion, and the wa.me `_chat(launches…)` WhatsApp-tap tests. Keep the
`net.nfet.printing` (`_channel`) mock for `PdfPreview` and `sharePdf`. Add, using `mockShare` + `mockWhatsapp` +
`settleShare`:

```dart
// footer: «واتساب» is the primary with AppIcons.whatsapp and primaryTone success; «مشاركة» the secondary; the app bar
//   has no action; loading and error show no footer.
// آجل with a phone: tap «واتساب» → one sendFile, path ends '/whatsapp/فاتورة 1065.pdf', bytes equal the previewed
//   PDF and «مشاركة»'s, text the exact آجل caption, phone '201012345678'.
// cash with a phone: the cash caption.
// no phone: sendFile phone is null (button still shows).
// while sending: «واتساب» shows a spinner and «مشاركة» is disabled; afterwards both enabled.
// failed PDF: the error snackbar, no channel call.
// false reply: the share opens with the same file and text.
// «مشاركة»: shares «فاتورة 1065.pdf».
// English: the label is «WhatsApp», the caption stays Arabic.
// settings loading: «محل الجنزوري للزيوت».
// layout: 320 wide at 1.3×, expectMeetsGuidelines, with a phone so the footer draws.
```

- [ ] **Step 3: Run to verify they fail**

Run: `flutter test test/features/sales/view/invoice_view_test.dart test/features/sales/view/widgets/sale_text_test.dart`
Expected: FAIL — new caption shape, no footer «واتساب», `invoicePrint` gone.

- [ ] **Step 4: Implement**

- `sale_text.dart`: `InvoiceText.whatsappMessage` → `final name = AppFormat.isolate(customerName); final shop =
  AppFormat.isolate(shopName);` then `isDebt ? ar.whatsappDebtInvoice(name, id, shop, AppFormat.money(total),
  AppFormat.money(remaining)) : ar.whatsappInvoice(name, id, shop, AppFormat.money(total))`.
- `invoice_view.dart`: drop `_print`, `Printing.layoutPdf`, the app-bar `actions` WhatsApp item, and the `whatsapp.dart`/
  `url_launching.dart`/`custom_icon_button.dart` imports; add `whatsapp_sending.dart` and `app_tone.dart`. Keep `_pdf`,
  `_layout`, `PdfPreview` and `_share` (rename its file to `'${lookupAppLocalizations(const Locale('ar')).invoiceTitle(
  widget.id)}.pdf'`). Add `bool _sending = false;`. The footer: primary «واتساب» (`AppIcons.whatsapp`, `primaryTone:
  AppTone.success`, `isLoading: _sending`, `onPrimary: _sending ? null : () => _send(state.invoice)`), secondary
  «مشاركة». `Future<void> _send(Invoice invoice)` sets `_sending`, reads the Arabic lookup and shop name, `await
  sendOnWhatsapp(context, pdf: _pdf!, fileName: '${ar.invoiceTitle(widget.id)}.pdf', text: invoice.whatsappMessage(ar,
  shopName), phone: invoice.customerPhone)`, then clears `_sending` when `mounted`.

- [ ] **Step 5: Run to verify they pass**

Run: `flutter test test/features/sales/view/ && dart format --output=none --set-exit-if-changed lib/l10n/gen && flutter analyze`
Expected: PASS; format exits 0; `No issues found!`

- [ ] **Step 6: Commit**

```bash
dart format lib/features/sales/view/invoice_view.dart lib/features/sales/view/widgets/sale_text.dart test/features/sales/view/invoice_view_test.dart test/features/sales/view/widgets/sale_text_test.dart
git add lib/l10n lib/features/sales/view/invoice_view.dart lib/features/sales/view/widgets/sale_text.dart test/features/sales/view/invoice_view_test.dart test/features/sales/view/widgets/sale_text_test.dart
git commit -m "Invoice (08): «واتساب» sends the PDF, replacing «طباعة»

Refs #29

Co-Authored-By: Claude Opus 4.8 <noreply@anthropic.com>"
```

---

### Task 10: Statement (07) sends the statement PDF

**Files:**
- Modify: `lib/features/debts/view/statement_view.dart`, `lib/features/debts/view/widgets/debt_text.dart`,
  `lib/l10n/arb/app_ar.arb`, `app_en.arb` (then `flutter gen-l10n`)
- Test: `test/features/debts/view/statement_view_test.dart`, `test/features/debts/view/widgets/debt_text_test.dart`

**Interfaces:**
- Consumes: `StatementCubit.send`/`done`/`isSending` (Task 5); `buildStatementPdf` (Task 6); `sendOnWhatsapp` (Task 7);
  `showStatementSendSheet` (Task 8); `AppIcons.whatsapp`; `SettingsCubit`.
- Produces: the reworked `StatementText.whatsappMessage`, 07's button, sheet wiring and listener.

- [ ] **Step 1: Change the statement-caption strings**

`whatsappStatement` keeps `(name, shop, amount)` but new copy «أهلًا يا {name}، ده كشف حسابك عند {shop}. المتبقي عليك
{amount} ج.م» ("Hello {name}, here is your statement at {shop}. You owe {amount} EGP"); add `whatsappStatementSettled
(name, shop)` «… حسابك خالص» ("… Your account is settled") with the spec's description. Run `flutter gen-l10n`.

- [ ] **Step 2: Write the failing tests**

`debt_text_test.dart` — rewrite the `whatsappMessage` test to the new copy:

```dart
// owing 1,300: 'أهلًا يا ⁨أحمد سعيد⁩، ده كشف حسابك عند ⁨زيوت التحرير⁩. المتبقي عليك 1,300 ج.م'
// with piasters: «1,300.50».
// at zero: 'أهلًا يا ⁨أحمد سعيد⁩، ده كشف حسابك عند ⁨زيوت التحرير⁩. حسابك خالص'
```

`statement_view_test.dart` — **delete** the base wa.me tests (the wa.me URL assertion, hide-at-0, phone «-» hiding
WhatsApp, no-phone hiding WhatsApp, and the `false`-reply-via-launch error). Add a `_FakeStatementCubit` recording
`send(full:)`/`done()` with a `push(state)`, plus `mockShare`+`mockWhatsapp`+`settleShare`:

```dart
// «واتساب» is the filled success button after «اتصال» (tooltips in tree order); shows with no phone and with «-»;
//   loading and error show none.
// while isSending the button is disabled.
// owing: a tap opens the sheet; «الفواتير اللي عليه» → send(full:false), «كشف حساب كامل» → send(full:true), dismiss →
//   nothing. At zero a tap sends send(full:true) with no sheet.
// ready (open, today 18 Oct 2026): sendFile path ends '/whatsapp/الفواتير المفتوحة 18-10-2026.pdf', exact caption
//   naming «زيوت التحرير», phone '201012345678', then done().
// ready (full): «كشف حساب 18-10-2026.pdf». At zero: the settled caption. No phone: phone null.
// English: sheet reads «What to send on WhatsApp?» / «Invoices still owed» / «Full statement»; file name and caption
//   stay Arabic.
// settings loading: «محل الجنزوري للزيوت». failed: the localized snackbar, nothing sent. false reply: share opens with
//   the same file and text.
// a statement re-emission while ready sends only once (listenWhen on the send field).
// layout: 320×640 at 1.3×, both languages, both buttons show, expectMeetsGuidelines.
```

- [ ] **Step 3: Run to verify they fail**

Run: `flutter test test/features/debts/view/statement_view_test.dart test/features/debts/view/widgets/debt_text_test.dart`
Expected: FAIL — new caption shape; no green button; no send wiring.

- [ ] **Step 4: Implement**

- `debt_text.dart`: `StatementText.whatsappMessage` → `remaining.isZero ? ar.whatsappStatementSettled(isolate(name),
  isolate(shop)) : ar.whatsappStatement(isolate(name), isolate(shop), AppFormat.money(remaining))`.
- `statement_view.dart`: make the builder a `BlocConsumer<StatementCubit, StatementState>` with
  `listenWhen: (p, c) => p is StatementLoaded && c is StatementLoaded && p.send != c.send`, so a statement re-emission
  mid-send does not re-fire the listener (sending twice, or re-showing the failure). Remove the old
  `_sendWhatsapp` (whatsappUri) and the hide-at-0/phone gating; drop the `whatsapp.dart` import, keep `url_launching`
  for the dial. In `actions`, after the dial, when `state is StatementLoaded` show `CustomIconButton(icon:
  AppIcons.whatsapp, tooltip: l10n.whatsapp, style: CustomIconButtonStyle.filled, tone: AppTone.success, onTap:
  state.isSending ? null : () => _choose(context, state))`. `_choose`: if `state.statement.remaining.isZero`
  `cubit.send(full: true)`; else `final full = await showStatementSendSheet(context); if (full != null)
  cubit.send(full: full)`. The listener on `send`: on `ready`, read the Arabic lookup, the shop name (`SettingsCubit`)
  and `title = state.full ? ar.statementTitle : ar.openInvoicesHeader`, then `await sendOnWhatsapp(context, pdf:
  buildStatementPdf(state.statement, state.invoices, ar, full: state.full, today: state.today, shop: settings),
  fileName: '$title ${AppFormat.fileDate(state.today)}.pdf', text: state.statement.whatsappMessage(ar, shopName), phone:
  state.statement.customer.phone)`, then `done()` while mounted; on `failed`, show `state.sendFailure!.localized(l10n)`.

- [ ] **Step 5: Run to verify they pass**

Run: `flutter test test/features/debts/view/ && dart format --output=none --set-exit-if-changed lib/l10n/gen && flutter analyze`
Expected: PASS; format exits 0; `No issues found!`

- [ ] **Step 6: Commit**

```bash
dart format lib/features/debts/view/statement_view.dart lib/features/debts/view/widgets/debt_text.dart test/features/debts/view/statement_view_test.dart test/features/debts/view/widgets/debt_text_test.dart
git add lib/l10n lib/features/debts/view/statement_view.dart lib/features/debts/view/widgets/debt_text.dart test/features/debts/view/statement_view_test.dart test/features/debts/view/widgets/debt_text_test.dart
git commit -m "Statement (07): «واتساب» sends the statement PDF

Refs #29

Co-Authored-By: Claude Opus 4.8 <noreply@anthropic.com>"
```

---

### Task 11: Retire the wa.me path

**Files:**
- Modify: `lib/core/utils/whatsapp.dart`, `lib/app/theme/app_icons.dart`
- Test: `test/core/utils/whatsapp_test.dart`, `test/app/theme/app_icons_test.dart`

**Interfaces:**
- Consumes: nothing. By now Tasks 9 and 10 use neither `whatsappUri`, `AppIcons.message` nor `AppIcons.print`.
- Produces: `whatsapp.dart` with only `whatsappNumber`.

- [ ] **Step 1: Prove nothing references the symbols**

Run: `grep -rn "whatsappUri\|AppIcons.message\|AppIcons.print" lib test`
Expected: no `lib/` hits, and only the `whatsapp_test.dart` `whatsappUri` group and the two `app_icons_test` rows.

- [ ] **Step 2: Update the tests (red)**

Remove the `whatsappUri` group from `whatsapp_test.dart`; remove `(AppIcons.message, 0xe116)` and `(AppIcons.print,
0xe141)` from `app_icons_test`'s `_codepoints`.

- [ ] **Step 3: Remove the code**

Delete `whatsappUri` (and its now-unused `RegExp` only if it is solely its own; `whatsappNumber`'s `_nonDigits` stays)
from `whatsapp.dart`; delete `AppIcons.message` and `AppIcons.print`.

- [ ] **Step 4: Run to verify green**

Run: `flutter test test/core/utils/whatsapp_test.dart test/app/theme/app_icons_test.dart && flutter analyze`
Expected: PASS; `No issues found!`

- [ ] **Step 5: Commit**

```bash
dart format lib/core/utils/whatsapp.dart lib/app/theme/app_icons.dart test/core/utils/whatsapp_test.dart test/app/theme/app_icons_test.dart
git add lib/core/utils/whatsapp.dart lib/app/theme/app_icons.dart test/core/utils/whatsapp_test.dart test/app/theme/app_icons_test.dart
git commit -m "WhatsApp: drop whatsappUri and the retired icons

Refs #29

Co-Authored-By: Claude Opus 4.8 <noreply@anthropic.com>"
```

---

### Task 12: Docs and the whole-branch check

**Files:**
- Modify: `CLAUDE.md`, `.claude/rules/architecture.md`, `.claude/rules/state-management-patterns.md`,
  `.claude/rules/localization.md`, `.claude/rules/theming.md` (widgets.md changed in Task 2)

**Interfaces:**
- Consumes: the names Tasks 1–11 built.
- Produces: documentation only, then the verified branch.

- [ ] **Step 1: Apply the spec's "Rules and docs" table (Revision)**

Edit `CLAUDE.md`, `architecture.md`, `state-management-patterns.md`, `localization.md` and `theming.md` exactly as the
Revision's "Rules and docs" table prescribes: the rewritten WhatsApp bullet (the PDF-to-chat flow, `sendOnWhatsapp`, the
channel, `buildStatementPdf`, Font Awesome, the share-plus and debts-import edges), the invoice bullet losing print, the
`url_launcher` bullet reduced to the dial, the "Not built yet" sentence (sends from 07/08 only; 08 does not print), the
issue line gaining #29, the architecture/state/localization edits, and `theming.md`'s three rows — **Fonts** (Font
Awesome Free 6.7.2's `fa-brands-400.ttf` vendored byte-identical, `FONT_AWESOME_LICENSE.txt` registered as Lucide's is),
**Icons** (every codepoint is Lucide except `AppIcons.whatsapp` = Font Awesome's `0xf232`), and **The document builders**
(`pdf_parts.dart` now converts `AppColors` for both PDFs). Confirm each "replace" anchor still matches (these five files
are untouched by Tasks 1–11).

- [ ] **Step 2: Verify the whole branch**

Run: `dart format --output=none --set-exit-if-changed lib test`
Expected: exit 0.

Run: `flutter analyze`
Expected: `No issues found!`

Run: `flutter test`
Expected: `All tests passed!` — the suite now drops the removed wa.me/print assertions and adds the new icon, licence,
footer, PDF-parts, statement-model, cubit, statement-PDF, send-helper, sheet and view tests. Report the final count the
run prints; do not assume it.

- [ ] **Step 3: Commit**

```bash
git add CLAUDE.md .claude/rules/architecture.md .claude/rules/state-management-patterns.md .claude/rules/localization.md .claude/rules/theming.md
git commit -m "Docs: WhatsApp sends the PDF into the chat

Refs #29

Co-Authored-By: Claude Opus 4.8 <noreply@anthropic.com>"
```

The whole-branch review, with its report in `docs/review/`, and the user's phone run on `test` (spec "Phone checks")
follow this plan.

## Deviations

- **Isolation marks in test strings are `⁨`/`⁩` escapes**, not literal characters, which the analyzer flags
  with `text_direction_code_point_in_literal`. The expected strings are unchanged character for character.
- **Task 1 (the font) and Task 8 (the Kotlin/manifest) are TDD exceptions**: a binary asset and native code with no Dart
  unit test. The font is pinned by the hash check in Task 1 Step 1; the native send is pinned by the phone checks.
- **Tasks 6, 8, 9 and 10 each edit the ARB** for their own keys and run `flutter gen-l10n`; this is unavoidable because
  a breaking copy change must ride with the view that consumes it to keep each task's suite green.
- **Task 5: `done()` builds a fresh `StatementLoaded`** rather than `copyWith`, so `sendFailure` clears cleanly; the
  effect is the plan's intent (back to `idle` with no invoices and no failure).
- **Task 6: `pdfTotalRow` gained an optional `size` parameter** so the per-invoice totals render at D17's size 10; the
  invoice output is byte-identical (it does not pass `size`). The standalone «خالصة»-green PDF test was dropped — the
  green is inseparable from the paid total row in the PDF bytes, covered by the full-mode-more-text test and phone
  check #8 — and Review Focus 1's data-source test was not duplicated, because the existing allocate-after-sale test
  already pins the live `getInvoice.paid`.
- **Task 11: retiring `whatsappUri`, `AppIcons.message` and `AppIcons.print` has no meaningful RED step**: it removes a
  feature, not add one. Removing the `whatsappUri` test group is prescribed by spec D23, not a weakening of a test to
  reach green.
