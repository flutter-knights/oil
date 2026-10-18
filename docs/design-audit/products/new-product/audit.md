# Audit — products/new-product (05, «منتج جديد»)

Root flow over the shell: back app-bar, no bottom nav. Reached only from 04. Two `SectionCard`s
(identity + stock) in a scroll, a `FormFooter` «حفظ المنتج» (xl, spinner on `inProgress`), and an
optional warning `CalloutPanel` match at the top. Evidence: `before/figma.png`,
`new_product_view.dart`, kit sources, `app_ar.arb`. Before dir has only `figma.png` (no `_sheet.png`);
audited from figma + code.

## P0 — blocks the task
_None._ The form is coherent, uses the kit, validates per field, and saves/reactivates correctly.

## P1 — costly friction
| # | Issue | Evidence | Fix |
|---|---|---|---|
| 1 | **Copy mismatch: entry always says جركن, 04 switches to عبوة by size.** Form hardcodes jerrycan words for every size — `saleModeWhole`=«جركن بس», `wholePrice`=«سعر الجركن», `sealedQty`=«جراكن مقفولة» — but `ProductText.countsBottles` (`sizeMl<=1000`) makes 04's `stockLine`/`priceLine` render «عبوة»/«عبوة {price}». A 1-لتر product is entered as «جراكن مقفولة / سعر الجركن», then listed as «10 عبوات / عبوة 950». `saleModeBadge` also stays «جركن بس» / «جركن + لتر» at every size, so the badge is wrong for a bottle too. | `product_text.dart:17,35,41-44,58-63`; `app_ar.arb` saleModeWhole/wholePrice/sealedQty/saleModeBothBadge vs stockBottles/priceBottle | Make the three entry labels **and** `saleModeBadge` react to the entered `size` with the `countsBottles` rule (jerrycan when size empty/>1L, عبوة when ≤1L), reusing existing ARB «عبوة/جركن». |

## P2 — polish
| # | Issue | Evidence | Fix |
|---|---|---|---|
| 2 | **«افتراضي» helper on حد النقص is in Figma but not built.** `before/figma.png` shows «افتراضي» under the minSealed field; the code calls `_number(…, l10n.minSealed)` with no helper, so the shopkeeper can't tell the seeded 3 is the settings default. | `new_product_view.dart:286` (no helper); `before/figma.png` | Pass a `helper`/caption «افتراضي من الإعدادات» while the field is untouched. |
| 3 | **Auto-name preview lives in the placeholder.** «تلقائي: Mobil 5W-30 — 4 لتر» is the name field's `hint` (contrast is fine — grey500 on white = 4.77:1), but it reads as a pre-filled value, vanishes the moment you type, and truncates on one line. | `new_product_view.dart:174-181`; `before/figma.png` | Move the preview to a persistent `helper` line below the field, labelled «الاسم التلقائي:». |
| 4 | **3-up stock rows buckle at 1.3× and on long errors.** `FieldLabel` is `Flexible` with no maxLines, so «جراكن مقفولة» wraps in a ~100px column; an error like «لازم يكون أقل من الإجمالي» (`fieldTooLarge`) spans ~3 lines, making one field far taller than its neighbours (tops aligned, bottoms ragged). | `new_product_view.dart:242-290`; `field_label.dart:46-56`; `app_ar.arb` fieldTooLarge | Drop the stock row to 2-up when scaled, or give the three fields a shared min-height. |
| 5 | **Silent open.** `start()` swallows settings/brands load failures, so a failed brands fetch leaves autocomplete empty with no cue, and `minSealed` can miss its seed silently. | inventory note; `new_product_view.dart` has no error/empty open state | No open-error frame exists to design — variants render editing cleanly and note the gap. |
| 6 | **`priceBottle` is «عبوة {price}», not «سعر العبوة».** Even after #1 the 04 price prefix («عبوة 950») reads differently from the entry label «سعر الجركن/العبوة». | `app_ar.arb` priceBottle/priceJerrycan | Align entry + display wording per size (pairs with #1). |

## RTL — solid
Grade forced `TextDirection.ltr` for `5W-30` (`:205`); numeric fields LTR via `CustomNumericInput`; auto-name
brand+grade wrapped with `AppFormat.isolate`/bdi; back chevron points right (`AppIcons.back`, RTL). No issues found.

## Accessibility — contrast clean (fields are `fillColor: white`, `light_theme.dart:112`)
| Pair | Ratio | Req | Pass |
|---|---|---|---|
| Field label grey500 `#6B7280` / white | 4.77:1 | 4.5 | ✅ (keep labels on cards, not the grey page) |
| Name hint grey500 `#6B7280` / white (`hintStyle`, `light_theme.dart:118`) | 4.77:1 | 4.5 | ✅ |
| Selected segment white / blue600 `#1F6FEB` | 4.65:1 | 4.5 | ✅ |
| Required `*` & error text red700 `#C42020` / white | 5.81:1 | 4.5 | ✅ |

Touch targets all pass: segmented 48dp, text fields ~48–56, footer xl 48; callout buttons are 36dp **visual** but
`tapTargetSize: MaterialTapTargetSize.padded` (`light_theme.dart:62`) gives a 48dp hit area. The one a11y-adjacent
risk is layout under text-scaling, not contrast (P2-4).

## What works
- Clean two-card hierarchy; consistent tokens (s12 cards / s10 row / s4 label), full kit reuse.
- Per-field `errorText` in red700, required/`اختياري` affordances, litre suffix on size.
- Segmented «طريقة البيع» defaults to «الاتنين» and drives wholePrice/literPrice/loose visibility — show the
  `both` case in editing.
- `minSealed` is seeded from settings while untouched; Egyptian register throughout («سايب»، «حد النقص»).

## Skills used
design:design-critique · design:accessibility-review · design:ux-copy
