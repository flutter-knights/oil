# Audit — sales/invoice (08) · فاتورة {number}

Scope: screen **chrome only** — app bar (title/subtitle + back), `PdfPreview` body + framing,
`FormFooter` print/share, loading/error states. The A5 PDF layout (`buildInvoicePdf`) is fixed code, out of scope.
`before/` is thin: only `figma.png` (the A5 paper + chrome), no `_sheet.png`, no emulator capture — chrome audited from code.
Skills: design-critique, accessibility-review, ux-copy.

## P0
_None._ The chrome maps to the kit and functions; issues below are hierarchy, missing copy, and loading polish.

## P1

| # | Axis | Issue | Evidence | Fix |
|---|---|---|---|---|
| 1 | consistency / copy | Figma 08 shows a reassurance caption **under the paper** — «التكلفة والربح مش بيظهروا على الفاتورة» (owner sees cost/profit never print). The screen renders nothing like it; no ARB key exists (only `cost` «التكلفة»). | `figma.png`; `invoice_view.dart:93-110`; `app_ar.arb:151` | Add the caption as a muted line (`TS.regular12`, `onSurfaceVariant`) between the preview and `FormFooter`, with a new ARB key. Keep the exact Egyptian wording. |
| 2 | hierarchy / loading | Loading is two jarring phases: (a) a bare centred spinner with **no footer** — screen reads as empty/broken; (b) after `InvoiceLoaded` the footer pops in and print/share enable **while the PDF is still rasterising** inside `PdfPreview`. Two spinner styles, a jumping layout, and actions live before the page is drawn. | `invoice_view.dart:78-80` (phase a), `:112-121` (footer appears), `PdfPreview` internal spinner (phase b) | Give phase (a) a labelled state («بنجهّز الفاتورة…») and reserve the footer's height so it doesn't jump; the task calls PDF render the real loading, so set expectations there, not a naked spinner. |

## P2

| # | Axis | Issue | Evidence | Fix |
|---|---|---|---|---|
| 3 | copy / RTL | Subtitle «معاينة PDF · A5» leans on jargon a shopkeeper won't parse (PDF, A5) and chains them with a decorative middle-dot + two Latin runs (bidi churn). | `app_ar.arb:412`; `invoice_view.dart:76` | «معاينة قبل الطباعة» or «الفاتورة جاهزة للطباعة» — drops the Latin runs and the dot; keep paper size, if needed, inside the print dialog. |
| 4 | hierarchy | Print is primary (filled), Share ghost. With no thermal/A5 printer at the counter (thermal deferred), sending the PDF is likely the commoner act. Judgment call — printing stays A5 since thermal is deferred. | `invoice_view.dart:112-121` | Consider Share as primary, or give both equal (two filled/tonal) weight. |
| 5 | copy | Error + preview-error reuse the generic «حصلت مشكلة، حاول تاني»; a preview failure has a clearer cause. | `app_ar.arb:31`; `invoice_view.dart:82,101` | A preview-specific line, e.g. «مقدرناش نجهّز الفاتورة، حاول تاني». |
| 6 | spacing / framing | The white A5 floats on the grey surface with no explicit page gutter or boundary from tokens; the paper reads as bleeding to the edges. | `invoice_view.dart:96-99` (`scrollViewDecoration` only) | Add `AppSpacing.s16` page padding and a faint `outlineVariant` frame so the paper reads as a document on the grey page (`theming.md`: 700 inks / grey200 boundary on grey050). |

## Non-issues (checked, no action)
- **Back-button target.** `AppScaffold` uses `CustomIconButton(size: 34)` but sets no `tapTargetSize`, so Material pads the hit area to 48dp — visual 34, tap 48. `app_scaffold.dart:37-41`, `custom_icon_button.dart` (no `shrinkWrap`). Shared chrome; no failure.
- **Figma back chevron** sits top-start (right in RTL), same as code — no mismatch.
- **Title bidi.** «فاتورة 1042» (bare Latin number after Arabic) renders correctly without `<bdi>`; Figma's stray `#1042` is the hazard and the ARB already drops the `#` (`app_ar.arb:407`).

## What works
- Chrome is pure kit — `AppScaffold` + `FormFooter` + `PdfPreview`; no raw Material button/bar (`invoice_view.dart:74,93,113`).
- `useActions: false` strips PdfPreview's own toolbar, so the app owns one print/share convention in a thumb-reachable footer (`:95,112-121`).
- Strong screen-reader support: `Semantics` container label isolates the customer name and money (`:87-92`), honouring `AppFormat.isolate`.
- Error state has retry in Egyptian register; back affordance mirrors correctly in RTL.
- ARB drops the `#` from `invoiceTitle` — correct call that sidesteps a bidi reorder Figma's mock showed (`app_ar.arb:407`).

## Skills used
design-critique · accessibility-review · ux-copy
