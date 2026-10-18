# Audit — settings/settings (الإعدادات, frame 09)

Source of truth: `lib/features/settings/view/settings_view.dart` + composed kit. `before/figma.png`
present (single frame, no `_sheet.png`); emulator capture absent — read the frame, audited the rest from
code. Light only. The backup & export cards have **their own inventory rows** (`backup/backup-card`,
`export/export-card`) — audited there; here only their placement/order on this screen.

**Anatomy:** AppScaffold «الإعدادات» → ListView(s16): (1) shop card = 1-tile DividedList, title «بيانات
المحل», subtitle «{name} · {phone}», `على الفاتورة` info badge, forward chevron → shop sheet; (2)
preferences DividedList: language row (`_labelled` + CustomSegmentedControl عربي/English), currency
AppListTile «العملة»/«جنيه مصري · ج.م» (read-only, no onTap), threshold row (`_labelled` + hint +
QuantityStepper max 99, every step saves); (3) extraCards = backup then export (router-injected); (4)
debug gallery row. States: loading (spinner), populated, error (CustomErrorView+retry), write-fail → error
snackbar. 5-tab nav.

## P0 — blockers
None. Screen is functional, on-token, and reuses the kit.

## P1 — fix before ship
| # | Area | Issue | Evidence |
|---|---|---|---|
| 1 | state coupling | extraCards (backup + export) render **only inside `SettingsLoaded`**; during `SettingsLoading` and `SettingsError` they disappear behind the spinner / error view. A failed settings-row read is exactly when «استرجاع نسخة» (restore) is the recovery path — yet it's hidden. Decouple the backup/export cards from the settings load. | settings_view.dart:61–75, 168–171 |
| 2 | hierarchy · completeness | `shopAddress` is stored and edited in the sheet but **never shown on the card** (subtitle is only name·phone). The address prints on the invoice, so the owner can't verify it without opening the sheet. Surface it as an AppListTile `meta` third line. | settings_view.dart:96–113; shop_settings.dart |

## P2 — polish
| # | Area | Issue | Evidence |
|---|---|---|---|
| 3 | visual weight | Threshold stepper −/+ are **28dp** beside 48dp rows and the segmented control — a weight/consistency mismatch, not an a11y failure (hit area is 48dp via `IconButtonTheme tapTargetSize:padded`). Consider `size:32`. | quantity_stepper.dart:62,71; light_theme.dart:107 |
| 4 | consistency · alignment | Preferences card mixes two row shapes: currency = **AppListTile**, language/threshold = **`_labelled` Wrap** (s10 vs s8 padding, Wrap vs Row). Minor rhythm diff; unify on one. | settings_view.dart:116–165, `_labelled` 187–196 |
| 5 | Figma drift | Frame draws a **chevron on the read-only currency row** (false affordance). Built AppListTile has no `onTap` → no chevron, so code is correct — fix the Figma, don't add the tap. | figma.png vs settings_view.dart:134–138 |
| 6 | affordance | Read-only currency row looks identical to tappable rows but is a dead end; a muted/locked treatment distinguishes it. | settings_view.dart:134–138 |
| 7 | bidi | Subtitle phone renders raw `01000000000` (isolate wraps it correctly); grouped `010 0000 0000` scans faster at the counter. | settings_view.dart:100–105 |

## Axis notes
- **RTL:** strong. `AppIcons.forward` `matchTextDirection:true` → chevron mirrors (points left = forward).
  Stepper buttons pinned LTR (− / +), value in page dir — correct. `AppFormat.isolate` bidi-wraps name &
  phone. Latin «English» is its own segment (no reorder); «Google Drive»/«Excel» live in the extra cards —
  check their bidi in those rows' audits.
- **Contrast:** subtitle/hint = onSurfaceVariant `grey500` on **white** cards (~4.8:1) — passes AA body.
  No 600 fill used as text. Badge «على الفاتورة» = info container+ink (blue700 on blue100) — AA ok. No
  contrast failures on this screen.
- **Text scale (1.3×):** `_labelled` uses `Wrap` spaceBetween + runSpacing s8 → control drops below the label
  gracefully; AppListTile title `maxLines:2` ellipsis. Low overflow risk; render at 1.3× to confirm the
  compact segmented control (two labels) doesn't clip.
- **Density:** AppListTile `minHeight:48`, segmented `minHeight:48` — consistent, thumb-sized. Stepper visual
  28dp is the one outlier (P2-3).
- **Placement of extra cards:** backup then export, each its own card after the preferences card, reads fine.
  Export's five green-tint buttons are the heaviest block on the page — confirm in `export/export-card` that
  it doesn't out-weigh the shop identity card above it.
- **Consistency w/ tokens/siblings:** SectionCard/DividedList/AppListTile/QuantityStepper/
  CustomSegmentedControl/CustomBadge end-to-end; spacing all in the AppSpacing set. On-system.

## Microcopy (Egyptian register — all authentic, keep terms exactly)
«بيانات المحل» · «على الفاتورة» · «حد النقص الافتراضي» / «للمنتجات الجديدة · بالجراكن» (جراكن = authentic
plural of جركن) · «جنيه مصري · ج.م» · success «اتحفظت بيانات المحل» · error «حصلت مشكلة، حاول تاني» — warm,
plain, consistent with «النهارده/خالصة». The `·` separator is used consistently across three strings
(functional, not decorative) — keep. No copy change recommended; do not reword «حد النقص»/«آجل» terms.

## What works
- Clean kit reuse; everything maps 1:1 to oil's own widgets (cheap to keep).
- Shop identity cleanly separated from app preferences into two cards.
- RTL + bidi correct: mirrored chevron, isolated name/phone, LTR stepper, grouped tabs.
- Every threshold step saves (no save button) — right for a counter tool; no false affordances in code.
- Egyptian voice consistent and domain-accurate («جراكن», «على الفاتورة»); clean error/retry state.

## Skills used
design:design-critique · design:accessibility-review · design:ux-copy
