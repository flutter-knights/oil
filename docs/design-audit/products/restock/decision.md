# products/restock — decision (توريد)

New surface. Scope = current main (#26–#29): `Product` has `usedOil` + `barcode`. Composes the shipped
Products winners (products-A `_ProductRow`/StockPill, new-product-B form, stop-sheet-B sheet). Latest-price
costing + no-over-engineering are locked.

## Rubric (two judge panels averaged — UX: hierarchy/brand/rtl/a11y/density · Flutter: cost/perf)

| Variant | Hierarchy | Brand | RTL | A11y | Density | Flutter cost | Perf | Total /35 |
|---|---|---|---|---|---|---|---|---|
| a «على البنك» (sheet) | 4 | 4.5 | 5 | 4.5 | **5** | 3 | 5 | 31.0 |
| **b «نفس الشكل، مظبوط» (route)** | 4.5 | **5** | 5 | **5** | 4 | 4 | 5 | **32.5** |
| c «ضبط المخزون» (two-mode) | 4 | 3.5 | 5 | 4 | 3 | 2.5 | 5 | 27.0 |

Both panels recommend **b** (31→32.5 vs A 31, C ~27). No variant hits a hard-rule violation (grep clean: hex
only in `:root`/chrome, px on the rem anchor/icons, no dark theme, no web-only effects).

**Winner:** variant-b

### Why b
The addendum's governing directive is "compose the already-shipped Products winners; invent no new look," and B
is its purest expression — literal new-product-B form language + products-A StockPill, one distinctive touch
(a current→after twin-pill preview) that adds no new pattern. The decisive tiebreak over A is **entry-point
architecture (addendum §6):** Home's «قرب يخلص» must reach توريد, and `architecture.md` forbids Home importing a
products sheet/ViewModel (Home pushes by path). A's sheet can't serve that — A's own `problems_left` admits the
products-view auto-open workaround is undrawn and fragile, and A additionally needs an added `ScaffoldMessenger`
on `app_bottom_sheet.dart`. B's one `/restock` route serves the actions-sheet and Home uniformly. B is also the
only variant whose `inProgress` matches the real `custom_elevated_button.dart` (spinner **replaces** the child,
no label); A and C both deviate. A's counter density (5) is real and keeps it a close second; it loses on
entry-point correctness and the off-kit spinner+label.

### Graft from a runner-up
From **C**, take the **honest negative-base handling**: on a `sealedQty < 0` base, توريد never silently clears
«راجع العدّ» — the after-StockPill stays negative and a `CalloutPanel` offers a one-tap switch to جرد (recount)
rather than auto-correcting the count. Fold this into B's preview card + a `negativeBase` state (this answers
owner Q1 without inventing C's two-mode screen). Do **not** graft C's زيادة/عدّ segment (overlaps the separate
recount surface), its price-bump group (violates locked decision — prices belong to تعديل), or its outlined
`ok` StockPill preset (breaks `_components.md` §1 where `ok` = plain text, no pill).

## Flutter mapping (winner)

**Route:** new `/restock` (int `id` in `extra`, `redirect` → products tab if missing), reached from
`products/product-actions-sheet` «توريد» and Home «قرب يخلص». **Cubit:** `RestockCubit.load(id)` → `editing`,
with `loading`/`notFound` while it reads. Effort **M**.

Widget tree:
```
AppScaffold(title «توريد», back auto on the right in RTL, bottomBar: FormFooter)
  state=loading   → Center(CircularProgressIndicator)
  state=notFound  → CustomErrorView(«المنتج ده مش موجود» + «رجوع للمنتجات»)
  state=editing   → ListView
    SectionCard(read-only header: product.sizedTitle (bdi) + current StockPill)
    SectionCard
      SectionHeader(«الكمية اللي جت»)
      Row[ CustomNumericInput(«الكمية المضافة», sealed, suffix جركن/عبوة via countsBottles),
           CustomNumericInput(«لتر سايب», shown only when saleMode != whole) ]
      CustomNumericInput(«سعر التوريد», prefix ج.م, helper «ده بيبقى آخر سعر للتكلفة»)
      (negativeBase, grafted) CalloutPanel(«المخزون سالب — روح اعمل جرد الأول» + جرد action)
    SectionCard(«بعد التوريد»: current StockPill → chevron → after StockPill, health flips)
  FormFooter(primary «زوّد المخزون», isLoading spinner-only)   // saved → pop + success snackbar; error → showError, form kept
```

**Reuse (under `oil-design-audit/lib/core/widgets/`):** `app_scaffold.dart`, `section_card.dart`,
`section_header.dart`, `custom_numeric_input.dart`, `form_footer.dart`, `money_text.dart`,
`custom_error_view.dart`, `custom_snackbar.dart` (solid `CustomSnackBar` — drop B's tinted bar), `callout_panel.dart`
(for the grafted negative-base state). `ProductText.sizedTitle / stockLine / countsBottles`
(`oil/lib/features/products/view/widgets/product_text.dart`); after-text =
`stockLine(l10n, (sealedQty: s+add, looseMl: l+addMl))`.

**New shared components:** **StockPill** — planned products-A rewrite of `product_tile.dart` → `_ProductRow`
(danger-container fill, danger ink, number is hero; `low`/`negative`/`ok`=quiet). Shared by all three variants;
reuse its shipped presets, add **no** new preset (not C's `large`/outlined `ok`).

**Additive kit (one-param/one-flag, name like `_components.md` entries):**
- `ProductsRepository.getById(int)` + `ProductsRepository.restock(...)` write (no by-id read / update today).
- `FieldError.addedRequired` (total added > 0; enum has only `required`/`invalidNumber`/`barcodeTaken`).
- after-StockPill tone compute (`isRunningLow` is a getter, no `copyWith`).
- `/restock` route + `RestockCubit`.

**--p-* proposals relied on:** none — B uses only shipped `--c-*` tokens.

## New ARB copy (Egyptian register — quoting existing keys so terms stay consistent)
- `restock` «توريد» · `restockConfirm` «زوّد المخزون» (FormFooter primary) · `restockSaved` «المخزون اتزوّد» (success snackbar)
- `restockArrived` «الكمية اللي جت» (SectionHeader) · `addedSealed` «الكمية المضافة» (unit جركن/عبوة via `countsBottles`)
- `restockCostField` «سعر التوريد» + `restockCostHelper` «ده بيبقى آخر سعر للتكلفة» (ties to `cost` = latest price)
- `afterRestock` «بعد التوريد» (SectionHeader)
- `FieldError.addedRequired` → «زوّد كمية أول»
- `restockNotFound` «المنتج ده مش موجود» + `restockNotFoundHint` «يمكن يكون اتشال. ارجع للمنتجات وجرّب تاني.» + «رجوع للمنتجات»
- **reuse:** `looseLitres` «لتر سايب», `stockRecount` «راجع العدّ», `fieldRequired` «مطلوب», `genericError`
  «حصلت مشكلة، حاول تاني», `recount` «جرد» (negative-base graft), plurals `stockJerrycans` / `stockBottles`.

## Open questions for the owner (≤5)
1. **Negative base.** B grafts C's handling — on `sealedQty < 0`, don't silently clear «راجع العدّ»; offer جرد. Confirm over just-add.
2. **Stopped products.** Offer توريد while stopped (`stoppedAt` untouched), or only after تفعيل from تعديل?
3. **Cost label.** Keep «سعر التوريد» + the latest-price helper, or reuse `cost` «التكلفة»? (one field, two names)
4. **Double current-stock readout.** Header pill + preview «دلوقتي» show current stock twice — keep both (context vs before→after), or drop the header pill?
5. **Preview placement.** Keep the «بعد التوريد» twin-pill as its own card, or fold it into `FormFooter.caption` to save a card?

## Estimated effort: M
Route + `RestockCubit.load` + two additive repo methods + `FieldError.addedRequired` + the StockPill compute,
all over the shipped kit. No new structural widget, no `--p-*`.
