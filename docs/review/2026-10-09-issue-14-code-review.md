# Code review — issue #14 (the invoice)

**Date:** 2026-10-09
**Scope:** `aa9fe6a..60e39dc` on `14-invoice-preview-print-and-share-a-sale-08`: the invoice models and `getInvoice`,
`pdf` and `printing`, `pdfText`, the A5 invoice PDF, `InvoiceCubit`, the invoice screen (08) and `/invoice`, opening
the invoice after a save and from the sales tab's rows, and the docs.
**Method:** each of the plan's 8 tasks had a fresh implementer and a fresh reviewer (spec and quality). The data read,
the glyph rule, the PDF, the screen and the save flow were reviewed on the most capable model, and the screen was
also implemented on it. Then came a whole-branch review: four reviewers on the most capable model, one per angle
(correctness and data, UI/RTL/kit/accessibility, tests, spec and conventions), with a sceptic challenging each one's
findings. `dart format` is clean, `flutter analyze` is clean, `flutter test` passes 748/748, and the debug arm64 APK
builds.
**Verdict:** ready to merge. No Critical or Important findings survived the sceptics; three Important claims were
downgraded to Minor, and the useful minors were fixed.

## Per-task reviews

6 of 8 tasks passed their first review. Two took one fix round each:

| Task | Finding | Fix |
|---|---|---|
| 2 (models, `getInvoice`) | The litre counting and pricing rule was copied from `SaleLine` into `InvoiceLine` (plan-mandated) | `LineUnit` gained `count(qty)` and `times(price, qty)`; both models delegate |
| 4 (the PDF) | From seven lines on, a page break split the totals: «الباقي آجل» printed alone on a sheet with no shop, number or customer (plan-mandated) | Each line row with its hairline, and the rule with the totals, sit in a `pw.Inseparable` (a bare `pw.Column` still splits in `pdf` 3.13.1); pages after the first carry «فاتورة {id}». Tests pin the three totals on one page at 7 and 8 lines |

## Whole-branch review — fixed in `541c6c9` and `60e39dc`

| # | Finding (angle) | Fix |
|---|---|---|
| 1 | Pages after the first showed four unlabelled number columns (UI) | Continuation pages repeat the column band under «فاتورة {id}» |
| 2 | A wrapped Latin product name hugged the dash instead of the cell's start edge (UI) | A Latin-only piece is right-aligned |
| 3 | Screen readers got an unlabelled image for the preview (UI) | A labelled semantics container reads «فاتورة 1065 · customer · total» and leaves the preview's error view reachable |
| 4 | A failed PDF build would show the preview's own English error (parked from Task 6) | `PdfPreview.onError` shows the app's localized error; its retry rebuilds the PDF, and a test fails the font load to prove it |
| 5 | Nothing pinned that the PDF draws «الإجمالي», or that the whole totals block shares a page (tests, downgraded) | The cash, unpaid آجل and 7/8-line tests assert the 14 pt total |
| 6 | Nothing pinned the continuation header (tests) | The 30-line test finds the header and the band on a later page |
| 7 | Nothing pinned "the invoice is always Arabic" (tests, downgraded) | A view test in English compares the PDF's content with the Arabic build |
| 8 | `theming.md`'s PDF exception covered colours but not the builder's point sizes and gaps; one 359-character line (conventions, UI) | The exception covers paper points and font sizes, wrapped at 100 columns |

## Rejected

- «Use `AppLocales.arabic` instead of `const Locale('ar')`»: the spec and the plan spell the literal, no rule asks for
  the constant, and `lookupAppLocalizations` resolves either the same.
- «The sales spec still describes the old save button»: its D1 marks that behaviour as lasting until the invoice
  lands, and earlier specs are not back-edited (the invoice spec's docs table is the binding list).
- «Frame 08's backdrop decision is unrecorded»: the invoice spec records it (`scrollViewDecoration`, the page colour).

## Rulings taken during the run

- The PDF is a `pw.MultiPage`, not one page: a single `pw.Page` silently dropped the totals of a long sale. An ordinary
  sale still fits one A5 page.
- Review Focus 3 is pinned by byte identity: a text-size change re-rasters the preview with the same bytes (the
  preview reads `MediaQuery`), a locale change raises no second raster, and print and share hand over those bytes.
- A `go` to `/invoice` with a bad `extra` lands on the sales tab; a `push` stacks the sales page on the current branch.
  Callers always pass an `int`.
- No text-helper test for «ج.م»: it is its own PDF piece, covered by the PDF tests and the sample render.
- `pw.Table` lays its columns out left to right whatever the direction, so the table is built from `pw.Row`s.
- Commits name the model that wrote them in their `Co-Authored-By` line.

## Deferred (minor)

- `pdf` reserves the footer's height on every page, so pages before the last end with a blank band one line tall.
- Overlapping `InvoiceCubit.load` calls are not guarded (retry only shows in the error state).
- Print and share drop the caught error, and a second tap while the dialog opens starts a second job.
- The system back after a save is exercised under a throwaway router, not the real routes.
- `invoiceLineQuantity` repeats the bottle threshold (`sizeMl <= 1000`) from `ProductText.countsBottles`.
- `pdfText` treats Arabic marks outside U+064B–U+0652 as non-joining (the spec accepts it).
- The debug arm64 APK grew from 92.2 MB to 126.8 MB: `kernel_blob.bin` carries `pdf`, `printing` and their dependency
  tree unoptimised. A release build tree-shakes it.
- Not run here: the on-device check (save a cash and a آجل sale, print to a PDF printer, share, open an older invoice
  from 02).
