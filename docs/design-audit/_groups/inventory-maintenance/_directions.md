# Directions — inventory-maintenance (four new maintenance surfaces)

Four forward-spec surfaces: `products/product-actions-sheet`, `products/restock` (توريد),
`products/edit-product` (تعديل), `products/recount` (جرد). All compose the shipped Products
winners — products-A `_ProductRow`/StockPill, new-product-B `SectionCard`+`FormFooter`,
stop-sheet-B `AppBottomSheet` — so they read as the same app.

Brand is fixed and light-only and the kit is decided, so the three families differ **only by
information architecture and interaction**, never colour or type: sheet vs full screen, one
two-mode stock surface vs two, whether توريد bumps prices, how the current→after preview reads,
how the actions sheet lists its four rows, and how heavy the edit form is.

**Locked in every family** (addendum §5–6): latest-price cost **replaces** `Product.cost`; no
history/supplier/last-restock/log UI; used oil → only **تعديل · إيقاف** and an edit form of
name + `sizeMl` + سعر الجركن; تعديل never writes stock counts; `barcode` unique/ASCII/LTR/
ungrouped/blank→null/`barcodeTaken`; **إيقاف stays amber (`warning`) and opens the stop-sheet-B
confirm**; **`danger` appears only on the StockPill**; back button on the **right**; four rows in
the actions sheet; row-**body** tap unchanged; no new structural kit (additive extensions only).

**Shortcut rules (locked):** the row's **negative StockPill** → straight to **جرد**; Home
«قرب يخلص» item → **توريد**. Because Home can't import a products sheet/ViewModel and every route
is a `MaterialPage`, each family must say how the Home shortcut reaches توريد and name the cost.

Skills used: `frontend-design:frontend-design` (palette/type step is **N/A** — brand locked,
light-only — so all distinctiveness is spent on IA and interaction), `design:ux-copy`.

---

## Family A — «على البنك» (at the counter) · dense / power-user, fewest taps

**Thesis.** Counter-speed beats everything: each action is single-purpose, nothing to decide
mid-flow. توريد and جرد are **two separate lean bottom sheets** over the live list (no navigation,
no mode toggle to read) — a power user taps the row he wants and the sheet he wants. The actions
sheet is the densest possible: four icon+title rows, no hint subtitles.

**Component vocabulary (reused · additive).**
`AppBottomSheet` + `SheetDragHandle` + `SheetHeader` (14px) · `FormFooter`
(`decorated:false`, `isLoading`, **`caption`** carries the one-line preview) · `AppListTile`
(`showChevron:false`, leading icon only) · products-A **StockPill** (*planned* products-A
component, not shipped) in the sheet header · `ProductText.sizedTitle`/`stockLine`/`priceLine` ·
`CustomNumericInput` · `MoneyText` · `AppIcons` `pencil`/`package-plus`/`clipboard-list`/**`ban`**
(additive) · `FormFooter.primaryTone: warning` (reused from stop-sheet-B).
Additive: `ProductsRepository.restock` / `setStock`, `FieldError.addedRequired` / `negativeCount`.

**Preview mechanic:** a single `FormFooter.caption` line — `stockLine(l10n, afterLevel)` with the
signed diff, most compact.

**sizeMl/saleMode in تعديل:** read-only with a `lockedByHistory` note (no change path — leanest).
**Price bump on توريد:** no (one cost-entry path).

| surface | direction |
|---|---|
| product-actions-sheet | Dense stop-sheet-B shell; four icon+title `AppListTile` rows (تعديل · توريد · جرد · إيقاف), no subtitles; إيقاف amber, last. Used-oil = two rows only; negative = header StockPill negative, جرد row amber-pulled. |
| restock | **Bottom sheet** (over the list). Added-count + سعر التوريد only; `stockLine` after in `FormFooter.caption`. Home shortcut: push products tab with id in `extra`, products view auto-opens this sheet (named cost). Negative base → callout offering جرد. |
| recount | **Bottom sheet** (same shell as restock); one `sealedQty` field (+loose when it applies); before→after + signed diff in `caption`; large-delta confirm = inline `FormFooter` swap. Negative-pill shortcut opens it directly. |
| edit-product | Full screen (too tall for a sheet), but **one tight `SectionCard`** of editable fields (identity + prices + barcode + `minSealed`); stock shown read-only compact; reactivate via top `CalloutPanel`. |

---

## Family B — «نفس الشكل، مظبوط» (same shape, corrected) · conservative extension

**Thesis.** The smallest, most literal extension of the shipped winners — zero new container
pattern. **Every flow (توريد · تعديل · جرد) is a full-screen new-product-B form**; the actions
sheet is the literal audit spec. One form language everywhere, uniform routing, so Home's
shortcut and the negative-pill shortcut both just `context.push` a route.

**Component vocabulary (reused · additive).**
`AppScaffold` (back right) · two `SectionCard` + in-card `SectionHeader` · `CustomTextInput` ·
`CustomNumericInput` · `AppAutocompleteField` · `CustomSegmentedControl` (saleMode, read-only in
edit) · `FieldLabel` · sticky `FormFooter` · `MoneyText` · `CalloutPanel` (reactivate) ·
stop-sheet-B `AppBottomSheet`+`FormFooter` for the actions sheet · `AppListTile` (+subtitle hint) ·
products-A **StockPill** (planned) for the read-only current/after rows.
Additive: `ProductsRepository.getById` + `restock` + `setStock`; `FieldError.addedRequired` /
`negativeCount`; `AppIcons.ban`.

**Preview mechanic:** a plain `SectionCard` row with the **current** and **after** `StockPill`s
side by side (no `SummaryRow` — it is Money-only).

**sizeMl/saleMode in تعديل:** read-only + `lockedByHistory` note.
**Price bump on توريد:** no.

| surface | direction |
|---|---|
| product-actions-sheet | Literal audit spec: stop-sheet-B shell + four `AppListTile` rows with leading icon, title, **subtitle hint** (`productActionRestockHint`…); إيقاف warning-toned, last. Used-oil = تعديل · إيقاف only; negative header StockPill. |
| restock | **Full-screen** `/restock` route (id in `extra`, `getById` → loading + not-found states). new-product-B: one `SectionCard` «الكمية المضافة» (+loose) + سعر التوريد; after-`StockPill` row. Home shortcut = same route (uniform). |
| recount | **Full-screen** `/recount` route; new-product-B `SectionCard` «العدد الفعلي»; current+after `StockPill` row + diff; large-delta confirm = pop→second `AppBottomSheet` (03b→03c precedent). Negative-pill shortcut pushes the route. |
| edit-product | **Full new-product-B** two-card form seeded from `Product` (card 1 الأساسيات, card 2 البيع والسعر + `minSealed`); `FormFooter` «حفظ التعديلات»; reactivate = top `CalloutPanel(warning)`, reactivate-only discards edits. |

---

## Family C — «ضبط المخزون» (adjust stock) · bolder rethink

**Thesis.** Reinterpret the four-row menu: توريد and جرد become **one two-mode full-screen
surface** with a `CustomSegmentedControl` (زيادة / عدّ) — the actions sheet still shows four
rows (addendum §6), but توريد and جرد route to the same screen pre-set to their mode, and the
owner can flip. This dissolves restock open-Q #1 cleanly: a negative Home item lands in **زيادة**
mode with a `CalloutPanel` offering a one-tap switch to **عدّ**, never silently clearing «راجع
العدّ». The preview is the hero: a large **twin StockPill** (current → after) that flips health
live. The actions sheet is a richer **product card** header.

**Component vocabulary (reused · additive).**
`AppScaffold` (back right) · `CustomSegmentedControl` (mode: زيادة/عدّ — reused) · `SectionCard`
+ `SectionHeader` · `CustomNumericInput` · `CalloutPanel` (negative-base switch + reactivate) ·
twin products-A **StockPill** (planned) as the live preview · `ProductText.stockLine` after-state ·
`MoneyText` · `AppBottomSheet` (actions sheet + the change-with-warning sheet) · `AppListTile` ·
`CustomTextInput.helper` («كان {old}»).
Additive: `ProductsRepository.getById` + `adjustStock` (one write, add|set), `FieldError.addedRequired`
/ `negativeCount`, `AppIcons.ban`; an expandable «تحديث الأسعار؟» group in the توريد mode.

**Preview mechanic:** two large `StockPill`s with an arrow between, size-aware, flipping tone in
real time (the boldest take on current→after).

**sizeMl/saleMode in تعديل:** **change-with-warning** — tapping opens a warning-tone
`AppBottomSheet` explaining past-sale impact before unlocking (the one family that allows it).
**Price bump on توريد:** **yes** — an optional collapsed «تحديث الأسعار؟» section (the only family
that takes it; adjust `productActionRestockHint`, carry as owner Q). Row-body tap stays unchanged;
no wizard, no product-peek.

| surface | direction |
|---|---|
| product-actions-sheet | Richer **product-card** header (StockPill hero + priceLine + outline mode chip); four `AppListTile` rows; on **negative**, a `CalloutPanel(danger-ink via StockPill only)` promotes جرد as the primary fix. Used-oil = تعديل · إيقاف. |
| restock | **One two-mode screen** opened in **زيادة**. Added-count + سعر التوريد + optional «تحديث الأسعار؟»; twin-StockPill live preview. Home shortcut pushes the screen (`getById`); negative base → `CalloutPanel` + one-tap switch to عدّ. |
| recount | **Same two-mode screen** opened in **عدّ** (cost field hidden, loose shown when `saleMode≠whole` OR `looseMl≠0`); twin-StockPill preview with signed diff; large-delta confirm inline. Negative-pill shortcut lands here in عدّ mode. |
| edit-product | Full new-product-B seeded from `Product`, plus the «كان {old}» helper on a changed price and change-with-warning `sizeMl`/`saleMode`; reactivate `CalloutPanel`. Bolder before→after cue without a diff panel. |

---

## Axis matrix (quick read)

| axis | A dense | B conservative | C bold |
|---|---|---|---|
| restock container | sheet | full screen (`/restock`) | full screen (two-mode) |
| recount container | sheet | full screen (`/recount`) | full screen (same two-mode) |
| توريد + جرد | two surfaces | two surfaces | **one two-mode surface** |
| price bump on توريد | no | no | **yes (optional)** |
| preview | `FormFooter.caption` line | current/after `StockPill` row | **twin StockPill hero** |
| actions-sheet rows | icon+title, no hints | icon+title+**hint** (audit spec) | **product-card header**, promoted جرد |
| edit form | one tight `SectionCard` | full two-card new-product-B | two-card + «كان {old}» + warn-unlock |
| sizeMl/saleMode | read-only + note | read-only + note | **change-with-warning** |
| Home → توريد | tab + `extra`, auto-open sheet | `/restock` route (`getById`) | push two-mode screen (`getById`) |
