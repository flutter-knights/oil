# Design System and App Patterns — Design

**Date:** 2026-09-26
**Status:** Draft for review
**Issue:** #3 · branch `3-design-system-core-widget-kit-app-shell-and-app-wide-patterns` · PR → `main`
**Source design:** Figma `mUmZTRKRYhOp2bUMrQWm5D`, node `2067-2` (10 screens + notes frame)
**Builds on:** `2026-09-26-locale-and-theming-design.md` (merged in #2). Read its D1–D7 first.

## Intent

The team is about to build ten screens that share most of their parts. This work extracts those
parts once — a token layer, a core widget kit, the 5-tab shell — and fixes, in writing, the
patterns every feature will follow, so a design change lands in one file and a new screen is
composition, not invention.

**Success:**

- Every core widget below exists in `lib/core/widgets/`, is fed only by its constructor, reads
  only tokens, and has a widget test in Arabic and English that passes the tap-target, labelled
  tap-target and text-contrast guidelines.
- The app boots into a 5-tab shell (Home, Sales, Products, Debts, Settings); each tab keeps its
  own history; root-navigator routes cover the bar; pushed pages animate.
- A debug-only `/gallery` shows every core widget in both languages without overflow at 390×844,
  at 320 wide and at 1.3× text scale.
- `.claude/rules/` and `CLAUDE.md` describe the kit and the decided patterns.
- `flutter analyze` and `flutter test` are clean.

## Scope

**In:** tokens (spacing, tone, icons, the new type styles and colours), component themes,
25 core widget files plus the shell scaffold, the router, five placeholder tab views, the
gallery, `Money` and the formatting/input helpers the kit needs, the language toggle's move into
Settings, rule and doc updates, tests.

**Out:** feature screens and their single-feature widgets (listed in "Built with the feature"),
the Drift database, Google Drive backup, PDF and Excel. Their patterns are decided here and built
in follow-up issues.

## Decisions

### D1 — Theme-first styling, wakil names

Chosen by the user over wakil's approach. Colours, shapes, paddings and text styles live in
`ThemeData` component themes in `light_theme.dart`; each kit widget is a thin layer that picks a
variant, a size and a tone and passes data through. Material supplies ripple, focus, disabled
states and semantics.

File names, class names and parameter names follow `wakil/mobile/lib/core/widgets/` wherever
wakil has an equivalent. Where oil differs it says so in the widget's entry below. Two things
from wakil are deliberately **not** copied: `PrettierTap` (a bare `GestureDetector` with no
semantics, focus or keyboard support — the reason no wakil button is accessible) and alpha-tinted
colours (`color.withValues(alpha: 0.1)`), which cannot hit the design's exact palette pairs.

Two kinds of styling stay inside a widget because a theme cannot express them: per-instance
**tone** (a danger badge next to an info badge) and layouts Material has no component for
(the segmented control, the stepper).

### D2 — What earns a place in `core/widgets/`

A widget is core when the Figma file shows it in **two or more features**. Screens 03 and 03b are
one feature. Single-feature widgets are designed here and built with their feature. This is the
existing "promote on the second real caller" rule, satisfied up front by the Figma audit; the
two rule files that state it are amended to say so.

One exception: `app_bottom_sheet.dart` has one Figma caller (03b) but is the vehicle of the
app-wide confirm-then-continue pattern (P2), which restore and void flows will reuse.

### D3 — go_router 18 needs explicit `MaterialPage`s

**Verified by probe on Flutter 3.44.6.** go_router 18 moved to the `material_ui` package and
detects "a Material app" by looking for `material_ui`'s `MaterialApp`. Oil uses the SDK's
`MaterialApp.router`, so every `GoRoute(builder:)` is built as a `NoTransitionPage` with a 0 ms
transition. It is invisible today only because there is one route.

**Chosen:** every route uses
`pageBuilder: (context, state) => MaterialPage(key: state.pageKey, child: ...)`, and the router
sets `errorPageBuilder`. A router test pins the page type so a go_router upgrade cannot silently
regress it.

Migrating to `material_ui` was rejected: SDK `ThemeData` does not compile against its
`MaterialApp`, the generated l10n delegates do not satisfy its `MaterialLocalizations`, and
`printing` imports SDK material.

### D4 — Shell: `StatefulShellRoute.indexedStack`, root flows at top level

Five branches in logical order: Home, Sales, Products, Debts, Settings. Each branch has its own
navigator, so each tab keeps its history. Re-tapping the active tab pops it to its root —
`goBranch(i, initialLocation: i == navigationShell.currentIndex)`, as wakil does.

Full-screen flows (new sale, new product, customer statement, invoice — built with their
features) and `/gallery` are **top-level `GoRoute`s beside the shell**, which is wakil's
mechanism: they render on the root navigator above the bar, with no URL-substring bar hiding.
Their `BlocProvider`s sit in their own route builders.

`AppRouter.router` stays a `static final` — the spec for #2 relies on it surviving locale
rebuilds — but is built by `AppRouter.create()`, which makes fresh navigator keys, so router
tests pump a new router each time instead of sharing one static instance.

### D5 — Icons: vendored Lucide font behind `AppIcons`

Chosen by the user. The `lucide_icons_flutter` package ships six variable-weight fonts that icon
tree-shaking cannot subset (~2.9 MB measured in a release build), so oil vendors only
`lucide.ttf` (from `lucide_icons_flutter` 3.1.20, whose codepoints are upstream Lucide's) as
`assets/fonts/Lucide.ttf`, declares family `Lucide` in `pubspec.yaml`, and ships Lucide's ISC
licence plus the package's MIT notice as `assets/fonts/LUCIDE_LICENSE.txt` (declared under
`flutter: assets:`), registered with `LicenseRegistry.addLicense` in `main()`. The ISC text is
copied verbatim from the Lucide repository, not retyped.

`AppIcons` (`lib/app/theme/app_icons.dart`) is an `abstract final class` of
`static const IconData`, all const so release-build
tree-shaking keeps only the glyphs used (a non-const `IconData` fails the release build).
Directional icons set `matchTextDirection: true`, so they mirror under RTL without a
`Directionality` ternary. Map by **meaning**, not by the glyph Figma drew: the RTL frames draw a
right chevron for back, which is `chevronLeft` mirrored.

| `AppIcons` | Lucide glyph | Codepoint | Mirrors |
|---|---|---|---|
| `home` | house | `0xe0f5` | |
| `sales` | receipt | `0xe3d3` | |
| `products` | package | `0xe129` | |
| `debts` | wallet | `0xe204` | |
| `settings` | sliders-horizontal | `0xe29a` | |
| `customers` | users | `0xe1a4` | |
| `backup` | cloud | `0xe088` | |
| `spreadsheet` | file-spreadsheet | `0xe326` | |
| `warning` | triangle-alert | `0xe193` | |
| `restore` | rotate-ccw | `0xe148` | no — a counter-clockwise arrow keeps its meaning |
| `share` | share-2 | `0xe156` | |
| `print` | printer | `0xe141` | |
| `phone` | phone | `0xe133` | |
| `back` | chevron-left | `0xe06e` | yes |
| `forward` | chevron-right | `0xe06f` | yes |
| `add` | plus | `0xe13d` | |
| `remove` | minus | `0xe11c` | |
| `close` | x | `0xe1b2` | |
| `search` | search | `0xe151` | |
| `success` | circle-check | `0xe226` | |
| `error` | circle-alert | `0xe077` | |
| `empty` | inbox | `0xe0f7` | |

Call sites use `AppIcons.x` only — never `Icons.*` and never a raw codepoint. `localization.md`'s
"directional icons mirror themselves" section is amended: the guarantee now comes from
`AppIcons` setting `matchTextDirection`, and an Arabic widget test pins it.

### D6 — Contrast floor: WCAG AA, enforced by tests

Chosen by the user ("fix it"). Seven pairings in the Figma file fail WCAG 2.1 AA. The rule that
fixes them: **600 shades are for fills, icons and borders; text uses a 700 shade; control
boundaries use `grey400`.**

| Failing pair | Ratio | Fix | After |
|---|---|---|---|
| blue600 on blue100 (tonal buttons, info chips) | 4.04 | `onPrimaryContainer` → `blue700` | 4.96 |
| red600 on red050 (danger chips, warning panels) | 4.23 | `onErrorContainer` → `red700` | 5.14 |
| red600 on grey050 (danger values in grey tiles) | 4.4999 | tone text → `red700` | 5.47 |
| blue600 on grey050 | 4.32 | tone text → `blue700` | 5.30 |
| blue050 on blue600 (home header date) | 3.62 | date in `white` | 4.63 |
| green700 on green050 | 4.47 | success container text → `grey950` (as the design's export buttons already do) | 15.80 |
| grey200 field/search/outlined-button borders | 1.24 (1.4.11, needs 3:1) | `outline` → `grey400` | 3.38 |

The first two landed in d8c8b0e with `test/app/theme/color_contrast_test.dart`. This work adds
`grey400` and remaps `outline` to it; `outlineVariant` stays `grey200`. That is Material 3's own
split — `outline` marks control boundaries, `outlineVariant` decorates — so cards and dividers
keep their Figma look while fields gain a visible edge.

The design owner has not approved these shades. Issue #3 carries them as "needs Figma sign-off",
and the contrast test's failure message points there, so the test sends a question to the right
place rather than closing it.

### D7 — Sizes normalised for 48 dp targets and one app bar height

Figma drifts, and several controls are under the 48 dp minimum. Normalised:

| Thing | Figma | Built |
|---|---|---|
| App bar content height | 41 / 47 / 59 (row 28 / 34 / 46) | `toolbarHeight` 58; 70 with a subtitle |
| Large buttons | 45 / 46 / 47, outlined +2 | 48, every variant the same height |
| Medium / small buttons | 39 / 34–36 | 40 / 36 visual, 48 hit area (`MaterialTapTargetSize.padded`) |
| Text fields, search | 43 / 42 | 48 minimum height |
| Segmented control | 40 track, 32 segments | 40 visual track inside a 48 hit area |
| Stepper, icon buttons, remove ✕ | 28 / 34–36 / 16 | same visuals, 48 × 48 hit boxes |
| Settings navigation rows | 44 | 48 minimum |
| Card gap | 12, but 10 on 05 and 09 | 12 everywhere |
| Status bar and home-indicator zones | fixed 50 / 22 / 26 / 30 | `MediaQuery` padding, never literals |

Heights are minimums, not fixed values, so rows and chips grow under system text scaling.

### D8 — Button pairs: primary first

Chosen by the user: in a pair of buttons the primary sits at the **start** (right in Arabic),
as in three of the four Figma pairs. `FormFooter` enforces it by writing primary first in
logical order. The invoice bar (08, primary at the end) flips. A summary next to a single button
(new sale's total) sits at the start with the button at the end, as designed.

This differs from wakil's `FormFooter`, which writes the secondary first.

### D9 — Money is integer piasters

`Money` (`lib/core/utils/money.dart`) wraps `int piasters` — no `double` anywhere money flows.
It is a `final class` with value equality, `+`, `-`, unary `-`, `compareTo`, `isNegative`,
`isZero`, `Money.pounds(int)` and `Money.zero`. `AppFormat.money` renders Latin
digits with grouping, drops `.00`, keeps two decimals when there are piasters, and prefixes
negatives with U+200E so `-1,300` keeps its sign on the left in RTL. The currency symbol comes
from l10n (`ج.م` / `EGP`). The app is EGP only and 09 shows the currency read-only (settings spec
D4), so `MoneyText`'s optional symbol override has no caller. `Money` is pure Dart so Cubits can
hold it.

### D10 — The stepper is always laid out left-to-right

The design keeps minus on the left and plus on the right in Arabic, and so does every numeric
keypad. `QuantityStepper` wraps its row in `Directionality(textDirection: ltr)`. It is the one
documented exception to "never force a direction".

### D11 — Snackbars on the root overlay

`CustomSnackBar.showSuccess` / `showError` keep wakil's API and overlay implementation, but insert
into `Overlay.of(context, rootOverlay: true)`, so a snackbar from a tab screen paints above the
bottom bar and above a modal sheet's barrier. The slide is vertical, so direction never flips
it; the message is a `Semantics(liveRegion: true)`.

### D12 — The language toggle moves into Settings

#2 put a throwaway toggle in `HomeView`, promising it would move to Settings. It moves now, as a
`CustomSegmentedControl<Locale>` row on the Settings tab. `HomeView` returns to a plain
placeholder, and `test/app/locale_switching_test.dart` is rewritten to reach the toggle through
the Settings tab and to scope its text finders, because the bottom bar now also says "الرئيسية".

### D13 — Rule deviations this work makes explicit

Recorded so a later reader does not "fix" them back:

- **`sl<T>()` at route and branch builders.** #2's D7 called `OilApp`'s lookup "the only
  `sl<T>()` in the widget tree". The operative rule is `architecture.md`'s "resolve at the
  `BlocProvider` boundary"; route and branch builders are that boundary. D7 is amended to "the
  only `sl<T>()` outside a `BlocProvider(create:)` or `.value(value:)`".
- **`equatable`** is still not added — nothing here has a sealed state. #2's ban was scoped to
  `LocaleCubit`; the first feature state adds it with `flutter pub add equatable`.
- **Every `HydratedCubit` overrides `storagePrefix`** with a string literal. The default is the
  runtime type name, which release web builds minify (found in #2's review).

## Tokens

### Colours (added to `app_colors.dart`)

`blue700 #1360D8` and `red700 #C42020` already landed (D6). Added here:

| `AppColors` | Hex | Use |
|---|---|---|
| `grey400` | `#858C99` | control boundaries (`outline`): fields, search, segmented track, outlined buttons |
| `red200` | `#F6C4C4` | danger panel border (sampled from sale-item error panel `2067:146`) |

`red200` is sampled from the frame, not invented. The sale-item panel's `#FFF4F4` fill is mapped
to `red050`, and the invoice backdrop `#E3E7ED` is left to the invoice feature.

`color_scheme.dart`: `outline: grey400`, `outlineVariant: grey200`.

### Typography (added to `typography_styles.dart`)

Five styles, each its own `_cairo` call, in the table's order. Sizes were fitted to text-box
heights against confirmed size/leading anchors (Figma MCP was rate-limited); re-verify with
`get_design_context` before anything pixel-critical ships.

| Style | Size / leading | Use |
|---|---|---|
| `TS.bold30` | 30 / 1.367 | statement balance (`2067:516`) |
| `TS.bold28` | 28 / 1.357 | debts total (`2067:416`) |
| `TS.bold24` | 24 / 1.333 | new-sale footer total (`2067:202`) |
| `TS.bold14` | 14 / 1.50 | medium button label (`2067:540`) |
| `TS.regular13` | 13 / 1.54 | search and field placeholders (`2067:214`) |

28 and 30 are two real sizes, not measurement noise; keeping both is faithful, and the question
of unifying them goes to the designer. #2's "every style is Cairo" test gains the five.

### `AppSpacing` (`lib/app/theme/app_spacing.dart`)

Named by value, like the colour scale. Only values the design uses:

`s2` `s4` `s6` `s8` `s10` `s12` `s14` `s16` `s20` — `double` constants.

10 is the design's most common gap (sections inside cards, input rows, element gaps in rows);
14 is card padding (the 15 in Figma counts the 1 px border, which Flutter adds itself). No bare
padding or gap literal at a call site; prefer `Column(spacing:)` and `Row(spacing:)` over
`SizedBox` gaps.

### `AppTone` (`lib/app/theme/app_tone.dart`)

```dart
enum AppTone { neutral, info, success, warning, danger }

typedef ToneColors = ({
  Color color,
  Color solid,
  Color container,
  Color onContainer,
  Color border,
});

extension AppToneColors on AppTone {
  ToneColors get colors => switch (this) {
    AppTone.neutral => (
      color: AppColors.grey500,
      solid: AppColors.grey500,
      container: AppColors.grey050,
      onContainer: AppColors.grey950,
      border: AppColors.grey200,
    ),
    AppTone.info => (...),
    AppTone.success => (...),
    AppTone.warning => (...),
    AppTone.danger => (...),
  };
}
```

The elided records take their values from this table:

| Tone | `color` — text/icon on white or grey | `solid` — fill, white text on it | `container` | `onContainer` | `border` |
|---|---|---|---|---|---|
| neutral | grey500 | grey500 | grey050 | grey950 | grey200 |
| info | blue700 | blue600 | blue100 | blue700 | blue100 |
| success | green700 | green700 | green050 | grey950 | green050 |
| warning | amber700 | amber700 | amber050 | amber700 | amber200 |
| danger | red700 | red600 | red050 | red700 | red200 |

Text on a `solid` fill is always `AppColors.white`. Where a tone overlaps a Material role it must
equal it (info = primary/primaryContainer, success = tertiary/tertiaryContainer, danger =
error/errorContainer), and `app_tone_test.dart` asserts that plus every ratio: `color` on white
and on grey050, `onContainer` on `container`, white on `solid` — all ≥ 4.5.

**Tone meanings, fixed app-wide** (the Figma file disagrees with itself): آجل is `warning`
everywhere (the invoice's red آجل chip becomes amber); كاش and sale-mode chips are `info`;
`danger` is for errors, negative stock and shortage thresholds; plate and optional chips are
`neutral`. An amount still owed (الباقي آجل, المتبقي, يفضل) is `danger` too, while the آجل badge
and label stay `warning`, as sales' `DeferredRemainderField` already drew it (issue #16).

## Component themes (`light_theme.dart`)

Added after the existing app bar, card and divider themes. Every text slot names a `TS` style —
`ThemeData` still sets no `textTheme` or `fontFamily`, and #2's `light_theme_test` keeps
asserting that. `TS` styles are `static final`, so these themes are not `const`.

| Theme | Key settings |
|---|---|
| `appBarTheme` (extended) | `toolbarHeight` 58, `titleTextStyle` `TS.bold19`, 1 px `outlineVariant` bottom border via `shape` |
| `filledButtonTheme` | radius `AppRadii.button`, `textStyle` `TS.bold13`, padding h16, `tapTargetSize` padded, disabled at 38 % |
| `outlinedButtonTheme` | white fill, 1 px `outline` side, grey950 text, same shape and text |
| `textButtonTheme` | primary text, `TS.bold13`, padded target |
| `iconButtonTheme` | radius `AppRadii.field`, padded target |
| `inputDecorationTheme` (`InputDecorationThemeData`) | white fill, radius `AppRadii.field`, enabled border 1 px `outline`, focused 1.5 px `primary`, error `error`, content padding h12 v12, hint `TS.regular13` grey500, error `TS.regular11` |
| `navigationBarTheme` | height 72, white, elevation 0, transparent indicator **and** transparent `overlayColor` (else a pill ripple remains), always show labels; label `TS.medium11` (selected `TS.semi11`); icon 22; primary when selected, grey500 otherwise |
| `bottomSheetTheme` | white, top radius `AppRadii.card`, no drag handle from the theme (`SheetDragHandle` draws it) |
| `progressIndicatorTheme` | primary, track `outlineVariant` |

Kit widgets whose text has no theme slot — `TextField` input text reads `textTheme.bodyLarge` —
pass `style: TS.medium14` themselves.

## Core widgets

All in `lib/core/widgets/` unless noted, one public widget per file (wakil's convention; the
sheet file holds four symbols, as wakil's does). Every widget: data in through the constructor,
events out through callbacks, no `context.read`, no feature imports, localized strings in,
tokens only, directional insets, ≥ 48 dp hit areas, a tooltip on every icon-only control.

### Scaffolding

**`MainNavScaffold`** — `lib/app/widgets/main_nav_scaffold.dart`, wakil's file and name.
`MainNavScaffold({required StatefulNavigationShell navigationShell})`, a `StatelessWidget`:
`Scaffold(body: navigationShell, bottomNavigationBar: CustomBottomNavBar(...))`. None of wakil's
FAB, segment providers or URL-based bar hiding.

**`CustomBottomNavBar`** — `CustomBottomNavBar({required int currentIndex, required
ValueChanged<int> onDestinationTap})`, wakil's params. Wraps M3 `NavigationBar` (selection
semantics and safe area for free). Destinations are built in `build` from `context.l10n.nav*` and
`AppIcons`, Home first. The 1 px top border is a
`DecoratedBox(position: DecorationPosition.foreground)` — a background border is hidden under
the bar's opaque `Material` (verified by pixel probe). Nodes `2067:78` …

**`DetailsScreenScaffold`** — `DetailsScreenScaffold({required String title, String? subtitle,
List<Widget> actions = const [], required Widget body, Widget? bottomBar})`. Wakil's name and
first three params. Shows a back button only when the route can pop, so the same widget serves
tab roots (no back) and pushed flows (back) — wakil always shows one. Back is a
`CustomIconButton(style: outlined, icon: AppIcons.back)` with
`MaterialLocalizations.backButtonTooltip`. Subtitle is `TS.regular12` in `onSurfaceVariant`
under the title and lifts the toolbar to 70. `bottomBar` goes to `Scaffold.bottomNavigationBar`
for a `FormFooter`. Covers all six Figma app bar variants.

**`FormFooter`** — `FormFooter({required VoidCallback? onPrimary, required String primaryLabel,
IconData? primaryIcon, VoidCallback? onSecondary, String? secondaryLabel, IconData?
secondaryIcon, Widget? leading, bool isLoading = false, bool decorated = true})`. Wakil's name and
core params. A white bar with a 1 px `outlineVariant` top border, padding h16 v12 plus the bottom
safe-area inset (`decorated: false` drops bar, border and inset for use inside a sheet). Layouts:
primary alone (full width); primary + secondary (equal width, primary first, D8); `leading` +
primary (summary at the start, button at the end). `isLoading` shows the primary's spinner and
disables the secondary. Deviations from wakil: no default Cancel-pops secondary (the design has
none), no `onSkip`, no 1:2 flex, no `isPrimaryDestructive` (no design caller yet). Nodes
`2067:191`, `2067:398`, `2067:625`.

### Buttons

**`CustomElevatedButton`** — wakil's name and enums, oil's heights:

```dart
enum ButtonVariant { filled, tonal, ghost, text }

enum ButtonSize {
  compact(36),
  regular(40),
  xl(48);

  const ButtonSize(this.height);
  final double height;
}

const CustomElevatedButton({
  required VoidCallback? onPressed,
  required Widget child,
  IconData? icon,
  ButtonVariant variant = ButtonVariant.filled,
  ButtonSize size = ButtonSize.regular,
  AppTone? tone,
  double? width,
  bool isLoading = false,
});
```

`filled` → `FilledButton`, `tonal` → `FilledButton.tonal`, `ghost` → `OutlinedButton` (white, `outline`
border — wakil's ghost is a bordered container too), `text` → `TextButton`. `size` sets
`minimumSize` height and the label style (`TS.bold13` / `TS.bold14` / `TS.bold15`); the hit area
is always 48. `tone` recolours `filled` or `tonal` for one instance — `success` for the Excel
export buttons; no tone means the theme's primary. `icon` goes at the start, 18 px.
`width: double.infinity` fills. `onPressed: null` disables. `isLoading` swaps the child for a
labelled 18 px `CircularProgressIndicator` and disables the button — unlike wakil, which blocks
without dimming. Dropped from wakil as unused: `height`, gradients, raw colours,
`contentPadding`, `shrink`, `dimWhenInert`, `disabled`.

**`CustomIconButton`** —

```dart
enum CustomIconButtonStyle { soft, filled, neutral, outlined, plain }

const CustomIconButton({
  required IconData icon,
  required VoidCallback? onTap,
  required String tooltip,
  CustomIconButtonStyle style = CustomIconButtonStyle.soft,
  AppTone tone = AppTone.info,
  double size = 36,
});
```

Wakil's name, `soft`/`filled`/`neutral` and `onTap`. Added: `outlined` (back button), `plain`
(sale-line ✕), a **required** `tooltip`, and `tone` for `soft`. `size` is the visual box;
the hit area is always 48 × 48. Icon is 18 px (20 for `size ≥ 34` with `outlined`). Nodes
`2067:105` (back 34), `2067:496` (call 36, soft), `2069:105` (day switcher, neutral),
`2067:128` (remove, plain).

### Inputs

**`CustomTextInput`** — wakil's params `label`, `controller`, `isRequired`, `hint`, `validator`,
`keyboardType`, `maxLines`, `minLines`, `prefix`, `suffix`, `enabled`, `onChanged`,
`obscureText`, `inputFormatters`, plus oil's `errorText` (Cubit-driven, see P3), `helper`,
`isOptional` (the "اختياري" chip, `2067:318`), `textInputAction`, `onSubmitted`, `focusNode` and
`textDirection` (field only; the label stays ambient). Label row: `TS.medium12` in
`onSurfaceVariant`, `*` in `error` at the end side, gap 4 to the field. Input text `TS.medium14`.
Styling comes from `inputDecorationTheme`, so wakil's `FocusNode` fill-swap is gone. The label is
merged into the field's semantics. Wakil's `inputDirection` is not ported — it was never wired.

**`CustomNumericInput`** — wakil's params `label`, `controller`, `isRequired`, `hint`,
`validator`, `allowDecimal`, `prefix`, `suffix`, `suffixIcon`, plus `onChanged`, `enabled`,
`errorText`, `helper`, `isOptional`, `textInputAction`. Built on `CustomTextInput`. Its formatter
(`DigitsInputFormatter`, `lib/core/utils/digits_input_formatter.dart`, with a
`decimal`/`maxDecimals` pair of params) maps Arabic-Indic (U+0660–0669) and Persian
(U+06F0–06F9) digits to ASCII, accepts `٫` and `,`
as the decimal point, drops `٬`, and caps two decimals — Egyptian keyboards type ٠–٩. Parsing
stays in the Cubit. #2's D5 "no transliteration" covered output only; this is input.

**`AppSearchBar`** — wakil's params `onChanged`, `hintText`, `debounce` (400 ms) and wakil's
debounce semantics exactly: empty or zero fires at once, the timer checks `mounted`, `dispose`
cancels it. Default hint `context.l10n.searchHint`. Search icon at the start; a clear action
(tooltip) while non-empty. Normalises digits like `CustomNumericInput`. Nodes `2067:213`,
`2069:12`, `2067:417` (sales, products, debts).

**`AppAutocompleteField<T extends Object>`** —
`({required String label, required TextEditingController controller, required
FutureOr<Iterable<T>> Function(String query) optionsBuilder, required String Function(T)
displayString, required ValueChanged<T> onSelected, bool isRequired = false, String? hint,
String? errorText, FocusNode? focusNode})`. `RawAutocomplete` with `CustomTextInput` as the
field. Options open below, start-aligned and as wide as the field (`RawAutocomplete` sizes them
to it — so the products form gives the brand field enough width rather than the kit widening the
overlay); 48 dp rows; the highlighted row is `primaryContainer` with grey950 text.
Callers: brand and viscosity (products, `2067:344`) and the customer name (sales — the design
stores the phone on the customer, so matching existing customers prevents split debts).

**`CustomSegmentedControl<T>`** —
`({required T selected, required List<(T, String)> segments, required ValueChanged<T>
onSegmentChanged, bool compact = false})`. Wakil's name and `onSegmentChanged`/`compact`; typed
values instead of wakil's `int` + `List<String>`, because the language toggle's values are
`Locale`s. Custom (Material's `SegmentedButton` cannot draw a pill inset in a track): track
`grey050`, 1 px `outline`, radius `AppRadii.field`, inset 4; segments equal width, gap 3, radius
`AppRadii.segment`; selected is `primary` with a white `TS.bold13` label, the others transparent
with grey950. Full width by default; `compact` shrink-wraps. Each segment is a
`Semantics(button: true, selected:, inMutuallyExclusiveGroup: true)` with a 48 hit height.
Tapping the selected segment does nothing. Callers: new sale (unit, payment), products (status
filter, sale mode), settings (language).

**`QuantityStepper`** — `({required int value, required ValueChanged<int> onChanged, int min =
0, int? max, String? unit})`. Two `CustomIconButton(style: soft, size: 28)` around the value
(`TS.semi14`, `AppFormat.decimal` + unit); the 48 hit boxes butt against the value, which gives
the design's 10 px visual gap. Buttons disable at the bounds. Semantics: `value`,
`increasedValue`, `decreasedValue`, `onIncrease`, `onDecrease`. Forced LTR (D10). Integer steps
only; whether sales need decimal litres is the sales spec's call. Callers: new sale, settings.

### Surfaces and data

**`CardContainer`** — `({required Widget child, EdgeInsetsGeometry? margin, VoidCallback?
onTap})`. A `Card` from `cardTheme`, `Clip.antiAlias`, an `InkWell` when `onTap` is set. Default
margin **zero** (wakil's bakes in a bottom 12); lists space cards with `AppSpacing.s12`.

**`SectionCard`** — `({required Widget child, EdgeInsetsGeometry padding =
EdgeInsetsDirectional.all(14)})`. `CardContainer` plus padding; no shadow (wakil's has one).

**`SectionHeader`** — `({required String title, Widget? badge, Widget? trailing})`. Title
`TS.bold15`, `Expanded` with ellipsis (wakil's can overflow), `Semantics(header: true)`; `badge`
beside the title (the count chip `2067:48`), `trailing` at the end ("عرض الكل", "إضافة صنف", a
segmented control). Wakil's `icon`/`iconTile` are dropped: no Figma header has one.

**`DividedList`** — `({required List<Widget> children})`. A `CardContainer` with padding h14 v4
whose children are separated by `Divider()` (the theme's grey200). Nodes `2067:223`, `2069:22`,
`2067:423`.

**`AppListTile`** — `({required String title, String? subtitle, Widget? meta, Widget? leading,
Widget? trailing, VoidCallback? onTap})`. Title `TS.semi14` grey950, subtitle `TS.regular12`
grey500, `meta` a third line the caller composes (a product's stock and price). `trailing` at the
end — a badge, a `MoneyText`, or a column of both. When `onTap` is set: an `AppIcons.forward`
chevron after `trailing` and button semantics. Minimum height 48, vertical padding 8. Covers the
shortage (01), sale (02), product (04), debtor (06) and settings (09) rows.

**`CustomBadge`** — `({required String text, required AppTone tone, bool solid = false,
IconData? icon})`. Wakil's name, `text` and `icon`; `tone` replaces the raw colour pair. 20
visual height (a minimum, so it grows with text scale), padding h9 v2, `TS.semi11`, radius
`AppRadii.pill`. Soft: `container`/`onContainer`; solid: `solid`/white. Wakil's `TintedChip` is
not ported: no Figma chip has a border.

**`MoneyText`** —

```dart
enum MoneySize { sm, md, lg, xl, xxl }

const MoneyText(
  Money amount, {
  MoneySize size = MoneySize.md,
  AppTone? tone,
  TextStyle? inlineStyle,
  String? symbol,
});
```

Split form (default): amount and a smaller symbol in a `Row` aligned on the baseline, symbol at
the end, gap 4 — `sm` `TS.bold15`/`TS.regular11` (debt rows), `md` `bold22`/`semi11` (home),
`lg` `bold24`/`semi12` (footer total), `xl` `bold28`/`semi14` (debts total), `xxl`
`bold30`/`semi15` (statement), as the code and `money_text_test.dart` pin them. Inline form:
`inlineStyle` renders `"3,190 ج.م"` as one text (sale lines, sales rows). Colour is
`tone.colors.color`, else `onSurface`. One
`Semantics(label:)` with the spoken amount (`context.l10n.moneySemantics`), excluding the two
texts, so a screen reader does not spell "ج.م". Formatting is `AppFormat.money` (D9).

**`MetricTile`** —

```dart
enum MetricTileStyle { bordered, filled, tinted }

const MetricTile({
  required String label,
  String? value,
  Money? money,
  IconData? icon,
  String? caption,
  AppTone? tone,
  MetricTileStyle style = MetricTileStyle.bordered,
  bool large = false,
});
```

Exactly one of `value` / `money`. `large`: start-aligned, label row with a 16 px icon, value
`TS.bold22` (or `MoneyText` `md`), caption `TS.regular11` (home stats `2067:27`). Otherwise
compact and centred, label `TS.regular11`, value `TS.bold15` (or `MoneyText` `sm`). Styles:
`bordered` is a white tile with a grey200 border (home, sales summary `2069:109`); `filled` is a
grey050 tile (statement mini tiles `2067:526`); `tinted` is a `tone.container` tile (the stock
sheet's "بعد البيع" `2067:902`). The tone colours the value (and the caption) with `tone.color`
on `bordered` and `filled` — every `color` passes on white and grey050 — and colours label and
value with `tone.onContainer` on `tinted`, because grey500 on red050 is 4.23:1. The two-column
summary cards on debts (06) and the statement (07) are composed by those features from
`SectionCard` and `MoneyText`.

**`CalloutPanel`** — `({required AppTone tone, String? title, IconData? icon, String? body,
Widget? child, List<Widget> actions = const []})`. `tone.container` fill, 1 px `tone.border`,
radius `AppRadii.button`, padding 12, gap 8. Title `TS.bold13` in `tone.onContainer` with an
18 px icon at the start; body `TS.regular12` grey950; `child` for embedded fields; `actions` in a
start-aligned row, primary first (D8). Callers: new sale (the آجل fields panel `2067:175`),
products (the reactivate prompt `2067:303`).

### Feedback

**`app_bottom_sheet.dart`** — wakil's four symbols and params:
`showAppBottomSheet<T>({required BuildContext context, required WidgetBuilder builder})`,
`AppBottomSheet({required Widget child, String? title, String? subtitle, IconData? icon, AppTone
tone = AppTone.neutral, Widget? headerAction, bool showClose = false, Widget? footer})`,
`SheetHeader({required String title, String? subtitle, IconData? icon, AppTone tone, VoidCallback?
onClose, Widget? action})`, `SheetDragHandle()`. `showAppBottomSheet` passes
`useRootNavigator: true` so sheets cover the bar, which retires wakil's `bottomOffset`. The sheet
pads for the keyboard inset. `SheetHeader` draws the 44 px tone halo (`2067:897`) when `icon` is
set, uses `EdgeInsetsDirectional` (wakil's is `fromLTRB`), and gives the close button a tooltip.
`footer` takes a `FormFooter(decorated: false)`. `showClose` defaults to false (the design has
none). A sheet returns its result through `Navigator.pop`.

**`CustomSnackBar`** — wakil's `showSuccess(context, message:, duration:)` and
`showError(context, message:, duration:)`; `show` and `SnackBarType` become private. Solid
`AppTone.success` / `AppTone.danger` bar with white `TS.semi14`, an `AppIcons.success` /
`AppIcons.error` icon and a close button with a tooltip. One at a time, 3 s, D11 placement.

**`CustomErrorView`** — wakil's `({required String message, required VoidCallback onRetry,
IconData icon})`; retry label `context.l10n.retry`; icon default `AppIcons.error` in `error`.

**`CustomEmptyView`** — `({required String title, String? message, IconData icon, Widget?
action})`, new (wakil has only a feature-local empty state). Icon default `AppIcons.empty`.

**`ScrollableCenter`** — ported verbatim from wakil: centres a child in a scrollable that fills
its viewport, so empty and error views work under a refresh indicator and a keyboard.

### Built with the feature (not core)

Designed now, built by their feature spec from the kit above:

| Feature | Widgets |
|---|---|
| home | `HomeHeader` (blue hero; date in white, D6; built in issue #18, full bleed under the status bar) and `LowStockCard` (issue #18); `BackupStatusChip` (solid `blue700` fill, white text — the design's alpha pill fails contrast), built in issue #24 opposite the shop's name |
| sales | `DayNavigator` (since #27 a wrapper over the kit's `PeriodNavigator`), `SaleLineCard` (two rows below 360 dp — the one-row layout overflows at 320), stock-shortage sheet body |
| debts | `DeferredInvoiceCard`, whose progress bar is a private part of it (`_PaymentProgressBar`, a `LinearProgressIndicator`, so it fills from the start; one caller), and `PaymentAllocationPreview` (issue #16) |
| invoice | No widget. `buildInvoicePdf` lays the invoice out on A5 with `pdf`; the screen shows it in `printing`'s `PdfPreview` and prints and shares the same bytes (issue #14, invoice spec D1) |
| settings | Issue #20 built 09's first two cards from the kit (`DividedList`, `AppListTile`, `CustomBadge`, `CustomSegmentedControl`, `QuantityStepper`). Issue #22 built `ExportButtonGrid` as export's `ExportCard` (`CustomElevatedButton(tonal, tone: success, compact)`). Issue #24 built backup's `BackupCard` (`SectionCard`, `CustomElevatedButton` tonal info and ghost) and its three sheets on `showAppBottomSheet`. The router puts both in `SettingsView.extraCards`, the backup card first |

## App shell and routing

`lib/app/routes/app_routes.dart` gains `salesPath`, `productsPath`, `debtsPath`, `settingsPath`
and `galleryPath`, keeping #2's `…Path` style rather than wakil's bare names. Every path is a
constant; no string literal at a `GoRoute` or a `go`/`push` call.

```dart
abstract final class AppRouter {
  static final router = create();

  static GoRouter create() => GoRouter(
    navigatorKey: GlobalKey<NavigatorState>(debugLabel: 'root'),
    initialLocation: AppRoutes.homePath,
    debugLogDiagnostics: kDebugMode,
    errorPageBuilder: (context, state) => _page(state, const RouteErrorView()),
    routes: [
      if (kDebugMode)
        GoRoute(
          path: AppRoutes.galleryPath,
          pageBuilder: (context, state) => _page(state, const GalleryView()),
        ),
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) =>
            MainNavScaffold(navigationShell: navigationShell),
        branches: [...],
      ),
    ],
  );

  static Page<void> _page(GoRouterState state, Widget child) =>
      MaterialPage(key: state.pageKey, child: child);
}
```

Branch keys are made inside `create()`. Each branch holds one `GoRoute` to its placeholder view.
`RouteErrorView` (`lib/app/routes/route_error_view.dart`) is a `DetailsScreenScaffold` holding a
`CustomErrorView` whose retry goes to `AppRoutes.homePath`.

**Placeholder tab views** — `lib/features/<feature>/view/<feature>_view.dart` for sales,
products, debts and settings, plus the existing `HomeView`. Each is a `DetailsScreenScaffold`
with `context.l10n.nav*` and a `CustomEmptyView`. `SettingsView` carries the language row
(D12) and, under `kDebugMode`, a tile that opens the gallery.

## Gallery

`lib/app/gallery/gallery_view.dart`, reachable only in debug builds: the route is registered
under `if (kDebugMode)` and so is the Settings tile. Sections mirror the catalogue order, one
per widget, showing every variant, size, tone and state (disabled, loading, error, empty). An
app bar `CustomSegmentedControl` switches the gallery's own locale with `Localizations.override`,
without touching `LocaleCubit`. Sample data comes from one consistent fixture set, and sample
strings are the one documented exemption from "every string is localized" (kit labels still use
l10n keys).

## Patterns

### Built now

- **P1 — Formatting.** `AppFormat` gains `money(Money)` (D9) and `isolate(String)`, which wraps
  user or brand text in U+2068…U+2069 so a Latin product name inside Arabic keeps its order
  (`لتر 4 — Castrol GTX 20W-50` otherwise renders scrambled in RTL). Views never concatenate a
  name and a size into one string without it. A `Cubit` receives none of these — it emits
  values; the View formats. `relativeDay` (النهارده / امبارح, then the weekday within a week,
  then the full date; `l10n` and `now` passed in) was specified here for the home header.
  Issue #16 built it for 02 and the debts screens («النهارده», «امبارح», else the day and
  month), and the home header shows the full date through `AppFormat.date` instead (issue #18).
- **P2 — Confirm-then-continue.** `submit({bool confirmed = false})` emits a `NeedsConfirmation`
  variant that carries the draft; a `BlocListener` opens `showAppBottomSheet<bool>`; `true` calls
  `submit(confirmed: true)`, anything else calls `cancelConfirmation()`, which re-emits the
  editing state. Without it an equal `NeedsConfirmation` is dropped by `emit`'s equality check
  and the sheet never reopens. `buildWhen` keeps the form rendered under the sheet.
- **P3 — Form drafts.** Validated values the submit needs live in the Cubit, changed through
  intent methods (`quantityChanged(int)`); `TextEditingController`s, focus and raw keystrokes
  live in the View. Validation yields a pure-Dart `FieldError` enum per field
  (`lib/core/error/field_error.dart`); the View shows `error.localized(context.l10n)` from
  `lib/core/presentation/utils/enum_localization.dart` through `CustomTextInput.errorText`.
  The kit ships `FieldError` with `required` and `invalidNumber`; features add values.
- **P4 — Search.** `AppSearchBar` owns the debounce; the Cubit gets `search(query)` with the
  settled query only.
- **P5 — Feedback.** Every write ends in a `BlocListener` calling `CustomSnackBar.showSuccess`
  or `showError` with a localized message — never a `Failure.message`, which is English.
- **P6 — Screen states.** Loading is a centred `CircularProgressIndicator`; a failure is
  `CustomErrorView` and an empty list `CustomEmptyView`, both inside `ScrollableCenter`.

### Decided now, built later

Versions verified to resolve together on Flutter 3.44.6.

- **Data: local-first.** SQLite through `drift` 2.35 / `drift_flutter` 0.3.1 is the source of
  truth: `Repository → LocalDataSource → AppDatabase`. List methods return
  `Stream<Either<Failure, T>>` via a new `guardStream()` beside `guard()`, so a write anywhere
  refreshes every screen watching it and no Cubit calls another after a save. A future
  Supabase sync adds a concrete `RemoteDataSource` behind the same repository; ViewModels do not
  change. Code generation (`drift_dev` 2.35, `build_runner` **^2.15.1** — later versions do not
  resolve on 3.44.6) is allowed only for the schema under `lib/core/database/`, restricted by
  `build.yaml`, with `*.g.dart` committed like `lib/l10n/gen/`. `sqlite3` 3.x bundles SQLite
  through a native-assets hook, so `sqlite3_flutter_libs` is **not** added. Tests use
  `mocktail` (no codegen), not Mockito. `Failure.fromException` gains a database branch, and the
  View localizes failures by type.
- **Settings** (shop info and the default shortage threshold) live in the database, so a
  backup restores them and the invoice header reads them: one typed `settings` row (issue #20,
  settings spec D1). The currency is not stored, since the app is EGP only. The language stays in
  `LocaleCubit`'s hydrated storage and is not part of a backup.
- **Documents.** `pdf` 3.13.1 + `printing` 5.15.1, A5 via `PdfPageFormat.a5`, Cairo loaded from
  assets, `pw.TextDirection.rtl`, bidi control characters stripped (Cairo has no glyphs for
  them). Excel via `excel_plus` 2.27.1 with `isRTL` — the `excel` package conflicts with `pdf`
  3.13 over `xml` — shared through `share_plus` 13.3.1 (issue #22). One writer driven by column
  specs (`buildXlsx`) serves all five exports. Thermal printing stays deferred, as the notes frame
  says.
- **Backup.** Google Drive's hidden app-data folder (`google_sign_in` 7.2, `googleapis` 17,
  scope `drive.appdata`), built in issue #24 (backup spec): authorization only, through
  `google_sign_in`'s authorization client, with no sign-in and no Web client (D2); requests over
  the remote data source's own bearer `http.Client`, which replaced
  `extension_google_sign_in_as_googleapis_auth` (its client is never closed and has no timeout).
  One resumable upload of a `VACUUM INTO` snapshot per backup, the last three kept; a restore in
  place over the open database (D5), always behind a destructive confirmation. "A restore offered
  on first sign-in" became the first-backup question: a new install's first backup asks before
  uploading over copies the account already holds (D7). `BackupCubit` is app-scoped — the home
  chip and Settings share it — so it is `registerLazySingleton` and provided once above the
  router with `BlocProvider.value`, like `LocaleCubit`.

## Rules and docs

| File | Change |
|---|---|
| **new** `.claude/rules/widgets.md` | Wakil's `core-widgets.md` format: "check this list before writing any widget", the catalogue by category with each widget's params, the kit rules above, D2's admission rule, the gallery-entry and test requirements, the tone-meaning table |
| **new** `.claude/rules/routing-and-navigation.md` | Re-ported from wakil now that oil has a shell: branches in logical order, root flows as top-level routes, `…Path` constants, `pageBuilder` + `MaterialPage` always (D3), `state.extra` for typed arguments, navigation only in `BlocListener`, `/gallery` under `kDebugMode` |
| `theming.md` | Tree adds `app_radii`, `app_spacing`, `app_tone`, `app_icons`; the D6 contrast rule; `grey400`/`red200`; the 19-style table; `AppSpacing`; `AppTone`; a component-themes section; "icons only through `AppIcons`" |
| `localization.md` | Directional icons via `AppIcons` (D5); `AppFormat.money`, `relativeDay`, `isolate`; input digit normalisation; enum localization takes `AppLocalizations`; ICU plurals with all six Arabic categories for counts; the gallery exemption |
| `architecture.md` | Local-first diagram with the remote seam marked "later"; `LocalDataSource`; `data → core/database`; codegen section; mocktail; the app-scoped Cubit exception; route and branch builders as the `BlocProvider` boundary |
| `state-management-patterns.md` | P2, P3 (replacing "no transient form input in a Cubit"), stream-subscribing Cubits cancelling in `close()`, `if (isClosed) return;` inside stream listeners, D2's wording, the listener sample using `CustomSnackBar` |
| `CLAUDE.md` | Architecture diagram, codegen scope, the two new rule files, "Current state" (kit and shell built) |
| `/new-screen` skill | Compose from the kit; register a tab root in its branch or a flow as a top-level route; `pageBuilder` |
| `/new-view-model` skill | App-scoped exception; stream sample; comments removed from its samples |

`/new-feature` is **not** changed: it is remote-first and gets rewritten with the data layer.

New l10n keys (Arabic template with `@` descriptions, then English): `retry`, `searchHint`,
`clear`, `optional`, `loading`, `genericError`, `emptyTitle`, `currencySymbol`,
`moneySemantics(amount)`, `fieldRequired`, `fieldInvalidNumber`, `settingsGallery`,
`increase`, `decrease`.

## Testing

Test paths mirror `lib/`. Each file declares a private `_wrap` like wakil's, but pumps the real
`lightTheme` (the styling lives there now) and takes a locale: widget tests run once per locale
in `for (final locale in const [Locale('ar'), Locale('en')])`. A shared
`test/support/pump_app.dart` holds the wrapper, because every kit test needs the same delegates
— a recorded deviation from wakil's per-file copies.

| Test | Asserts |
|---|---|
| `test/core/widgets/<widget>_test.dart`, one per core widget | renders in ar and en; callbacks fire; disabled and loading states; `androidTapTargetGuideline`, `iOSTapTargetGuideline`, `labeledTapTargetGuideline` on every state; `textContrastGuideline` on enabled states (WCAG exempts inactive controls) |
| `test/core/presentation/utils/enum_localization_test.dart` | every `FieldError` value localizes in ar and en |
| `test/app/theme/app_tone_test.dart` | every ratio in the tone table; tone ↔ `ColorScheme` role equality |
| `test/app/theme/app_icons_test.dart` | directional icons mirror under RTL and not under LTR; `restore` never mirrors; every icon's family is `Lucide` |
| `test/app/theme/*` (existing, extended) | new palette entries; `outline`/`outlineVariant`; the five new styles in the Cairo loop; component themes name `TS` styles; still no `textTheme` |
| `test/core/utils/money_test.dart`, `app_format_test.dart` (extended) | piaster arithmetic and comparison; `money` for 0, negatives, piasters, grouping; `isolate` |
| `test/core/utils/digits_input_formatter_test.dart` | `١٢٣` → `123`, `١٫٥` → `1.5`, `٬` dropped, two-decimal cap |
| `test/app/routes/app_router_test.dart` | 5 branches in order; tab switch keeps each branch's stack; re-tap pops to root; `/gallery` covers the bar; pushed pages are `MaterialPage`s |
| `test/app/widgets/main_nav_scaffold_test.dart` | bar labels in ar/en; selected state; destination tap calls `goBranch` |
| `test/app/gallery/gallery_view_test.dart` | no exceptions (overflow throws in tests) in ar and en at 390×844, 320×640 and 1.3× text scale, with Cairo loaded by `FontLoader` so widths are real |
| `test/app/locale_switching_test.dart` (rewritten, D12) | toggle reached through Settings; RTL ↔ LTR read from the `NavigationBar` element (there are now nested `Scaffold`s); text finders scoped with `find.descendant`; persistence |

`test/app/app_shell_test.dart` from #2 is left as it is.

## Design review — questions for the design owner

Most of these are for the Figma file and for later feature specs; issue #3 tracks them. Severity
is the review's.

**Already decided here (need Figma sign-off):** the contrast shades and borders (D6); the
normalised sizes (D7); primary-first button pairs (D8); آجل is amber everywhere; card gap 12.

**Copy and content**
- The Sales tab action says "منتج جديد"; it should say "بيع جديد" — and as the POS's most frequent
  action it may deserve a larger control than a 107×34 pill.
- One concept has three names: آجل (payment type), ديون and مديونيات (the amount owed). Pick two.
  "النهارده" is spelled "النهاردة" in Settings. Registers mix Egyptian colloquial and MSA.
- Counts need proper Arabic plurals: "2 فاتورة" should be "فاتورتين", "6 جركن" should be
  "6 جراكن".
- Drop "#" from Arabic invoice numbers: "فاتورة #1065" renders as "1065#" under RTL bidi.
- Product titles in the products list omit the "لتر 4 —" prefix that other lists show.
- Home promises a profit card in the notes but shows customers; #27 built it as a row under the
  tiles; "عرض الكل" and the backup pill have no destination. The backup pill (issue #24) still has none and is not tappable (backup
  spec D8, flagged).

**Missing screens and flows (high)**
- No way to adjust or recount stock, though the copy tells users to ("راجع العدّ").
- Products cannot be edited, repriced or deactivated.
- "إضافة صنف" opens nothing: the product picker is undesigned; the customer field has no
  matching.
- Sales and payments cannot be voided or corrected.
- Restore has no confirmation, no backup choice, and no running, failed, offline or
  signed-out states. Issue #24 settled all but the last: a copies sheet, a destructive
  confirmation that warns while changes are not backed up, and 09's running, failed and offline
  status lines. There is no signed-out state, since the app only authorizes (backup spec D2, D8).
- No empty, loading, error, validation or success state on any screen, and no English frames.

**Layout**
- The sale line overflows at 320 wide; it needs two rows on small phones.
- App bar heights drift (91 / 97 / 109); several touch targets are under 48 dp.
- The debts total (28 px) and the statement balance (30 px) differ; intended?
- Several fills are off the palette (`#FFF4F4`, `#E3E7ED`, `#4789EF`, `#FCFCFC`/`#ACAEB4`), and
  layer names are stale (`2069:13`, `2067:166`).

**Data**
- The product identity key (brand + viscosity + size) collides for Mobil Super vs Mobil 1.
- Mock data disagrees across frames (today's #1065 is missing from the customer's debt).

## Risks and unverified points

- **Type sizes** in the new styles are fitted, not read (Figma MCP rate limit). Re-verify before
  pixel-critical work.
- **Drift on device**: the `sqlite3` native-assets hook and `build_runner` codegen were resolved,
  not run. The data spec verifies both first.
- **PDF bidi**: whether the `pdf` package honours U+2068/2069 isolates is untested; keeping names
  and sizes in separate cells avoids the question. Settled in issue #14: Cairo has no glyph for
  them, so `pdfText` drops them, and the invoice lays a mixed label out as separate pieces in a
  right-to-left row (invoice spec D3, D6).
- **Lucide codepoints** come from `lucide_icons_flutter` 3.1.20's font. Updating the font means
  re-checking the table in D5 against that version's `assets/codepoints.json`, as the vendoring
  step does; a widget test cannot tell a missing glyph from a present one.
