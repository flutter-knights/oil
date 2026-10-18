# sales/invoice — decision

Scope: screen chrome only. The A5 PDF layout (`buildInvoicePdf`/`invoice_pdf.dart`) is fixed code,
out of scope; every variant redraws the paper only as a faithful reference.

## Rubric (UX judge: hierarchy/brand/rtl/a11y/density · Flutter judge: flutter_cost/perf)

| variant | hierarchy | brand | rtl | a11y | density | flutter_cost | perf | total |
|---------|-----------|-------|-----|------|---------|--------------|------|-------|
| a | 4 | 4 | 2 | 4 | 4 | 2 | 5 | 25 |
| b | 4 | 3 | 5 | 3 | 4 | 4 | 5 | 28 |
| c | 5 | 4 | 5 | 3 | 4 | 4 | 5 | 30 |

**Winner:** variant-c

## Justification

C takes the highest total and the lead survives the one contested point: strip the Share-primary
call (hierarchy 5→4) and C is still 29 to B's 28, so there is no stronger reason to deviate from the
total. A is out — it draws the back chevron on the LEFT, a real RTL defect that also breaks the
products anchor (back on the right) and is unbuildable against AppScaffold's auto-leading (verified
`app_scaffold.dart:30-41`, leading placed first = right in RTL). Between B and C both put the back on
the right; C wins on body fidelity — square `border-radius:0` paper matches the unclipped `BoxFit.cover`
PdfPreview raster, where B rounds 14px over a square bitmap and leaves corners poking past. C's
Share-primary is a defensible read of audit P2-4 («Consider Share as primary… no counter printer,
thermal deferred»), which is explicitly a judgment call; the owner can reverse it in one line by
swapping `onPrimary`/`onSecondary` (both already nullable), so it does not block shipping.

**Graft from a runner-up (A):** mark the PdfPreview container `role=img` with an isolated summary
`Semantics` label «رقم · عميل · إجمالي» (A was the only variant to model the real paper semantics).
Do **not** take A's dashed A5-shaped loading placeholder — it is a skeleton (dropped by the loading
anchor) and a dashed border needs a CustomPainter; C's labelled spinner «بنجهّز الفاتورة…» is enough.

## Flutter mapping (winner)

Edit site: `lib/features/sales/view/invoice_view.dart`. PDF layout untouched.

```
AppScaffold(                                   // outlined back, auto-placed first = right in RTL (free)
  title: l10n.invoiceTitle(id),
  subtitle: l10n.invoicePreview,               // reworded → «معاينة قبل الطباعة»
  body: Column[
    Expanded(PdfPreview(                        // role=img + «رقم · عميل · إجمالي» Semantics (graft A)
      build: _layout, useActions: false, initialPageFormat: a5,
      previewPageMargin: EdgeInsets.all(AppSpacing.s16),          // s16 gutter — P2-6
      pdfPreviewPageDecoration: BoxDecoration(color: white,       // square frame, no radius, no shadow
        border: Border.all(color: outlineVariant)),
      loadingWidget: labelled CircularProgressIndicator + «بنجهّز الفاتورة…»,   // P1-2 phase b
      onError: ScrollableCenter(CustomErrorView(message: l10n.invoicePreviewError)))),   // P2-5
    Text(l10n.invoiceCostHidden),               // muted TS.regular12 onSurfaceVariant, pinned — P1-1
  ],
  bottomBar: FutureBuilder(_pdf →               // reserve footer, disable both until bytes resolve — P1-2 phase a
    FormFooter(
      primary: Share (filled), onPrimary: resolved ? _share : null,
      secondary: Print (ghost), onSecondary: resolved ? _print : null)),
)
```

Reuse (kit, under `/Users/sameh/Documents/flutter_projects/oil-design-audit/lib/core/widgets/`):
- `/Users/sameh/Documents/flutter_projects/oil-design-audit/lib/core/widgets/app_scaffold.dart` — title + subtitle + outlined back (right in RTL)
- `/Users/sameh/Documents/flutter_projects/oil-design-audit/lib/core/widgets/form_footer.dart` — `Row[Expanded(primary), Expanded(ghost)]`; primary = Share, first = right in RTL; nullable callbacks give the disabled/reserved loading footer with no kit change
- `/Users/sameh/Documents/flutter_projects/oil-design-audit/lib/core/widgets/custom_error_view.dart` + `/Users/sameh/Documents/flutter_projects/oil-design-audit/lib/core/widgets/scrollable_center.dart` — error state
- `/Users/sameh/Documents/flutter_projects/oil-design-audit/lib/core/widgets/custom_icon_button.dart` — `CustomIconButtonStyle.outlined` back (AppScaffold applies it)
- `lib/app/theme/app_icons.dart` (`AppIcons.print`/`share`/`back`); `printing` 5.15.1 `PdfPreview` (`previewPageMargin`, `pdfPreviewPageDecoration`, `loadingWidget`, `onError` all verified present)

New components: none. Kit changes: none (footer disable uses existing nullable callbacks).

`--p-*` proposals: none (brand fixed; all colours map to existing `--c-*` tokens).

ARB (flag for owner, do not touch app code):
- `invoiceCostHidden` «التكلفة والربح مش بيظهروا على الفاتورة» (new — P1-1)
- `invoicePreparing` «بنجهّز الفاتورة…» (new — P1-2)
- `invoicePreviewError` «مقدرناش نجهّز الفاتورة، حاول تاني» (new — P2-5)
- `invoicePreview` reworded «معاينة PDF · A5» → «معاينة قبل الطباعة» (P2-3)

Owner call: Print-vs-Share primary. C ships Share-primary per P2-4; both Figma 08 and the shipping code
use Print-primary. Reversible by swapping the two FormFooter callbacks — no structural change.

## Estimated effort: S
Chrome-only; three param changes on an existing PdfPreview, a pinned caption, a reserved-footer
FutureBuilder, an error branch, and four ARB strings. No kit change, no new component.
