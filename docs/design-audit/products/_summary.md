# Products — group summary

Consistency pass over the three winners. Skills: `design:design-system`, `design:design-critique`.
Products is the **first** group consolidated — no prior `_summary.md`/`_components.md` exist under
`$DA` (verified: the only `decision.md` files are the three below), so nothing here is "same as a
prior group". Prior-group reconciliation will start when the next group lands.

## Winners

| surface | winner | family | score | effort |
|---|---|---|---|---|
| products/products | a | «دفتر الجرد» (dense ledger) | 30/35 | M |
| products/new-product | b | «نفس الشكل، مظبوط» (conservative) | 31/35 | S |
| products/stop-product-sheet | b | «نفس الشكل، مظبوط» (conservative) | 32/35 | S |

The group mixes families — A for the list, B for the form and the sheet — which is coherent because
the three surfaces share the kit, not a family: the list is a `DividedList` of rows, the form is a
stack of `SectionCard`s, the sheet is `AppBottomSheet + FormFooter`. They meet only at shared kit
pieces (segmented control, FormFooter, SectionHeader, CustomBadge), and those are reconciled below.

## Conflicts + resolutions

| # | conflict | resolution |
|---|---|---|
| 1 | **Stop sheet hosted on the wrong list.** stop-B's render draws the sheet over a *B-family* list (SectionHeader «النشطة 24», 48dp outlined ⋮ boxes, filled blue mode pills, thumbnails). The shipping list is **products-A** (segmented control, plain ⋮, 4px health rail, outline mode chip, no thumbnail). | Sheet is family-agnostic; **re-host it on A**. A's plain trailing ⋮ is the trigger, and stop-B's own graft — anchoring the source row's ⋮ in its active state — lands naturally on A's ⋮. The render is illustrative only; no variant file is edited. |
| 2 | **Mode chip style.** A demotes sale-mode to an **outline** `CustomBadge` so stock owns the colour; B's host uses a **filled tonal** pill. | A wins (it is the list winner). Ship the outline `CustomBadge` variant; stock health keeps the only strong colour on the row. |
| 3 | **Low-stock signal drawn three ways.** A render = inline red text «قرب يخلص»; B = a separate danger `CustomBadge`; A's decision grafts C's **danger-container stock pill** (number as hero). | Collapse into **one** component — a **StockPill**: danger-container fill + danger ink, holding the stock number and «قرب يخلص» / «سالب … · راجع العدّ». One pattern, used by the list rows. (No `home/` decision exists yet to align against; when Home consolidates, match `Product.isRunningLow` → `danger` there — the directions already pin shortage to `danger`, not `warning`.) |
| 4 | **Size-aware wording is wrong in A's own render.** «زيت التاكسي» and «Shell Helix HX5 — 1 لتر» (both ≤1000 ml) show mode chip «جركن بس» while their stock line correctly reads «عبوة»/«عبوات». | The list mode chip must switch on the **same `countsBottles` (sizeMl ≤ 1000)** rule new-product B introduces: «عبوة بس» / «عبوة + لتر». One ARB set (`saleModeWholeBottle`, `saleModeBothBadgeBottle`) feeds both the form badge and the list chip. This is the one cross-surface code conflict — fix it in `ProductText` so 04 and 05 read the same switch. |
| 5 | **Tone naming — do not ship a red stop button.** The directions loosely call «إيقاف» "shortage-toned", but shortage = `danger` (red) while the stop sheet's header and action are `AppTone.warning` (amber). | `FormFooter.primaryTone` on the stop sheet is **`warning` (amber)**, matching the header — *not* danger. StockPill is the only `danger` surface in the group. Documented explicitly in `_components.md`. |
| 6 | **Back button edge (shared RTL fix).** new-product B's render draws the back chevron on the **left**; `AppScaffold` builds leading as the first child of the title row, so in RTL it renders on the **right**. | Build the back button on the **right** (`chevron-right`). Carried from the new-product decision; applies to whichever form ships. |
| 7 | **Loading state.** A's decision floats a new skeleton-list widget *or* the kit spinner; B/C use the kit `CircularProgressIndicator`. | Use the **kit spinner** everywhere; drop the skeleton (no-over-engineering, cross-screen consistency). The skeleton is *not* carried into `_components.md`. |
| 8 | **new-product graft mapping.** A's three group headers (الأساسيات / البيع والسعر / المخزون) must land inside B's **two** cards. | Card 1 = **الأساسيات** (name, brand, grade, size, طريقة البيع). Card 2 = **البيع والسعر** `SectionHeader` over the price row, then **المخزون** `SectionHeader` over the stock row. Headers are in-card `SectionHeader`s; the two `SectionCard`s stay. |
| — | **FAB / entry point** (not a conflict) | No winner uses a FAB (that was C, rejected). «منتج جديد» stays an app-bar action (≥48dp). `DividedList`-in-list beside `SectionCard`-forms is coherent. |

## Open questions for the owner (≤5)

1. **⋮ affordance:** the trailing glyph is `ellipsis-vertical`, but its only action is Stop — a kebab menu usually implies several. Keep ⋮ (room to grow) or use a stop-specific icon?
2. **Empty active search:** auto-select the الموقوفة segment when the النشطة result set is empty, or leave the owner to switch manually?
3. **Undo snackbar:** A's faster «اتوقف · تراجع» undo-on-stop is deferred — it needs an action slot on `CustomSnackBar` (kit change, not a drop-in). Build it now or later?
4. **New segment ARB:** confirm «النشطة» / «الموقوفة» as the two segment labels (new keys).
5. **Negative-stock copy:** confirm «سالب … · راجع العدّ» as the review-the-count prompt on negative rows.
