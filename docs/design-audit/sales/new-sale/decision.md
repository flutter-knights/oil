# sales/new-sale — decision

| variant | hierarchy | brand | rtl | a11y | density | flutter_cost | perf | total |
|---|---|---|---|---|---|---|---|---|
| a | 4 | 3 | 5 | 5 | 5 | 3 | 5 | **30** |
| b | 4 | 5 | 5 | 4 | 4 | 5 | 5 | **32** |
| c | 4 | 3 | 3 | 4 | 2 | 2 | 5 | **23** |

UX judge scored hierarchy/brand/rtl/a11y/density; Flutter judge scored flutter_cost/perf.

**Winner:** variant-b

## Justification

B wins on total (32) and both judges recommend it. The deciding constraint is cross-screen form
consistency: the anchor group (products) already crowned the sectioned **SectionCard** form for
new-product and the stop-sheet, and new-sale is a form, so B is the directly consistent choice —
three SectionCards (العميل / الأصناف / الدفع) + FormFooter + amber CalloutPanel + the identical
grey-track inset-pill CustomSegmentedControl. It is purely additive to the shipped structure (no
net-new structural widgets, lowest perf risk), closes every audit P1/P2, and is the only variant
whose 1.3× render matches its final HTML and visibly survives the text-scale test. A is the strongest
alternative and wins raw density, but it abandons the anchor's SectionCard form for the card-less
ruled idiom products already rejected, swaps the kit CalloutPanel for a bespoke warning rail, and
leans on a dashed add-row border Flutter can't draw natively (CustomPainter) — consistency and cost
B avoids while staying adequate in density for a short form. C is last: a 3-step wizard (the stepped
idiom products rejected) that regresses operate-mode density with ~110px of permanent chrome and
extra «التالي» taps, breaks bidi by wrapping whole mixed product titles in one isolate, hides the
customer-entry heart of the sale behind a recap, and omits the discard guard both siblings drew.

**Best idea to graft from a runner-up (A):** A's whole-row-tappable line edit affordance — a larger
edit target than B's pencil icon button, at no extra cost — fold it into B's SaleLineCard.

## Flutter mapping (winner — variant B, effort S)

Widget tree:

```
AppScaffold
  body: Column[
    appbar-row( back CustomIconButton [chevron-right, RIGHT edge], title «بيع جديد», «إلغاء» text button ≥48 [LEFT] ),
    Expanded( SingleChildScrollView(grey page, padding 16, spacing 12) -> Column[
      SectionCard( AppAutocompleteField customer ),
      SectionCard( Row[ SectionHeader «الأصناف · n», add text button ]
                   + SaleLineCard list   OR   single full-width add-row CTA when empty ),
      SectionCard( Row[ label, CustomSegmentedControl كاش/آجل ]
                   + CalloutPanel(warning)[ pair( CustomNumericInput paidNow + DeferredRemainderField ),
                                            pair( CustomTextInput plate(req) + phone(ltr) + no-phone caption ) ] ),
    ] ),
    FormFooter( leading: total/list/«وفّر» stack [money frame], primary «حفظ وإصدار الفاتورة» ),
  ]
  PopScope -> showAppBottomSheet( AppBottomSheet «تلغي البيع؟», danger, FormFooter primaryTone: danger )
```

Kit widgets to reuse (paths under `/Users/sameh/Documents/flutter_projects/oil-design-audit/lib/core/widgets`):
- `app_scaffold.dart`, `custom_icon_button.dart`, `section_card.dart`, `section_header.dart`
- `app_autocomplete_field.dart` (customer), `custom_segmented_control.dart` (كاش/آجل inset-pill track)
- `callout_panel.dart` (warning — the deferred block), `custom_numeric_input.dart`, `custom_text_input.dart`
- `form_footer.dart` (total anchor via `leading`), `app_bottom_sheet.dart` (SheetHeader icon-in-container matches B's discard header)
- feature-local: `features/sales/view/widgets/sale_line_card.dart` (retint white + outline-variant; ensure 12px shortage note; graft A's whole-row tap), `deferred_remainder_field.dart` (retint danger→info, drop its FittedBox)

New components: **none structural.**

Proposals (`--p-*`) / kit deltas:
- `FormFooter.primaryTone` (`AppTone? primaryTone`) — shared with the products group; pass `AppTone.danger`
  for the discard sheet's primary. Not per-variant.
- Debt-pair one-per-row: a small `LayoutBuilder` + `MediaQuery.textScalerOf` breakpoint helper (no new token).
- `deferred_remainder_field.dart` retint danger→info and drop FittedBox (resolves P1-4) — shared delta.

Shared gap (not a B-specific cost): none of the three draws the `isBusy`/saving state — B adds it with the kit spinner (`custom_elevated_button.dart` loading affordance / FormFooter busy primary).

Owner item (flagged, not built): the «نقدي»/blank-customer cash-sale path — `_validate` forces
`customerName` required regardless of `isDebt` (`new_sale_cubit.dart:165`). A cubit/validation
(data-model) decision for the owner, not a design change.

**Estimated effort: S.**
