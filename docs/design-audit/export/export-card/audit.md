# Audit — export / export-card («تصدير Excel»)

Card inside Settings (`/settings`), injected after backup's card via `SettingsView(extraCards:)`.
`SectionCard` → `SectionHeader(exportTitle)` + a `Wrap` of 5 tonal-success **compact** buttons
(`المخزون، النواقص، العملاء، المبيعات، الأرباح`), one `spreadsheet` icon each. No data drawn.
**No `before/` folder and `figma_captured:false`, frame `—`** — this card has no Figma frame; it is an
engineering composition, so this audit is from code + the kit/tokens + its sibling `backup_card.dart`.
Skills: `design:design-critique`, `design:accessibility-review`, `design:ux-copy`. Light only.

## P1 — fix first

| # | Axis | Finding | Evidence |
|---|---|---|---|
| 1 | hierarchy / consistency | **No scope cue and no caption.** «المخزون/النواقص/العملاء» snapshot **today**; «المبيعات/الأرباح» cover **this month** (no period picker). All five share one tone + one icon, so scope is invisible. The sibling card directly above carries a `backupNote` caption line explaining itself — export offers nothing. Add a caption and/or split into two labelled groups, reusing existing ARB: `dayToday «النهارده»` and `homeThisMonth «الشهر ده»`. | export_card.dart:50-57; backup_card.dart:189-192; app_ar.arb:196,565 |

## P2 — worth doing

| # | Axis | Finding | Evidence |
|---|---|---|---|
| 2 | consistency / siblings | Button rhythm diverges from `backup_card` in the same column: export uses `ButtonSize.compact` (36dp) + `Wrap spacing: s8`; backup uses the default regular (40dp) + `Row/Column spacing: s12`. Two adjacent settings cards read as different components. Pick one height + gap. | export_card.dart:107-108 vs backup_card.dart:230,235 |
| 3 | spacing / density | `Wrap` sets `spacing: s8` but **no `runSpacing`** (defaults 0). Five buttons always wrap (columns clamp 1–3); wrapped rows get their vertical gap only from the padded 48dp tap box over the 36dp visual (≈12dp), while the horizontal gap is 8dp — so the grid's gaps are **uneven and accidental**. Set `runSpacing: AppSpacing.s8`. (No tap-overlap: `_InputPadding` reserves 48dp of *layout*, not just hit area.) | export_card.dart:100-101; button_style_button.dart:580 |
| 4 | consistency / tone | While a button exports, `isLoading` nulls `onPressed` → the button is **disabled**, and no `disabledBackgroundColor` is set, so it falls to the theme's default disabled grey; the bare `CircularProgressIndicator` inherits `progressIndicatorTheme.color` = **blue600** → a blue spinner on grey. Kit-level (every toned `CustomElevatedButton`); a tone-coloured spinner would read cleaner. | custom_elevated_button.dart:80-88; light_theme.dart:164 |
| 5 | a11y / screen reader | Each button announces only its noun («العملاء», button) — no hint it builds and shares an Excel file. Card header gives context visually, not per-control. A `Semantics` hint or richer label would help. | export_card.dart:104-115 |
| 6 | a11y / text-scale | Button `child` is a plain `Text` with no `maxLines`; at 2× the label can wrap to 2 lines inside a 36dp-min compact button and crowd the icon. Columns recompute via `textScaler` (degrades to 1 col), so it bends not breaks — verify the widest label doesn't clip. | export_card.dart:114; custom_elevated_button.dart:43-47 |

## RTL / copy notes
- No digits in the card, so the Latin-numerals rule doesn't bite. The only mixed run is the **title
  «تصدير Excel»** (Arabic + trailing Latin word) — renders correctly; keep it in `<bdi>` if ever
  composed into a longer string.
- Labels reuse sibling strings — `customers → homeCustomers «العملاء»`, `sales → navSales «المبيعات»`
  (export_text.dart:8-9). Bare nouns, acceptable under the card title + icon, and in-register
  («المخزون», «النواقص», «الأرباح» are the app's own words — don't reword). Copy change is optional.
- One caption, Egyptian/warm register (ux-copy), matching backup's note line: **«كل زر بيعمل ملف Excel
  ويفتح المشاركة»**. Group captions, reusing the keys above: «النهارده» over the first three, «الشهر ده»
  over the last two.

## What works
- Correct inks: tonal-success label is `grey950` on `green050` (~16:1); the icon `green700` on `green050`
  ≈ 4.5:1 clears the **3:1** non-text bar (WCAG 1.4.11) — the 600-on-grey trap is avoided (app_tone.dart:34-41).
- Tap target is sound despite the 36dp visual: `MaterialTapTargetSize.padded` reserves the full 48dp
  (layout + hit) — passes 2.5.5 (light_theme.dart:62; button_style_button.dart:580).
- `isBusy` gates **all five** buttons via one `BlocListener`, and the pressed one shows a spinner with
  `semanticsLabel: loading` — no double-export or wrong-file race (export_card.dart:89-113).
- Composes the kit + tokens correctly (`SectionCard`, `SectionHeader`, `CustomElevatedButton`,
  `AppSpacing`, `AppTone.success`, `AppIcons.spreadsheet`, `TS.bold13`); no raw Material. And
  `_leastButtonWidth` mirrors `_buttonPadding` (`s16 × 2`), so column measurement is accurate.

## Skills used
`design:design-critique`, `design:accessibility-review`, `design:ux-copy`.
