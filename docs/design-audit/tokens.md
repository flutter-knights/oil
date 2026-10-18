# Design tokens — oil

Extracted from the codebase (the source of truth): `lib/app/theme/app_colors.dart`, `color_scheme.dart`,
`app_tone.dart`, `app_radii.dart`, `app_spacing.dart`, `typography_styles.dart`, and
`lib/core/utils/app_format.dart`. Mirrored 1:1 into CSS variables in `_shared/template.html`.

## Colour palette — `AppColors` (the only file with hex)

| token | hex | used as |
|---|---|---|
| blue700 | `#1360D8` | ink/text on tints & on the grey page; text buttons; chip text |
| blue600 | `#1F6FEB` | **primary** — fills, icons, the hero |
| blue100 | `#E8F0FE` | primary container / info tint |
| blue050 | `#D6E4FF` | lightest blue tint |
| grey950 | `#111827` | onSurface — body text |
| grey500 | `#6B7280` | onSurfaceVariant — secondary text, neutral tone |
| grey400 | `#858C99` | outline — control boundaries (fields, segmented track) |
| grey200 | `#E5E7EB` | outlineVariant — card borders, dividers |
| grey050 | `#F5F7FA` | **surface** — the page background |
| white | `#FFFFFF` | card / container surfaces, onPrimary |
| red700 | `#C42020` | danger ink (error text, required `*`) |
| red600 | `#DC2626` | error fill / border |
| red200 | `#F6C4C4` | danger border |
| red050 | `#FDECEC` | danger container |
| green700 | `#15803D` | success ink & fill |
| green050 | `#E8F5EC` | success container |
| amber700 | `#B45309` | warning ink & fill |
| amber200 | `#F3D9A4` | warning border |
| amber050 | `#FFF7E6` | warning container |

## Roles — `lightColorScheme`

primary `blue600` · onPrimary `white` · primaryContainer `blue100` · onPrimaryContainer `blue700` ·
tertiary `green700` · error `red600` · onError `white` · errorContainer `red050` · onErrorContainer `red700` ·
surface `grey050` · onSurface `grey950` · surfaceContainer* `white` · onSurfaceVariant `grey500` ·
outline `grey400` · outlineVariant `grey200`.

## Tones — `AppTone` (`.color` text/icon · `.solid` fill · `.container` tint · `.border`)

| tone | color (ink) | solid | container | border |
|---|---|---|---|---|
| neutral | grey500 | grey500 | grey050 | grey200 |
| info | blue700 | blue600 | blue100 | blue100 |
| success | green700 | green700 | green050 | green050 |
| warning | amber700 | amber700 | amber050 | amber200 |
| danger | red700 | red600 | red050 | red200 |

## Radii — `AppRadii`

segment `8` · field `10` · button `12` · card `14` · pill `999`. (CSS: `--r-segment … --r-pill`.)

## Spacing — `AppSpacing`

`2 4 6 8 10 12 14 16 20`. No value outside this set. (CSS: `--s2 … --s20`.)

## Type — `TypographyStyles` (`TS`), Cairo only, size/weight/height (never a colour)

bold: 30/28/24/22/20/19/18/15/14/13 · semi: 15/14/12/11 · medium: 14/12/11 · regular: 13/12/11.
Named `<weight><size>`, e.g. `TS.bold22`, `TS.semi14`, `TS.regular11`. Colour is applied at the call site.

**Money frame** pairs the amount with the «ج.م» suffix at ~half size, SemiBold: **22/11, 24/12, 28/14, 30/15**
(verified against Figma `2067:41/200/414/514`). In HTML: amount in its rem size bold; «ج.م» at ~0.5× in
`--c-on-surface-variant`, SemiBold.

## Numbers, dates, money — `AppFormat`

- Money is integer **piasters**; display pounds `#,##0` (or `#,##0.00` with piasters), Latin digits, then «ج.م».
  A negative keeps its `-` on the left even in RTL.
- Date «الجمعة 25 سبتمبر 2026» (`EEEE d MMMM y`), day-month «15 سبتمبر», time «2:14 م» (`h:mm a`).
- Relative day: «النهارده» / «امبارح» / else the day-month.
- Wrap a brand/Latin run inside a composed Arabic string in `<bdi>` (the app uses `AppFormat.isolate`).

## Contrast rules (enforced by tests — follow them)

- On the grey page (`#F5F7FA`) and on tints, text uses the **700 inks**, never the 600 fills (`blue600` on the page
  is 4.32:1 — fails). Text buttons = `blue700`. Error text / required `*` = `red700` (not `red600`).
- 600 shades are for fills, icons and borders. Control boundaries use `outline` (grey400); cards/dividers use
  `outlineVariant` (grey200).

## Proposed — `--p-*` (approved additions only)

Variants may use an approved proposal variable prefixed `--p-`, defined here and in the variant `:root`. A proposal
must be derivable from the palette (a tint, a documented opacity) and must pass AA. **None approved yet** — add a row
here (name · value · why · which surface) when a winner needs one, so the design system stays one list.

## Deferred

- **Dark theme — out of scope.** The codebase is light-only (`theming.md`: "The Figma file has none, so there is no
  dark theme and no `ThemeCubit` — do not invent fourteen colours the designer has not chosen."). Every mockup is
  light. A dark palette is a separate design decision for the owner, not this pass.
- **Token drift vs Figma:** `get_variable_defs` on node `2067:3` returned `{}` — the Figma file (starter plan)
  binds no published variables; colours live as raw styles. So there is nothing to diverge from: the **codebase is
  the sole token source**, and the frames in `before/` visually match the palette above (verified on 01 and 04).
