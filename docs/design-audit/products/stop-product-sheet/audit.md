# Audit — products/stop-product-sheet (إيقاف المنتج؟)

`showModalBottomSheet` confirmation, opened by long-press on an active product row (04). One
`populated` state; `Stateless`, returns `bool?`. **No before images** (`before/` empty) — audited
from code: `stop_product_sheet.dart`, the kit it composes (`app_bottom_sheet.dart`,
`form_footer.dart`, `custom_elevated_button.dart`), `app_tone.dart`, ARB, `tokens.md`.

Structure: drag handle → `SheetHeader` (44px amber circle, warning icon 18px; title `TS.bold18`
onSurface; subtitle = `product.title` `TS.regular13` grey500) → body `Text(stopProductBody)` →
`FormFooter` (primary «إيقاف» + secondary «إلغاء»). Reversible — a stopped product reactivates
(`reactivateProduct`, `stoppedProductsHint`), so warning (not danger) tone is correct.

## Findings

| # | P | Axis | Issue | Evidence | Fix |
|---|---|---|---|---|---|
| 1 | P1 | brand/consistency | Body is an **unstyled** `Text` → inherits Material's default bodyMedium. `ThemeData` sets **no `fontFamily`/`textTheme`** — Cairo reaches text only via `TS` — so the body falls back to the system Arabic font (14/onSurface): the only **non-Cairo** text in the sheet. Both sibling confirm sheets style the body `TS.regular13` + onSurfaceVariant. | `stop_product_sheet.dart:27` vs `restore_confirm_sheet.dart:40-42`, `stock_shortage_sheet.dart:65-68`; `light_theme.dart:25-27` (no font), `typography_styles.dart:33` | wrap in `TS.regular13.copyWith(color: onSurfaceVariant)` like siblings |
| 2 | P1 | correctness/bidi | Subtitle uses `product.title` (`name ?? autoName`): a **custom-named** product shows its bare name with **no size**, while the row long-pressed on 04 shows `identity` (brand·grade·litres). Two same-name sizes look identical here → risk of stopping the wrong product. Bare `name` also isn't bidi-isolated. | `stop_product_sheet.dart:17`, `product_tile.dart:30` (`identity`), `product_text.dart:19-25` | use `sizedTitle(l10n)` like the shortage sheet (`stock_shortage_sheet.dart:22`) — adds litres **and** isolates |
| 3 | P2 | hierarchy/consistency | Confirm button «إيقاف» renders **blue filled** (FormFooter passes no `tone`; `CustomElevatedButton` tone null → theme primary). Header is amber, action is blue — the warning signal stops at the icon. | `form_footer.dart:52-57`, `stop_product_sheet.dart:16-25`, `custom_elevated_button.dart:52-56`, `light_theme.dart:56-64` | an amber `warning`-toned primary would unify header+action; needs a `tone` param on `FormFooter` (system gap, same in all 3 confirm sheets) |
| 4 | P2 | spacing | Kit rhythm: handle 12 → header 14 → body 20/20 → footer 16, all AppSpacing tokens; title starts at 20+44+12 = 76px, body left-aligns to the 20px inset (under the icon circle). Consistent with siblings — note, not a defect. | `app_bottom_sheet.dart:49-72,135-157` | none |

## RTL — pass
Logical insets throughout (`EdgeInsetsDirectional`); primary at start (right), secondary at end
(left) — conventional. No chevrons/directional icons. Digits Latin (litres appear once #2 is fixed).
Bidi only at risk via finding #2.

## Accessibility — pass (contrast + targets)
| Element | FG / BG | Ratio | Req | Pass |
|---|---|---|---|---|
| Title bold18 | grey950 / white | 16.9:1 | 3:1 | ✅ |
| Subtitle reg13 | grey500 / white | 4.83:1 | 4.5:1 | ✅ (tight) |
| Warning icon 18px | amber700 / amber050 | ~4.6:1 | 3:1 | ✅ |
| Primary label | white / blue600 | ~4.6:1 | 4.5:1 | ✅ |
| «إلغاء» border | grey400 / white | ~3.2:1 | 3:1 | ✅ |
| «إلغاء» label | grey950 / white | 16.9:1 | 4.5:1 | ✅ |

- Both buttons `ButtonSize.xl` = 48dp, full-width Expanded → targets ✅ (`custom_elevated_button.dart:13`).
- Title `Semantics(header:true)` ✅; warning icon decorative (meaning in title/body) ✅.
- No close (×); dismiss via scrim/drag or «إلغاء» — both return null/false → safe default (no stop) ✅.
- Text scaling: subtitle/body have no `maxLines` → wrap freely; each button ~170px holds «إيقاف»/«إلغاء»
  at bold15 × 1.3 ✅. (Once #1 is fixed the body also scales as Cairo.)

## Egyptian Arabic copy — pass
Terse, consistent stem وقف across the flow: title «إيقاف المنتج؟» (question, correct for a
confirm), button «إيقاف», snackbar «اتوقف المنتج», section «منتجات موقوفة». Body «هيتخفى من البيع
والنقص، وتاريخه محفوظ.» = consequence + reassurance, warm shopkeeper register. Nit (not a finding):
bare verb «إيقاف» could echo the object («إيقاف المنتج»), but the title already names it and the
app favours terse — keep. Variant-phase idea (not a defect): stopping is reversible, so a one-tap
«اتوقف المنتج» snackbar with an **undo** (reuses `reactivate`) would spare the shopkeeper a
confirm tap each time — compare the confirm-sheet friction against that in the variant round.

## What works
- Reuses `AppBottomSheet` + `FormFooter` exactly like the restore and shortage confirm sheets —
  one consistent sheet grammar (handle, toned header circle, body, two-button footer).
- Warning (amber) tone is the right call for a **reversible** hide, not danger red.
- Clear title-as-question + reassuring body is textbook confirm-dialog copy, in the app's voice.
- 48dp targets, logical-property RTL, header semantics — accessibility basics met.

## Skills used
design:design-critique · design:accessibility-review · design:ux-copy
