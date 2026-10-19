# Decision — products/product-actions-sheet

New surface: the products-A row ⋮ now opens this four-action menu (تعديل · توريد · جرد · إيقاف) instead of going straight to the stop sheet. Resolves Products open-Q #7. The sheet reads the product for its header and routes; it writes nothing.

## Rubric

| Variant | Hierarchy | Brand | RTL | A11y | Density | Flutter cost | Perf | Total |
|---|---|---|---|---|---|---|---|---|
| a «على البنك» (dense) | 4 | 3 | 5 | 4 | 5 | 4 | 5 | 30 |
| **b «نفس الشكل، مظبوط»** | 5 | 5 | 5 | 5 | 4 | 5 | 5 | **34** |
| c «ضبط المخزون» (rich) | 3 | 3 | 4 | 2 | 3 | 3 | 5 | 23 |

Hierarchy / brand / RTL / a11y / density from the UX judge; Flutter cost / perf from the Flutter judge (5 = cheapest / safest).

**Winner:** variant-b

This is a transient menu sheet whose only jobs are "which product am I acting on?" and "route me to the right flow", and the whole group's coherence rides on the tone system locked by the shipped Products winners: shortage = `danger` and lives ONLY on the StockPill; إيقاف = the ONLY warning (amber); the recount fix-it = a primary (blue) pull. B is the only variant that honours all three at once — جرد as a primary-blue pull on negative, `AppTone.warning` on إيقاف only, danger confined to the header StockPill (ok quiet, negative danger-container) — while also carrying stop-sheet-B's active-⋮ graft and the hints that disambiguate توريد=add from جرد=set. It is also the cheapest to ship: its rows map straight onto the existing `AppListTile` API (`leading` + `subtitle` + `showChevron:false`, verified in `app_list_tile.dart`), the primary-pull is just a differently-tinted `leading`, and the header is a plain `Column` in the sheet body — zero new structural kit. A trades correctness for raw density: it pulls جرد in amber (should be primary), adding a second amber against إيقاف and letting that filled row out-shout the StockPill, paints danger on the header rail, drops the active-⋮ anchor, and omits the add-vs-set hints. C is weakest: it reinvents the StockPill the addendum told it to reuse, shows two different stock strings for the same product, triples the recount signal on negative, drifts توريد into price-editing (out of spec), and renders its rows as non-focusable `<div>`/`<span>` — failing WCAG 2.1.1/4.1.2 outright (a11y 2).

**Graft from a runner-up:** none of A's structure, but take A's discipline on the two-amber problem as a warning. The one change to the winner before ship (from both judges): switch B's default leading tiles to **neutral grey** (as A/C do) so the primary جرد pull and the amber إيقاف are the only coloured tiles — returning strong colour to the StockPill the addendum reserves — and **de-chain** the negative جرد hint «العدد بالسالب · صحّحه…» to a single clause (brief rule 11).

## Flutter mapping (winner)

Shell for all three states: `showAppBottomSheet` (root navigator), matching stop-sheet-B. Each row's `onTap` does `Navigator.pop` then `context.push` to its flow, or opens the stop confirm sheet; the menu writes nothing.

Widget tree:

```
showAppBottomSheet →
  AppBottomSheet(
    child: Column(
      children: [
        Column(                                    // header, not SheetHeader (its subtitle is String-only)
          crossAxisAlignment: start,
          children: [
            ProductText.sizedTitle(product, l10n),  // «زيت الملكي — 4 لتر», bidi-isolated
            Row([                                    // line 2
              if (isNegative) StockPill(stock, l10n) // «سالب 2 جركن · راجع العدّ» (danger-container)
              else Text(stockLine, quiet),           // ok = plain, no pill
              const Spacer(),
              ProductText.priceLine(product, l10n),  // «جركن 1,050 ج.م»
            ]),
          ],
        ),
        // four rows (used-oil → only تعديل · إيقاف)
        AppListTile(leading: _tile(AppIcons.edit),          title: l10n.productActionEdit,    subtitle: l10n.productActionEditHint,    showChevron: false, onTap: …),
        AppListTile(leading: _tile(AppIcons.packagePlus),   title: l10n.productActionRestock, subtitle: l10n.productActionRestockHint, showChevron: false, onTap: …),  // hidden for used-oil
        AppListTile(leading: isNegative ? _primaryTile(AppIcons.clipboardList) : _tile(AppIcons.clipboardList),
                    title: l10n.productActionRecount,
                    subtitle: isNegative ? l10n.productActionRecountHintNegative : l10n.productActionRecountHint,
                    showChevron: false, onTap: …),  // hidden for used-oil
        AppListTile(leading: _tile(AppIcons.ban, tone: AppTone.warning), title: l10n.stopProduct, subtitle: l10n.productActionStopHint, showChevron: false, onTap: openStopSheet),
      ],
    ),
  )
```

Existing kit to reuse (`/Users/sameh/Documents/flutter_projects/oil-design-audit/lib/core/widgets`):
- `app_bottom_sheet.dart` — `AppBottomSheet` (SheetDragHandle + 14px radius), the shell unchanged. No `footer` (a menu has no primary/cancel pair).
- `app_list_tile.dart` — `AppListTile`; `leading` (free Widget), `title`, `subtitle`, `showChevron:false` all already present. The primary-pull on negative جرد is just a primary-tinted `leading` tile — no new flag.
- `app_tone.dart` — `AppTone.warning` on the إيقاف leading tile only.
- `app_icons.dart` — `edit` (`pencil`, present) + three additive entries (below).

Feature widgets reused (`lib/features/products/view/widgets/`):
- `product_text.dart` — `sizedTitle`, `priceLine`.
- `product_tile.dart` — the `StockPill` (ok quiet / negative danger-container), rendered verbatim per the plural («سالب 3 جراكن», digit preserved against the `=2`→«جركنين» plural).
- `stop_product_sheet.dart` — opened by the إيقاف row (the stop stays a second confirm sheet; don't collapse it into a bare row tap).

New shared components needed: **none structural.** The header is a plain `Column` in the sheet body; the primary-pull is a tinted `leading`; the hints need no kit change. Additive only:
- **`AppIcons`** — `packagePlus` (`package-plus` e268, توريد), `clipboardList` (`clipboard-list` e086, جرد), `ban` (e051, إيقاف). All verified rendering in the vendored Lucide font, no tofu.
- **Ship tweak:** default leading tiles neutral grey; only primary جرد + amber إيقاف carry colour.

`--p-*` proposals relied on: none. All colours resolve to code `--c-*` tokens.

New Cubit / route this implies:
- A `ProductActionsCubit` is **not** needed — the sheet holds no mutable state; pass the `Product` in and let each row route. (If a stopped variant is built, a tiny selector of "which rows" suffices.)
- The four routes the rows push belong to their own flows, built by the sibling tasks: `/edit-product`, `/restock`, `/recount` (full screens, new-product-B form grammar), and the existing stop confirm sheet. Shortcuts into the flows (name for the consistency pass vs products-A / `debts/debts`, global conflict #6): **negative StockPill on the row → جرد direct** (bypasses this sheet); **Home «قرب يخلص» item → توريد**; **row ⋮ → this sheet**; row-body tap unchanged.

## New ARB copy (Egyptian register, quoting existing keys)

| key | copy | note |
|---|---|---|
| `productActionEdit` | تعديل | reuse the app's verb |
| `productActionRestock` | توريد | shopkeeper term for bringing in supply |
| `productActionRecount` | جرد | the standard stocktake word |
| `productActionEditHint` | الاسم والأسعار والباركود وحد النقص | names exactly what edit writes |
| `productActionRestockHint` | زوّد المخزون واكتب آخر سعر | «آخر سعر» = the locked latest-price cost rule (decision #5); توريد never edits list prices |
| `productActionRecountHint` | صحّح العدد الفعلي في المخزن | «العدد الفعلي» matches the «راجع العدّ» register |
| `productActionRecountHintNegative` | العدد بالسالب، صحّحه بالعدد الفعلي | de-chained (no middle dot) per rule 11 |
| `productActionStopHint` | يتخفى من البيع والنقص، وتاريخه محفوظ | short form of `stopProductBody` |
| `productActionEditHintUsedOil` | الاسم والحجم وسعر الجركن | used-oil edit writes only name + `sizeMl` + `wholePrice` |
| `productActionStopHintUsedOil` | هيتخفى من البيع، وتاريخه محفوظ | used oil has no stock, so «والنقص» drops |

Reuse unchanged: `stopProduct` «إيقاف», `reactivate` «تفعيل», `stockRecount` «راجع العدّ», `usedOilIdentity`, `ProductText` plurals (`stockJerrycans`).

## Open questions for the owner (≤5)

1. **Stopped product** (not a required state here; all three variants omit it): does ⋮ show only تعديل(→تفعيل) · إيقاف→تفعيل, or keep توريد/جرد disabled-visible until reactivated?
2. **`sizeMl` / `saleMode` in تعديل** — lock read-only, or allow with a change-with-warning callout? (Referenced by existing sale lines + stock math.)
3. **توريد surface** — a full flow screen (new-product-B grammar), or a small add-count + latest-cost sheet like 03b's add-item sheet?
4. **Negative StockPill shortcut** — skip this sheet entirely (→ جرد direct), or open the sheet with جرد pre-highlighted?
5. Confirm the three action labels + hints in the shop's register (table above).

## Estimated effort: S
