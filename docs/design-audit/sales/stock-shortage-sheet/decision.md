# sales/stock-shortage-sheet — decision

Two judges (UX first, then Flutter). Rubric below uses the UX judge for hierarchy/brand/rtl/a11y/density
and the Flutter judge for flutter_cost/perf.

| variant | hierarchy | brand | rtl | a11y | density | flutter_cost | perf | total |
|---|---|---|---|---|---|---|---|---|
| a | 5 | 5 | 5 | 5 | 5 | 5 | 5 | **35** |
| b | 3 | 3 | 4 | 4 | 4 | 3 | 5 | 26 |
| c | 4 | 4 | 5 | 5 | 3 | 5 | 5 | 31 |

**Winner:** variant-a

## Justification

A is the audit's exact prescription for P1: two quiet bordered context tiles (المطلوب 6 / المتاح 4)
above a full-width, start-aligned danger hero «بعد البيع / سالب 2 لتر · راجع العدّ» (bold22) that owns
the sheet — a clean two-tier read, not a re-toned row-of-three. It keeps «راجع العدّ» (the anchored
StockPill-negative copy), grows cleanly at 1.3× (feature-local hero, no FittedBox — verified), is the
most on-brand with the start-aligned products ledger, and is the only variant that needs no edit to a
shared widget's internals. B only re-tones the audited three-across row, leaving the decisive figure in
the RTL last-scanned slot, drops «راجع العدّ», and must strip MetricTile's FittedBox (blast radius across
Home/Sales/Debts). C's centred bold28 hero is strong but deviates from the start-aligned header, demotes
the useful المطلوب/المتاح context to one line, and needs a new ARB key. Both judges score A top (34/34);
Flutter judge names C a co-winner but concedes A reuses more existing kit.

**Graft from a runner-up:** take C's single collapsed context line «المطلوب 6 لتر · المتاح 4 لتر» as the
1.3× / narrow fallback — if the two bordered tiles ever crowd at the largest text scale, drop them to C's
one-line form (composed from the existing `shortageRequested`/`shortageAvailable` keys) rather than
wrapping the tiles.

## Flutter mapping (winner A)

Edit site: `lib/features/sales/view/widgets/stock_shortage_sheet.dart` (stateless `showModalBottomSheet`,
returns `bool?`; no cubit). Populated-only is correct.

Widget tree:
```
showAppBottomSheet                       // lib/core/widgets/app_bottom_sheet.dart (14px radius, scrollable)
 └ Column
    ├ SheetHeader(tone: AppTone.danger,  // lib/core/widgets/sheet_header.dart
    │   icon: AppIcons.warning,
    │   title: shortageTitle,
    │   subtitle: product.sizedTitle)    // bidi-isolated Latin grade
    ├ Row([
    │   MetricTile(style: bordered, label: shortageRequested, value: «6 لتر»),   // lib/core/widgets/metric_tile.dart
    │   MetricTile(style: bordered, label: shortageAvailable, value: «4 لتر»),
    │ ])
    ├ _ShortageResultBand(...)           // NEW feature-local — full-width danger container
    ├ Text(shortageBody, TS.regular13 / onSurfaceVariant)
    └ FormFooter(                        // lib/core/widgets/form_footer.dart
        primaryLabel: shortageAddAnyway, primaryTone: AppTone.warning,
        secondaryLabel: shortageEditQuantity)
```

Kit widgets reused as-is (paths under `/Users/sameh/Documents/flutter_projects/oil-design-audit/lib/core/widgets`):
- `app_bottom_sheet.dart` — the sheet shell, 14px radius, `isScrollControlled` + `SingleChildScrollView`.
- `metric_tile.dart` — `MetricTile(style: MetricTileStyle.bordered)` ×2 for the two inputs (surfaceContainer
  fill + outlineVariant border + AppRadii.card). Minor shared polish: raise the tile label 11px→12px.
- `form_footer.dart` → `custom_elevated_button.dart` — the footer (primary right in RTL).
- `money_text.dart`, `TypographyStyles` (`TS`) — type + money frame.

New components:
- **`FormFooter.primaryTone`** (shared kit change, already listed in products `_components.md §4`): a new
  `AppTone?` param forwarded to `CustomElevatedButton(tone:)` (the tone arg already exists,
  `custom_elevated_button.dart:27`); used here as `AppTone.warning` for «أضِف برضه». Header stays danger.
- **`_ShortageResultBand`** (feature-local): a danger-container `Container` (AppTone.danger container fill +
  border, AppRadii.card) holding a Row of `Text shortageAfter` + `Text stockNegativeLitres` (TS.bold22,
  danger ink) + `Text stockRecount`. No FittedBox, so the figure grows at 1.3× — this is why the hero is
  NOT a `MetricTile` (its value FittedBox, `metric_tile.dart:101-107`, would re-introduce audit P2).

`--p-*` proposals: none. No new colours — reuses existing `danger` (header + band) and `warning` (primary)
tones; the only copy need is existing ARB (`shortageTitle/After/Requested/Available/Body`,
`stockNegativeLitres`, `stockRecount`, `shortageAddAnyway`, `shortageEditQuantity`) — no new key.

**Estimated effort: S** — one feature-local band widget, one additive `FormFooter` param (shared with the
products kit change), two bordered MetricTiles as-is, no new ARB key, no new token.
