---
description: Theme structure — app/theme layout, colour naming, TypographyStyles, context.colorScheme
paths: ["lib/app/theme/**/*.dart", "lib/**/*.dart"]
---

# Theming

Ported from the structure of `wakil/mobile/lib/app/theme/` on 2026-09-26. Theme lives under
**`lib/app/`**, not `lib/core/` — matching both wakil and oil's own `CLAUDE.md` target tree.

```
lib/app/theme/
├── app_colors.dart         raw palette, named by colour
├── color_scheme.dart       lightColorScheme + context.colorScheme extension
├── light_theme.dart        final ThemeData lightTheme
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

## Fonts

Cairo is vendored in `assets/fonts/` and declared per weight in `pubspec.yaml`. Only the four
weights the design uses are present (400/500/600/700); do not add a weight until a design calls
for it. `google_fonts` is deliberately not a dependency — the app must render correctly on a
first launch with no network.

## Radii

`AppRadii` holds the named corner radii. Never write a bare `BorderRadius.circular(14)` at a call
site.
