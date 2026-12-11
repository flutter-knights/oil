---
description: Theme structure — app/theme layout, colour naming, contrast, TS styles, AppSpacing, AppTone, AppIcons, component themes
paths: ["lib/app/theme/**/*.dart", "lib/**/*.dart"]
---

# Theming

Ported from the structure of `wakil/mobile/lib/app/theme/` on 2026-09-26. Theme lives under
**`lib/app/`**, not `lib/core/` — matching both wakil and oil's own `CLAUDE.md` target tree.

```
lib/app/theme/
├── app_colors.dart         raw palette, named by colour
├── app_icons.dart          AppIcons, the vendored Lucide glyphs
├── app_radii.dart          AppRadii
├── app_spacing.dart        AppSpacing, named by value
├── app_tone.dart           AppTone and ToneColors
├── color_scheme.dart       lightColorScheme + context.colorScheme extension
├── light_theme.dart        final ThemeData lightTheme, with the component themes
└── typography_styles.dart  TypographyStyles, aliased TS
```

A `dark_theme.dart` is a sibling file when a dark palette is designed. The Figma file has none,
so there is no dark theme and no `ThemeCubit` — do not invent fourteen colours the designer has
not chosen.

## `app_colors.dart` — name by colour on a numeric scale, never by role

`AppColors` holds the raw palette. Entries are named for **what the colour is**, not where it is
used, so one hex has one name however many roles it plays:

```dart
static const Color blue600 = Color(0xFF1F6FEB);
static const Color grey950 = Color(0xFF111827);
```

Not `primary`, not `buttonBackground`, not `cardBorder`. Role lives in `color_scheme.dart`.

**Oil uses a numeric scale where wakil uses evocative names** (`brilliantAzure`, `snowWhite`,
`slateGray`). The shared principle — colour, never role — is what carries over; the scale reads
better at this palette size and makes a missing step obvious. Do not mix the two conventions.

Numbers follow the usual tint/shade scale: `050` is the lightest tint, `950` the darkest shade,
`600` a mid-strength brand colour. A new colour gets the step its lightness earns, not the next
free integer.

`AppColors` is the only file containing a hex literal. Never write `Color(0xFF...)` anywhere else.

## `color_scheme.dart` — role mapping plus the accessor

A `const ColorScheme` maps palette entries onto Material roles, so `AppBar`, `Divider` and `Card`
theme themselves. The file also carries the accessor every widget uses:

```dart
extension ColorSchemeExtension on BuildContext {
  ColorScheme get colorScheme => Theme.of(this).colorScheme;
}
```

**Read colours as `context.colorScheme.primary`.** Not `Theme.of(context).colorScheme.primary`.
Colours Material has no role for stay on `AppColors` and are read directly.
Status colours go through `AppTone`, never a direct `AppColors` pick. The exceptions are the two
document builders, which have no `BuildContext`. The shared PDF parts,
`lib/features/sales/view/invoice/pdf_parts.dart`, print on paper for both the invoice and the
statement, so they convert `AppColors` values (`green700`, `red700`, the greys) to `PdfColor`
directly. They lay out in paper points, so their insets, gaps, column widths and font sizes are
their own constants, not `AppSpacing` or `TS`
(`TS` styles are Flutter `TextStyle`s, which `pdf` cannot use). The xlsx writer,
`lib/features/export/view/xlsx/xlsx_writer.dart`, converts `AppColors` values (`green700`,
`green050`, `red700`, `grey050`) to excel_plus's colour with
`xl.ExcelColor.fromInt(color.toARGB32())`, and its column widths are spreadsheet character
units. There is still no hex literal outside `AppColors`.

## `typography_styles.dart` — `TS.bold16`, built one call at a time

```dart
typedef TS = TypographyStyles;

@immutable
abstract final class TypographyStyles {
  static final TextStyle bold22 = _cairo(22, FontWeight.w700, 1.36);
  ...
  static TextStyle _cairo(double size, FontWeight weight, double height) =>
      TextStyle(fontFamily: 'Cairo', fontSize: size, fontWeight: weight, height: height);
}
```

- Named `<weight><size>`: `bold22`, `semi14`, `medium12`, `regular11`.
- **Every style is its own `_cairo` call.** Never derive one style from another with
  `.copyWith(fontWeight:)`.
- Styles carry size, weight and height only — **never a colour.** Colour comes from context at
  the call site, so the same style works on a white card and on the blue header.
  `TS.bold22.copyWith(color: ...)` is correct and expected.
- `ThemeData` sets **no** `textTheme` and **no** `fontFamily`. Call sites name the style they
  want. This is deliberate: it makes every text style greppable and stops a widget inheriting a
  size nobody chose for it.

The widget kit added `bold30`, `bold28`, `bold24`, `bold14` and `regular13`; `semi15` arrived
with the verified money pairings — 20 styles.

The money frames pair an amount with a currency suffix at roughly half its size, always
SemiBold: 22/11, 24/12, 28/14, 30/15. Verified against Figma nodes `2067:41`, `2067:200`,
`2067:414` and `2067:514`; `test/core/widgets/money_text_test.dart` pins all four.

## Fonts

Cairo is vendored in `assets/fonts/` and declared per weight in `pubspec.yaml`. Only the four
weights the design uses are present (400/500/600/700); do not add a weight until a design calls
for it. `google_fonts` is deliberately not a dependency — the app must render correctly on a
first launch with no network.

Font Awesome Free 6.7.2's `fa-brands-400.ttf` is vendored beside Cairo, byte-identical, for the one
WhatsApp glyph (`AppIcons.whatsapp`). Its `FONT_AWESOME_LICENSE.txt` is registered through
`registerLicenses()` as Lucide's licence is.

## Radii

`AppRadii` holds the named corner radii. Never write a bare `BorderRadius.circular(14)` at a call
site.

## Contrast

Every text pairing meets WCAG AA (4.5:1) and every control boundary 3:1;
`test/app/theme/color_contrast_test.dart` and `app_tone_test.dart` enforce it.

- 600 shades are for fills, icons and borders. Text on a tint or on the grey page uses a 700
  shade: `blue700`, `red700`, `green700`, `amber700`.
- Field error text and the required `*` use `AppTone.danger.colors.color` (`red700`), not
  `error`: `red600` on the grey page is 4.49:1. `error` stays for the error border.
- Text buttons use `blue700`, not `primary`: a text button cannot know whether it sits on white
  or on the grey page, and `blue600` on the page is 4.32:1.
- Home's `BackupStatusChip` fills `AppColors.blue700` under `onPrimary` (5.69:1), not the frame's
  translucent white over the `blue600` hero (about 3.5:1); `color_contrast_test.dart` pins it.
- Control boundaries — fields, search, the segmented track, outlined buttons — use `outline`
  (`grey400`). Cards and dividers use `outlineVariant` (`grey200`).
- The darker shades are not in Figma yet. Change them with the designer, not by editing a test.

## Spacing

`AppSpacing` holds only values the design uses: `s2 s4 s6 s8 s10 s12 s14 s16 s20`. No bare
padding or gap number; prefer `Column(spacing:)` and `Row(spacing:)` to `SizedBox` gaps. A new
value gets a token when a design uses it.

## Tone

`AppTone` (`neutral`, `info`, `success`, `warning`, `danger`) resolves through `tone.colors` to
`color` (text or icon on white or the page), `solid` (a fill), `onSolid` (text or icon on
`solid`), `container`, `onContainer` and `border`. Tone meanings are in `widgets.md`. A widget
never picks `AppColors.white` for text on a fill; it reads `onSolid`.

## Icons

Only `AppIcons.x` — never `Icons.*` or a raw codepoint. Every entry is `static const`; a
non-const `IconData` fails the release build's icon tree-shaking. Directional icons set
`matchTextDirection: true`. Map by meaning (`back`), not by the glyph a frame drew. Every codepoint
comes from `lucide_icons_flutter` 3.1.20's `assets/codepoints.json`, except `AppIcons.whatsapp`,
which is Font Awesome's `whatsapp` glyph (`0xf232`, family `FontAwesomeBrands`).

## Component themes

`light_theme.dart` themes the app bar, card, chip, divider, filled/outlined/text/icon buttons,
input decoration, navigation bar, bottom sheet and progress indicator. Every text slot names a `TS`
style. The theme owns colour, shape, padding and type; a kit widget picks variant, size and tone.
A widget whose text has no theme slot (`TextField` input text) passes `style: TS.x` itself.

There is no `switchTheme`: every `AppSwitchTile` (05's two rows, 03's and 08's oil-change reminder) draws
Material 3's defaults over `lightColorScheme` until a frame draws a switch differently.
