# Audit — sales/stock-shortage-sheet «تأكيد المخزون / المخزون مش كفاية»

Figma frame **03c** (inventory row says `03c`; task scope note said `03b` — `03b` is the add-item
sheet, so scope note is mislabelled). Stateless `showModalBottomSheet`, no cubit; returns `bool?`
(true = «أضِف برضه», false = «عدّل الكمية»). Drawn over a dimmed new-sale. Danger tone, warning
icon. Before: `before/figma.png` (single state — matches code). Light only.

Composes: `AppBottomSheet` + `SheetHeader` (`app_bottom_sheet.dart`), three `MetricTile`
(`metric_tile.dart`), `FormFooter` (`form_footer.dart`). Evidence = file:line + ARB keys.

## Findings

| # | Pri | Axis | Issue | Evidence | Fix |
|---|-----|------|-------|----------|-----|
| 1 | P1 | hierarchy | The decisive number «بعد البيع / سالب 2 لتر» — the whole reason for the sheet — carries the same 15px bold as the two inputs; only a pink tint sets it apart. On a 2-sec counter scan the result should dominate, not sit third-equal in a row of three. | `metric_tile.dart:50` (`large:false` ⇒ `TS.bold15` for all three); `stock_shortage_sheet.dart:40-60` | Give «بعد البيع» `large:true` (bold22, start-aligned) or lift it to a full-width danger row below the two inputs, so the negative reads first. |
| 2 | P2 | density / text-scale | The result value sits in `FittedBox(scaleDown)`, so it can only shrink — at 1.3× it is the one number that does **not** grow with text scale (a kit trade-off `widgets.md` sanctions for money tiles, but here it's the critical figure). In the 3-across row the 11px labels («بعد البيع») also ellipsize once text scales up. | `metric_tile.dart:101-107` (scaleDown), `:92-94` (`maxLines:1` ellipsis); `stock_shortage_sheet.dart:36` | If finding 1 makes the result a full-width/`large` tile it can grow freely; otherwise let the three tiles stack/wrap under large text (the kit's «label+control in a `Wrap`» rule). |
| 3 | P2 | consistency | The two input tiles are `MetricTileStyle.filled` (= `scheme.surface` grey050) on the white sheet: a faint tonal block with no border, while the third is `tinted` — an ad-hoc mix in one metric row. Visible (not a contrast failure — `onSurfaceVariant on surface` is a pinned-passing pair), just weakly defined and inconsistent. | `metric_tile.dart:65-76` (filled = surface, no border); `stock_shortage_sheet.dart:42-59`; `color_contrast_test.dart:35` | Make the two inputs `bordered` (outlineVariant edge, card radius) and reserve the tint for the emphasised danger result. |

## What works

- **Negative shown as the word «سالب», not a `-` glyph** (`sale_text.dart:58`, ARB `stockNegative`) — sidesteps the RTL minus-sign bidi trap entirely.
- Latin product/grade run **is** bidi-isolated: subtitle `sizedTitle` wraps «Castrol GTX 20W-50» in `AppFormat.isolate` (`product_text.dart:24-27`) — "20W-50" won't reorder beside «4 لتر».
- Latin digits throughout (`6 لتر`, `سالب 2 لتر`); matches the brand numeral rule.
- RTL mirroring correct: warning icon + title at the logical start (right); `SheetHeader` uses directional insets (`app_bottom_sheet.dart:52-57`).
- Danger result tile ink is `onContainer` red700 on red050 — strong AA contrast (`metric_tile.dart:44-48`).
- Footer buttons are `ButtonSize.xl` (48px) — tap targets pass (`form_footer.dart:40`, `:84`).
- Primary «أضِف برضه» is accurate: the sheet fires at line-**add** time and `confirmShortage()` commits that line (`new_sale_cubit.dart:90-100`, `new_sale_view.dart:335-348`) — the Figma mock's «سجّل البيع برضه» is the stale copy; don't adopt it.
- Safe recovery: dismiss/«عدّل الكمية» (false or barrier `null`) re-opens the line sheet with the pending values kept, never dropping the line (`new_sale_view.dart:343-348`).
- Body copy is pitch-perfect Egyptian, reusing the app's own terms «قرب يخلص»/«بالسالب»/«راجع العدّ» (ARB `shortageBody`) — no rewording needed.
- All-kit construction (AppBottomSheet/MetricTile/FormFooter), no raw Material — matches `widgets.md`.

## Skills used
design:design-critique · design:accessibility-review · design:ux-copy
