# Locale and Theming Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Stand up the colour/type token layer from the Figma design and the localization plumbing (ARB, delegates, a persisted `LocaleCubit`, RTL), proven by one working language toggle.

**Architecture:** A private `_Palette` of raw hex feeds a hand-built `ColorScheme`, so Material widgets theme themselves; the seven semantic colours Material has no slot for stay static. Locale is a `Cubit<Locale>` registered as a singleton above the router, resolved synchronously at construction from saved preference → device locale → Arabic, and persisted to `SharedPreferences`. `MaterialApp.router` rebuilds on locale change while the `static final` router preserves route state.

**Tech Stack:** Flutter 3.44.6 / Dart 3.12.2 · flutter_bloc · get_it · shared_preferences · google_fonts · intl 0.20.3 · flutter_localizations + `flutter gen-l10n`

**Spec:** `docs/superpowers/specs/2026-09-26-locale-and-theming-design.md` — read it first. It carries the reasoning this plan assumes, especially D5 (digit policy), D6 (why google_fonts changes how text styles are built) and D7 (four deliberate deviations from `.claude/rules` that must not be "fixed" back).

## Global Constraints

- **No comments.** Not above a class, not above a function, not inline. Explain in the commit message. (User's global `CLAUDE.md`.)
- **No redundant type annotations.** `children: [` not `children: <Widget>[`; `(context, state) =>` not `(BuildContext context, GoRouterState state)`; `final theme = Theme.of(context);` not `final ThemeData theme =`. Still annotate field declarations, function return types and parameter types.
- **MVVM, not Clean Architecture.** No `domain/`, no use cases. See `.claude/rules/architecture.md`.
- **A Cubit never imports `material.dart`**, never touches `BuildContext`, widgets, `Color`, or navigation.
- **`if (isClosed) return;` before every `emit()`.**
- **Never `.copyWith(fontWeight:)` on a style from `app_text_styles.dart`.** See D6 and Task 4.
- **RTL: logical order only.** `EdgeInsetsDirectional`, `start`/`end`, never `left`/`right`. Write children in logical order (Home first) and let `Directionality` flip them.
- **`equatable` is not a dependency** and must not be added.
- `flutter analyze` and `flutter test` must both be clean at the end of every task.
- Generated l10n output under `lib/l10n/gen/` **is committed**.
- Exact `SharedPreferences` key: `locale_language_code`.
- Exact date pattern: `EEEE d MMMM y`. Not the `yMMMMEEEEd` skeleton — it inserts a comma the design does not have.

## Review Focus

Five input classes the spec implies but that no task's happy path exercises. Each line's test is assigned to the task that owns the code.

1. **Device locale carrying a country subtag** (`ar_EG`, `en_US`) must resolve on language code alone, not fall through to the fallback. → Task 6.
2. **A saved preference holding a stale or unsupported code** (`fr`, `""`) must not wedge startup in an unsupported locale. → Task 6.
3. **An unsupported device locale** (`fr_FR`, no saved preference) must land on Arabic per D4, not English and not a crash. → Task 6.
4. **`AppFormat.date` with a language code outside `ar`/`en`.** Verified 2026-09-26: this does **not** throw — `initializeDateFormatting()` loads every locale, so `'fr'` silently renders `vendredi 25 septembre 2026` inside an app that supports only Arabic and English. Wrong-language output is the failure mode, so the guard is required. → Task 7.
5. **`AppFormat.decimal` with negative and zero values.** The design shows negative stock ("سالب 2"); a formatter only ever tested on positives is untested for the sign. → Task 7.

---

### Task 1: Dependencies and generated localizations

**Files:**
- Modify: `pubspec.yaml`
- Create: `l10n.yaml`
- Create: `lib/l10n/arb/app_ar.arb`, `lib/l10n/arb/app_en.arb`
- Create (generated, committed): `lib/l10n/gen/`
- Test: `test/l10n/app_localizations_test.dart`

**Interfaces:**
- Consumes: nothing.
- Produces: `AppLocalizations` with `supportedLocales`, `localizationsDelegates`, `delegate`, and the non-null getter `AppLocalizations.of(BuildContext) -> AppLocalizations`. String getters: `appTitle`, `navHome`, `navSales`, `navProducts`, `navDebts`, `navSettings`, `settingsLanguage`, `languageArabic`, `languageEnglish`.

- [ ] **Step 1: Add the dependencies**

```bash
flutter pub add flutter_localizations --sdk=flutter
flutter pub add intl flutter_bloc shared_preferences google_fonts
```

Use `flutter pub add intl`, never a hand-written `intl: ^0.x.y`. `flutter_localizations` pins `intl` to one exact version per Flutter release and a literal caret range is the most common way to break the first `pub get` here. Do **not** add `equatable`.

- [ ] **Step 2: Turn on localization generation**

In `pubspec.yaml`, inside the existing `flutter:` section, alongside `uses-material-design: true`:

```yaml
flutter:
  uses-material-design: true
  generate: true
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
git commit -m "Add localization dependencies and generated ar/en localizations"
```

---

### Task 2: AppLocales

**Files:**
- Create: `lib/core/localization/app_locales.dart`
- Test: `test/core/localization/app_locales_test.dart`

**Interfaces:**
- Consumes: `AppLocalizations.supportedLocales` (Task 1), in the test only.
- Produces: `AppLocales.arabic`, `AppLocales.english`, `AppLocales.all` (`List<Locale>`, Arabic first), `AppLocales.fallback`, `AppLocales.isSupported(String languageCode) -> bool`.

- [ ] **Step 1: Write the failing test**

Create `test/core/localization/app_locales_test.dart`. The drift check compares **sets**, because generated ordering is not ours to control; Arabic-first is a separate assertion because the two failures mean different things.

```dart
import 'package:flutter_test/flutter_test.dart';
import 'package:oil/core/localization/app_locales.dart';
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

Run: `flutter test test/core/localization/app_locales_test.dart`
Expected: FAIL — `Target of URI doesn't exist: 'package:oil/core/localization/app_locales.dart'`.

- [ ] **Step 3: Write the implementation**

Create `lib/core/localization/app_locales.dart`. It imports `dart:ui` only, so the `LocaleCubit` can use it without pulling in `material.dart`.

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

Run: `flutter test test/core/localization/app_locales_test.dart`
Expected: PASS, 3 tests.

- [ ] **Step 5: Commit**

```bash
git add lib/core/localization/app_locales.dart test/core/localization/app_locales_test.dart
git commit -m "Add AppLocales as the single canonical supported-locale list"
```

---

### Task 3: Colour and radius tokens

**Files:**
- Create: `lib/core/theme/app_colors.dart`, `lib/core/theme/app_radii.dart`
- Test: `test/core/theme/app_colors_test.dart`

**Interfaces:**
- Consumes: nothing.
- Produces: `AppColors.lightScheme` (`ColorScheme`); statics `AppColors.success`, `successContainer`, `warning`, `warningContainer`, `warningBorder`, `textSecondary`, `onPrimarySubtle` (all `Color`). `AppRadii.segment`, `field`, `button`, `card`, `pill` (all `double`).

These assertions pin the design's hex values. Their failure mode is "someone changed a token without checking Figma", which is exactly what should fail loudly.

- [ ] **Step 1: Write the failing test**

Create `test/core/theme/app_colors_test.dart`:

```dart
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:oil/core/theme/app_colors.dart';
import 'package:oil/core/theme/app_radii.dart';

void main() {
  test('colour scheme matches the Figma palette', () {
    const scheme = AppColors.lightScheme;

    expect(scheme.brightness, Brightness.light);
    expect(scheme.primary, const Color(0xFF1F6FEB));
    expect(scheme.onPrimary, const Color(0xFFFFFFFF));
    expect(scheme.primaryContainer, const Color(0xFFE8F0FE));
    expect(scheme.error, const Color(0xFFDC2626));
    expect(scheme.errorContainer, const Color(0xFFFDECEC));
    expect(scheme.surface, const Color(0xFFF5F7FA));
    expect(scheme.onSurface, const Color(0xFF111827));
    expect(scheme.onSurfaceVariant, const Color(0xFF6B7280));
    expect(scheme.outline, const Color(0xFFE5E7EB));
  });

  test('page background is distinct from card surface', () {
    const scheme = AppColors.lightScheme;

    expect(scheme.surface, const Color(0xFFF5F7FA));
    expect(scheme.surfaceContainerLowest, const Color(0xFFFFFFFF));
    expect(scheme.surface, isNot(scheme.surfaceContainerLowest));
  });

  test('semantic colours Material has no slot for', () {
    expect(AppColors.success, const Color(0xFF15803D));
    expect(AppColors.successContainer, const Color(0xFFE8F5EC));
    expect(AppColors.warning, const Color(0xFFB45309));
    expect(AppColors.warningContainer, const Color(0xFFFFF7E6));
    expect(AppColors.warningBorder, const Color(0xFFF3D9A4));
    expect(AppColors.textSecondary, const Color(0xFF6B7280));
    expect(AppColors.onPrimarySubtle, const Color(0xFFD6E4FF));
  });

  test('textSecondary tracks onSurfaceVariant', () {
    expect(AppColors.textSecondary, AppColors.lightScheme.onSurfaceVariant);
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

Run: `flutter test test/core/theme/app_colors_test.dart`
Expected: FAIL — `Target of URI doesn't exist: 'package:oil/core/theme/app_colors.dart'`.

- [ ] **Step 3: Write `lib/core/theme/app_radii.dart`**

```dart
abstract final class AppRadii {
  static const segment = 8.0;
  static const field = 10.0;
  static const button = 12.0;
  static const card = 14.0;
  static const pill = 999.0;
}
```

- [ ] **Step 4: Write `lib/core/theme/app_colors.dart`**

```dart
import 'package:flutter/material.dart';

abstract final class _Palette {
  static const blue600 = Color(0xFF1F6FEB);
  static const blue100 = Color(0xFFE8F0FE);
  static const blue050 = Color(0xFFD6E4FF);
  static const grey950 = Color(0xFF111827);
  static const grey500 = Color(0xFF6B7280);
  static const grey200 = Color(0xFFE5E7EB);
  static const grey050 = Color(0xFFF5F7FA);
  static const white = Color(0xFFFFFFFF);
  static const red600 = Color(0xFFDC2626);
  static const red050 = Color(0xFFFDECEC);
  static const green700 = Color(0xFF15803D);
  static const green050 = Color(0xFFE8F5EC);
  static const amber700 = Color(0xFFB45309);
  static const amber050 = Color(0xFFFFF7E6);
  static const amber200 = Color(0xFFF3D9A4);
}

abstract final class AppColors {
  static const success = _Palette.green700;
  static const successContainer = _Palette.green050;
  static const warning = _Palette.amber700;
  static const warningContainer = _Palette.amber050;
  static const warningBorder = _Palette.amber200;
  static const textSecondary = _Palette.grey500;
  static const onPrimarySubtle = _Palette.blue050;

  static const lightScheme = ColorScheme(
    brightness: Brightness.light,
    primary: _Palette.blue600,
    onPrimary: _Palette.white,
    primaryContainer: _Palette.blue100,
    onPrimaryContainer: _Palette.blue600,
    secondary: _Palette.blue600,
    onSecondary: _Palette.white,
    secondaryContainer: _Palette.blue100,
    onSecondaryContainer: _Palette.blue600,
    error: _Palette.red600,
    onError: _Palette.white,
    errorContainer: _Palette.red050,
    onErrorContainer: _Palette.red600,
    surface: _Palette.grey050,
    onSurface: _Palette.grey950,
    surfaceContainerLowest: _Palette.white,
    surfaceContainerLow: _Palette.white,
    surfaceContainer: _Palette.white,
    surfaceContainerHigh: _Palette.white,
    surfaceContainerHighest: _Palette.white,
    onSurfaceVariant: _Palette.grey500,
    outline: _Palette.grey200,
    outlineVariant: _Palette.grey200,
  );
}
```

The design has no distinct secondary colour. Mapping `secondary` to the same blue is intentional so a stray `colorScheme.secondary` cannot introduce an off-palette hue.

- [ ] **Step 5: Run the test to confirm it passes**

Run: `flutter test test/core/theme/app_colors_test.dart`
Expected: PASS, 5 tests.

- [ ] **Step 6: Commit**

```bash
git add lib/core/theme/ test/core/theme/
git commit -m "Add colour and radius tokens from the Figma design"
```

---

### Task 4: Cairo text styles

**Files:**
- Create: `lib/core/theme/app_text_styles.dart`
- Test: `test/core/theme/app_text_styles_test.dart`

**Interfaces:**
- Consumes: nothing.
- Produces: `AppTextStyles.textTheme() -> TextTheme`; statics `AppTextStyles.fieldText`, `chipLabel`, `chipLabelSmall`, `sheetTitle` (all `TextStyle`).

Read D6 in the spec before writing this. Every style is its own explicit `GoogleFonts.cairo(...)` call. Do **not** use `GoogleFonts.cairoTextTheme()` followed by `.copyWith(fontWeight:)` — `google_fonts` resolves the variant into the returned style's `fontFamily` at call time and only registers the weights actually requested, so a later `copyWith(fontWeight:)` leaves `fontFamily` pointing at the already-loaded variant and renders the wrong weight silently.

- [ ] **Step 1: Write the failing test**

Create `test/core/theme/app_text_styles_test.dart`. `allowRuntimeFetching = false` keeps the suite off the network.

```dart
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:oil/core/theme/app_text_styles.dart';

void main() {
  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  test('type scale matches the design', () {
    final textTheme = AppTextStyles.textTheme();

    expect(textTheme.headlineMedium!.fontSize, 22);
    expect(textTheme.headlineMedium!.fontWeight, FontWeight.w700);
    expect(textTheme.titleLarge!.fontSize, 20);
    expect(textTheme.titleMedium!.fontSize, 19);
    expect(textTheme.titleSmall!.fontSize, 15);
    expect(textTheme.bodyLarge!.fontSize, 14);
    expect(textTheme.bodyLarge!.fontWeight, FontWeight.w600);
    expect(textTheme.bodyMedium!.fontSize, 12);
    expect(textTheme.bodyMedium!.fontWeight, FontWeight.w400);
    expect(textTheme.bodySmall!.fontSize, 11);
    expect(textTheme.labelLarge!.fontSize, 13);
    expect(textTheme.labelLarge!.fontWeight, FontWeight.w700);
    expect(textTheme.labelMedium!.fontSize, 12);
    expect(textTheme.labelSmall!.fontSize, 11);
  });

  test('every slot resolves to a Cairo family variant', () {
    final textTheme = AppTextStyles.textTheme();

    for (final style in [
      textTheme.headlineMedium,
      textTheme.titleLarge,
      textTheme.bodyLarge,
      textTheme.labelSmall,
    ]) {
      expect(style!.fontFamily, contains('Cairo'));
    }
  });

  test('named weight variants the M3 slots do not cover', () {
    expect(AppTextStyles.fieldText.fontSize, 14);
    expect(AppTextStyles.fieldText.fontWeight, FontWeight.w500);
    expect(AppTextStyles.chipLabel.fontSize, 12);
    expect(AppTextStyles.chipLabel.fontWeight, FontWeight.w600);
    expect(AppTextStyles.chipLabelSmall.fontSize, 11);
    expect(AppTextStyles.chipLabelSmall.fontWeight, FontWeight.w600);
    expect(AppTextStyles.sheetTitle.fontSize, 18);
    expect(AppTextStyles.sheetTitle.fontWeight, FontWeight.w700);
  });

  test('styles carry no colour so they work on any surface', () {
    final textTheme = AppTextStyles.textTheme();

    expect(textTheme.bodyLarge!.color, isNull);
    expect(textTheme.titleLarge!.color, isNull);
  });
}
```

- [ ] **Step 2: Run it to confirm it fails**

Run: `flutter test test/core/theme/app_text_styles_test.dart`
Expected: FAIL — `Target of URI doesn't exist: 'package:oil/core/theme/app_text_styles.dart'`.

- [ ] **Step 3: Write the implementation**

Create `lib/core/theme/app_text_styles.dart`:

```dart
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

abstract final class AppTextStyles {
  static TextStyle _cairo(double size, FontWeight weight, double height) =>
      GoogleFonts.cairo(fontSize: size, fontWeight: weight, height: height);

  static final fieldText = _cairo(14, FontWeight.w500, 1.50);
  static final chipLabel = _cairo(12, FontWeight.w600, 1.50);
  static final chipLabelSmall = _cairo(11, FontWeight.w600, 1.45);
  static final sheetTitle = _cairo(18, FontWeight.w700, 1.56);

  static TextTheme textTheme() => TextTheme(
        headlineMedium: _cairo(22, FontWeight.w700, 1.36),
        titleLarge: _cairo(20, FontWeight.w700, 1.50),
        titleMedium: _cairo(19, FontWeight.w700, 1.47),
        titleSmall: _cairo(15, FontWeight.w700, 1.47),
        bodyLarge: _cairo(14, FontWeight.w600, 1.50),
        bodyMedium: _cairo(12, FontWeight.w400, 1.50),
        bodySmall: _cairo(11, FontWeight.w400, 1.45),
        labelLarge: _cairo(13, FontWeight.w700, 1.54),
        labelMedium: _cairo(12, FontWeight.w500, 1.50),
        labelSmall: _cairo(11, FontWeight.w500, 1.45),
      );
}
```

- [ ] **Step 4: Run the test to confirm it passes**

Run: `flutter test test/core/theme/app_text_styles_test.dart`
Expected: PASS, 4 tests.

If instead the run fails with a `google_fonts` exception about runtime fetching being disabled, the cause is that `GoogleFonts.cairo()` wants to load a font file that is neither cached nor declared in `pubspec.yaml`. Remove the `setUpAll` block and rerun: `google_fonts` then falls back to the platform font and logs, and the size/weight assertions still hold because they read the `TextStyle`, not the rendered glyphs. Do not change the implementation to make the test pass.

- [ ] **Step 5: Commit**

```bash
git add lib/core/theme/app_text_styles.dart test/core/theme/app_text_styles_test.dart
git commit -m "Add Cairo text styles with one explicit GoogleFonts call per style"
```

---

### Task 5: AppTheme.light

**Files:**
- Create: `lib/core/theme/app_theme.dart`
- Test: `test/core/theme/app_theme_test.dart`

**Interfaces:**
- Consumes: `AppColors.lightScheme`, `AppRadii.card` (Task 3), `AppTextStyles.textTheme()` (Task 4).
- Produces: `AppTheme.light -> ThemeData`.

Only four component themes are configured: `scaffoldBackgroundColor`, `appBarTheme`, `cardTheme`, `dividerTheme`. Buttons, inputs, chips and navigation are deliberately **not** themed — nothing in this scope renders them, and pre-configuring them is the speculative abstraction `design-principles.md` rules out.

- [ ] **Step 1: Write the failing test**

Create `test/core/theme/app_theme_test.dart`:

```dart
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:oil/core/theme/app_theme.dart';

void main() {
  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  test('carries the design colour scheme', () {
    final theme = AppTheme.light;

    expect(theme.colorScheme.primary, const Color(0xFF1F6FEB));
    expect(theme.colorScheme.brightness, Brightness.light);
  });

  test('page background is the grey surface, cards are white', () {
    final theme = AppTheme.light;

    expect(theme.scaffoldBackgroundColor, const Color(0xFFF5F7FA));
    expect(theme.cardTheme.color, const Color(0xFFFFFFFF));
    expect(theme.scaffoldBackgroundColor, isNot(theme.cardTheme.color));
  });

  test('dividers and app bar use the design tokens', () {
    final theme = AppTheme.light;

    expect(theme.dividerTheme.color, const Color(0xFFE5E7EB));
    expect(theme.appBarTheme.backgroundColor, const Color(0xFFFFFFFF));
    expect(theme.appBarTheme.elevation, 0);
  });

  test('text theme is wired in', () {
    final theme = AppTheme.light;

    expect(theme.textTheme.bodyLarge!.fontSize, 14);
    expect(theme.textTheme.titleMedium!.fontSize, 19);
  });
}
```

- [ ] **Step 2: Run it to confirm it fails**

Run: `flutter test test/core/theme/app_theme_test.dart`
Expected: FAIL — `Target of URI doesn't exist: 'package:oil/core/theme/app_theme.dart'`.

- [ ] **Step 3: Write the implementation**

Create `lib/core/theme/app_theme.dart`:

```dart
import 'package:flutter/material.dart';

import 'app_colors.dart';
import 'app_radii.dart';
import 'app_text_styles.dart';

abstract final class AppTheme {
  static ThemeData get light {
    const scheme = AppColors.lightScheme;
    final textTheme = AppTextStyles.textTheme();

    return ThemeData(
      colorScheme: scheme,
      textTheme: textTheme,
      scaffoldBackgroundColor: scheme.surface,
      appBarTheme: AppBarTheme(
        backgroundColor: scheme.surfaceContainerLowest,
        foregroundColor: scheme.onSurface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: textTheme.titleMedium!.copyWith(color: scheme.onSurface),
      ),
      cardTheme: CardThemeData(
        color: scheme.surfaceContainerLowest,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadii.card),
          side: const BorderSide(color: Color(0xFFE5E7EB)),
        ),
      ),
      dividerTheme: const DividerThemeData(
        color: Color(0xFFE5E7EB),
        thickness: 1,
        space: 1,
      ),
    );
  }
}
```

- [ ] **Step 4: Run the test to confirm it passes**

Run: `flutter test test/core/theme/app_theme_test.dart`
Expected: PASS, 4 tests.

If `flutter analyze` reports a type mismatch on `cardTheme` or `appBarTheme`, Flutter 3.44 migrated several component themes from `XTheme` to `XThemeData`. Use whichever name the analyzer asks for — `CardThemeData` is already the migrated spelling; `AppBarTheme` may or may not be, depending on the exact patch release.

- [ ] **Step 5: Verify analyze is clean**

Run: `flutter analyze`
Expected: "No issues found!"

- [ ] **Step 6: Commit**

```bash
git add lib/core/theme/app_theme.dart test/core/theme/app_theme_test.dart
git commit -m "Assemble AppTheme.light from the colour, radius and type tokens"
```

---

### Task 6: Locale persistence and LocaleCubit

**Files:**
- Create: `lib/core/localization/locale_preferences.dart`, `lib/core/localization/locale_cubit.dart`
- Test: `test/core/localization/locale_cubit_test.dart`

**Interfaces:**
- Consumes: `AppLocales.isSupported`, `AppLocales.fallback` (Task 2).
- Produces: `LocalePreferences(SharedPreferences)` with `read() -> String?` and `write(String languageCode) -> Future<void>`; `LocaleCubit(LocalePreferences, {Locale? deviceLocale})` extending `Cubit<Locale>` with `select(Locale) -> Future<void>`.

`deviceLocale` is an injection seam the spec does not name: `PlatformDispatcher.instance.locale` cannot be stubbed from a plain unit test, and Review Focus items 1–3 all turn on device-locale resolution. Production passes nothing and the constructor falls back to `PlatformDispatcher.instance.locale`.

This task owns **Review Focus 1, 2 and 3**.

- [ ] **Step 1: Write the failing test**

Create `test/core/localization/locale_cubit_test.dart`:

```dart
import 'package:flutter_test/flutter_test.dart';
import 'package:oil/core/localization/app_locales.dart';
import 'package:oil/core/localization/locale_cubit.dart';
import 'package:oil/core/localization/locale_preferences.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<LocalePreferences> preferencesWith(Map<String, Object> values) async {
  SharedPreferences.setMockInitialValues(values);
  return LocalePreferences(await SharedPreferences.getInstance());
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('initial resolution', () {
    test('a saved preference wins over the device locale', () async {
      final preferences =
          await preferencesWith({'locale_language_code': 'en'});

      final cubit = LocaleCubit(preferences, deviceLocale: AppLocales.arabic);

      expect(cubit.state, AppLocales.english);
    });

    test('a device locale with a country subtag resolves on language', () async {
      final preferences = await preferencesWith({});

      final cubit =
          LocaleCubit(preferences, deviceLocale: const Locale('ar', 'EG'));

      expect(cubit.state, AppLocales.arabic);
    });

    test('an English device locale with a country subtag resolves', () async {
      final preferences = await preferencesWith({});

      final cubit =
          LocaleCubit(preferences, deviceLocale: const Locale('en', 'US'));

      expect(cubit.state, AppLocales.english);
    });

    test('an unsupported device locale falls back to Arabic', () async {
      final preferences = await preferencesWith({});

      final cubit =
          LocaleCubit(preferences, deviceLocale: const Locale('fr', 'FR'));

      expect(cubit.state, AppLocales.fallback);
      expect(cubit.state, AppLocales.arabic);
    });

    test('a stale unsupported saved value is ignored', () async {
      final preferences =
          await preferencesWith({'locale_language_code': 'fr'});

      final cubit =
          LocaleCubit(preferences, deviceLocale: AppLocales.english);

      expect(cubit.state, AppLocales.english);
    });

    test('an empty saved value is ignored', () async {
      final preferences = await preferencesWith({'locale_language_code': ''});

      final cubit =
          LocaleCubit(preferences, deviceLocale: const Locale('fr'));

      expect(cubit.state, AppLocales.fallback);
    });
  });

  group('select', () {
    test('persists and emits a supported locale', () async {
      final preferences = await preferencesWith({});
      final cubit = LocaleCubit(preferences, deviceLocale: AppLocales.arabic);

      final emitted = <Locale>[];
      cubit.stream.listen(emitted.add);

      await cubit.select(AppLocales.english);
      await Future.delayed(Duration.zero);

      expect(cubit.state, AppLocales.english);
      expect(emitted, [AppLocales.english]);
      expect(preferences.read(), 'en');
    });

    test('ignores an unsupported locale', () async {
      final preferences = await preferencesWith({});
      final cubit = LocaleCubit(preferences, deviceLocale: AppLocales.arabic);

      await cubit.select(const Locale('fr'));

      expect(cubit.state, AppLocales.arabic);
      expect(preferences.read(), isNull);
    });

    test('emits nothing when the locale is unchanged', () async {
      final preferences = await preferencesWith({});
      final cubit = LocaleCubit(preferences, deviceLocale: AppLocales.arabic);

      final emitted = <Locale>[];
      cubit.stream.listen(emitted.add);

      await cubit.select(AppLocales.arabic);
      await Future.delayed(Duration.zero);

      expect(emitted, isEmpty);
    });
  });
}
```

- [ ] **Step 2: Run it to confirm it fails**

Run: `flutter test test/core/localization/locale_cubit_test.dart`
Expected: FAIL — `Target of URI doesn't exist: 'package:oil/core/localization/locale_cubit.dart'`.

- [ ] **Step 3: Write `lib/core/localization/locale_preferences.dart`**

```dart
import 'package:shared_preferences/shared_preferences.dart';

class LocalePreferences {
  static const _key = 'locale_language_code';

  final SharedPreferences _preferences;

  const LocalePreferences(this._preferences);

  String? read() => _preferences.getString(_key);

  Future<void> write(String languageCode) =>
      _preferences.setString(_key, languageCode);
}
```

- [ ] **Step 4: Write `lib/core/localization/locale_cubit.dart`**

Imports `dart:ui` for `Locale` and `PlatformDispatcher`, never `material.dart`.

```dart
import 'dart:ui';

import 'package:flutter_bloc/flutter_bloc.dart';

import 'app_locales.dart';
import 'locale_preferences.dart';

class LocaleCubit extends Cubit<Locale> {
  final LocalePreferences _preferences;

  LocaleCubit(this._preferences, {Locale? deviceLocale})
      : super(_resolveInitial(_preferences, deviceLocale));

  static Locale _resolveInitial(
    LocalePreferences preferences,
    Locale? deviceLocale,
  ) {
    final saved = preferences.read();
    if (saved != null && AppLocales.isSupported(saved)) {
      return Locale(saved);
    }

    final device =
        (deviceLocale ?? PlatformDispatcher.instance.locale).languageCode;
    if (AppLocales.isSupported(device)) {
      return Locale(device);
    }

    return AppLocales.fallback;
  }

  Future<void> select(Locale locale) async {
    if (!AppLocales.isSupported(locale.languageCode)) return;
    if (locale == state) return;

    await _preferences.write(locale.languageCode);
    if (isClosed) return;
    emit(locale);
  }
}
```

- [ ] **Step 5: Run the test to confirm it passes**

Run: `flutter test test/core/localization/locale_cubit_test.dart`
Expected: PASS, 9 tests.

- [ ] **Step 6: Commit**

```bash
git add lib/core/localization/ test/core/localization/locale_cubit_test.dart
git commit -m "Add LocaleCubit with persisted, device-aware locale resolution"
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

This task owns **Review Focus 4 and 5**. All expected strings below were verified against `intl` 0.20.3 on 2026-09-26.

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
      expect(RegExp(r'[٠-٩]').hasMatch(AppFormat.decimal(12400)),
          isFalse);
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

import '../localization/app_locales.dart';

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

### Task 8: Move locale_info and add context.l10n

**Files:**
- Move: `lib/core/constants/locale_info.dart` → `lib/core/localization/locale_info.dart`
- Test: `test/core/localization/locale_info_test.dart`

**Interfaces:**
- Consumes: `AppLocalizations` (Task 1), `AppLocales.all` (Task 2).
- Produces: extension `LocaleExtension on BuildContext` with `locale -> String`, `isArabic -> bool`, `l10n -> AppLocalizations`.

Nothing imports `locale_info.dart` today, so the move costs nothing. It moves to sit beside what it now depends on.

- [ ] **Step 1: Move the file**

```bash
git mv lib/core/constants/locale_info.dart lib/core/localization/locale_info.dart
```

- [ ] **Step 2: Write the failing test**

Create `test/core/localization/locale_info_test.dart`:

```dart
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:oil/core/localization/app_locales.dart';
import 'package:oil/core/localization/locale_info.dart';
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

- [ ] **Step 3: Run it to confirm it fails**

Run: `flutter test test/core/localization/locale_info_test.dart`
Expected: FAIL — `The getter 'l10n' isn't defined for the type 'BuildContext'`.

- [ ] **Step 4: Add the `l10n` getter**

Replace the contents of `lib/core/localization/locale_info.dart`:

```dart
import 'package:flutter/widgets.dart';

import '../../l10n/gen/app_localizations.dart';

extension LocaleExtension on BuildContext {
  String get locale => Localizations.localeOf(this).languageCode;
  bool get isArabic => Localizations.localeOf(this).languageCode == 'ar';
  AppLocalizations get l10n => AppLocalizations.of(this);
}
```

`AppLocalizations.of` is non-null because `l10n.yaml` sets `nullable-getter: false`, so call sites never write `!`.

- [ ] **Step 5: Run the test to confirm it passes**

Run: `flutter test test/core/localization/locale_info_test.dart`
Expected: PASS, 2 tests.

- [ ] **Step 6: Commit**

```bash
git add lib/core/ test/core/localization/locale_info_test.dart
git commit -m "Move locale_info beside localization and add context.l10n"
```

---

### Task 9: Wire DI and the app shell

**Files:**
- Modify: `lib/core/di/dependency_injection.dart`
- Modify: `lib/app/app.dart`
- Modify: `test/widget_test.dart`
- Test: `test/app/app_shell_test.dart`

**Interfaces:**
- Consumes: `LocaleCubit`, `LocalePreferences` (Task 6), `AppLocales.all` (Task 2), `AppTheme.light` (Task 5), `context.l10n` (Task 8), `AppLocalizations.localizationsDelegates` (Task 1).
- Produces: `initializeDependencies()` registering `sl<LocalePreferences>()` and `sl<LocaleCubit>()` as lazy singletons; `OilApp` rendering a localized, themed `MaterialApp.router`.

`LocaleCubit` is `registerLazySingleton`, not `registerFactory` — see D7. A factory would hand each provider its own instance and switching would not propagate.

- [ ] **Step 1: Write the failing test**

Create `test/app/app_shell_test.dart`. This is the task's red: it asserts DI registers the cubit and that `OilApp` renders a themed, localized `MaterialApp`.

```dart
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:oil/app/app.dart';
import 'package:oil/core/di/dependency_injection.dart';
import 'package:oil/core/localization/app_locales.dart';
import 'package:oil/core/localization/locale_cubit.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  setUp(() async {
    SharedPreferences.setMockInitialValues({'locale_language_code': 'ar'});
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

    expect(app.theme!.colorScheme.primary, const Color(0xFF1F6FEB));
    expect(app.theme!.scaffoldBackgroundColor, const Color(0xFFF5F7FA));
  });

  testWidgets('the app is localized and starts from the cubit locale',
      (tester) async {
    await tester.pumpWidget(const OilApp());
    await tester.pumpAndSettle();

    final app = tester.widget<MaterialApp>(find.byType(MaterialApp));

    expect(app.locale, AppLocales.arabic);
    expect(app.supportedLocales, AppLocales.all);
  });
}
```

`same(...)` is what pins the `registerLazySingleton` decision from D7 — a `registerFactory` would hand back two different instances and this assertion would fail.

- [ ] **Step 2: Run it to confirm it fails**

Run: `flutter test test/app/app_shell_test.dart`
Expected: FAIL — `Object/factory with type LocaleCubit is not registered inside GetIt`, because `initializeDependencies()` is still an empty function body.

- [ ] **Step 3: Register the dependencies**

Replace `lib/core/di/dependency_injection.dart`:

```dart
import 'package:get_it/get_it.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../localization/locale_cubit.dart';
import '../localization/locale_preferences.dart';

final sl = GetIt.instance;

Future<void> initializeDependencies() async {
  await initializeDateFormatting();

  final preferences = await SharedPreferences.getInstance();

  sl.registerLazySingleton(() => LocalePreferences(preferences));
  sl.registerLazySingleton(() => LocaleCubit(sl()));
}
```

`initializeDateFormatting()` must run before any `DateFormat` for `ar`, which is why it lives here rather than in `AppFormat`.

- [ ] **Step 4: Wire the app shell**

Replace `lib/app/app.dart`:

```dart
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../core/di/dependency_injection.dart';
import '../core/localization/app_locales.dart';
import '../core/localization/locale_cubit.dart';
import '../core/localization/locale_info.dart';
import '../core/theme/app_theme.dart';
import '../l10n/gen/app_localizations.dart';
import 'routes/app_router.dart';

class OilApp extends StatelessWidget {
  const OilApp({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider.value(
      value: sl<LocaleCubit>(),
      child: BlocBuilder<LocaleCubit, Locale>(
        builder: (context, locale) => MaterialApp.router(
          onGenerateTitle: (context) => context.l10n.appTitle,
          debugShowCheckedModeBanner: false,
          locale: locale,
          supportedLocales: AppLocales.all,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          theme: AppTheme.light,
          routerConfig: AppRouter.router,
        ),
      ),
    );
  }
}
```

`BlocProvider.value` rather than `BlocProvider(create:)` because the cubit is a GetIt singleton — `.value` will not close it on dispose. This is the only `sl<T>()` call in the widget tree and it must stay that way (D7).

- [ ] **Step 5: Run the test to confirm it passes**

Run: `flutter test test/app/app_shell_test.dart`
Expected: PASS, 3 tests.

- [ ] **Step 6: Repair the pre-existing widget test**

`test/widget_test.dart` pumps `const OilApp()` with no DI, so it now throws on the
unregistered `LocaleCubit`. Run it first to see that failure, then replace the file:

```dart
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:oil/app/app.dart';
import 'package:oil/core/di/dependency_injection.dart';
import 'package:oil/features/home/view/home_view.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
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

- [ ] **Step 7: Run the whole suite and analyze**

Run: `flutter test && flutter analyze`
Expected: all tests pass, "No issues found!"

- [ ] **Step 8: Commit**

```bash
git add lib/core/di/dependency_injection.dart lib/app/app.dart test/app/app_shell_test.dart test/widget_test.dart
git commit -m "Wire locale and theme into DI and the app shell"
```

---

### Task 10: The proof toggle and end-to-end switching

**Files:**
- Modify: `lib/features/home/view/home_view.dart`
- Test: `test/app/locale_switching_test.dart`

**Interfaces:**
- Consumes: `LocaleCubit.select` (Task 6), `context.l10n` / `context.isArabic` (Task 8), `AppRadii` (Task 3), `AppLocales` (Task 2).
- Produces: nothing other tasks depend on. `_LanguageToggle` is private and throwaway — it moves into the real Settings screen when that screen is built.

The toggle stays private to `home_view.dart`, not `core/widgets/`: promote on the second real caller, not speculatively (`state-management-patterns.md`).

- [ ] **Step 1: Write the failing test**

Create `test/app/locale_switching_test.dart`. Note the seeded preference: the test environment's device locale is `en_US`, so without it the app would start in English and the RTL assertion would fail for the wrong reason.

```dart
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:oil/app/app.dart';
import 'package:oil/core/di/dependency_injection.dart';
import 'package:shared_preferences/shared_preferences.dart';

TextDirection directionOf(WidgetTester tester) =>
    Directionality.of(tester.element(find.byType(Scaffold)));

void main() {
  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  setUp(() async {
    SharedPreferences.setMockInitialValues({'locale_language_code': 'ar'});
    await sl.reset();
    await initializeDependencies();
  });

  testWidgets('starts in Arabic and right-to-left', (tester) async {
    await tester.pumpWidget(const OilApp());
    await tester.pumpAndSettle();

    expect(directionOf(tester), TextDirection.rtl);
    expect(find.text('الرئيسية'), findsOneWidget);
  });

  testWidgets('switching to English flips direction and copy',
      (tester) async {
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

    final preferences = await SharedPreferences.getInstance();
    expect(preferences.getString('locale_language_code'), 'en');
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

- [ ] **Step 2: Run it to confirm it fails**

Run: `flutter test test/app/locale_switching_test.dart`
Expected: FAIL — `find.text('English')` matches nothing, because `HomeView` has no toggle yet.

- [ ] **Step 3: Build the toggle**

Replace `lib/features/home/view/home_view.dart`. Children are written in logical order (English first, Arabic second); `Directionality` reverses them visually under RTL.

```dart
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/localization/app_locales.dart';
import '../../../core/localization/locale_cubit.dart';
import '../../../core/localization/locale_info.dart';
import '../../../core/theme/app_radii.dart';

class HomeView extends StatelessWidget {
  const HomeView({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(context.l10n.navHome),
        actions: const [_LanguageToggle(), SizedBox(width: 16)],
      ),
      body: Center(child: Text(context.l10n.appTitle)),
    );
  }
}

class _LanguageToggle extends StatelessWidget {
  const _LanguageToggle();

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: scheme.surface,
        border: Border.all(color: scheme.outline),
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
    final theme = Theme.of(context);

    return GestureDetector(
      onTap: () => context.read<LocaleCubit>().select(locale),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: selected ? theme.colorScheme.primary : Colors.transparent,
          borderRadius: BorderRadius.circular(AppRadii.segment),
        ),
        child: Text(
          label,
          style: theme.textTheme.labelLarge?.copyWith(
            color: selected
                ? theme.colorScheme.onPrimary
                : theme.colorScheme.onSurface,
          ),
        ),
      ),
    );
  }
}
```

`.copyWith(color:)` is fine. `.copyWith(fontWeight:)` is not — see D6.

- [ ] **Step 4: Run the test to confirm it passes**

Run: `flutter test test/app/locale_switching_test.dart`
Expected: PASS, 4 tests.

- [ ] **Step 5: Run the whole suite and analyze**

Run: `flutter test && flutter analyze`
Expected: all tests pass, "No issues found!"

- [ ] **Step 6: Confirm the app runs**

Run: `flutter run -d chrome` (or any attached device)
Expected: opens right-to-left in Arabic, grey `#F5F7FA` background, white app bar, Cairo type. Tapping `English` flips the whole app to LTR. Stop and relaunch: it comes back in English.

- [ ] **Step 7: Commit**

```bash
git add lib/features/home/view/home_view.dart test/app/locale_switching_test.dart
git commit -m "Add language toggle proving locale switching end to end"
```

---

## Done when

- `flutter analyze` reports no issues.
- `flutter test` passes: 3 + 3 + 5 + 4 + 4 + 9 + 8 + 2 + 4 + 4 = 46 tests.
- A cold launch with no saved preference on an Arabic or unsupported-locale device opens in Arabic, RTL, with the design's palette and Cairo type.
- The toggle flips the whole app and the choice survives a relaunch.
