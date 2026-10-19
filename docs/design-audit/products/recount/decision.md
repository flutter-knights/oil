# Decision — products/recount (جرد)

New surface: set a product's real counted stock. Reached from `products/product-actions-sheet` «جرد» and
from a **negative StockPill** tap on the products-A row. Composes the shipped Products winners (products-A
`_ProductRow`/StockPill host, new-product-B form grammar, stop-sheet-B confirm shell). Writes only
`sealedQty`/`looseMl` (latest-price cost untouched — sale lines snapshot cost at sale time). Used oil excluded.

## Rubric (UX judge: hierarchy/brand/rtl/a11y/density · Flutter judge: cost/perf)

| variant | hierarchy | brand | rtl | a11y | density | flutter_cost | perf | total |
|---|---|---|---|---|---|---|---|---|
| a «على البنك» (lean sheet) | 5 | 4 | 5 | 4 | 5 | 5 | 5 | **33** |
| b «نفس الشكل، مظبوط» (full-screen route) | 4 | 5 | 5 | 4 | 3 | 4 | 5 | **30** |
| c «ضبط المخزون» (two-mode surface) | 4 | 3 | 5 | 3 | 3 | 3 | 5 | **26** |

**Winner:** variant-b

A scores highest (33) and is the leaner, cheaper build, but it is **overruled by a shipped sibling decision**.
`products/product-actions-sheet/decision.md` already commits جرد to `context.push('/recount')` — "full screens,
new-product-B form grammar" — and routes the negative-StockPill shortcut to it the same way; `products/restock`
shipped as the full-screen `/recount`-sibling route B (32.5) whose negative-base graft literally hands the user
to جرد. A's bottom-sheet contradicts both: توريد and جرد sit side by side in one ⋮ menu, so shipping one as a
route and the other as a sheet would split two twin flows. That cross-surface conflict with an already-decided
screen is the "stronger reason" the brief allows for taking the lower total. B is also the family-faithful home
for a **typing** surface — the app's only other typing form (new-product) shipped full-screen B — with a
before→after preview card the keyboard never crowds, realistic `fieldRequired` validation, and a full no-change
state (the only variant to draw it).

**Graft from a runner-up:** take **C's live tone-flipping after-pill** — the preview's after-StockPill recomputes
its tone as the owner types (danger → quiet the moment the count clears a negative), cheap in B since it already
composes `StockPill` + `stockLine`. Keep **A's one-line `FormFooter.caption` preview** in reserve as the
scale-safe fallback if the stacked preview card proves too tall at 1.3×.

## Flutter mapping (winner B)

Paths under `/Users/sameh/Documents/flutter_projects/oil-design-audit/lib/core/widgets/`.

```
/recount route (MaterialPage; int id in extra, like /restock & /invoice; redirect → products tab if missing)
AppScaffold (app_scaffold.dart) — back = CustomIconButton(AppIcons.back), leading-first ⇒ RIGHT in RTL
└ SingleChildScrollView > Column
   SectionCard (section_card.dart)                      // card 1 — the count
     product name (sizedTitle in <bdi>)
     SectionHeader(section_header.dart) «العدد الفعلي»
     CustomNumericInput(custom_numeric_input.dart) sealedQty  (sealedQtyBottle when countsBottles)
     CustomNumericInput looseLitres (decimal)           // only when saleMode≠whole || looseMl≠0
   SectionCard                                          // card 2 — before→after preview (feature-local)
     StockPill(custom_badge.dart) current  (danger when negative/low — the ONE strong-colour signal)
     AppIcons.arrowDown
     Text stockLine(after)                              // after-pill recomputes tone LIVE (graft from C)
     CustomBadge(neutral) «زيادة {n}» / «أقل بـ {n}»    // neutral ink, never «نقص»/«سالب»
bottomNavigationBar: FormFooter(form_footer.dart) primaryLabel «حفظ الجرد» (xl), save off until count entered
```

Large-delta confirm → `showAppBottomSheet` (app_bottom_sheet.dart) **over the /recount form** (NOT by popping the
route — cancel just closes the sheet and the typed counts survive): `AppBottomSheet(recountConfirmTitle/Body)` +
`FormFooter(primaryTone: warning, [راجع تاني][احفظ الجرد])` — primary on the right, matching the kit. This reuses
the 03b→03c sheet-over-screen precedent.

**Reused kit:** `app_scaffold`, `section_card`, `section_header`, `custom_numeric_input`, `custom_badge`
(StockPill + neutral diff `CustomBadge`), `form_footer`, `app_bottom_sheet`, `custom_icon_button`,
`custom_snackbar`.

**New shared component:** the **before→after preview card** — a small feature-local composition
(`StockPill` + `stockLine` `Text` + neutral `CustomBadge`), reusable by `restock`'s «بعد التوريد» (restock's
open-Q5 asks the same). Make it one shared `StockPreview(before, after)` so both flows draw an identical pill.

**`--p-*` proposals relied on:** none (grep of `variant-b.html` finds no `--p-*`; brand tokens only).

**New Cubit / route:** `RecountCubit.load(id)` → `editing | confirmLargeDelta | saving` (+ `loading`, `notFound`
from the by-id read). New `/recount` route (int `id` in `extra`). Additive repo:
`ProductsRepository.getById(int)` (shared with restock — build once) + `ProductsRepository.setStock(id,
StockLevel)` via `guard()`. `FormFooter.primaryTone` is the already-approved stop-sheet-B extension — reused, not
new. `AppIcons.clipboardList` is already added by the actions-sheet decision; `AppIcons.arrowDown` the only new
glyph. **Dropped:** `FieldError.negativeCount` — `DigitsInputFormatter` (`^\d*$`) rejects a typed `-`, so it is
unreachable; validation is `fieldRequired` «مطلوب» (no defensive key, per `no-over-engineering-in-oil`).

## New ARB copy (Egyptian register; existing keys quoted so terms match)

| key | value | note |
|---|---|---|
| `recountActual` | العدد الفعلي | SectionHeader (matches «راجع العدّ» register) |
| `recountHelp` | عُدّ اللي على الرف دلوقتي واكتب العدد الصح — ده هيصلّح المخزون المسجّل | field helper |
| `afterRecount` | بعد الجرد | preview label (mirrors restock's `afterRestock` «بعد التوريد») |
| `recountDiffUp` | زيادة {count} | count via `stockJerrycans`/`stockBottles`; loose «{litres} لتر» |
| `recountDiffDown` | أقل بـ {count} | symmetric with up; never «نقص»/«سالب» |
| `recountNoChange` | العدد زي المسجّل — مفيش حاجة هتتغير | save disabled |
| `recountSave` | حفظ الجرد | FormFooter primary |
| `recountSaved` | اتظبط المخزون | success snackbar |
| `recountConfirmTitle` | الفرق كبير شوية | large-delta sheet |
| `recountConfirmBody` | المسجّل {from} والفعلي {to} — تأكد إنك عدّيت صح قبل ما تحفظ | |
| `recountConfirmReview` | راجع تاني | sheet secondary |

**Reuse unchanged:** `fieldRequired` «مطلوب», `genericError` «حصلت مشكلة، حاول تاني», `sealedQty`/`sealedQtyBottle`,
`looseLitres` «لتر سايب», `stockRecount` «راجع العدّ», `stockJerrycans`/`stockBottles` plurals. For not-found,
reuse restock's `restockNotFound`/`restockNotFoundHint` if generalised, else add `recountNotFound` twin (see Q4).

## Open questions (≤5)

1. **Large-delta threshold** — shipped as sealed decrease > `max(minSealed, 1)` **or** a positive count → 0. Confirm the default.
2. **Stopped product** — recount active-only, or allowed while stopped? (addendum names only active + used-oil.)
3. **Loose litres** — may a counted `looseMl` reach/exceed `sizeMl` (one full container), or auto-roll into a sealed container?
4. **Not-found copy** — reuse restock's `restockNotFound`/`restockNotFoundHint`, or add recount-specific keys?
5. **Just-recounted row** — a brief highlight in the products list on return, or toast-only (shipped: toast-only)?

## Estimated effort: M

New `/recount` route + `RecountCubit` (load/confirm/save + loading/not-found) + `getById`/`setStock` repo methods +
the shared before→after preview card. Pure kit otherwise; no structural additions.
