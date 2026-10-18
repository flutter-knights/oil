# Simplify — issue #29 (WhatsApp: the PDF into the chat)

**Date:** 2026-10-18
**Scope:** `git diff main...HEAD` on `29-whatsapp-send-a-customer-their-balance-or-invoice-07-08` at `6705fb4`,
after the 2026-10-18 code review. Generated files, ARB files and docs are left out. This pass covers the
PDF-to-chat revision; the superseded wa.me round had its own `2026-10-17-issue-29-simplify.md`.
**Method:** one reviewer made one pass over all four angles (reuse, simplification, efficiency, altitude), then
applied the findings that were clearly better. Every change keeps behaviour. `dart format` is clean (358 files, 0
changed), `flutter analyze` is clean, and `flutter test` passed 1402/1402 before and after. `lib/` lost 7 lines net;
one duplicated test helper moved into `test/support/`.

## Applied

| Finding (angles) | Change |
|---|---|
| `StatementCubit.watch` built a throwaway `StatementLoaded`, then copied the four send-state fields back onto it (simplification) | `current.copyWith(statement:, today:)` keeps those fields and overwrites the two; the bare constructor serves only the non-loaded case. `_today()` is read once |
| `send()`'s `ready` emit passed `full: full` (efficiency, altitude) | The `inProgress` state it copies already carries `full`, and `watch` preserves it across a re-emit; the argument is gone |
| `invoice_view`'s footer wrote `onPrimary: _sending ? null : …` beside `isLoading: _sending` (reuse, altitude) | `CustomElevatedButton` already drops the tap while loading, and every other `FormFooter` caller passes its callback unconditionally; the ternary is gone, so 08 reads like 03, 05 and the sheets |
| `sendOnWhatsapp` used `var sent = false;` and set it `false` again in both `on …` arms (simplification) | A private `_sendFile(path, text, phone)` returns `false` from each arm; the caller is `if (!await _sendFile(…))`. The outer `catch` still covers the PDF await, the file write and the share |
| The PDF title `full ? ar.statementTitle : ar.openInvoicesHeader` was computed in `buildStatementPdf` for the heading and again in `_sendPdf` for the file name (reuse) | One `statementPdfTitle(ar, full:)` beside `statementTotals` serves both, so the heading and the file name cannot drift |
| `pdf_parts.dart` exported `pdfBandColor`, read only by `pdfBand` in the same file (altitude) | Back to the private `_band` `main` had; the only `pdf…` colours left public are the ones `statement_pdf.dart` reads |
| The move into `pdf_parts.dart` had swapped `RegExp('[؀-ۿ]')` for the literal glyphs `[؀-ۿ]`, whose `U+0600` is an invisible format mark (altitude) | The escapes are restored: the range reads as a range again and the move is faithful to `main` |
| `whatsapp_sending_test` and `invoice_view_test` each defined an identical 40-round real-time drain helper (reuse) | One `drainAsync(tester)` in `test/support/pump_app.dart`, beside `settleSnackBar`, serves both |

## Skipped

- **A shared `shopName` getter for `settings?.shopName ?? ar.appTitle`:** the two new call sites (`_sendPdf`, `_send`)
  read it off `SettingsCubit`, but `home_view.dart`, unchanged on `main`, holds the same fallback, so a getter would
  either leave that copy out of step or touch code this diff did not change. `pdf_parts.dart`'s `shop?.shopName ??
  ar.appTitle` is `main`'s `invoice_pdf` line moved as is, over a `ShopSettings?` rather than the cubit. The 10-17 pass
  skipped the getter for the same `home_view` reason.
- **One `whatsappMessage` across `Statement` and `Invoice`:** the two live in different features, `core/` cannot import a
  feature, and the spec chose per-feature (D6, D7). Both the code review and the 10-17 pass left it.
- **A `pdfSave` wrapping `pdfDocument()` + `pdfPage()` + `doc.save()`:** `pdfPage` is already the shared seam; folding
  the two surrounding lines in adds a layer for two builders that each read fine, and each pre-computes locals between
  the three calls.
- **`send()`'s per-iteration `current is! StatementLoaded || current.send != inProgress` guard (twice), and the
  post-loop `if (isClosed) return;`:** Dart cannot early-return from an extracted closure, and the `isClosed` line is the
  defensive idiom the rest of the cubit uses; both read as the surrounding state machine does.
- **Per-file expected captions** (`_owing`/`_settled`, `_cashCaption`/`_debtCaption`, `head`): each test keeps its own
  whole string so it fails on its own; `test/support/` holds models and fakes, not expected copy (the 10-17 pass's rule).
- **`TestWidgetsFlutterBinding.ensureInitialized()` in `whatsapp_sending_test`:** its siblings (`invoice_pdf_test`,
  `statement_pdf_test`, the app tests) keep the same line, so it reads like its neighbours.
- **The plan's `pdfBandColor` mention:** the plan is left as executed, as the 10-17 pass left it. The spec, `CLAUDE.md`
  and `.claude/rules/` name no symbol this pass changed, so no doc snippet moved.
