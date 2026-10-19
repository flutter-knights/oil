# Iterations — products/product-actions-sheet

## Variant A

# product-actions-sheet — variant A «على البنك» (dense / power-user)

Skills: frontend-design:frontend-design (plan→review below), design:ux-copy (row labels/header copy).

## Plan (frontend-design pass 1)

Brand is locked (Cairo, blue600/700, light-only) and the kit is decided — the palette/type axis
is **N/A** (directions §skills). All distinctiveness is spent on **IA + interaction**: this is the
densest of the three families — a power user at the counter taps ⋮, reads the product once, taps
the action. No hints, no decisions mid-sheet.

- **Shell:** stop-sheet-B `AppBottomSheet` (SheetDragHandle + SheetHeader, 14px) over the dimmed
  products-A list (reuse the host-04 markup). Scrim `--c-on-surface` .5.
- **Header = product identity** (not the stop-warning circle). Two lines: `sizedTitle` (bold,
  bidi) + a meta line [current **StockPill** · `priceLine`]. One distinctive tie-in: a **4px
  health rail** on the header's start edge, matching the products-A row rail (neutral for ok,
  danger for negative) — so the sheet visibly belongs to the row it rose from. Cheap, one shadow.
- **Rows:** four `AppListTile`, `showChevron:false`, ≥48dp, **no subtitle hint** (density). Leading
  icon in a 40px tinted tile + title only.
  - تعديل — `pencil` e1f9 (neutral)
  - توريد — `package-plus` e268 (neutral, additive AppIcon)
  - جرد — `clipboard-list` e086 (neutral, additive AppIcon)
  - إيقاف — `ban` e051 (**warning** tone), **last**
- **No FormFooter** — a menu sheet has no primary/cancel pair; a row tap pushes its flow.

### States
- **populated** (active, stocked, healthy): StockPill = ok → quiet plain stock text, no fill;
  four rows.
- **used-oil**: header has no stock/cost → shows «من غير مخزون» muted + `priceLine` (سعر الجركن);
  **only** تعديل · إيقاف.
- **negative**: header StockPill = negative «سالب 2 جركن · راجع العدّ» (danger-container fill,
  danger ink) + danger health rail; four rows, **جرد amber-pulled** = warning-container fill tile
  + warning title (the fix-it), إيقاف stays amber **text** last (fill vs text differentiates the
  two ambers). Negative StockPill on the *row* taps straight to جرد, bypassing this sheet.

### Review against brief (pass 2 — what I changed)
- Default menu-sheet would be plain text rows. Kept it dense (no hints) per family A, and added
  the **health rail** so identity+status read in one glance — a choice for this surface, not a
  template default. No ALL-CAPS, no 01/02 numbering, no middle-dot decoration (the `·` is real
  data: stock·price, stockLine segments).
- Two-amber risk (جرد pull vs إيقاف): resolved by **fill vs text** weight, not a second colour;
  danger still lives only on the StockPill. Logged as owner Q.
- `package-plus`/`clipboard-list`/`ban` are not in `icons.md`'s shortlist but exist in Lucide
  3.1.20 `codepoints.json` (e268/e086/e051) — will verify no tofu in the render.

## Iterations

- **iter 1** — built shell + 3 states; rendered populated/used-oil/negative + 1.3×. Saw: all
  three Lucide additive glyphs render (pencil e1f9, package-plus e268, clipboard-list e086, ban
  e051 — no tofu); RTL correct (icon tile at start/right, title follows); 1.3× survives with no
  overflow or clipping in the sheet; جرد amber-pull (filled row + solid amber icon) clearly
  outweighs إيقاف's text-only amber; danger stays only on the header StockPill + health rail.
  One weakness: header meta's stock and price sat adjacent with only a gap — the two data groups
  blurred.
- **iter 2** — pushed `.id-price` to the opposite edge (`margin-inline-start:auto`), so the
  header reads [StockPill … priceLine] exactly like the products-A row. Re-rendered: clean, two
  distinct groups, flex-wrap keeps it safe at 1.3×. Stopped at 2 (quality floor met).

## Owner questions raised (new)
1. Two-amber on negative: is جرد-as-filled-fix vs إيقاف-as-amber-text clear enough, or should the
   pull be the primary blue instead (danger is locked to the StockPill only)?
2. Header health rail (4px, matching the row) — keep as the sheet↔row tie, or drop for leanness?

## Flutter mapping (custom pieces named for the cost judge)
- **Header is NOT `SheetHeader`.** `SheetHeader` takes `title`/`subtitle`/`icon`/`tone` strings
  and I dropped the icon for a rail + a `[StockPill … priceLine]` row. So it's a feature-local
  `_ProductActionsHeader` at the top of `AppBottomSheet.child` (no `SheetHeader`): the products-A
  4px health rail + `ProductText.sizedTitle` + the products-A **StockPill** + `ProductText.priceLine`.
  (If the owner declines the rail, drop it — then it's title + StockPill + priceLine only.)
- **Rows are `AppListTile` + one additive extension.** `AppListTile` has no tone/background param;
  the amber إيقاف title, the tinted leading icon tile, and the filled جرد pull need one additive:
  `AppListTile({AppTone? tone, bool highlighted})` — `tone` colours the leading tile + title
  (warning on إيقاف), `highlighted` fills the row (warning-container + border) for the negative
  جرد fix-it. `showChevron:false`, leading icon only, ≥56dp.

## New ARB copy (Egyptian register, quoting existing keys)
- Row labels: `productActionEdit` «تعديل», `productActionRestock` «توريد», `productActionRecount`
  «جرد» (reuse `stopProduct` «إيقاف»). No hint keys — this family is hint-less by design.
- Used-oil header status reuses `usedOilIdentity` «{litres} لتر · من غير مخزون»; I show only the
  «من غير مخزون» tail beside the title (new `usedOilNoStock` «من غير مخزون», or render `usedOilIdentity`
  whole). Header StockPill/stockLine/priceLine all reuse `ProductText` (`stockJerrycans` plurals →
  «سالب 3 جراكن», verified against the `=2`→«جركنين» plural so the digit never disappears).

## Verdict
Densest of the three families: ⋮ → read the product once → one tap. No hints, no mid-sheet
decision. Composes stop-sheet-B shell + products-A StockPill/ProductText + AppListTile rows.
Additive: `AppIcons` package-plus/clipboard-list/ban; `AppListTile({tone, highlighted})`;
`ProductsRepository.restock`/`setStock` and `FieldError.addedRequired`/`negativeCount` belong to
the توريد/جرد flows this sheet routes to.

## Variant B

# iter-b — products/product-actions-sheet · variant B «نفس الشكل، مظبوط»

Family B: the smallest literal extension of the shipped winners. For the actions sheet that means
the **literal audit spec** — stop-sheet-B shell + four `AppListTile` rows with leading icon,
title, and a **subtitle hint**; إيقاف warning-toned and last. Zero new container pattern.

## frontend-design plan

- **Palette / type:** N/A — brand is locked and light-only (directions: "all distinctiveness is
  spent on IA and interaction"). Tokens come from `_shared/template.html` unchanged.
- **Distinctiveness spent on:** IA + interaction only. This family's whole point is maximal
  consistency, so the sheet is the plainest of the three (A drops hints for density, C makes a
  product-card header). B keeps the hint subtitles — the one affordance that teaches a shopkeeper
  what each verb does on first use.
- **Shell:** reuse stop-sheet-B `AppBottomSheet` (`SheetDragHandle` + header, 14px top radius)
  drawn over the products-A dimmed host (the real `_ProductRow` list, scrim .5). One shadow level.
- **Header (not a confirm, so no warning circle):** `sizedTitle` (bidi) on line 1; line 2 = the
  current StockPill + priceLine. `ok` stock = plain text (quiet, no pill); `negative` = the danger
  StockPill «سالب … · راجع العدّ». Answers "which product am I acting on?" and nothing more —
  before→after previews live in the توريد/جرد flows, not here.
- **Rows:** `AppListTile`, `leading` 40px tinted icon tile + `title` + `subtitle` hint,
  `showChevron:false`, ≥48dp. Order تعديل · توريد · جرد · إيقاف. إيقاف leading tile is
  `warning`-toned (amber); `danger` never appears except the header StockPill (locked rule).
- **No FormFooter** — a menu has no primary/cancel pair; each row pushes its flow / opens the
  stop confirm.
- **Routing note (for consistency pass):** every row `context.push`es a full-screen route
  (`/edit-product`, `/restock`, `/recount`) or opens the stop confirm sheet — uniform with the
  rest of family B. Home «قرب يخلص» → `/restock`; negative StockPill on the row → `/recount`
  straight, bypassing this sheet.

### States (3, per inventory)
- **populated** (active, stocked): header, quiet stock text, four rows.
- **used-oil** (`usedOil==true`): header with `usedOilIdentity` (no stock, no price), only
  تعديل · إيقاف. توريد & جرد absent (locked decision #5).
- **negative** (`isNegative`): four rows; header shows the negative StockPill; جرد carries a quiet
  "fix-it" pull (a hairline-tinted leading tile + a one-word nudge), still no `danger` fill on the
  row itself.

### ASCII wireframe (sheet only)
```
╭──────── ▁▁▁▁ ────────╮  drag handle
│ زيت الملكي — 4 لتر          │  sizedTitle (bidi)
│ 5 جراكن · جركن 1,050 ج.م    │  stock (quiet) · price
├───────────────────────┤
│ [✎] تعديل                  │  الاسم والأسعار والباركود وحد النقص
│ [⊕] توريد                  │  زوّد المخزون واكتب آخر سعر
│ [▤] جرد                    │  صحّح العدد الفعلي في المخزن
│ [⦸] إيقاف   (amber)        │  يتخفى من البيع والنقص
╰───────────────────────╯
```

## Review against the brief (generic check)
- Is this the generic default? The sheet is deliberately the plainest family — but it is still a
  considered IA choice (hint subtitles that teach), not a template reflex. The boldness is spent
  elsewhere in the group (A = density, C = rethink); B's job is consistency. Acceptable.
- Design-tell sweep: no ALL-CAPS eyebrow, no `01/02` numbering (not a sequence), the only middle
  dots are the app's real stock/price convention (`·` from `stockLine`/`priceLine`), no gradient,
  no emoji, no spaced-em-dash labels (the `—` in `sizedTitle` is the app's own `productAutoName`).
- Locked rules honoured: four rows, إيقاف amber + opens stop confirm, `danger` only on the header
  StockPill, used-oil → two rows, back button N/A (sheet), no history UI.

## ux-copy (Egyptian register — new ARB)
| key | copy | why |
|---|---|---|
| `productActionEdit` | تعديل | reuse the app's verb; same as the stopped-list «تفعيل» register |
| `productActionRestock` | توريد | shopkeeper term for bringing in supply |
| `productActionRecount` | جرد | the standard stocktake word |
| `productActionEditHint` | الاسم والأسعار والباركود وحد النقص | names exactly what edit writes, in the app's field words |
| `productActionRestockHint` | زوّد المخزون واكتب آخر سعر | «آخر سعر» = the locked latest-price cost rule, in plain words |
| `productActionRecountHint` | صحّح العدد الفعلي في المخزن | «العدد الفعلي» = the real count; matches «راجع العدّ» register |
| `productActionEditHintUsedOil` | الاسم والحجم وسعر الجركن | used-oil edit writes only name + `sizeMl` + `wholePrice` (no barcode/cost/threshold) |
| `productActionStopHintUsedOil` | هيتخفى من البيع، وتاريخه محفوظ | used oil has no stock, so «والنقص» is dropped |
| `productActionRecountHintNegative` | العدد بالسالب · صحّحه بالعدد الفعلي | negative-state جرد hint — names the problem + the fix, the «primary pull» without a second danger surface |
| reuse `stopProduct` «إيقاف», `stopProductBody` «هيتخفى من البيع والنقص، وتاريخه محفوظ.» | — | إيقاف hint = short form of the confirm body |

## Flutter mapping (one note for the Flutter judge)
`SheetHeader.subtitle` is a `String`, so the header's StockPill + priceLine row cannot be the
subtitle. It goes in as the **first widget of `AppBottomSheet.child`** (a `Row` of the feature-local
StockPill + `MoneyText`), above the `Column` of `AppListTile` action rows — zero kit change. The
negative جرد "primary pull" is just `AppListTile.leading` tinted `primary`/`onPrimary` at the call
site — no new kit, no danger.

## New AppIcons entries used (all verified present in lucide_icons_flutter-3.1.20 codepoints.json)
- `pencil` e1f9 (تعديل — already in AppIcons as `edit`), `package-plus` **e268** (توريد — new),
  `clipboard-list` **e086** (جرد — new), `ban` **e051** (إيقاف — new, audit-named). Rendered with
  no tofu. The audit named `package-plus`/`clipboard-list`/`ban`; they are not in `icons.md`'s
  "today" set but exist in the font, so they render and are noted here as new AppIcons entries.

## Iterations
- **iter 1** — built the three states (stop-sheet-B shell over the products-A dimmed host, four
  `AppListTile` rows with leading tinted icon tile + title + hint, no FormFooter). Render clean, no
  PROBLEMS. Saw: negative header title «Castrol GTX 20W-50 — 4 لتر» at risk of RTL reorder (no
  `<bdi>`); a danger نudge «راجع العدّ» I had put on the جرد row duplicated the header StockPill
  and was a **second** danger surface. 1.3× survives (header + rows wrap, all four stay legible).
- **iter 2** — bidi-wrapped + `&nbsp;`-bound all three header titles (Latin brand runs). **Removed
  the جرد danger نudge**: the group locks "`danger` appears only on the StockPill", and Family B is
  the timid/consistent choice, so the header StockPill is the single attention driver and جرد's own
  hint «صحّح العدد الفعلي في المخزن» is the fix-it affordance. Re-rendered all states + 1.3×: clean,
  every icon renders, StockPill AA (red700 on red050), إيقاف tile amber (warning), rows ≥56px.

- **iter 3** — advisor pass. (1) Negative جرد now carries the **«primary pull»** the audit asks for:
  filled-primary leading tile (`primary`/`onPrimary`, not danger) + a negative-specific hint «العدد
  بالسالب · صحّحه بالعدد الفعلي». StockPill stays the only danger surface. (2) Host rows now draw the
  shipped products-A **StockPill** (danger-container) instead of inline red text — on the populated
  low row and the negative row, so the negative row's pill reads as the **جرد shortcut**, a separate
  tap target from the active ⋮ that opened the sheet. (3) Added the two used-oil hint ARB keys + the
  negative جرد key to the ux-copy table. (4) Fixed the Mobil `both` priceLine to «جركن 950 · لتر
  260 ج.م». Re-rendered all three + read the sheet: clean.

## Self-score (rubric, 1–5)
hierarchy 4 · brand 5 · RTL 5 · a11y 5 · density 4 · flutter_cost 5 · perf 5. The deliberately
plainest family — distinctiveness is spent on IA (hint subtitles that teach each verb), not colour
or a new container. `--p-*` proposals used: none.

## Variant C

# iter-c — products/product-actions-sheet · Family C «ضبط المخزون»

Skills: `frontend-design:frontend-design`, `design:ux-copy`.

## Plan (frontend-design pass 1)

Brand/type/colour are **locked** (brief §7, addendum §3, directions): Cairo, blue600/700, light-only,
AppTone, the kit. frontend-design's palette+type axis is **N/A** — all distinctiveness is spent on
**IA + interaction**, per the directions. So the "token system" is the fixed `--c-*` set from the
template; the design choices are structural.

**Subject:** the counter menu a shopkeeper gets when he taps ⋮ on a product in محل الجنزوري. Primary
job: in one tap, answer "what can I do to THIS product, and which one is it?" then route to the flow.

**Family-C thesis for this surface:** the sheet is a **richer product card**, not a bare menu.
- Header = a real product card: `sizedTitle` + outline mode chip + `priceLine` + a **StockPill hero**
  (the current stock, number-as-hero; neutral when ok, danger-container when negative — danger ink
  lives ONLY on the StockPill, locked rule).
- Four `AppListTile` rows (icon + title + subtitle hint), `showChevron:false`, ≥48px:
  تعديل · توريد · جرد · إيقاف. إيقاف amber (warning), last; it opens the stop-sheet-B confirm.
- **negative**: a `CalloutPanel` (info/blue — NOT danger) between header and rows promotes **جرد** as
  the fix («راجع العدّ») with a one-tap action; the StockPill carries the only red.
- **used-oil**: header shows `usedOilIdentity` (no stock, no cost), only تعديل · إيقاف.

Routing note (for the consistency pass): ⋮ → this sheet; a row `context.push`es its flow
(تعديل/توريد/جرد → the two-mode screen pre-set, إيقاف → the stop confirm sheet). The negative StockPill
on the products-A ROW taps straight to جرد (bypassing this sheet); Home «قرب يخلص» → توريد.

### Layout wireframe (sheet over the dimmed products-A list)
```
════════ drag handle ════════
┌ product card ─────────────────────────────┐
│ Mobil Super 5W-30 — 4 لتر                  │  sizedTitle, bold, bidi
│ [جركن + لتر]          جركن 950 · لتر 260 ج.م│  mode chip · priceLine
│ ┌ StockPill (hero) ───────────────────────┐│
│ │  12  جركن · 2.50 لتر سايب                ││  number-as-hero, neutral/ok
│ └─────────────────────────────────────────┘│
└────────────────────────────────────────────┘
 (negative only) ┌ CalloutPanel info ───────┐
                 │ المخزون طالع سالب         │
                 │ راجع العدّ وصحّح الرقم  [جرد]│
                 └───────────────────────────┘
┌ تعديل      الاسم والأسعار والباركود وحد النقص ┐ pencil
├ توريد      زوّد المخزون واكتب آخر سعر         ┤ package-plus
├ جرد        صحّح العدد الفعلي في المخزن        ┤ clipboard-list  (negative: primary pull)
└ إيقاف      يختفي من البيع، وتاريخه محفوظ      ┘ ban (amber)
```

### Review against the brief (frontend-design pass 2)
- **Is the header a generic SaaS card?** No — it is the products-A row DNA (bidi title, outline mode
  chip, StockPill, money frame) re-laid as a card so the sheet reads as the same app, not a new look.
  The one bold element is the StockPill hero; everything else is quiet. (Chanel's "remove one
  accessory": dropped a planned twin/after pill — the before→after preview belongs in توريد/جرد, not
  this menu, per audit. Dropped a sheet ✕ — the drag handle dismisses, matching stop-sheet-B.)
- **No generation tells:** no ALL-CAPS eyebrow, no `01/02` numbering (four peers, not a sequence),
  the `·` in priceLine/stockLine is the app's own join (real ARB `' · '`), not decorative meta.
- **Danger discipline:** red only on the StockPill; إيقاف is amber; the negative callout is blue.
- **Copy (ux-copy):** every label is a verb-noun the shop already says; hints say what the flow does
  in plain Egyptian. New ARB quoted in decision.md.

## Data settled before coding (per advisor)
- Host = products-A (segmented control «النشطة 24 / الموقوفة 3», 4px health rail, outline mode chip,
  plain ⋮ `e0b7`, one «ج.م»), NOT stop-B's list. 1 لتر rows → «عبوة بس».
- Real `stockLine` output: «2.5» not «2.50»; negative = the host's own Castrol row
  «0 جركن · سالب 2 لتر · راجع العدّ» so the sheet is visibly about a row on screen.
- Restock hint changed for C's optional price bump → «زوّد المخزون، وحدّث السعر لو اتغيّر» (owner Q below).
- `AppBottomSheet.title` is optional; StockPill `ok` stays quiet (no fill); negative callout = `info`
  (blue), action labelled «جرد» (same as the row); four rows fixed order in every state.

## Iterations
- **iter 1** — built host (products-A) + sheet over the Mobil row (populated), زيت مستعمل (used-oil),
  Castrol negative. Rendered all three + 1.3× on populated & negative. Icons `e268`/`e086`/`e051`
  (package-plus / clipboard-list / ban) render — NOT tofu. No PROBLEMS. Header card, StockPill hero
  (neutral ok / danger negative), info callout and amber إيقاف all read correctly; danger only on the
  pill. 1.3× holds — the sheet grows and `sheet-scroll` scrolls, nothing clips.
- **iter 2** — a11y: the negative callout's «جرد» button was 40px; bumped to ≥48px.
- **iter 3** — brief/compose fixes: host `.cur` 10px→11px (≥0.6875rem floor); bound the size suffix
  `&nbsp;—&nbsp;N&nbsp;لتر` + U+2011 in Latin grades (`5W‑30`…) so «لتر» no longer orphans at 1.3×
  (U+2011 renders in Cairo, not tofu); used-oil now has the same three slots as the other states
  (title / `priceLine` / a quiet `usedOilIdentity` note) instead of an invented 3-part chain;
  StockPill `ok` dropped its border/box → quiet figure (the real ok state, so health now reads
  quiet-figure → red-pill); composed stop-sheet-B's graft — the acting row's ⋮ drawn active
  (primary-container circle) in every state; `.prow` switched to logical `padding-inline`.
  Re-rendered all three + 1.3×; no clipping, nothing orphans. Done (3 iterations).

## Flutter-mapping caveats (logged for the judge; no HTML change)
- The header StockPill splits the number from the unit, but the stock-count ARB plurals embed the
  number and `=1`/`=2` («جركن واحد»، «جركنين») carry no digit. So the header pill composes from
  `StockLevel` — a `RichText` that bolds the leading count, or a numeral-only plural — rather than
  rendering `stockLine` verbatim.
- The negative pill reorders `stockLine` into the StockPill spec form «سالب … · راجع العدّ»
  (lead with the alarming figure, «راجع العدّ» as the trailing chip); the row below keeps the
  verbatim join order.

## New ARB copy (Egyptian register, quoting existing keys)
- `productActionEdit` «تعديل», `productActionRestock` «توريد», `productActionRecount` «جرد»
  (reuse `stopProduct` «إيقاف», `reactivate` «تفعيل», `stockRecount` «راجع العدّ», `cost`/`wholePrice`).
- `productActionEditHint` «الاسم والأسعار والباركود وحد النقص»;
  used-oil edit hint «الاسم وحجم الجركن وسعره».
- `productActionRestockHint` «زوّد المخزون، وحدّث السعر لو اتغيّر» (C-specific: reflects the optional
  price bump).
- `productActionRecountHint` «صحّح العدد الفعلي في المخزن».
- `productActionStopHint` «يختفي من البيع، وتاريخه يفضل محفوظ» (condenses `stopProductBody`).
- Negative callout: `stockNegativeCalloutTitle` «المخزون طالع سالب»,
  `stockNegativeCalloutBody` «راجع العدّ في المخزن وصحّح الرقم.».

## Owner questions this variant raises (≤5)
1. توريد may bump `wholePrice`/`literPrice` (optional collapsed group on the توريد screen) — confirm
   the shop wants to edit list prices during a restock, and the reworded hint above.
2. On negative, both the info callout's «جرد» and the جرد row route to جرد — keep the callout shortcut,
   or rely on the emphasized row alone?
</content>
