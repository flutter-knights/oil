# products/recount — brief (NEW surface, forward spec)

«جرد المخزون» — set a product's stock to the counted value, to correct drift and clear a negative.
No history, no cost/price change. Reached from `product-actions-sheet` (جرد) and a **negative StockPill** tap.
Scope = current main (`usedOil`+`barcode`); models read read-only from `/Users/sameh/…/oil/lib/features/products/model/`.

## Goal
One fast correction: owner counts the shelf, types the **actual** sealed (and loose, when it applies), sees
before→after + the signed difference, a large-delta guard catches a fat-finger, save writes stock only.

## Data — reads / WRITES
| field | role |
|---|---|
| `sealedQty`, `looseMl` | **read** (current) **+ WRITE** (set to counted). The only two writes. |
| `sizeMl` | read: `countsBottles = sizeMl≤1000` → عبوة↔جركن wording; loose = litres (×1000→ml). |
| `saleMode`, `minSealed`, `usedOil` | read: gate loose field / the large-delta rule / exclusion. |
| **never touch** | `cost`, `wholePrice`, `literPrice`, `minSealed`, `sizeMl`, `saleMode`, `name/brand/grade`, `barcode`, `stoppedAt`, `usedOil`. |

New repo write needed (none today): `ProductsRepository.setStock(id, StockLevel)` via `guard()`; `RecountCubit` (new).
Used oil (`usedOil==true`) is **excluded** — never reaches this surface.

## States
| state | shows |
|---|---|
| editing (sealed-only) | current `stockLine`, `العدد الفعلي` header, one `sealedQty`/`sealedQtyBottle` whole-number field, before→after + diff, `حفظ الجرد`. |
| editing (sealed+loose) | same **plus** `looseLitres` decimal field — only when `saleMode≠whole` **or** current `looseMl≠0` (mirrors `stockLine`, lets stray loose be zeroed). |
| no-change | counted == current → hint «العدد زي المسجّل — مفيش حاجة هتتغير»; save disabled. |
| validation | per-field `errorText` (reuse `required`/`invalidNumber`; new `negativeCount`). |
| confirm (large delta) | guard before write: current {from} → counted {to}, signed diff, «تأكد إنك عدّيت صح». |
| saved | toast «اتظبط المخزون»; sheet pops; stream refreshes the row (incl. clears negative). |
| error | write failed → `CustomSnackBar.showError(failure.localized)`. |

**before→after preview = `ProductText.stockLine`** (no new wording): before `product.stockLine(l10n)`;
after `product.stockLine(l10n, (sealedQty: counted, looseMl: countedMl))` — gives size-aware عبوة/جركن and
«سالب … · راجع العدّ» for free.

## Composed shipped components (all `/Users/sameh/…/oil-design-audit/lib/core/widgets/`)
- **stop-sheet-B** `AppBottomSheet` (`SheetDragHandle`+`SheetHeader`, 14px; subtitle = `sizedTitle`, bidi) + `FormFooter`
  (`app_bottom_sheet.dart`, `form_footer.dart`) — the shell + `[إلغاء][حفظ الجرد]`.
- **new-product-B form** `SectionCard` + in-card `SectionHeader` «العدد الفعلي» + `CustomNumericInput`
  (`section_card.dart`, `section_header.dart`, `custom_numeric_input.dart`) — the compact count form.
- **products-A row** `_ProductRow` + **StockPill** (`custom_badge.dart`) — the dimmed host under the sheet; the
  negative StockPill is the entry shortcut.
- No new structural kit. Additive only: new `FieldError.negativeCount`; `stockLine` already takes the after-state.

## Key interaction choices a builder must settle
- **Sheet vs full screen** (variant axis): compose stop-sheet-B as a sheet (lean — short form, matches جرد-from-sheet);
  a full-screen new-product-B form is the alt when the keyboard crowds the diff.
- **Confirm mechanics:** documented `status: confirmLargeDelta` + `cancelConfirm()` path — either inline `FormFooter`
  swap in the same sheet, or pop→second `AppBottomSheet`→reopen on cancel (03b→03c precedent).
- **Prefill:** empty fields (forces a real count); never prefill a negative on the StockPill shortcut.
- **Actions:** `FormFooter` in the sheet; save disabled while no-change or invalid.
- **Diff wording:** avoid «نقص» (=shortage) and «سالب» (=negative stock): «زيادة {n}» / «أقل بـ {n}» size-aware, or a signed LTR `<bdi>`.

## New ARB (Egyptian register; quote existing keys so terms match)
- `recountTitle` «جرد المخزون» · `recountActual` «العدد الفعلي» · `recountNoChange` «العدد زي المسجّل — مفيش حاجة هتتغير»
- diff: `recountDiffUp` «زيادة {count}» · `recountDiffDown` «أقل بـ {count}» (feed `stockBottles`/`stockJerrycans` count)
- `recountConfirmTitle` «الفرق كبير شوية» · `recountConfirmBody` «المسجّل {from} والفعلي {to} — تأكد إنك عدّيت صح.»
- `recountSave` «حفظ الجرد» (vs reuse `saveEdit` «حفظ التعديل») · `recountSaved` «اتظبط المخزون»
- validation: reuse `fieldRequired` «مطلوب», `fieldInvalidNumber` «رقم مش صحيح»; new `fieldNegativeCount` «العدد ما يصحّش بالسالب»

## Open questions (≤5)
1. Large-delta threshold — concrete default to implement? (lean: sealed decrease > `max(minSealed,1)`, or counted→0 from positive.)
2. Can a **stopped** product be recounted, or active only? (addendum names only active + used-oil.)
3. May counted loose litres exceed `sizeMl` (i.e. ≥ one sealed container)?
4. Save label — new «حفظ الجرد» or reuse «حفظ التعديل»?
5. Sheet or full screen as the shipped kind?

## Skills used
design:ux-copy
