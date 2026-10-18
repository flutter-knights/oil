# Audit — products/products (المنتجات, tab 1, frame 04)

Before: `before/figma.png` only (no `_sheet.png`). Audited the frame + widget code. Light theme only.

**Design/code divergence (read first):** the Figma frame shows a two-segment control «النشطة · 24 / الموقوفة · 3».
The shipped code has **no `SegmentedButton`** — `products_view.dart:133-156` renders the active list, then a
collapsible `StoppedProductsSection`. Findings below audit the **built** surface.

## P0 — blocks the task
None. Scanning stock/prices works; stop/reactivate are reachable (but see P1).

## P1 — costly friction
| # | Area | Issue | Evidence | Fix |
|---|---|---|---|---|
| 1 | Hierarchy / IA | **Low stock is invisible on this tab.** Figma row 5 shows «2 عبوة · قرب يخلص» in red, but the tile colours/annotates only `isNegative`. `Product.isRunningLow` exists and the ARB has `lowStockHeader` «قرب يخلص», yet nothing on 04 reads them — only Home does. A shopkeeper can't see what's running low where they manage stock. | `product_tile.dart:41`; `product_text.dart:41-56`; `product.dart:43`; ARB `lowStockHeader` | Mark low (not just negative) rows: warning-tone «قرب يخلص» on the stock line + amber stock text. Data already present. |
| 2 | Discoverability / a11y | Stopping a product is **long-press only**, no visible affordance, no chevron/menu. Kit note: long-press "a keyboard cannot reach it". Won't be found. | `product_tile.dart:53`; `app_list_tile.dart:78,84`; widgets.md | Add a visible per-row stop action (overflow/icon → same sheet); keep long-press as shortcut. WCAG 2.1.1/2.5.5. |
| 3 | Touch target | `ButtonSize.compact` is **36px tall** (< 48dp). Used for «تفعيل» and, worse, the screen's **primary CTA «منتج جديد»** in the app bar. | `custom_elevated_button.dart:10`; `products_view.dart:59-60`; `stopped_products_section.dart:87-92` | Give both ≥48dp min height. WCAG 2.5.5. |
| 4 | Search | A query matching **only a stopped product** leaves the active area empty while the stopped section stays collapsed (`_expanded=false`), so the match is hidden behind a «منتجات موقوفة 1» header. `_filter` does search stopped. | `products_cubit.dart:81-88`; `stopped_products_section.dart:33` | Auto-expand the stopped section when a query is active. |

## P2 — polish
| # | Area | Issue | Evidence | Fix |
|---|---|---|---|---|
| 5 | Clarity / money | Price line has **no «ج.م»** — «جركن 950 · لتر 260» are bare numbers, breaking the money-frame convention. | `product_text.dart:58-68`; tokens.md money frame | Append «ج.م» (half-size SemiBold) or one trailing marker. |
| 6 | IA | Active count shown nowhere; only stopped has a badge (Figma's «النشطة 24» lost). | `products_view.dart:139-148` vs `stopped_products_section.dart:57` | Add an active-count on the active list header. |
| 7 | Density | Auto-named title ≈ subtitle: title «Mobil 5W-30 — 4 لتر» and identity «Mobil · 5W-30 · 4 لتر» repeat brand·grade·size. | `product_text.dart:21-33`; figma rows 2-5 | Drop `identity` when the title is auto-named; keep it only when a custom `name` hides those. |
| 8 | Hierarchy | Sale-mode badge (least urgent) is the only colour on the title line, out-weighting stock state. | `product_tile.dart:29` | After P1#1 lands, let low/negative stock be the strongest colour; keep the mode badge quiet. |
| 9 | Cross-screen copy | List is unit-aware (عبوة ≤1 L / جركن >1 L) but new-product (05) hardcodes jerrycan wording. | `product_text.dart:17,43-66`; inventory note | Align 05's labels to the same split. |

## RTL / bidi — correct
Latin grade/brand isolated via `AppFormat.isolate` (bdi) in title/identity/auto-name (`product_text.dart:11-33`);
negative keeps `-` left, «سالب … · راجع العدّ» reads cleanly (`product_text.dart:46-54`).

## Accessibility — contrast (white cards on grey page #F5F7FA)
| Pair | FG / BG | Ratio | Pass |
|---|---|---|---|
| Negative stock ink | red700 / white | ~5.9:1 | ✅ 700 ink (`product_tile.dart:42`) |
| Sale-mode badge | blue700 / blue100 | ~5.0:1 | ✅ (`custom_badge.dart:25`) |
| CTA fill text | white / blue600 | ~4.6:1 | ✅ |
| Secondary text | grey500 / white | ~4.8:1 | ✅ (on grey page ~4.5:1, a hair over — keep it on cards) |
| Badge text | TS.semi11 = 11px | — | ⚠ at the floor, none lower |

## Microcopy (Egyptian register — consistent, keep verbatim)
«لسه مفيش منتجات» · «مفيش نتايج» (quiet, no CTA — correct) · «جركن بس / لتر بس / جركن + لتر» · «سالب … · راجع العدّ» ·
«قرب يخلص» · «منتجات موقوفة» / «مخفية من البيع والنقص · تاريخها محفوظ» · «اتوقف {date}» · «تفعيل». All from `app_ar.arb`, on-voice.

## What works
- Pure kit composition (AppScaffold, AppListTile, CustomBadge, DividedList, SectionHeader, AppSearchBar) — token-clean, cheap to ship.
- Correct 700-ink for negative stock; Latin grades bidi-isolated centrally.
- Stopped products demoted to a collapsible with saved-history reassurance — good density call for a secondary set.
- Two distinct empty states (first-run CTA vs quiet no-results) handled correctly.

## Skills used
design:design-critique · design:accessibility-review · design:ux-copy
