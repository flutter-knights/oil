# Locale and Theming Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Stand up the colour/type token layer from the Figma design and the localization plumbing (ARB, delegates, a persisted `LocaleCubit`, RTL), proven by one working language toggle.

**Architecture:** Follows `~/Documents/flutter_projects/wakil/mobile` throughout — the project oil's `.claude` config was seeded from. Theme lives in `lib/app/theme/` split across `app_colors` / `color_scheme` / `light_theme` / `typography_styles`; colours are read via a `context.colorScheme` extension and type via `TS.bold22` statics, with no `textTheme` on `ThemeData`. Locale is a `HydratedCubit<Locale>` that persists itself through `fromJson`/`toJson`, registered as a GetIt singleton above the router, seeded Arabic.

**Tech Stack:** Flutter 3.44.6 / Dart 3.12.2 · flutter_bloc · hydrated_bloc · path_provider · get_it · intl 0.20.3 · flutter_localizations + `flutter gen-l10n` · vendored Cairo

**Spec:** `docs/superpowers/specs/2026-09-26-locale-and-theming-design.md` — read it first, especially "The wakil pattern" table and D7 (three deliberate deviations from `.claude/rules` that must not be "fixed" back).

**Rules that bind this work:** `.claude/rules/theming.md` and `.claude/rules/localization.md`, both ported from wakil on 2026-09-26. Read both before Task 3.

## Global Constraints

- **No comments.** Not above a class, not above a function, not inline. Explain in the commit message. (User's global `CLAUDE.md`.) Wakil's own files carry comments; oil's must not — copy wakil's *structure*, never its comments.
- **No redundant type annotations.** `children: [` not `children: <Widget>[`; `(context, state) =>` not `(BuildContext context, GoRouterState state)`. Still annotate field declarations, function return types and parameter types.
- **Theme lives in `lib/app/theme/`**, never `lib/core/theme/`.
- **`AppColors` is the only file with a hex literal.** Never `Color(0xFF...)` elsewhere.
- **Read colours as `context.colorScheme.x`**, never `Theme.of(context).colorScheme.x`.
- **Every `TS` style is its own `_cairo(...)` call.** Never `.copyWith(fontWeight:)`. `.copyWith(color:)` is expected and correct.
- **`ThemeData` sets no `textTheme` and no `fontFamily`.**
- **A Cubit never imports `material.dart`**, never touches `BuildContext`, widgets, `Color`, or navigation.
- **`if (isClosed) return;` before every `emit()`.**
- **RTL: logical order only.** `EdgeInsetsDirectional`, `PositionedDirectional`, `AlignmentDirectional`. Write children Home-first and let `Directionality` flip them. Never ternary-flip a directional icon.
- **`equatable`, `shared_preferences` and `google_fonts` are not dependencies** and must not be added.
- `flutter analyze` and `flutter test` must both be clean at the end of every task.
- Generated l10n output under `lib/l10n/gen/` **is committed**.
- Exact date pattern: `EEEE d MMMM y`. Not the `yMMMMEEEEd` skeleton — it inserts a comma the design does not have.

## Review Focus

Five input classes the spec implies but that no happy path exercises. Each line's test is assigned to the task that owns the code.

1. **A stored locale that is stale or unsupported** (`fr`) must not wedge startup in a language the app cannot render. `fromJson` returning null is the mechanism. → Task 6.
2. **A malformed hydrated payload** (`{}`, or `code` holding a non-string) must not throw during cubit construction, which would crash the app before the first frame. → Task 6.
3. **`AppFormat.date` with a language code outside `ar`/`en`.** Verified 2026-09-26: this does **not** throw — `initializeDateFormatting()` loads every locale, so `'fr'` silently renders `vendredi 25 septembre 2026` inside an app that supports only Arabic and English. Wrong-language output is the failure mode, so the guard is required. → Task 7.
4. **`AppFormat.decimal` with negative and zero values.** The design shows negative stock ("سالب 2"); a formatter only ever tested on positives is untested for the sign. → Task 7.
5. **`HydratedBloc.storage` leaking between tests.** It is global mutable state; a test that assigns it without resetting corrupts the next test in the file. → Task 6 owns the shared stub that prevents this.

---

### Task 1: Dependencies, fonts and generated localizations

**Files:**
- Modify: `pubspec.yaml`
- Create: `l10n.yaml`
- Create: `lib/l10n/arb/app_ar.arb`, `lib/l10n/arb/app_en.arb`
- Create (generated, committed): `lib/l10n/gen/`
- Test: `test/l10n/app_localizations_test.dart`

**Interfaces:**
- Consumes: nothing.
- Produces: `AppLocalizations` with `supportedLocales`, `localizationsDelegates`, `delegate`, and the non-null getter `AppLocalizations.of(BuildContext) -> AppLocalizations`. String getters: `appTitle`, `navHome`, `navSales`, `navProducts`, `navDebts`, `navSettings`, `settingsLanguage`, `languageArabic`, `languageEnglish`.

The four Cairo TTFs are already committed at `assets/fonts/` (commit `df7c2af`); this task declares them.

- [ ] **Step 1: Add the dependencies**

```bash
flutter pub add flutter_localizations --sdk=flutter
flutter pub add intl flutter_bloc hydrated_bloc path_provider
```

Use `flutter pub add intl`, never a hand-written `intl: ^0.x.y`. `flutter_localizations` pins `intl` to one exact version per Flutter release and a literal caret range is the most common way to break the first `pub get` here. Do **not** add `equatable`, `shared_preferences` or `google_fonts`.

- [ ] **Step 2: Declare the fonts and turn on generation**

In `pubspec.yaml`, replace the commented-out `fonts:` block inside the existing `flutter:` section. Weight numbers must match the files, as wakil declares ExpoArabic:

```yaml
flutter:
  uses-material-design: true
  generate: true

  fonts:
    - family: Cairo
      fonts:
        - asset: assets/fonts/Cairo-Regular.ttf
          weight: 400
        - asset: assets/fonts/Cairo-Medium.ttf
          weight: 500
        - asset: assets/fonts/Cairo-SemiBold.ttf
          weight: 600
        - asset: assets/fonts/Cairo-Bold.ttf
          weight: 700
```

- [ ] **Step 3: Create `l10n.yaml` at the repo root**

```yaml
arb-dir: lib/l10n/arb
template-arb-file: app_ar.arb
output-dir: lib/l10n/gen
output-localization-file: app_localizations.dart
output-class: AppLocalizations
nullable-getter: false
```

Do not add `synthetic-package`. Verified on 3.44.6: it reports "DEPRECATED. This flag cannot be enabled and should be removed." Every other key above is accepted.

- [ ] **Step 4: Create `lib/l10n/arb/app_ar.arb`**

Arabic is the template, so this file carries the `@` descriptions.

```json
{
  "@@locale": "ar",
  "appTitle": "محل الشيخ للزيوت",
  "@appTitle": { "description": "Application title shown in the OS task switcher" },
  "navHome": "الرئيسية",
  "@navHome": { "description": "Bottom navigation label for the home tab" },
  "navSales": "المبيعات",
  "@navSales": { "description": "Bottom navigation label for the sales tab" },
  "navProducts": "المنتجات",
  "@navProducts": { "description": "Bottom navigation label for the products tab" },
  "navDebts": "المديونيات",
  "@navDebts": { "description": "Bottom navigation label for the customer debts tab" },
  "navSettings": "الإعدادات",
  "@navSettings": { "description": "Bottom navigation label for the settings tab" },
  "settingsLanguage": "اللغة",
  "@settingsLanguage": { "description": "Label of the language row in settings" },
  "languageArabic": "العربية",
  "@languageArabic": { "description": "Name of the Arabic language, always written in Arabic" },
  "languageEnglish": "English",
  "@languageEnglish": { "description": "Name of the English language, always written in English" }
}
```

- [ ] **Step 5: Create `lib/l10n/arb/app_en.arb`**

No `@` descriptions — those live in the template only. `languageArabic` and `languageEnglish` are identical in both files on purpose: a language picker names each language in its own language.

```json
{
  "@@locale": "en",
  "appTitle": "Sheikh Oil Shop",
  "navHome": "Home",
  "navSales": "Sales",
  "navProducts": "Products",
  "navDebts": "Debts",
  "navSettings": "Settings",
  "settingsLanguage": "Language",
  "languageArabic": "العربية",
  "languageEnglish": "English"
}
```

- [ ] **Step 6: Write the failing test**

Create `test/l10n/app_localizations_test.dart`:

```dart
import 'package:flutter_test/flutter_test.dart';
import 'package:oil/l10n/gen/app_localizations.dart';

void main() {
  test('generated localizations expose exactly Arabic and English', () {
    final codes = AppLocalizations.supportedLocales
        .map((locale) => locale.languageCode)
        .toSet();

    expect(codes, {'ar', 'en'});
  });

  test('Arabic delegate loads the Arabic copy', () async {
    final l10n = await AppLocalizations.delegate.load(const Locale('ar'));

    expect(l10n.appTitle, 'محل الشيخ للزيوت');
    expect(l10n.navHome, 'الرئيسية');
  });

  test('English delegate loads the English copy', () async {
    final l10n = await AppLocalizations.delegate.load(const Locale('en'));

    expect(l10n.appTitle, 'Sheikh Oil Shop');
    expect(l10n.navHome, 'Home');
  });
}
```

- [ ] **Step 7: Run it to confirm it fails**

Run: `flutter test test/l10n/app_localizations_test.dart`
Expected: FAIL — `Target of URI doesn't exist: 'package:oil/l10n/gen/app_localizations.dart'`.

- [ ] **Step 8: Generate the localizations**

```bash
flutter gen-l10n
```

Expected: `lib/l10n/gen/app_localizations.dart`, `app_localizations_ar.dart` and `app_localizations_en.dart` appear.

- [ ] **Step 9: Run the test to confirm it passes**

Run: `flutter test test/l10n/app_localizations_test.dart`
Expected: PASS, 3 tests.

- [ ] **Step 10: Confirm the generated output is not gitignored**

Run: `git status --short lib/l10n/`
Expected: the three generated files show as untracked. If they do not appear, `git check-ignore -v lib/l10n/gen/app_localizations.dart` will name the ignore rule — add a `!lib/l10n/gen/` negation to `.gitignore` rather than leaving them out. The spec requires them committed so `flutter analyze` is clean on a fresh clone.

- [ ] **Step 11: Verify analyze is clean**

Run: `flutter analyze`
Expected: "No issues found!"

- [ ] **Step 12: Commit**

```bash
git add pubspec.yaml pubspec.lock l10n.yaml lib/l10n/ test/l10n/
git commit -m "Add localization dependencies, Cairo font declaration and generated ar/en localizations"
```

---

### Task 2: AppLocales

**Files:**
- Create: `lib/core/constants/app_locales.dart`
- Test: `test/core/constants/app_locales_test.dart`

**Interfaces:**
- Consumes: `AppLocalizations.supportedLocales` (Task 1), in the test only.
- Produces: `AppLocales.arabic`, `AppLocales.english`, `AppLocales.all` (`List<Locale>`, Arabic first), `AppLocales.fallback`, `AppLocales.isSupported(String languageCode) -> bool`.

Wakil keeps its supported list as a `static const supported` on `LocaleCubit`. Oil lifts it into `core/constants/` beside `locale_info.dart`, because `AppFormat` needs it too and `core/utils` must not import a cubit.

- [ ] **Step 1: Write the failing test**

Create `test/core/constants/app_locales_test.dart`. The drift check compares **sets**, because generated ordering is not ours to control; Arabic-first is a separate assertion because the two failures mean different things.

```dart
import 'package:flutter_test/flutter_test.dart';
import 'package:oil/core/constants/app_locales.dart';
import 'package:oil/l10n/gen/app_localizations.dart';

void main() {
  test('does not drift from the generated localizations', () {
    expect(
      AppLocales.all.toSet(),
      AppLocalizations.supportedLocales.toSet(),
    );
  });

  test('Arabic is first and is the fallback', () {
    expect(AppLocales.all.first, AppLocales.arabic);
    expect(AppLocales.fallback, AppLocales.arabic);
  });

  test('isSupported matches on language code alone', () {
    expect(AppLocales.isSupported('ar'), isTrue);
    expect(AppLocales.isSupported('en'), isTrue);
    expect(AppLocales.isSupported('fr'), isFalse);
    expect(AppLocales.isSupported(''), isFalse);
  });
}
```

- [ ] **Step 2: Run it to confirm it fails**

Run: `flutter test test/core/constants/app_locales_test.dart`
Expected: FAIL — `Target of URI doesn't exist: 'package:oil/core/constants/app_locales.dart'`.

- [ ] **Step 3: Write the implementation**

Create `lib/core/constants/app_locales.dart`. It imports `dart:ui` only, so `LocaleCubit` can use it without pulling in `material.dart`.

```dart
import 'dart:ui';

abstract final class AppLocales {
  static const arabic = Locale('ar');
  static const english = Locale('en');

  static const all = [arabic, english];
  static const fallback = arabic;

  static bool isSupported(String languageCode) =>
      all.any((locale) => locale.languageCode == languageCode);
}
```

- [ ] **Step 4: Run the test to confirm it passes**

Run: `flutter test test/core/constants/app_locales_test.dart`
Expected: PASS, 3 tests.

- [ ] **Step 5: Commit**

```bash
git add lib/core/constants/app_locales.dart test/core/constants/app_locales_test.dart
git commit -m "Add AppLocales as the single canonical supported-locale list"
```

---

### Task 3: Palette, radii and colour scheme

**Files:**
- Create: `lib/app/theme/app_colors.dart`, `lib/app/theme/app_radii.dart`, `lib/app/theme/color_scheme.dart`
- Test: `test/app/theme/app_colors_test.dart`

**Interfaces:**
- Consumes: nothing.
- Produces: `AppColors.blue600` … `AppColors.amber200` (15 `Color` statics); `AppRadii.segment`, `field`, `button`, `card`, `pill` (all `double`); top-level `const lightColorScheme` (`ColorScheme`); extension `ColorSchemeExtension on BuildContext` with `colorScheme -> ColorScheme`.

Read `.claude/rules/theming.md` before starting. This mirrors `wakil/mobile/lib/app/theme/app_colors.dart` and `color_scheme.dart`, with oil's numeric scale instead of wakil's evocative names.

- [ ] **Step 1: Write the failing test**

Create `test/app/theme/app_colors_test.dart`. These assertions pin the design's hex values; their failure mode is "someone changed a token without checking Figma", which should fail loudly.

```dart
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:oil/app/theme/app_colors.dart';
import 'package:oil/app/theme/app_radii.dart';
import 'package:oil/app/theme/color_scheme.dart';

void main() {
  test('palette matches the Figma design', () {
    expect(AppColors.blue600, const Color(0xFF1F6FEB));
    expect(AppColors.blue100, const Color(0xFFE8F0FE));
    expect(AppColors.blue050, const Color(0xFFD6E4FF));
    expect(AppColors.grey950, const Color(0xFF111827));
    expect(AppColors.grey500, const Color(0xFF6B7280));
    expect(AppColors.grey200, const Color(0xFFE5E7EB));
    expect(AppColors.grey050, const Color(0xFFF5F7FA));
    expect(AppColors.white, const Color(0xFFFFFFFF));
    expect(AppColors.red600, const Color(0xFFDC2626));
    expect(AppColors.red050, const Color(0xFFFDECEC));
    expect(AppColors.green700, const Color(0xFF15803D));
    expect(AppColors.green050, const Color(0xFFE8F5EC));
    expect(AppColors.amber700, const Color(0xFFB45309));
    expect(AppColors.amber050, const Color(0xFFFFF7E6));
    expect(AppColors.amber200, const Color(0xFFF3D9A4));
  });

  test('colour scheme maps the palette onto Material roles', () {
    expect(lightColorScheme.brightness, Brightness.light);
    expect(lightColorScheme.primary, AppColors.blue600);
    expect(lightColorScheme.onPrimary, AppColors.white);
    expect(lightColorScheme.primaryContainer, AppColors.blue100);
    expect(lightColorScheme.onPrimaryContainer, AppColors.blue600);
    expect(lightColorScheme.error, AppColors.red600);
    expect(lightColorScheme.errorContainer, AppColors.red050);
    expect(lightColorScheme.tertiary, AppColors.green700);
    expect(lightColorScheme.surface, AppColors.grey050);
    expect(lightColorScheme.onSurface, AppColors.grey950);
    expect(lightColorScheme.onSurfaceVariant, AppColors.grey500);
    expect(lightColorScheme.outline, AppColors.grey200);
  });

  test('page background is distinct from card surface', () {
    expect(lightColorScheme.surface, AppColors.grey050);
    expect(lightColorScheme.surfaceContainerLowest, AppColors.white);
    expect(lightColorScheme.surface, isNot(lightColorScheme.surfaceContainerLowest));
  });

  testWidgets('context.colorScheme reads the ambient scheme', (tester) async {
    late ColorScheme captured;

    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData(colorScheme: lightColorScheme),
        home: Builder(
          builder: (context) {
            captured = context.colorScheme;
            return const SizedBox.shrink();
          },
        ),
      ),
    );

    expect(captured.primary, AppColors.blue600);
  });

  test('radii match the design', () {
    expect(AppRadii.segment, 8.0);
    expect(AppRadii.field, 10.0);
    expect(AppRadii.button, 12.0);
    expect(AppRadii.card, 14.0);
    expect(AppRadii.pill, 999.0);
  });
}
```

- [ ] **Step 2: Run it to confirm it fails**

Run: `flutter test test/app/theme/app_colors_test.dart`
Expected: FAIL — `Target of URI doesn't exist: 'package:oil/app/theme/app_colors.dart'`.

- [ ] **Step 3: Write `lib/app/theme/app_radii.dart`**

```dart
abstract final class AppRadii {
  static const segment = 8.0;
  static const field = 10.0;
  static const button = 12.0;
  static const card = 14.0;
  static const pill = 999.0;
}
```

- [ ] **Step 4: Write `lib/app/theme/app_colors.dart`**

This is the only file in the repo permitted to contain a hex literal. Wakil groups these with `// === MAIN COLORS ===` banners; oil must not — the no-comments rule applies.

```dart
import 'package:flutter/material.dart';

abstract final class AppColors {
  static const Color blue600 = Color(0xFF1F6FEB);
  static const Color blue100 = Color(0xFFE8F0FE);
  static const Color blue050 = Color(0xFFD6E4FF);

  static const Color grey950 = Color(0xFF111827);
  static const Color grey500 = Color(0xFF6B7280);
  static const Color grey200 = Color(0xFFE5E7EB);
  static const Color grey050 = Color(0xFFF5F7FA);
  static const Color white = Color(0xFFFFFFFF);

  static const Color red600 = Color(0xFFDC2626);
  static const Color red050 = Color(0xFFFDECEC);
  static const Color green700 = Color(0xFF15803D);
  static const Color green050 = Color(0xFFE8F5EC);
  static const Color amber700 = Color(0xFFB45309);
  static const Color amber050 = Color(0xFFFFF7E6);
  static const Color amber200 = Color(0xFFF3D9A4);
}
```

- [ ] **Step 5: Write `lib/app/theme/color_scheme.dart`**

Mirrors wakil's file: a `const ColorScheme` plus the accessor extension every widget uses.

```dart
import 'package:flutter/material.dart';

import 'app_colors.dart';

const lightColorScheme = ColorScheme(
  brightness: Brightness.light,
  primary: AppColors.blue600,
  onPrimary: AppColors.white,
  primaryContainer: AppColors.blue100,
  onPrimaryContainer: AppColors.blue600,
  secondary: AppColors.blue600,
  onSecondary: AppColors.white,
  secondaryContainer: AppColors.blue100,
  onSecondaryContainer: AppColors.blue600,
  tertiary: AppColors.green700,
  onTertiary: AppColors.white,
  error: AppColors.red600,
  onError: AppColors.white,
  errorContainer: AppColors.red050,
  onErrorContainer: AppColors.red600,
  surface: AppColors.grey050,
  onSurface: AppColors.grey950,
  surfaceContainerLowest: AppColors.white,
  surfaceContainerLow: AppColors.white,
  surfaceContainer: AppColors.white,
  surfaceContainerHigh: AppColors.white,
  surfaceContainerHighest: AppColors.white,
  onSurfaceVariant: AppColors.grey500,
  outline: AppColors.grey200,
  outlineVariant: AppColors.grey200,
);

extension ColorSchemeExtension on BuildContext {
  ColorScheme get colorScheme => Theme.of(this).colorScheme;
}
```

The design has no distinct secondary colour. Mapping `secondary` to the same blue is intentional so a stray `colorScheme.secondary` cannot introduce an off-palette hue.

- [ ] **Step 6: Run the test to confirm it passes**

Run: `flutter test test/app/theme/app_colors_test.dart`
Expected: PASS, 5 tests.

- [ ] **Step 7: Commit**

```bash
git add lib/app/theme/ test/app/theme/
git commit -m "Add palette, radii and colour scheme from the Figma design"
```

---

### Task 4: TypographyStyles

**Files:**
- Create: `lib/app/theme/typography_styles.dart`
- Test: `test/app/theme/typography_styles_test.dart`

**Interfaces:**
- Consumes: nothing.
- Produces: `typedef TS = TypographyStyles;` and fourteen `TextStyle` statics: `bold22`, `bold20`, `bold19`, `bold18`, `bold15`, `bold13`, `semi14`, `semi12`, `semi11`, `medium14`, `medium12`, `medium11`, `regular12`, `regular11`.

Mirrors `wakil/mobile/lib/app/theme/typography_styles.dart`, with a `height` argument added because the Figma design specifies leading per style.

- [ ] **Step 1: Write the failing test**

Create `test/app/theme/typography_styles_test.dart`:

```dart
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:oil/app/theme/typography_styles.dart';

void main() {
  test('bold styles match the design', () {
    expect(TS.bold22.fontSize, 22);
    expect(TS.bold22.fontWeight, FontWeight.w700);
    expect(TS.bold22.height, 1.36);
    expect(TS.bold20.fontSize, 20);
    expect(TS.bold19.fontSize, 19);
    expect(TS.bold18.fontSize, 18);
    expect(TS.bold15.fontSize, 15);
    expect(TS.bold13.fontSize, 13);
  });

  test('semibold, medium and regular styles match the design', () {
    expect(TS.semi14.fontSize, 14);
    expect(TS.semi14.fontWeight, FontWeight.w600);
    expect(TS.semi12.fontWeight, FontWeight.w600);
    expect(TS.semi11.fontWeight, FontWeight.w600);
    expect(TS.medium14.fontWeight, FontWeight.w500);
    expect(TS.medium12.fontWeight, FontWeight.w500);
    expect(TS.medium11.fontWeight, FontWeight.w500);
    expect(TS.regular12.fontWeight, FontWeight.w400);
    expect(TS.regular11.fontSize, 11);
    expect(TS.regular11.fontWeight, FontWeight.w400);
  });

  test('every style is Cairo', () {
    for (final style in [
      TS.bold22, TS.bold20, TS.bold19, TS.bold18, TS.bold15, TS.bold13,
      TS.semi14, TS.semi12, TS.semi11,
      TS.medium14, TS.medium12, TS.medium11,
      TS.regular12, TS.regular11,
    ]) {
      expect(style.fontFamily, 'Cairo');
    }
  });

  test('no style carries a colour', () {
    for (final style in [TS.bold22, TS.semi14, TS.medium12, TS.regular11]) {
      expect(style.color, isNull);
    }
  });
}
```

- [ ] **Step 2: Run it to confirm it fails**

Run: `flutter test test/app/theme/typography_styles_test.dart`
Expected: FAIL — `Target of URI doesn't exist: 'package:oil/app/theme/typography_styles.dart'`.

- [ ] **Step 3: Write the implementation**

Create `lib/app/theme/typography_styles.dart`:

```dart
import 'package:flutter/material.dart';

typedef TS = TypographyStyles;

@immutable
abstract final class TypographyStyles {
  static final TextStyle bold22 = _cairo(22, FontWeight.w700, 1.36);
  static final TextStyle bold20 = _cairo(20, FontWeight.w700, 1.50);
  static final TextStyle bold19 = _cairo(19, FontWeight.w700, 1.47);
  static final TextStyle bold18 = _cairo(18, FontWeight.w700, 1.56);
  static final TextStyle bold15 = _cairo(15, FontWeight.w700, 1.47);
  static final TextStyle bold13 = _cairo(13, FontWeight.w700, 1.54);

  static final TextStyle semi14 = _cairo(14, FontWeight.w600, 1.50);
  static final TextStyle semi12 = _cairo(12, FontWeight.w600, 1.50);
  static final TextStyle semi11 = _cairo(11, FontWeight.w600, 1.45);

  static final TextStyle medium14 = _cairo(14, FontWeight.w500, 1.50);
  static final TextStyle medium12 = _cairo(12, FontWeight.w500, 1.50);
  static final TextStyle medium11 = _cairo(11, FontWeight.w500, 1.45);

  static final TextStyle regular12 = _cairo(12, FontWeight.w400, 1.50);
  static final TextStyle regular11 = _cairo(11, FontWeight.w400, 1.45);

  static TextStyle _cairo(double size, FontWeight weight, double height) =>
      TextStyle(
        fontFamily: 'Cairo',
        fontSize: size,
        fontWeight: weight,
        height: height,
      );
}
```

- [ ] **Step 4: Run the test to confirm it passes**

Run: `flutter test test/app/theme/typography_styles_test.dart`
Expected: PASS, 4 tests.

- [ ] **Step 5: Commit**

```bash
git add lib/app/theme/typography_styles.dart test/app/theme/typography_styles_test.dart
git commit -m "Add Cairo typography styles, one explicit call per style"
```

---

### Task 5: lightTheme

**Files:**
- Create: `lib/app/theme/light_theme.dart`
- Test: `test/app/theme/light_theme_test.dart`

**Interfaces:**
- Consumes: `lightColorScheme` (Task 3), `AppRadii.card` (Task 3), `AppColors` (Task 3).
- Produces: top-level `final ThemeData lightTheme`.

Wakil exposes a top-level `final ThemeData lightTheme`, not a static getter on an `AppTheme` class. Oil matches. Only four component themes are configured; buttons, inputs, chips and navigation are deliberately **not** themed, because nothing in this scope renders them.

- [ ] **Step 1: Write the failing test**

Create `test/app/theme/light_theme_test.dart`:

```dart
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:oil/app/theme/app_colors.dart';
import 'package:oil/app/theme/light_theme.dart';

void main() {
  test('carries the design colour scheme', () {
    expect(lightTheme.colorScheme.primary, AppColors.blue600);
    expect(lightTheme.colorScheme.brightness, Brightness.light);
    expect(lightTheme.useMaterial3, isTrue);
  });

  test('page background is the grey surface, cards are white', () {
    expect(lightTheme.scaffoldBackgroundColor, AppColors.grey050);
    expect(lightTheme.cardTheme.color, AppColors.white);
    expect(lightTheme.scaffoldBackgroundColor, isNot(lightTheme.cardTheme.color));
  });

  test('dividers and app bar use the design tokens', () {
    expect(lightTheme.dividerTheme.color, AppColors.grey200);
    expect(lightTheme.appBarTheme.backgroundColor, AppColors.white);
    expect(lightTheme.appBarTheme.elevation, 0);
  });

  test('sets no textTheme font family, matching wakil', () {
    expect(lightTheme.textTheme.bodyLarge?.fontFamily, isNull);
  });
}
```

The last test pins the spec's "no `textTheme`" decision. If `ThemeData` ever grows a `textTheme:` argument, this fails and the reviewer is forced to justify it.

- [ ] **Step 2: Run it to confirm it fails**

Run: `flutter test test/app/theme/light_theme_test.dart`
Expected: FAIL — `Target of URI doesn't exist: 'package:oil/app/theme/light_theme.dart'`.

- [ ] **Step 3: Write the implementation**

Create `lib/app/theme/light_theme.dart`:

```dart
import 'package:flutter/material.dart';

import 'app_colors.dart';
import 'app_radii.dart';
import 'color_scheme.dart';

final ThemeData lightTheme = ThemeData(
  useMaterial3: true,
  colorScheme: lightColorScheme,
  scaffoldBackgroundColor: lightColorScheme.surface,
  appBarTheme: const AppBarTheme(
    backgroundColor: AppColors.white,
    foregroundColor: AppColors.grey950,
    surfaceTintColor: Colors.transparent,
    elevation: 0,
    scrolledUnderElevation: 0,
    centerTitle: false,
  ),
  cardTheme: CardThemeData(
    color: AppColors.white,
    elevation: 0,
    margin: EdgeInsets.zero,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(AppRadii.card),
      side: const BorderSide(color: AppColors.grey200),
    ),
  ),
  dividerTheme: const DividerThemeData(
    color: AppColors.grey200,
    thickness: 1,
    space: 1,
  ),
);
```

- [ ] **Step 4: Run the test to confirm it passes**

Run: `flutter test test/app/theme/light_theme_test.dart`
Expected: PASS, 4 tests.

If `flutter analyze` reports a type mismatch on `cardTheme` or `appBarTheme`, Flutter 3.44 migrated several component themes from `XTheme` to `XThemeData`. Use whichever name the analyzer asks for — `CardThemeData` is already the migrated spelling.

- [ ] **Step 5: Verify analyze is clean**

Run: `flutter analyze`
Expected: "No issues found!"

- [ ] **Step 6: Commit**

```bash
git add lib/app/theme/light_theme.dart test/app/theme/light_theme_test.dart
git commit -m "Assemble lightTheme from the colour, radius and type tokens"
```

---

### Task 6: LocaleCubit and hydrated storage

**Files:**
- Create: `lib/core/presentation/manager/locale/locale_cubit.dart`
- Create: `lib/app/config/hydrated_cubit_config.dart`
- Create: `test/support/hydrated_storage_stub.dart`
- Test: `test/core/presentation/manager/locale/locale_cubit_test.dart`

**Interfaces:**
- Consumes: `AppLocales.all`, `AppLocales.fallback`, `AppLocales.isSupported` (Task 2).
- Produces: `LocaleCubit()` extending `HydratedCubit<Locale>` with `setLocale(Locale) -> void`, `fromJson`, `toJson`; `initHydratedCubit() -> Future<void>`; `InMemoryStorage` implementing `Storage` for tests, with `installHydratedStorageStub()` / `clearHydratedStorageStub()`.

Mirrors `wakil/mobile/lib/core/presentation/manager/locale/locale_cubit.dart` and `lib/app/config/hydrated_cubit_config.dart`. Wakil's `_isExplicit` flag is dropped — it drives a backend language-sync service oil does not have. The method is `setLocale`, wakil's name.

This task owns **Review Focus 1, 2 and 5**.

- [ ] **Step 1: Write the test support stub**

Create `test/support/hydrated_storage_stub.dart`. This exists because `HydratedBloc.storage` is global mutable state — Review Focus 5.

```dart
import 'package:hydrated_bloc/hydrated_bloc.dart';

class InMemoryStorage implements Storage {
  final Map<String, dynamic> _store = {};

  @override
  dynamic read(String key) => _store[key];

  @override
  Future<void> write(String key, dynamic value) async {
    _store[key] = value;
  }

  @override
  Future<void> delete(String key) async {
    _store.remove(key);
  }

  @override
  Future<void> clear() async {
    _store.clear();
  }

  @override
  Future<void> close() async {}
}

InMemoryStorage installHydratedStorageStub([Map<String, dynamic>? seed]) {
  final storage = InMemoryStorage();
  if (seed != null) {
    seed.forEach(storage.write);
  }
  HydratedBloc.storage = storage;
  return storage;
}
```

- [ ] **Step 2: Write the failing test**

Create `test/core/presentation/manager/locale/locale_cubit_test.dart`. The storage key `LocaleCubit` is what `HydratedCubit` derives from the runtime type.

```dart
import 'package:flutter_test/flutter_test.dart';
import 'package:oil/core/constants/app_locales.dart';
import 'package:oil/core/presentation/manager/locale/locale_cubit.dart';

import '../../../../support/hydrated_storage_stub.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('initial state', () {
    test('seeds Arabic when nothing is stored', () {
      installHydratedStorageStub();

      expect(LocaleCubit().state, AppLocales.arabic);
    });

    test('restores a stored English locale', () {
      installHydratedStorageStub({
        'LocaleCubit': {'code': 'en'},
      });

      expect(LocaleCubit().state, AppLocales.english);
    });

    test('a stored unsupported locale falls back to Arabic', () {
      installHydratedStorageStub({
        'LocaleCubit': {'code': 'fr'},
      });

      expect(LocaleCubit().state, AppLocales.fallback);
    });

    test('a malformed payload falls back to Arabic without throwing', () {
      installHydratedStorageStub({
        'LocaleCubit': {'code': 42},
      });

      expect(LocaleCubit().state, AppLocales.fallback);
    });

    test('an empty payload falls back to Arabic', () {
      installHydratedStorageStub({'LocaleCubit': <String, dynamic>{}});

      expect(LocaleCubit().state, AppLocales.fallback);
    });
  });

  group('setLocale', () {
    test('emits and persists a supported locale', () async {
      final storage = installHydratedStorageStub();
      final cubit = LocaleCubit();

      final emitted = <Locale>[];
      cubit.stream.listen(emitted.add);

      cubit.setLocale(AppLocales.english);
      await Future.delayed(Duration.zero);

      expect(cubit.state, AppLocales.english);
      expect(emitted, [AppLocales.english]);
      expect(storage.read('LocaleCubit'), {'code': 'en'});
    });

    test('ignores an unsupported locale', () async {
      installHydratedStorageStub();
      final cubit = LocaleCubit();

      cubit.setLocale(const Locale('fr'));
      await Future.delayed(Duration.zero);

      expect(cubit.state, AppLocales.arabic);
    });

    test('emits nothing when the locale is unchanged', () async {
      installHydratedStorageStub();
      final cubit = LocaleCubit();

      final emitted = <Locale>[];
      cubit.stream.listen(emitted.add);

      cubit.setLocale(AppLocales.arabic);
      await Future.delayed(Duration.zero);

      expect(emitted, isEmpty);
    });
  });
}
```

- [ ] **Step 3: Run it to confirm it fails**

Run: `flutter test test/core/presentation/manager/locale/locale_cubit_test.dart`
Expected: FAIL — `Target of URI doesn't exist: 'package:oil/core/presentation/manager/locale/locale_cubit.dart'`.

- [ ] **Step 4: Write the cubit**

Create `lib/core/presentation/manager/locale/locale_cubit.dart`. Imports `dart:ui` for `Locale`, never `material.dart`.

```dart
import 'dart:ui';

import 'package:hydrated_bloc/hydrated_bloc.dart';

import '../../../constants/app_locales.dart';

class LocaleCubit extends HydratedCubit<Locale> {
  LocaleCubit() : super(AppLocales.fallback);

  void setLocale(Locale locale) {
    if (isClosed) return;
    if (!AppLocales.isSupported(locale.languageCode)) return;
    if (locale == state) return;
    emit(locale);
  }

  @override
  Locale? fromJson(Map<String, dynamic> json) {
    final code = json['code'];
    if (code is! String || !AppLocales.isSupported(code)) return null;
    return Locale(code);
  }

  @override
  Map<String, dynamic>? toJson(Locale state) => {'code': state.languageCode};
}
```

`code is! String` rather than `as String?` is what makes Review Focus 2 pass: a cast would throw on `42` and crash before the first frame.

- [ ] **Step 5: Write the hydration bootstrap**

Create `lib/app/config/hydrated_cubit_config.dart`, copied from wakil:

```dart
import 'package:hydrated_bloc/hydrated_bloc.dart';
import 'package:path_provider/path_provider.dart';

Future<void> initHydratedCubit() async {
  final directory = await getApplicationDocumentsDirectory();

  HydratedBloc.storage = await HydratedStorage.build(
    storageDirectory: HydratedStorageDirectory(directory.path),
  );
}
```

- [ ] **Step 6: Run the test to confirm it passes**

Run: `flutter test test/core/presentation/manager/locale/locale_cubit_test.dart`
Expected: PASS, 8 tests.

If the storage key assertion fails, print `storage.read` keys to find the real one — `HydratedCubit` derives it from the runtime type and a future `hydrated_bloc` may prefix it. Fix the test's key, not the implementation.

- [ ] **Step 7: Commit**

```bash
git add lib/core/presentation/manager/ lib/app/config/ test/support/ test/core/presentation/
git commit -m "Add LocaleCubit persisting itself through HydratedCubit"
```

---

### Task 7: AppFormat

**Files:**
- Create: `lib/core/utils/app_format.dart`
- Test: `test/core/utils/app_format_test.dart`

**Interfaces:**
- Consumes: `AppLocales.isSupported`, `AppLocales.fallback` (Task 2).
- Produces: `AppFormat.decimal(num value) -> String`, `AppFormat.date(DateTime value, String languageCode) -> String`.

`decimal` takes no locale by design: under D5 digits and grouping are always Latin, so there is nothing for a locale to vary. `date` takes one because month and day names are translated even though the digits are not.

This task owns **Review Focus 3 and 4**. All expected strings below were verified against `intl` 0.20.3 on 2026-09-26.

- [ ] **Step 1: Write the failing test**

Create `test/core/utils/app_format_test.dart`:

```dart
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:oil/core/utils/app_format.dart';

void main() {
  setUpAll(() async {
    await initializeDateFormatting();
  });

  group('decimal', () {
    test('groups thousands with a Latin comma', () {
      expect(AppFormat.decimal(12400), '12,400');
      expect(AppFormat.decimal(1234567), '1,234,567');
    });

    test('handles zero and negatives', () {
      expect(AppFormat.decimal(0), '0');
      expect(AppFormat.decimal(-2), '-2');
    });

    test('keeps a decimal fraction', () {
      expect(AppFormat.decimal(1234.5), '1,234.5');
    });

    test('never emits Arabic-Indic digits', () {
      expect(
        RegExp(r'[٠-٩]').hasMatch(AppFormat.decimal(12400)),
        isFalse,
      );
    });
  });

  group('date', () {
    final friday = DateTime(2026, 9, 25);

    test('Arabic uses Arabic names with Latin digits and no comma', () {
      expect(AppFormat.date(friday, 'ar'), 'الجمعة 25 سبتمبر 2026');
    });

    test('English reads naturally', () {
      expect(AppFormat.date(friday, 'en'), 'Friday 25 September 2026');
    });

    test('an unsupported language code falls back to Arabic', () {
      expect(AppFormat.date(friday, 'fr'), AppFormat.date(friday, 'ar'));
    });

    test('never emits Arabic-Indic digits', () {
      expect(
        RegExp(r'[٠-٩]').hasMatch(AppFormat.date(friday, 'ar')),
        isFalse,
      );
    });
  });
}
```

The fallback test matters because `initializeDateFormatting()` loads every locale, so `'fr'` does not throw — it silently renders `vendredi 25 septembre 2026` inside an app that supports only Arabic and English.

- [ ] **Step 2: Run it to confirm it fails**

Run: `flutter test test/core/utils/app_format_test.dart`
Expected: FAIL — `Target of URI doesn't exist: 'package:oil/core/utils/app_format.dart'`.

- [ ] **Step 3: Write the implementation**

Create `lib/core/utils/app_format.dart`:

```dart
import 'package:intl/intl.dart';

import '../constants/app_locales.dart';

abstract final class AppFormat {
  static const _datePattern = 'EEEE d MMMM y';

  static String decimal(num value) =>
      NumberFormat.decimalPattern('en').format(value);

  static String date(DateTime value, String languageCode) =>
      DateFormat(_datePattern, _resolve(languageCode)).format(value);

  static String _resolve(String languageCode) =>
      AppLocales.isSupported(languageCode)
          ? languageCode
          : AppLocales.fallback.languageCode;
}
```

`decimalPattern('en')` is pinned rather than left to the ambient locale so the output cannot drift if `Intl.defaultLocale` is ever set.

- [ ] **Step 4: Run the test to confirm it passes**

Run: `flutter test test/core/utils/app_format_test.dart`
Expected: PASS, 8 tests.

- [ ] **Step 5: Commit**

```bash
git add lib/core/utils/app_format.dart test/core/utils/app_format_test.dart
git commit -m "Add AppFormat pinning Latin digits inside Arabic text"
```

---

### Task 8: context.l10n

**Files:**
- Modify: `lib/core/constants/locale_info.dart`
- Test: `test/core/constants/locale_info_test.dart`

**Interfaces:**
- Consumes: `AppLocalizations` (Task 1), `AppLocales.all` (Task 2).
- Produces: extension `LocaleExtension on BuildContext` with `locale -> String`, `isArabic -> bool`, `l10n -> AppLocalizations`.

The file **does not move.** Wakil keeps it at `core/constants/locale_info.dart` and oil already has it there; it keeps its two existing getters and gains one.

- [ ] **Step 1: Write the failing test**

Create `test/core/constants/locale_info_test.dart`:

```dart
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:oil/core/constants/app_locales.dart';
import 'package:oil/core/constants/locale_info.dart';
import 'package:oil/l10n/gen/app_localizations.dart';

Future<BuildContext> pumpWithLocale(WidgetTester tester, Locale locale) async {
  late BuildContext captured;

  await tester.pumpWidget(
    MaterialApp(
      locale: locale,
      supportedLocales: AppLocales.all,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      home: Builder(
        builder: (context) {
          captured = context;
          return const SizedBox.shrink();
        },
      ),
    ),
  );

  return captured;
}

void main() {
  testWidgets('reads Arabic from the ambient locale', (tester) async {
    final context = await pumpWithLocale(tester, AppLocales.arabic);

    expect(context.locale, 'ar');
    expect(context.isArabic, isTrue);
    expect(context.l10n.appTitle, 'محل الشيخ للزيوت');
  });

  testWidgets('reads English from the ambient locale', (tester) async {
    final context = await pumpWithLocale(tester, AppLocales.english);

    expect(context.locale, 'en');
    expect(context.isArabic, isFalse);
    expect(context.l10n.appTitle, 'Sheikh Oil Shop');
  });
}
```

- [ ] **Step 2: Run it to confirm it fails**

Run: `flutter test test/core/constants/locale_info_test.dart`
Expected: FAIL — `The getter 'l10n' isn't defined for the type 'BuildContext'`.

- [ ] **Step 3: Add the `l10n` getter**

Replace the contents of `lib/core/constants/locale_info.dart`:

```dart
import 'package:flutter/widgets.dart';

import '../../l10n/gen/app_localizations.dart';

extension LocaleExtension on BuildContext {
  String get locale => Localizations.localeOf(this).languageCode;
  bool get isArabic => Localizations.localeOf(this).languageCode == 'ar';
  AppLocalizations get l10n => AppLocalizations.of(this);
}
```

`AppLocalizations.of` is non-null because `l10n.yaml` sets `nullable-getter: false`, so call sites never write `!`. Per `.claude/rules/localization.md`, do not add a global string accessor alongside this — that is the `S.current` hazard wakil had to document its way around.

- [ ] **Step 4: Run the test to confirm it passes**

Run: `flutter test test/core/constants/locale_info_test.dart`
Expected: PASS, 2 tests.

- [ ] **Step 5: Commit**

```bash
git add lib/core/constants/locale_info.dart test/core/constants/locale_info_test.dart
git commit -m "Add context.l10n to the locale extension"
```

---

### Task 9: Wire DI, bootstrap and the app shell

**Files:**
- Modify: `lib/core/di/dependency_injection.dart`, `lib/main.dart`, `lib/app/app.dart`, `test/widget_test.dart`
- Test: `test/app/app_shell_test.dart`

**Interfaces:**
- Consumes: `LocaleCubit`, `initHydratedCubit` (Task 6), `AppLocales.all` (Task 2), `lightTheme` (Task 5), `context.l10n` (Task 8), `AppLocalizations.localizationsDelegates` (Task 1).
- Produces: `initializeDependencies()` registering `sl<LocaleCubit>()` as a lazy singleton; `OilApp` rendering a localized, themed `MaterialApp.router`.

`LocaleCubit` is `registerLazySingleton`, not `registerFactory` — wakil's exact registration, and a factory would hand each provider its own instance so switching would not propagate.

- [ ] **Step 1: Write the failing test**

Create `test/app/app_shell_test.dart`:

```dart
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:oil/app/app.dart';
import 'package:oil/app/theme/app_colors.dart';
import 'package:oil/core/constants/app_locales.dart';
import 'package:oil/core/di/dependency_injection.dart';
import 'package:oil/core/presentation/manager/locale/locale_cubit.dart';

import '../support/hydrated_storage_stub.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    installHydratedStorageStub();
    await sl.reset();
    await initializeDependencies();
  });

  test('the locale cubit is registered as a shared singleton', () {
    expect(sl<LocaleCubit>(), same(sl<LocaleCubit>()));
  });

  testWidgets('the app carries the design theme', (tester) async {
    await tester.pumpWidget(const OilApp());
    await tester.pumpAndSettle();

    final app = tester.widget<MaterialApp>(find.byType(MaterialApp));

    expect(app.theme!.colorScheme.primary, AppColors.blue600);
    expect(app.theme!.scaffoldBackgroundColor, AppColors.grey050);
  });

  testWidgets('the app is localized and starts in Arabic', (tester) async {
    await tester.pumpWidget(const OilApp());
    await tester.pumpAndSettle();

    final app = tester.widget<MaterialApp>(find.byType(MaterialApp));

    expect(app.locale, AppLocales.arabic);
    expect(app.supportedLocales, AppLocales.all);
  });
}
```

`same(...)` pins the `registerLazySingleton` decision — a `registerFactory` returns two different instances and this fails.

- [ ] **Step 2: Run it to confirm it fails**

Run: `flutter test test/app/app_shell_test.dart`
Expected: FAIL — `Object/factory with type LocaleCubit is not registered inside GetIt`, because `initializeDependencies()` is still an empty function body.

- [ ] **Step 3: Register the dependency**

Replace `lib/core/di/dependency_injection.dart`:

```dart
import 'package:get_it/get_it.dart';
import 'package:intl/date_symbol_data_local.dart';

import '../presentation/manager/locale/locale_cubit.dart';

final sl = GetIt.instance;

Future<void> initializeDependencies() async {
  await initializeDateFormatting();

  sl.registerLazySingleton<LocaleCubit>(() => LocaleCubit());
}
```

`initializeDateFormatting()` must run before any `DateFormat` for `ar`, which is why it lives here rather than in `AppFormat`.

- [ ] **Step 4: Bootstrap hydration in `main.dart`**

Replace `lib/main.dart`. Order matters: `HydratedBloc.storage` must be set before any `HydratedCubit` is constructed, and `initializeDependencies` registers one.

```dart
import 'package:flutter/material.dart';

import 'app/app.dart';
import 'app/config/hydrated_cubit_config.dart';
import 'core/di/dependency_injection.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initHydratedCubit();
  await initializeDependencies();
  runApp(const OilApp());
}
```

- [ ] **Step 5: Wire the app shell**

Replace `lib/app/app.dart`. The split into `_OilAppView` is required, not cosmetic: `context.watch` only subscribes to a provider found **above** the watching widget, so it cannot run in the same `build` that creates the `BlocProvider`. Wakil has the same split as `MyApp` / `AppView`.

```dart
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../core/constants/app_locales.dart';
import '../core/constants/locale_info.dart';
import '../core/di/dependency_injection.dart';
import '../core/presentation/manager/locale/locale_cubit.dart';
import '../l10n/gen/app_localizations.dart';
import 'routes/app_router.dart';
import 'theme/light_theme.dart';

class OilApp extends StatelessWidget {
  const OilApp({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider.value(
      value: sl<LocaleCubit>(),
      child: const _OilAppView(),
    );
  }
}

class _OilAppView extends StatelessWidget {
  const _OilAppView();

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      onGenerateTitle: (context) => context.l10n.appTitle,
      debugShowCheckedModeBanner: false,
      locale: context.watch<LocaleCubit>().state,
      supportedLocales: AppLocales.all,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      theme: lightTheme,
      routerConfig: AppRouter.router,
    );
  }
}
```

`BlocProvider.value` rather than `BlocProvider(create:)` because the cubit is a GetIt singleton — `.value` will not close it on dispose. This is the only `sl<T>()` call in the widget tree and it must stay that way.

- [ ] **Step 6: Run the test to confirm it passes**

Run: `flutter test test/app/app_shell_test.dart`
Expected: PASS, 3 tests.

- [ ] **Step 7: Repair the pre-existing widget test**

`test/widget_test.dart` pumps `const OilApp()` with no DI, so it now throws on the unregistered `LocaleCubit`. Run it first to see that failure, then replace the file:

```dart
import 'package:flutter_test/flutter_test.dart';
import 'package:oil/app/app.dart';
import 'package:oil/core/di/dependency_injection.dart';
import 'package:oil/features/home/view/home_view.dart';

import 'support/hydrated_storage_stub.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    installHydratedStorageStub();
    await sl.reset();
    await initializeDependencies();
  });

  testWidgets('boots at the home route', (tester) async {
    await tester.pumpWidget(const OilApp());
    await tester.pumpAndSettle();

    expect(find.byType(HomeView), findsOneWidget);
  });
}
```

Its intent is unchanged — it still asserts the app boots at the home route.

- [ ] **Step 8: Run the whole suite and analyze**

Run: `flutter test && flutter analyze`
Expected: all tests pass, "No issues found!"

- [ ] **Step 9: Commit**

```bash
git add lib/core/di/ lib/main.dart lib/app/app.dart test/app/app_shell_test.dart test/widget_test.dart
git commit -m "Wire locale and theme into DI, bootstrap and the app shell"
```

---

### Task 10: The proof toggle and end-to-end switching

**Files:**
- Modify: `lib/features/home/view/home_view.dart`
- Test: `test/app/locale_switching_test.dart`

**Interfaces:**
- Consumes: `LocaleCubit.setLocale` (Task 6), `context.l10n` / `context.isArabic` (Task 8), `context.colorScheme` (Task 3), `AppRadii` (Task 3), `TS` (Task 4), `AppLocales` (Task 2).
- Produces: nothing other tasks depend on. `_LanguageToggle` is private and throwaway — it moves into the real Settings screen when that screen is built.

The toggle stays private to `home_view.dart`, not `core/widgets/`: promote on the second real caller, not speculatively.

- [ ] **Step 1: Write the failing test**

Create `test/app/locale_switching_test.dart`:

```dart
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:oil/app/app.dart';
import 'package:oil/core/di/dependency_injection.dart';

import '../support/hydrated_storage_stub.dart';

TextDirection directionOf(WidgetTester tester) =>
    Directionality.of(tester.element(find.byType(Scaffold)));

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late InMemoryStorage storage;

  setUp(() async {
    storage = installHydratedStorageStub();
    await sl.reset();
    await initializeDependencies();
  });

  testWidgets('starts in Arabic and right-to-left', (tester) async {
    await tester.pumpWidget(const OilApp());
    await tester.pumpAndSettle();

    expect(directionOf(tester), TextDirection.rtl);
    expect(find.text('الرئيسية'), findsOneWidget);
  });

  testWidgets('switching to English flips direction and copy', (tester) async {
    await tester.pumpWidget(const OilApp());
    await tester.pumpAndSettle();

    await tester.tap(find.text('English'));
    await tester.pumpAndSettle();

    expect(directionOf(tester), TextDirection.ltr);
    expect(find.text('Home'), findsOneWidget);
    expect(find.text('الرئيسية'), findsNothing);
  });

  testWidgets('the chosen language is persisted', (tester) async {
    await tester.pumpWidget(const OilApp());
    await tester.pumpAndSettle();

    await tester.tap(find.text('English'));
    await tester.pumpAndSettle();

    expect(storage.read('LocaleCubit'), {'code': 'en'});
  });

  testWidgets('switching back to Arabic restores RTL', (tester) async {
    await tester.pumpWidget(const OilApp());
    await tester.pumpAndSettle();

    await tester.tap(find.text('English'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('العربية'));
    await tester.pumpAndSettle();

    expect(directionOf(tester), TextDirection.rtl);
    expect(find.text('الرئيسية'), findsOneWidget);
  });
}
```

No seeded locale is needed: the cubit seeds Arabic unconditionally, which is exactly the behaviour under test.

- [ ] **Step 2: Run it to confirm it fails**

Run: `flutter test test/app/locale_switching_test.dart`
Expected: FAIL — `find.text('English')` matches nothing, because `HomeView` has no toggle yet.

- [ ] **Step 3: Build the toggle**

Replace `lib/features/home/view/home_view.dart`. Children are written in logical order (English first, Arabic second); `Directionality` reverses them visually under RTL.

```dart
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../app/theme/app_radii.dart';
import '../../../app/theme/color_scheme.dart';
import '../../../app/theme/typography_styles.dart';
import '../../../core/constants/app_locales.dart';
import '../../../core/constants/locale_info.dart';
import '../../../core/presentation/manager/locale/locale_cubit.dart';

class HomeView extends StatelessWidget {
  const HomeView({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(context.l10n.navHome, style: TS.bold19),
        actions: const [
          _LanguageToggle(),
          SizedBox(width: 16),
        ],
      ),
      body: Center(
        child: Text(context.l10n.appTitle, style: TS.bold20),
      ),
    );
  }
}

class _LanguageToggle extends StatelessWidget {
  const _LanguageToggle();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: context.colorScheme.surface,
        border: Border.all(color: context.colorScheme.outline),
        borderRadius: BorderRadius.circular(AppRadii.field),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _Segment(
            label: context.l10n.languageEnglish,
            locale: AppLocales.english,
            selected: !context.isArabic,
          ),
          _Segment(
            label: context.l10n.languageArabic,
            locale: AppLocales.arabic,
            selected: context.isArabic,
          ),
        ],
      ),
    );
  }
}

class _Segment extends StatelessWidget {
  final String label;
  final Locale locale;
  final bool selected;

  const _Segment({
    required this.label,
    required this.locale,
    required this.selected,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => context.read<LocaleCubit>().setLocale(locale),
      child: Container(
        padding: const EdgeInsetsDirectional.symmetric(
          horizontal: 10,
          vertical: 6,
        ),
        decoration: BoxDecoration(
          color: selected ? context.colorScheme.primary : Colors.transparent,
          borderRadius: BorderRadius.circular(AppRadii.segment),
        ),
        child: Text(
          label,
          style: TS.bold13.copyWith(
            color: selected
                ? context.colorScheme.onPrimary
                : context.colorScheme.onSurface,
          ),
        ),
      ),
    );
  }
}
```

`.copyWith(color:)` is expected and correct. `.copyWith(fontWeight:)` is forbidden — add a named `TS` static instead.

- [ ] **Step 4: Run the test to confirm it passes**

Run: `flutter test test/app/locale_switching_test.dart`
Expected: PASS, 4 tests.

- [ ] **Step 5: Run the whole suite and analyze**

Run: `flutter test && flutter analyze`
Expected: all tests pass, "No issues found!"

- [ ] **Step 6: Confirm the app runs**

Run: `flutter run` on an attached device or emulator.
Expected: opens right-to-left in Arabic, grey `#F5F7FA` background, white app bar, Cairo type rendering real Arabic glyphs. Tapping `English` flips the whole app to LTR. Stop and relaunch: it comes back in English.

This is the only step that confirms the vendored font actually renders — `flutter test` uses a stub font, so the typography tests assert `TextStyle` fields, not glyphs.

- [ ] **Step 7: Commit**

```bash
git add lib/features/home/view/home_view.dart test/app/locale_switching_test.dart
git commit -m "Add language toggle proving locale switching end to end"
```

---

## Done when

- `flutter analyze` reports no issues.
- `flutter test` passes: 3 + 3 + 5 + 4 + 4 + 8 + 8 + 2 + 3 + 4 = 44 tests.
- A cold launch opens in Arabic, RTL, with the design's palette and real Cairo glyphs.
- The toggle flips the whole app and the choice survives a relaunch.
- No file outside `lib/app/theme/app_colors.dart` contains a hex literal.
