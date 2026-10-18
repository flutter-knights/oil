# Decision — products/stop-product-sheet

## Rubric

| Variant | Hierarchy | Brand | RTL | A11y | Density | Flutter cost | Perf | Total |
|---|---|---|---|---|---|---|---|---|
| a «دفتر الجرد» | 4 | 3 | 5 | 3 | 4 | 3 | 5 | 27 |
| **b «نفس الشكل، مظبوط»** | 4 | 5 | 5 | 4 | 4 | 5 | 5 | **32** |
| c «الرف» | 3 | 4 | 5 | 3 | 3 | 2 | 5 | 25 |

Hierarchy / brand / RTL / a11y / density from the UX judge; Flutter cost / perf from the Flutter judge (5 = cheapest / safest).

**Winner:** variant-b

This is a single-action, reversible stop confirmation a shopkeeper taps all day, so the brief's operate-mode priorities — speed, scannability, consistency — outrank decoration, and the smallest correct surface wins. B is the only variant that keeps **both** invariants of the sibling confirm sheets (restore, shortage): FormFooter's side-by-side footer and the 14px theme sheet radius, while closing all three audit findings (non-Cairo body, size-less subtitle, blue action under an amber header) with the existing kit. It is the cheapest build — the real `stop_product_sheet.dart` is already `AppBottomSheet + FormFooter(decorated:false)`, so B is three edited lines plus one additive `FormFooter.primaryTone` param — and the cleanest on tokens (scrim via `var(--c-on-surface)` + opacity, no raw colour outside `:root`). A and C break consistency (A: 28px non-token radius, raw rgba scrim, a stacked footer that diverges from FormFooter; C: a product-peek surface the app lacks, a changed row-tap trigger, an undrawn resting state, a borderline AA «ج.م»).

**Graft from a runner-up:** A's best idea is anchoring the source row — showing the originating row's trailing ⋮ in its active state so the sheet is visibly tied to the product it stops. It is the strongest "which product am I stopping?" cue of the three and costs nothing to add once the row already carries a stop control.

## Flutter mapping (winner)

Widget tree:

```
showAppBottomSheet →
  AppBottomSheet(
    title: l10n.stopProductTitle,              // «إيقاف المنتج؟»
    subtitle: product.sizedTitle(l10n),        // «زيت الملكي — 4 لتر», bidi-isolated (fixes #2)
    icon: AppIcons.warning,
    tone: AppTone.warning,
    child: Text(
      l10n.stopProductBody,                     // «هيتخفى من البيع والنقص، وتاريخه محفوظ.»
      style: TS.regular13.copyWith(color: context.colorScheme.onSurfaceVariant),  // fixes #1
    ),
    footer: FormFooter(
      decorated: false,
      primaryLabel: l10n.stopProduct,           // «إيقاف»
      primaryTone: AppTone.warning,             // amber700/white fill (fixes #3)
      onPrimary: () => pop(true),
      secondaryLabel: l10n.cancel,              // «إلغاء»
      onSecondary: () => pop(false),
    ),
  )
```

Existing kit to reuse (`/Users/sameh/Documents/flutter_projects/oil-design-audit/lib/core/widgets`):
- `app_bottom_sheet.dart` — `AppBottomSheet` (SheetDragHandle + SheetHeader), the whole shell unchanged.
- `form_footer.dart` — side-by-side footer, `decorated: false`.
- `custom_elevated_button.dart` — both buttons via FormFooter.
- `app_tone.dart` — `AppTone.warning` (`.solid` = amber700 / white, confirmed `app_tone.dart:42-49`).

Feature widget reused:
- `lib/features/products/view/widgets/product_text.dart` — `sizedTitle` for the subtitle.
- `lib/features/products/view/widgets/stop_product_sheet.dart` — the actual edit site; this winner is that file with three edited lines.

New shared component needed:
- **One additive param** on `form_footer.dart`: `AppTone? primaryTone` (default null), passed through to `CustomElevatedButton(tone:)`. No behaviour change for the restore/shortage sheets that share the grammar. This is the only kit change B implies.

`--p-*` proposals relied on: none. All colours resolve to code `--c-*` tokens.

## Estimated effort: S
