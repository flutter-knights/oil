# Design System and App Patterns Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Build oil's token layer, 25-widget core kit, 5-tab shell, debug gallery and the rules that make every later screen a composition of them.

**Architecture:** Styling lives in `ThemeData` component themes (`light_theme.dart`); each kit widget is a thin, constructor-fed layer that picks a variant, size and `AppTone`. The shell is a go_router `StatefulShellRoute.indexedStack` whose every route uses an explicit `MaterialPage`. Every widget is tested in Arabic and English against Flutter's accessibility guidelines.

**Tech Stack:** Flutter 3.44.6 / Dart 3.12.2 · go_router 18 · flutter_bloc · hydrated_bloc · intl · gen-l10n · vendored Cairo and Lucide fonts

**Spec:** `docs/superpowers/specs/2026-09-26-design-system-and-app-patterns-design.md` — read it first; the decisions D1–D13 carry the reasoning this plan assumes.

## Global Constraints

- **No comments** anywhere — code, tests, or Dart samples inside docs. Explain in commit messages.
- **No redundant type annotations**: `children: [`, `(context, state) =>`, `(tester) async`, `final scheme = context.colorScheme;`. Annotate fields, return types and parameters.
- `AppColors` is the only file with a hex literal. No bare `BorderRadius.circular(n)` — use `AppRadii`. No bare padding or gap number in `lib/` — use `AppSpacing`. No `Icons.*` — use `AppIcons`.
- Read colours as `context.colorScheme.x` or `tone.colors.x`, never `Theme.of(context).colorScheme`.
- `ThemeData` sets no `textTheme` and no `fontFamily`. Every text names a `TS` style. Never `.copyWith(fontWeight:)`; `.copyWith(color:)` is expected.
- RTL: `EdgeInsetsDirectional`, `AlignmentDirectional`, `PositionedDirectional`; children in logical order. The only forced direction is `QuantityStepper` (D10).
- Every interactive element has a ≥ 48 × 48 hit area and a semantic label; icon-only controls take a `tooltip`.
- Every `GoRoute` uses `pageBuilder` returning `MaterialPage(key: state.pageKey, child: ...)` (D3).
- Strings via `context.l10n`. New keys go in `lib/l10n/arb/app_ar.arb` (template, with `@key` descriptions) and `app_en.arb`; run `flutter gen-l10n`; commit `lib/l10n/gen/`.
- Imports inside `lib/` are relative, as in the existing code. Tests import `package:oil/...`.
- Tests mirror `lib/` paths. Widget tests loop over `testLocales` and call `expectMeetsGuidelines` from `test/support/pump_app.dart`.
- `flutter analyze` and `flutter test` are clean at the end of every task.
- Every commit message ends with the line `Co-Authored-By: Claude Opus 5.5 (1M context) <noreply@anthropic.com>` and a `Refs #3` line.

## Review Focus

1. **Arabic-Indic digits typed or pasted mid-text** keep the caret where the user put it, not at the end. → Task 6.
2. **A long Arabic title beside a trailing widget at 320 dp** ellipsizes; it never overflows. → Tasks 10 and 11.
3. **Zero and negative money** render `0` and `‏-1,300` (sign on the left in RTL), never `-0` or `1,300-`. → Tasks 5 and 12.
4. **System text scale** grows chips, tiles and the footer instead of clipping or overflowing. → Tasks 9, 13, 25 and 27.
5. **A second snackbar while one is showing** replaces it without an `OverlayEntry` assertion, and a loading footer cannot be tapped twice. → Tasks 24 and 25.

## File Structure

```
assets/fonts/Lucide.ttf, LUCIDE_LICENSE.txt           Task 4
lib/app/config/licenses.dart                           Task 4  registerLicenses()
lib/app/theme/app_colors.dart                          Task 1  + grey400, red200
lib/app/theme/color_scheme.dart                        Task 1  outline → grey400
lib/app/theme/typography_styles.dart                   Task 2  + 5 styles
lib/app/theme/app_spacing.dart, app_tone.dart          Task 3
lib/app/theme/app_icons.dart                           Task 4
lib/app/theme/light_theme.dart                         Task 8  component themes
lib/core/utils/money.dart, app_format.dart             Task 5
lib/core/utils/digits_input_formatter.dart             Task 6
lib/core/error/field_error.dart                        Task 7
lib/core/presentation/utils/enum_localization.dart     Task 7
lib/core/widgets/*.dart                                Tasks 9–26
lib/app/widgets/main_nav_scaffold.dart                 Task 26
lib/app/gallery/gallery_view.dart                      Task 27
lib/app/routes/app_routes.dart, app_router.dart,
  route_error_view.dart                                Task 28
lib/features/{sales,products,debts,settings}/view/     Task 28
lib/features/home/view/home_view.dart                  Task 28  toggle removed
.claude/rules/*.md, CLAUDE.md, .claude/skills/*        Task 29
test/support/contrast.dart                             Task 1
test/support/pump_app.dart                             Task 9
```

---

### Task 1: Control-border contrast

**Files:**
- Create: `test/support/contrast.dart`
- Modify: `test/app/theme/color_contrast_test.dart`, `test/app/theme/app_colors_test.dart`, `lib/app/theme/app_colors.dart`, `lib/app/theme/color_scheme.dart`

**Interfaces:**
- Produces: `contrastRatio(Color a, Color b) -> double` in `test/support/contrast.dart`; `AppColors.grey400` (`#858C99`), `AppColors.red200` (`#F6C4C4`); `lightColorScheme.outline == grey400`, `outlineVariant == grey200`.

- [ ] **Step 1: Extract the contrast helper**

Create `test/support/contrast.dart`:

```dart
import 'dart:ui';

double contrastRatio(Color a, Color b) {
  final la = a.computeLuminance();
  final lb = b.computeLuminance();
  final lighter = la > lb ? la : lb;
  final darker = la > lb ? lb : la;
  return (lighter + 0.05) / (darker + 0.05);
}
```

In `test/app/theme/color_contrast_test.dart`, delete the local `contrastRatio` function and add `import '../../support/contrast.dart';`.

- [ ] **Step 2: Write the failing boundary test**

Append inside `main()` of `test/app/theme/color_contrast_test.dart`, after the existing group:

```dart
  group('control boundaries meet WCAG 1.4.11 (3:1)', () {
    test('outline on a card', () {
      expect(
        contrastRatio(scheme.outline, scheme.surfaceContainer),
        greaterThanOrEqualTo(3.0),
      );
    });

    test('outline on the page', () {
      expect(
        contrastRatio(scheme.outline, scheme.surface),
        greaterThanOrEqualTo(3.0),
      );
    });
  });
```

- [ ] **Step 3: Run it to confirm it fails**

Run: `flutter test test/app/theme/color_contrast_test.dart`
Expected: FAIL — `Actual: <1.24…>` and `<1.15…>`.

- [ ] **Step 4: Add the colours and remap `outline`**

In `lib/app/theme/app_colors.dart`, add `grey400` between `grey500` and `grey200`, and `red200` between `red600` and `red050`:

```dart
  static const Color grey400 = Color(0xFF858C99);
```

```dart
  static const Color red200 = Color(0xFFF6C4C4);
```

In `lib/app/theme/color_scheme.dart`, change:

```dart
  outline: AppColors.grey400,
  outlineVariant: AppColors.grey200,
```

- [ ] **Step 5: Update the palette test**

In `test/app/theme/app_colors_test.dart`, add to the palette test:

```dart
    expect(AppColors.grey400, const Color(0xFF858C99));
    expect(AppColors.red200, const Color(0xFFF6C4C4));
```

and replace `expect(lightColorScheme.outline, AppColors.grey200);` with:

```dart
    expect(lightColorScheme.outline, AppColors.grey400);
    expect(lightColorScheme.outlineVariant, AppColors.grey200);
```

- [ ] **Step 6: Run the theme tests**

Run: `flutter test test/app/theme/`
Expected: PASS.

- [ ] **Step 7: Commit**

```bash
git add test/support/contrast.dart test/app/theme/ lib/app/theme/app_colors.dart lib/app/theme/color_scheme.dart
git commit -m "Give control boundaries a 3:1 outline" -m "grey200 field and search borders were 1.24:1 on white, below WCAG 1.4.11. outline becomes grey400 #858C99 (3.38 on white, 3.15 on the page) and outlineVariant keeps grey200 for cards and dividers, Material 3's own split. red200 #F6C4C4 is sampled from the sale-item error panel for the danger tone border." -m "Refs #3" -m "Co-Authored-By: Claude Opus 5.5 (1M context) <noreply@anthropic.com>"
```

---

### Task 2: Kit type styles

**Files:**
- Modify: `lib/app/theme/typography_styles.dart`, `test/app/theme/typography_styles_test.dart`

**Interfaces:**
- Produces: `TS.bold30`, `TS.bold28`, `TS.bold24`, `TS.bold14`, `TS.regular13` (`TextStyle`).

- [ ] **Step 1: Write the failing test**

In `test/app/theme/typography_styles_test.dart`, add a test:

```dart
  test('kit styles match the design', () {
    expect(TS.bold30.fontSize, 30);
    expect(TS.bold30.height, 1.367);
    expect(TS.bold28.fontSize, 28);
    expect(TS.bold28.height, 1.357);
    expect(TS.bold24.fontSize, 24);
    expect(TS.bold24.height, 1.333);
    expect(TS.bold14.fontSize, 14);
    expect(TS.bold14.fontWeight, FontWeight.w700);
    expect(TS.regular13.fontSize, 13);
    expect(TS.regular13.fontWeight, FontWeight.w400);
    expect(TS.regular13.height, 1.54);
  });
```

and extend the `every style is Cairo` list so its first line reads
`TS.bold30, TS.bold28, TS.bold24, TS.bold22, TS.bold20, TS.bold19, TS.bold18, TS.bold15, TS.bold14, TS.bold13,`
and its last line reads `TS.regular13, TS.regular12, TS.regular11,`.

- [ ] **Step 2: Run it to confirm it fails**

Run: `flutter test test/app/theme/typography_styles_test.dart`
Expected: FAIL — `The getter 'bold30' isn't defined for the type 'TypographyStyles'`.

- [ ] **Step 3: Add the styles**

In `lib/app/theme/typography_styles.dart`, above `bold22`:

```dart
  static final TextStyle bold30 = _cairo(30, FontWeight.w700, 1.367);
  static final TextStyle bold28 = _cairo(28, FontWeight.w700, 1.357);
  static final TextStyle bold24 = _cairo(24, FontWeight.w700, 1.333);
```

between `bold15` and `bold13`:

```dart
  static final TextStyle bold14 = _cairo(14, FontWeight.w700, 1.50);
```

above `regular12`:

```dart
  static final TextStyle regular13 = _cairo(13, FontWeight.w400, 1.54);
```

- [ ] **Step 4: Run it to confirm it passes**

Run: `flutter test test/app/theme/typography_styles_test.dart`
Expected: PASS.

- [ ] **Step 5: Commit**

```bash
git add lib/app/theme/typography_styles.dart test/app/theme/typography_styles_test.dart
git commit -m "Add the five type styles the widget kit needs" -m "bold30, bold28 and bold24 carry the statement, debts and footer totals; bold14 the medium button label; regular13 field and search placeholders. Sizes are fitted to Figma text-box heights against confirmed anchors, since the Figma MCP was rate-limited." -m "Refs #3" -m "Co-Authored-By: Claude Opus 5.5 (1M context) <noreply@anthropic.com>"
```

---

### Task 3: Spacing and tones

**Files:**
- Create: `lib/app/theme/app_spacing.dart`, `lib/app/theme/app_tone.dart`
- Test: `test/app/theme/app_spacing_test.dart`, `test/app/theme/app_tone_test.dart`

**Interfaces:**
- Consumes: `contrastRatio` (Task 1), `AppColors` (Task 1).
- Produces: `AppSpacing.s2 … s20` (`double`); `enum AppTone { neutral, info, success, warning, danger }`; `typedef ToneColors = ({Color color, Color solid, Color container, Color onContainer, Color border})`; extension getter `AppTone.colors -> ToneColors`.

- [ ] **Step 1: Write the failing tests**

Create `test/app/theme/app_spacing_test.dart`:

```dart
import 'package:flutter_test/flutter_test.dart';
import 'package:oil/app/theme/app_spacing.dart';

void main() {
  test('spacing uses the values the design uses', () {
    expect(
      [
        AppSpacing.s2,
        AppSpacing.s4,
        AppSpacing.s6,
        AppSpacing.s8,
        AppSpacing.s10,
        AppSpacing.s12,
        AppSpacing.s14,
        AppSpacing.s16,
        AppSpacing.s20,
      ],
      [2.0, 4.0, 6.0, 8.0, 10.0, 12.0, 14.0, 16.0, 20.0],
    );
  });
}
```

Create `test/app/theme/app_tone_test.dart`:

```dart
import 'package:flutter_test/flutter_test.dart';
import 'package:oil/app/theme/app_colors.dart';
import 'package:oil/app/theme/app_tone.dart';
import 'package:oil/app/theme/color_scheme.dart';

import '../../support/contrast.dart';

void main() {
  for (final tone in AppTone.values) {
    group(tone.name, () {
      final colors = tone.colors;

      test('its text colour reads on white and on the page', () {
        expect(
          contrastRatio(colors.color, AppColors.white),
          greaterThanOrEqualTo(4.5),
        );
        expect(
          contrastRatio(colors.color, AppColors.grey050),
          greaterThanOrEqualTo(4.5),
        );
      });

      test('its container text reads on its container', () {
        expect(
          contrastRatio(colors.onContainer, colors.container),
          greaterThanOrEqualTo(4.5),
        );
      });

      test('white reads on its solid fill', () {
        expect(
          contrastRatio(AppColors.white, colors.solid),
          greaterThanOrEqualTo(4.5),
        );
      });
    });
  }

  test('tones agree with the Material roles they overlap', () {
    const scheme = lightColorScheme;
    expect(AppTone.info.colors.solid, scheme.primary);
    expect(AppTone.info.colors.container, scheme.primaryContainer);
    expect(AppTone.info.colors.onContainer, scheme.onPrimaryContainer);
    expect(AppTone.success.colors.solid, scheme.tertiary);
    expect(AppTone.success.colors.container, scheme.tertiaryContainer);
    expect(AppTone.success.colors.onContainer, scheme.onTertiaryContainer);
    expect(AppTone.danger.colors.solid, scheme.error);
    expect(AppTone.danger.colors.container, scheme.errorContainer);
    expect(AppTone.danger.colors.onContainer, scheme.onErrorContainer);
    expect(AppTone.neutral.colors.border, scheme.outlineVariant);
  });
}
```

- [ ] **Step 2: Run them to confirm they fail**

Run: `flutter test test/app/theme/app_spacing_test.dart test/app/theme/app_tone_test.dart`
Expected: FAIL — `Target of URI doesn't exist: 'package:oil/app/theme/app_spacing.dart'`.

- [ ] **Step 3: Write the implementation**

Create `lib/app/theme/app_spacing.dart`:

```dart
abstract final class AppSpacing {
  static const s2 = 2.0;
  static const s4 = 4.0;
  static const s6 = 6.0;
  static const s8 = 8.0;
  static const s10 = 10.0;
  static const s12 = 12.0;
  static const s14 = 14.0;
  static const s16 = 16.0;
  static const s20 = 20.0;
}
```

Create `lib/app/theme/app_tone.dart`:

```dart
import 'package:flutter/material.dart';

import 'app_colors.dart';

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
    AppTone.info => (
      color: AppColors.blue700,
      solid: AppColors.blue600,
      container: AppColors.blue100,
      onContainer: AppColors.blue700,
      border: AppColors.blue100,
    ),
    AppTone.success => (
      color: AppColors.green700,
      solid: AppColors.green700,
      container: AppColors.green050,
      onContainer: AppColors.grey950,
      border: AppColors.green050,
    ),
    AppTone.warning => (
      color: AppColors.amber700,
      solid: AppColors.amber700,
      container: AppColors.amber050,
      onContainer: AppColors.amber700,
      border: AppColors.amber200,
    ),
    AppTone.danger => (
      color: AppColors.red700,
      solid: AppColors.red600,
      container: AppColors.red050,
      onContainer: AppColors.red700,
      border: AppColors.red200,
    ),
  };
}
```

- [ ] **Step 4: Run them to confirm they pass**

Run: `flutter test test/app/theme/app_spacing_test.dart test/app/theme/app_tone_test.dart`
Expected: PASS, 17 tests.

- [ ] **Step 5: Commit**

```bash
git add lib/app/theme/app_spacing.dart lib/app/theme/app_tone.dart test/app/theme/app_spacing_test.dart test/app/theme/app_tone_test.dart
git commit -m "Add AppSpacing and AppTone" -m "Spacing is named by value like the colour scale and holds only values the design uses; 10 is its most common gap. Each tone resolves to five palette colours whose every text pairing is tested at 4.5:1 and whose overlaps with Material roles are tested equal." -m "Refs #3" -m "Co-Authored-By: Claude Opus 5.5 (1M context) <noreply@anthropic.com>"
```

---

### Task 4: Vendored Lucide icons

**Files:**
- Create: `assets/fonts/Lucide.ttf`, `assets/fonts/LUCIDE_LICENSE.txt`, `lib/app/theme/app_icons.dart`, `lib/app/config/licenses.dart`
- Modify: `pubspec.yaml`, `lib/main.dart`
- Test: `test/app/theme/app_icons_test.dart`, `test/app/config/licenses_test.dart`

**Interfaces:**
- Produces: `AppIcons.{home, sales, products, debts, settings, customers, backup, spreadsheet, warning, restore, share, print, phone, back, forward, add, remove, close, search, success, error, empty}` (`static const IconData`, family `Lucide`); `registerLicenses() -> void`.

- [ ] **Step 1: Vendor the font and licence**

```bash
dart pub cache add lucide_icons_flutter --version 3.1.20
cp ~/.pub-cache/hosted/pub.dev/lucide_icons_flutter-3.1.20/assets/lucide.ttf assets/fonts/Lucide.ttf
curl -fsSL https://raw.githubusercontent.com/lucide-icons/lucide/main/LICENSE -o assets/fonts/LUCIDE_LICENSE.txt
printf '\n\n--- lucide_icons_flutter 3.1.20 (font build) ---\n\n' >> assets/fonts/LUCIDE_LICENSE.txt
cat ~/.pub-cache/hosted/pub.dev/lucide_icons_flutter-3.1.20/LICENSE >> assets/fonts/LUCIDE_LICENSE.txt
```

Check `assets/fonts/LUCIDE_LICENSE.txt` starts with `ISC License`. Verify the codepoints against the font's own table:

```bash
python3 -c "import json,os;c=json.load(open(os.path.expanduser('~/.pub-cache/hosted/pub.dev/lucide_icons_flutter-3.1.20/assets/codepoints.json')));print({k:hex(c[k]) for k in ['house','receipt','package','wallet','sliders-horizontal','users','cloud','file-spreadsheet','triangle-alert','rotate-ccw','share-2','printer','phone','chevron-left','chevron-right','plus','minus','x','search','circle-check','circle-alert','inbox']})"
```

Expected: `house 0xe0f5, receipt 0xe3d3, package 0xe129, wallet 0xe204, sliders-horizontal 0xe29a, users 0xe1a4, cloud 0xe088, file-spreadsheet 0xe326, triangle-alert 0xe193, rotate-ccw 0xe148, share-2 0xe156, printer 0xe141, phone 0xe133, chevron-left 0xe06e, chevron-right 0xe06f, plus 0xe13d, minus 0xe11c, x 0xe1b2, search 0xe151, circle-check 0xe226, circle-alert 0xe077, inbox 0xe0f7`. Stop if any differs.

- [ ] **Step 2: Declare the font and licence**

In `pubspec.yaml`, under `flutter:` → `fonts:`, after the Cairo family:

```yaml
    - family: Lucide
      fonts:
        - asset: assets/fonts/Lucide.ttf
```

and under `flutter:`, after `generate: true`:

```yaml
  assets:
    - assets/fonts/LUCIDE_LICENSE.txt
```

- [ ] **Step 3: Write the failing tests**

Create `test/app/theme/app_icons_test.dart`:

```dart
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:oil/app/theme/app_icons.dart';

const _codepoints = {
  AppIcons.home: 0xe0f5,
  AppIcons.sales: 0xe3d3,
  AppIcons.products: 0xe129,
  AppIcons.debts: 0xe204,
  AppIcons.settings: 0xe29a,
  AppIcons.customers: 0xe1a4,
  AppIcons.backup: 0xe088,
  AppIcons.spreadsheet: 0xe326,
  AppIcons.warning: 0xe193,
  AppIcons.restore: 0xe148,
  AppIcons.share: 0xe156,
  AppIcons.print: 0xe141,
  AppIcons.phone: 0xe133,
  AppIcons.back: 0xe06e,
  AppIcons.forward: 0xe06f,
  AppIcons.add: 0xe13d,
  AppIcons.remove: 0xe11c,
  AppIcons.close: 0xe1b2,
  AppIcons.search: 0xe151,
  AppIcons.success: 0xe226,
  AppIcons.error: 0xe077,
  AppIcons.empty: 0xe0f7,
};

Future<bool> _mirrors(
  WidgetTester tester,
  IconData icon,
  TextDirection direction,
) async {
  await tester.pumpWidget(
    Directionality(textDirection: direction, child: Icon(icon)),
  );
  return find
      .descendant(of: find.byType(Icon), matching: find.byType(Transform))
      .evaluate()
      .isNotEmpty;
}

void main() {
  test('every icon is a Lucide glyph from the app font', () {
    for (final MapEntry(key: icon, value: codepoint) in _codepoints.entries) {
      expect(icon.codePoint, codepoint);
      expect(icon.fontFamily, 'Lucide');
      expect(icon.fontPackage, isNull);
    }
  });

  for (final (name, icon) in [
    ('back', AppIcons.back),
    ('forward', AppIcons.forward),
  ]) {
    testWidgets('$name mirrors in Arabic and not in English', (tester) async {
      expect(await _mirrors(tester, icon, TextDirection.rtl), isTrue);
      expect(await _mirrors(tester, icon, TextDirection.ltr), isFalse);
    });
  }

  testWidgets('restore keeps its direction in Arabic', (tester) async {
    expect(
      await _mirrors(tester, AppIcons.restore, TextDirection.rtl),
      isFalse,
    );
  });
}
```

Create `test/app/config/licenses_test.dart`:

```dart
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:oil/app/config/licenses.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('the Lucide licence is registered', () async {
    LicenseRegistry.reset();
    registerLicenses();

    final entries = await LicenseRegistry.licenses.toList();
    final lucide = entries.singleWhere(
      (entry) => entry.packages.contains('Lucide'),
    );

    expect(
      lucide.paragraphs.map((paragraph) => paragraph.text).join('\n'),
      contains('ISC License'),
    );
  });
}
```

- [ ] **Step 4: Run them to confirm they fail**

Run: `flutter test test/app/theme/app_icons_test.dart test/app/config/licenses_test.dart`
Expected: FAIL — `Target of URI doesn't exist: 'package:oil/app/theme/app_icons.dart'`.

- [ ] **Step 5: Write the implementation**

Create `lib/app/theme/app_icons.dart`:

```dart
import 'package:flutter/widgets.dart';

abstract final class AppIcons {
  static const _family = 'Lucide';

  static const IconData home = IconData(0xe0f5, fontFamily: _family);
  static const IconData sales = IconData(0xe3d3, fontFamily: _family);
  static const IconData products = IconData(0xe129, fontFamily: _family);
  static const IconData debts = IconData(0xe204, fontFamily: _family);
  static const IconData settings = IconData(0xe29a, fontFamily: _family);
  static const IconData customers = IconData(0xe1a4, fontFamily: _family);
  static const IconData backup = IconData(0xe088, fontFamily: _family);
  static const IconData spreadsheet = IconData(0xe326, fontFamily: _family);
  static const IconData warning = IconData(0xe193, fontFamily: _family);
  static const IconData restore = IconData(0xe148, fontFamily: _family);
  static const IconData share = IconData(0xe156, fontFamily: _family);
  static const IconData print = IconData(0xe141, fontFamily: _family);
  static const IconData phone = IconData(0xe133, fontFamily: _family);
  static const IconData back = IconData(
    0xe06e,
    fontFamily: _family,
    matchTextDirection: true,
  );
  static const IconData forward = IconData(
    0xe06f,
    fontFamily: _family,
    matchTextDirection: true,
  );
  static const IconData add = IconData(0xe13d, fontFamily: _family);
  static const IconData remove = IconData(0xe11c, fontFamily: _family);
  static const IconData close = IconData(0xe1b2, fontFamily: _family);
  static const IconData search = IconData(0xe151, fontFamily: _family);
  static const IconData success = IconData(0xe226, fontFamily: _family);
  static const IconData error = IconData(0xe077, fontFamily: _family);
  static const IconData empty = IconData(0xe0f7, fontFamily: _family);
}
```

Create `lib/app/config/licenses.dart`:

```dart
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

void registerLicenses() {
  LicenseRegistry.addLicense(() async* {
    final text = await rootBundle.loadString(
      'assets/fonts/LUCIDE_LICENSE.txt',
    );
    yield LicenseEntryWithLineBreaks(const ['Lucide'], text);
  });
}
```

In `lib/main.dart`, add `import 'app/config/licenses.dart';` and call `registerLicenses();` on the line after `WidgetsFlutterBinding.ensureInitialized();`.

- [ ] **Step 6: Run the tests and a release build check**

Run: `flutter test test/app/theme/app_icons_test.dart test/app/config/licenses_test.dart test/main_compiles_test.dart`
Expected: PASS.

Run: `flutter build apk --release --target-platform android-arm64 2>&1 | grep -i "tree-shak\|Lucide\|error"`
Expected: a line reporting `Lucide.ttf` reduced by tree-shaking (for example `Font asset "Lucide.ttf" was tree-shaken, reducing it from 895860 to …`) and no error. If the Android toolchain is unavailable, run `flutter build web --release` and expect the same line.

- [ ] **Step 7: Commit**

```bash
git add assets/fonts/Lucide.ttf assets/fonts/LUCIDE_LICENSE.txt pubspec.yaml lib/app/theme/app_icons.dart lib/app/config/licenses.dart lib/main.dart test/app/theme/app_icons_test.dart test/app/config/licenses_test.dart
git commit -m "Vendor the Lucide icon font behind AppIcons" -m "The lucide_icons_flutter package ships six variable-weight fonts that icon tree-shaking cannot subset, about 2.9 MB in a release build. Only lucide.ttf is vendored, every AppIcons entry is const so the release build keeps only the glyphs used, and back/forward set matchTextDirection so they mirror in Arabic. The ISC licence ships with the font and is registered with LicenseRegistry." -m "Refs #3" -m "Co-Authored-By: Claude Opus 5.5 (1M context) <noreply@anthropic.com>"
```

---

### Task 5: Money and money formatting

**Files:**
- Create: `lib/core/utils/money.dart`
- Modify: `lib/core/utils/app_format.dart`, `test/core/utils/app_format_test.dart`
- Test: `test/core/utils/money_test.dart`

**Interfaces:**
- Produces: `final class Money implements Comparable<Money>` with `const Money(int piasters)`, `const Money.pounds(int pounds)`, `static const zero`, `piasters`, `isNegative`, `isZero`, `+`, `-`, unary `-`, `compareTo`, value equality; `AppFormat.money(Money) -> String`; `AppFormat.isolate(String) -> String`.

- [ ] **Step 1: Write the failing tests**

Create `test/core/utils/money_test.dart`:

```dart
import 'package:flutter_test/flutter_test.dart';
import 'package:oil/core/utils/money.dart';

void main() {
  test('pounds convert to piasters', () {
    expect(const Money.pounds(12).piasters, 1200);
  });

  test('adds, subtracts and negates in piasters', () {
    expect(const Money(150) + const Money(50), const Money(200));
    expect(const Money(150) - const Money(200), const Money(-50));
    expect(-const Money(150), const Money(-150));
  });

  test('orders by amount', () {
    expect(const Money(100).compareTo(const Money(200)), lessThan(0));
    expect(
      [const Money(300), const Money(100)]..sort(),
      [const Money(100), const Money(300)],
    );
  });

  test('reports sign and zero', () {
    expect(const Money(-1).isNegative, isTrue);
    expect(const Money(1).isNegative, isFalse);
    expect(Money.zero.isZero, isTrue);
  });

  test('equal amounts are equal and hash alike', () {
    expect(const Money(250), const Money(250));
    expect(const Money(250).hashCode, const Money(250).hashCode);
  });
}
```

In `test/core/utils/app_format_test.dart`, add `import 'package:oil/core/utils/money.dart';` and these groups inside `main()`:

```dart
  group('money', () {
    test('whole pounds drop the fraction', () {
      expect(AppFormat.money(const Money.pounds(12400)), '12,400');
      expect(AppFormat.money(Money.zero), '0');
    });

    test('piasters keep two decimals', () {
      expect(AppFormat.money(const Money(36750)), '367.50');
      expect(AppFormat.money(const Money(5)), '0.05');
    });

    test('a negative keeps its sign first under RTL', () {
      expect(AppFormat.money(const Money.pounds(-1300)), '‎-1,300');
      expect(AppFormat.money(const Money(-50)), '‎-0.50');
    });
  });

  group('isolate', () {
    test('wraps user text in first-strong isolates', () {
      expect(
        AppFormat.isolate('Castrol GTX 20W-50'),
        '⁨Castrol GTX 20W-50⁩',
      );
    });
  });
```

- [ ] **Step 2: Run them to confirm they fail**

Run: `flutter test test/core/utils/money_test.dart test/core/utils/app_format_test.dart`
Expected: FAIL — `Target of URI doesn't exist: 'package:oil/core/utils/money.dart'`.

- [ ] **Step 3: Write the implementation**

Create `lib/core/utils/money.dart`:

```dart
final class Money implements Comparable<Money> {
  final int piasters;

  const Money(this.piasters);

  const Money.pounds(int pounds) : piasters = pounds * 100;

  static const zero = Money(0);

  bool get isNegative => piasters < 0;

  bool get isZero => piasters == 0;

  Money operator +(Money other) => Money(piasters + other.piasters);

  Money operator -(Money other) => Money(piasters - other.piasters);

  Money operator -() => Money(-piasters);

  @override
  int compareTo(Money other) => piasters.compareTo(other.piasters);

  @override
  bool operator ==(Object other) => other is Money && other.piasters == piasters;

  @override
  int get hashCode => piasters.hashCode;

  @override
  String toString() => 'Money($piasters)';
}
```

In `lib/core/utils/app_format.dart`, add `import 'money.dart';` and these members:

```dart
  static final _wholeMoney = NumberFormat('#,##0', 'en');
  static final _fractionMoney = NumberFormat('#,##0.00', 'en');

  static String money(Money value) {
    final pounds = value.piasters.abs() / 100;
    final text = value.piasters % 100 == 0
        ? _wholeMoney.format(pounds)
        : _fractionMoney.format(pounds);
    return value.isNegative ? '‎-$text' : text;
  }

  static String isolate(String value) => '⁨$value⁩';
```

- [ ] **Step 4: Run them to confirm they pass**

Run: `flutter test test/core/utils/`
Expected: PASS.

- [ ] **Step 5: Commit**

```bash
git add lib/core/utils/money.dart lib/core/utils/app_format.dart test/core/utils/money_test.dart test/core/utils/app_format_test.dart
git commit -m "Add Money and AppFormat.money/isolate" -m "Money is integer piasters so no double touches an amount. AppFormat.money drops .00, keeps piasters, and prefixes negatives with U+200E so the sign stays on the left in RTL. isolate wraps Latin product names in U+2068/U+2069 so they keep their order inside Arabic text." -m "Refs #3" -m "Co-Authored-By: Claude Opus 5.5 (1M context) <noreply@anthropic.com>"
```

---

### Task 6: Arabic-Indic digit input

**Files:**
- Create: `lib/core/utils/digits_input_formatter.dart`
- Test: `test/core/utils/digits_input_formatter_test.dart`

**Interfaces:**
- Produces: `class DigitsInputFormatter extends TextInputFormatter` with `const DigitsInputFormatter({bool decimal = false, int maxDecimals = 2})` and `static String normalizeDigits(String input)`.

- [ ] **Step 1: Write the failing test**

Create `test/core/utils/digits_input_formatter_test.dart`:

```dart
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:oil/core/utils/digits_input_formatter.dart';

TextEditingValue _type(
  DigitsInputFormatter formatter,
  String text, {
  int? cursor,
  String before = '',
}) {
  return formatter.formatEditUpdate(
    TextEditingValue(text: before),
    TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: cursor ?? text.length),
    ),
  );
}

void main() {
  const integer = DigitsInputFormatter();
  const decimal = DigitsInputFormatter(decimal: true);

  test('Arabic-Indic and Persian digits become ASCII', () {
    expect(_type(integer, '١٢٣').text, '123');
    expect(_type(integer, '۱۲').text, '12');
  });

  test('the Arabic thousands separator and spaces are dropped', () {
    expect(_type(integer, '١٬٥٠٠').text, '1500');
    expect(_type(integer, '1 500').text, '1500');
  });

  test('the Arabic decimal separator and a comma mean a decimal point', () {
    expect(_type(decimal, '١٫٥').text, '1.5');
    expect(_type(decimal, '1,5').text, '1.5');
  });

  test('an edit that is not a number is rejected', () {
    expect(_type(integer, '12a', before: '12').text, '12');
    expect(_type(integer, '1.5', before: '1').text, '1');
    expect(_type(decimal, '1.555', before: '1.55').text, '1.55');
  });

  test('the caret stays where the user typed', () {
    final value = _type(integer, '1٬2٣4', cursor: 3);
    expect(value.text, '1234');
    expect(value.selection.baseOffset, 2);
  });

  test('normalizeDigits keeps everything but digits as typed', () {
    expect(
      DigitsInputFormatter.normalizeDigits('فاتورة ١٠٤٢'),
      'فاتورة 1042',
    );
  });
}
```

- [ ] **Step 2: Run it to confirm it fails**

Run: `flutter test test/core/utils/digits_input_formatter_test.dart`
Expected: FAIL — `Target of URI doesn't exist`.

- [ ] **Step 3: Write the implementation**

Create `lib/core/utils/digits_input_formatter.dart`:

```dart
import 'package:flutter/services.dart';

class DigitsInputFormatter extends TextInputFormatter {
  final bool decimal;
  final int maxDecimals;

  const DigitsInputFormatter({this.decimal = false, this.maxDecimals = 2});

  static String normalizeDigits(String input) {
    final buffer = StringBuffer();
    for (final rune in input.runes) {
      if (rune >= 0x0660 && rune <= 0x0669) {
        buffer.writeCharCode(0x30 + rune - 0x0660);
      } else if (rune >= 0x06F0 && rune <= 0x06F9) {
        buffer.writeCharCode(0x30 + rune - 0x06F0);
      } else {
        buffer.writeCharCode(rune);
      }
    }
    return buffer.toString();
  }

  String _normalize(String input) {
    final digits = normalizeDigits(
      input,
    ).replaceAll('٬', '').replaceAll(' ', '');
    return decimal
        ? digits.replaceAll('٫', '.').replaceAll(',', '.')
        : digits;
  }

  RegExp get _pattern => decimal
      ? RegExp('^\\d*(\\.\\d{0,$maxDecimals})?\$')
      : RegExp(r'^\d*$');

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final text = _normalize(newValue.text);
    if (!_pattern.hasMatch(text)) return oldValue;
    final cursor = newValue.selection.isValid
        ? newValue.selection.end
        : newValue.text.length;
    final offset = _normalize(newValue.text.substring(0, cursor)).length;
    return TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: offset),
    );
  }
}
```

- [ ] **Step 4: Run it to confirm it passes**

Run: `flutter test test/core/utils/digits_input_formatter_test.dart`
Expected: PASS, 6 tests.

- [ ] **Step 5: Commit**

```bash
git add lib/core/utils/digits_input_formatter.dart test/core/utils/digits_input_formatter_test.dart
git commit -m "Normalise Arabic-Indic digits typed into numeric fields" -m "Egyptian keyboards type ٠-٩, ٫ and ٬, which int.tryParse rejects. The formatter maps them to ASCII, treats ٫ and a comma as the decimal point, caps decimals, rejects non-numbers and keeps the caret where the user typed. The spec's no-transliteration decision covered output only." -m "Refs #3" -m "Co-Authored-By: Claude Opus 5.5 (1M context) <noreply@anthropic.com>"
```

---

### Task 7: Kit strings and field errors

**Files:**
- Create: `lib/core/error/field_error.dart`, `lib/core/presentation/utils/enum_localization.dart`
- Modify: `lib/l10n/arb/app_ar.arb`, `lib/l10n/arb/app_en.arb`, `lib/l10n/gen/*` (generated)
- Test: `test/core/presentation/utils/enum_localization_test.dart`

**Interfaces:**
- Produces: l10n getters `retry`, `searchHint`, `clear`, `optional`, `loading`, `genericError`, `emptyTitle`, `currencySymbol`, `fieldRequired`, `fieldInvalidNumber`, `settingsGallery`, `increase`, `decrease` and method `moneySemantics(String amount)`; `enum FieldError { required, invalidNumber }`; extension method `FieldError.localized(AppLocalizations l10n) -> String`.

- [ ] **Step 1: Write the failing test**

Create `test/core/presentation/utils/enum_localization_test.dart`:

```dart
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:oil/core/error/field_error.dart';
import 'package:oil/core/presentation/utils/enum_localization.dart';
import 'package:oil/l10n/gen/app_localizations.dart';

void main() {
  test('field errors localize in Arabic', () {
    final l10n = lookupAppLocalizations(const Locale('ar'));
    expect(FieldError.required.localized(l10n), 'مطلوب');
    expect(FieldError.invalidNumber.localized(l10n), 'رقم مش صحيح');
  });

  test('field errors localize in English', () {
    final l10n = lookupAppLocalizations(const Locale('en'));
    expect(FieldError.required.localized(l10n), 'Required');
    expect(FieldError.invalidNumber.localized(l10n), 'Enter a valid number');
  });

  test('money is spoken with the currency name', () {
    expect(
      lookupAppLocalizations(const Locale('ar')).moneySemantics('12,400'),
      '12,400 جنيه',
    );
    expect(
      lookupAppLocalizations(const Locale('en')).moneySemantics('12,400'),
      '12,400 pounds',
    );
  });
}
```

- [ ] **Step 2: Run it to confirm it fails**

Run: `flutter test test/core/presentation/utils/enum_localization_test.dart`
Expected: FAIL — `Target of URI doesn't exist: 'package:oil/core/error/field_error.dart'`.

- [ ] **Step 3: Add the strings**

In `lib/l10n/arb/app_ar.arb`, after the `@languageEnglish` entry (add a comma after it):

```json
  "retry": "حاول تاني",
  "@retry": { "description": "Button that retries a failed load" },
  "searchHint": "ابحث",
  "@searchHint": { "description": "Default placeholder of a search field" },
  "clear": "مسح",
  "@clear": { "description": "Tooltip of the button that clears a search field" },
  "optional": "اختياري",
  "@optional": { "description": "Chip beside the label of an optional form field" },
  "loading": "جاري التحميل",
  "@loading": { "description": "Screen-reader label of a loading spinner" },
  "genericError": "حصلت مشكلة، حاول تاني",
  "@genericError": { "description": "Message shown when an operation fails for an unknown reason" },
  "emptyTitle": "لسه مفيش حاجة هنا",
  "@emptyTitle": { "description": "Title of an empty list or screen" },
  "currencySymbol": "ج.م",
  "@currencySymbol": { "description": "Symbol shown after money amounts until the currency setting exists" },
  "moneySemantics": "{amount} جنيه",
  "@moneySemantics": {
    "description": "How a screen reader speaks a money amount",
    "placeholders": { "amount": { "type": "String", "example": "12,400" } }
  },
  "fieldRequired": "مطلوب",
  "@fieldRequired": { "description": "Error under an empty required field, also spoken after a required label" },
  "fieldInvalidNumber": "رقم مش صحيح",
  "@fieldInvalidNumber": { "description": "Error under a numeric field that does not hold a number" },
  "settingsGallery": "معرض المكونات",
  "@settingsGallery": { "description": "Debug-only settings row that opens the widget gallery" },
  "increase": "زوّد",
  "@increase": { "description": "Tooltip of a stepper's plus button" },
  "decrease": "قلّل",
  "@decrease": { "description": "Tooltip of a stepper's minus button" }
```

In `lib/l10n/arb/app_en.arb`, after `languageEnglish` (add a comma after it):

```json
  "retry": "Try again",
  "searchHint": "Search",
  "clear": "Clear",
  "optional": "Optional",
  "loading": "Loading",
  "genericError": "Something went wrong. Try again.",
  "emptyTitle": "Nothing here yet",
  "currencySymbol": "EGP",
  "moneySemantics": "{amount} pounds",
  "fieldRequired": "Required",
  "fieldInvalidNumber": "Enter a valid number",
  "settingsGallery": "Widget gallery",
  "increase": "Increase",
  "decrease": "Decrease"
```

Run: `flutter gen-l10n`
Expected: no output, and `lib/l10n/gen/app_localizations.dart` gains the getters.

- [ ] **Step 4: Write the implementation**

Create `lib/core/error/field_error.dart`:

```dart
enum FieldError { required, invalidNumber }
```

Create `lib/core/presentation/utils/enum_localization.dart`:

```dart
import '../../../l10n/gen/app_localizations.dart';
import '../../error/field_error.dart';

extension FieldErrorLocalization on FieldError {
  String localized(AppLocalizations l10n) => switch (this) {
    FieldError.required => l10n.fieldRequired,
    FieldError.invalidNumber => l10n.fieldInvalidNumber,
  };
}
```

- [ ] **Step 5: Run the tests**

Run: `flutter test test/core/presentation/utils/enum_localization_test.dart test/l10n/`
Expected: PASS.

- [ ] **Step 6: Commit**

```bash
git add lib/l10n/ lib/core/error/field_error.dart lib/core/presentation/utils/enum_localization.dart test/core/presentation/utils/enum_localization_test.dart
git commit -m "Add the kit's strings and a localizable FieldError" -m "FieldError is pure Dart so a Cubit can emit it; the View localizes it through enum_localization.dart, which takes AppLocalizations because gen-l10n has no global accessor. currencySymbol stands in until the currency setting exists." -m "Refs #3" -m "Co-Authored-By: Claude Opus 5.5 (1M context) <noreply@anthropic.com>"
```

---

### Task 8: Component themes

**Files:**
- Modify: `lib/app/theme/light_theme.dart`, `test/app/theme/light_theme_test.dart`

**Interfaces:**
- Consumes: `TS` (Task 2), `AppSpacing` (Task 3), `lightColorScheme` (Task 1).
- Produces: `lightTheme` with `appBarTheme` (`toolbarHeight` 58, bottom border), `filledButtonTheme`, `outlinedButtonTheme`, `textButtonTheme`, `iconButtonTheme`, `inputDecorationTheme`, `navigationBarTheme`, `bottomSheetTheme`, `progressIndicatorTheme`.

- [ ] **Step 1: Write the failing tests**

Append to `main()` in `test/app/theme/light_theme_test.dart`:

```dart
  test('component text slots name Cairo styles', () {
    final none = <WidgetState>{};
    expect(
      lightTheme.filledButtonTheme.style!.textStyle!.resolve(none)!.fontFamily,
      'Cairo',
    );
    expect(
      lightTheme.outlinedButtonTheme.style!.textStyle!
          .resolve(none)!
          .fontFamily,
      'Cairo',
    );
    expect(
      lightTheme.textButtonTheme.style!.textStyle!.resolve(none)!.fontFamily,
      'Cairo',
    );
    expect(lightTheme.inputDecorationTheme.hintStyle!.fontFamily, 'Cairo');
    expect(
      lightTheme.navigationBarTheme.labelTextStyle!.resolve(none)!.fontFamily,
      'Cairo',
    );
    expect(lightTheme.appBarTheme.titleTextStyle!.fontFamily, 'Cairo');
  });

  test('buttons keep a 48 dp tap target', () {
    for (final style in [
      lightTheme.filledButtonTheme.style!,
      lightTheme.outlinedButtonTheme.style!,
      lightTheme.textButtonTheme.style!,
      lightTheme.iconButtonTheme.style!,
    ]) {
      expect(style.tapTargetSize, MaterialTapTargetSize.padded);
    }
  });

  test('fields have a 3:1 boundary and a 48 dp height', () {
    final input = lightTheme.inputDecorationTheme;
    expect(
      (input.enabledBorder! as OutlineInputBorder).borderSide.color,
      AppColors.grey400,
    );
    expect(
      (input.focusedBorder! as OutlineInputBorder).borderSide.color,
      AppColors.blue600,
    );
    expect(input.constraints!.minHeight, 48);
  });

  test('the navigation bar draws no indicator and no ripple', () {
    final nav = lightTheme.navigationBarTheme;
    expect(nav.height, 72);
    expect(nav.indicatorColor, Colors.transparent);
    expect(nav.overlayColor!.resolve({WidgetState.pressed}), Colors.transparent);
  });

  test('the app bar has one height and a bottom border', () {
    expect(lightTheme.appBarTheme.toolbarHeight, 58);
    expect(lightTheme.appBarTheme.shape, isA<Border>());
  });
```

- [ ] **Step 2: Run them to confirm they fail**

Run: `flutter test test/app/theme/light_theme_test.dart`
Expected: FAIL — `Null check operator used on a null value` in the first new test.

- [ ] **Step 3: Write the implementation**

Replace `lib/app/theme/light_theme.dart`:

```dart
import 'package:flutter/material.dart';

import 'app_colors.dart';
import 'app_radii.dart';
import 'app_spacing.dart';
import 'color_scheme.dart';
import 'typography_styles.dart';

final _buttonShape = RoundedRectangleBorder(
  borderRadius: BorderRadius.circular(AppRadii.button),
);

const _buttonPadding = EdgeInsetsDirectional.symmetric(
  horizontal: AppSpacing.s16,
);

OutlineInputBorder _inputBorder(Color color, [double width = 1]) {
  return OutlineInputBorder(
    borderRadius: BorderRadius.circular(AppRadii.field),
    borderSide: BorderSide(color: color, width: width),
  );
}

final ThemeData lightTheme = ThemeData(
  useMaterial3: true,
  colorScheme: lightColorScheme,
  scaffoldBackgroundColor: lightColorScheme.surface,
  appBarTheme: AppBarThemeData(
    backgroundColor: AppColors.white,
    foregroundColor: AppColors.grey950,
    surfaceTintColor: Colors.transparent,
    elevation: 0,
    scrolledUnderElevation: 0,
    centerTitle: false,
    toolbarHeight: 58,
    titleTextStyle: TS.bold19.copyWith(color: AppColors.grey950),
    shape: Border(bottom: BorderSide(color: lightColorScheme.outlineVariant)),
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
  filledButtonTheme: FilledButtonThemeData(
    style: FilledButton.styleFrom(
      textStyle: TS.bold13,
      padding: _buttonPadding,
      shape: _buttonShape,
      minimumSize: const Size(0, 40),
      tapTargetSize: MaterialTapTargetSize.padded,
    ),
  ),
  outlinedButtonTheme: OutlinedButtonThemeData(
    style: OutlinedButton.styleFrom(
      backgroundColor: AppColors.white,
      foregroundColor: AppColors.grey950,
      side: BorderSide(color: lightColorScheme.outline),
      textStyle: TS.bold13,
      padding: _buttonPadding,
      shape: _buttonShape,
      minimumSize: const Size(0, 40),
      tapTargetSize: MaterialTapTargetSize.padded,
    ),
  ),
  textButtonTheme: TextButtonThemeData(
    style: TextButton.styleFrom(
      foregroundColor: lightColorScheme.primary,
      textStyle: TS.bold13,
      padding: const EdgeInsetsDirectional.symmetric(horizontal: AppSpacing.s8),
      shape: _buttonShape,
      minimumSize: const Size(0, 40),
      tapTargetSize: MaterialTapTargetSize.padded,
    ),
  ),
  iconButtonTheme: IconButtonThemeData(
    style: IconButton.styleFrom(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadii.field),
      ),
      tapTargetSize: MaterialTapTargetSize.padded,
    ),
  ),
  inputDecorationTheme: InputDecorationThemeData(
    filled: true,
    fillColor: AppColors.white,
    constraints: const BoxConstraints(minHeight: 48),
    contentPadding: const EdgeInsetsDirectional.symmetric(
      horizontal: AppSpacing.s12,
      vertical: AppSpacing.s12,
    ),
    hintStyle: TS.regular13.copyWith(color: lightColorScheme.onSurfaceVariant),
    helperStyle: TS.regular11.copyWith(
      color: lightColorScheme.onSurfaceVariant,
    ),
    errorStyle: TS.regular11.copyWith(color: lightColorScheme.error),
    prefixIconColor: lightColorScheme.onSurfaceVariant,
    suffixIconColor: lightColorScheme.onSurfaceVariant,
    border: _inputBorder(lightColorScheme.outline),
    enabledBorder: _inputBorder(lightColorScheme.outline),
    focusedBorder: _inputBorder(lightColorScheme.primary, 1.5),
    errorBorder: _inputBorder(lightColorScheme.error),
    focusedErrorBorder: _inputBorder(lightColorScheme.error, 1.5),
    disabledBorder: _inputBorder(lightColorScheme.outlineVariant),
  ),
  navigationBarTheme: NavigationBarThemeData(
    height: 72,
    backgroundColor: AppColors.white,
    elevation: 0,
    surfaceTintColor: Colors.transparent,
    indicatorColor: Colors.transparent,
    overlayColor: const WidgetStatePropertyAll(Colors.transparent),
    labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
    labelTextStyle: WidgetStateProperty.resolveWith(
      (states) => states.contains(WidgetState.selected)
          ? TS.semi11.copyWith(color: lightColorScheme.primary)
          : TS.medium11.copyWith(color: lightColorScheme.onSurfaceVariant),
    ),
    iconTheme: WidgetStateProperty.resolveWith(
      (states) => IconThemeData(
        size: 22,
        color: states.contains(WidgetState.selected)
            ? lightColorScheme.primary
            : lightColorScheme.onSurfaceVariant,
      ),
    ),
  ),
  bottomSheetTheme: const BottomSheetThemeData(
    backgroundColor: AppColors.white,
    modalBackgroundColor: AppColors.white,
    surfaceTintColor: Colors.transparent,
    showDragHandle: false,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadii.card)),
    ),
  ),
  progressIndicatorTheme: const ProgressIndicatorThemeData(
    color: AppColors.blue600,
    linearTrackColor: AppColors.grey200,
  ),
);
```

- [ ] **Step 4: Run the theme tests and the suite**

Run: `flutter test test/app/`
Expected: PASS, including #2's `sets no textTheme font family` test.

- [ ] **Step 5: Commit**

```bash
git add lib/app/theme/light_theme.dart test/app/theme/light_theme_test.dart
git commit -m "Theme buttons, fields, the navigation bar and sheets" -m "Styling lives in component themes so kit widgets stay thin (spec D1). Every text slot names a TS style because ThemeData sets no textTheme. Buttons pad their tap target to 48, fields get the 3:1 grey400 boundary and a 48 minimum height, and the navigation bar drops its indicator and its pill-shaped ripple as the design does." -m "Refs #3" -m "Co-Authored-By: Claude Opus 5.5 (1M context) <noreply@anthropic.com>"
```

---

### Task 9: Test support and `CustomBadge`

**Files:**
- Create: `test/support/pump_app.dart`, `lib/core/widgets/custom_badge.dart`
- Test: `test/core/widgets/custom_badge_test.dart`

**Interfaces:**
- Produces: `testLocales` (`List<Locale>`), `testApp(Widget child, {Locale locale, bool framed, double textScale}) -> Widget`, `expectMeetsGuidelines(WidgetTester, {bool contrast}) -> Future<void>`; `CustomBadge({required String text, required AppTone tone, bool solid = false, IconData? icon})`.

- [ ] **Step 1: Write the test support**

Create `test/support/pump_app.dart`:

```dart
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:oil/app/theme/light_theme.dart';
import 'package:oil/core/constants/app_locales.dart';
import 'package:oil/l10n/gen/app_localizations.dart';

const testLocales = AppLocales.all;

Widget testApp(
  Widget child, {
  Locale locale = AppLocales.arabic,
  bool framed = true,
  double textScale = 1,
}) {
  return MaterialApp(
    locale: locale,
    supportedLocales: AppLocales.all,
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    theme: lightTheme,
    builder: (context, app) => MediaQuery(
      data: MediaQuery.of(
        context,
      ).copyWith(textScaler: TextScaler.linear(textScale)),
      child: app!,
    ),
    home: framed
        ? Scaffold(
            body: SafeArea(
              child: Padding(
                padding: const EdgeInsetsDirectional.all(16),
                child: Align(
                  alignment: AlignmentDirectional.topStart,
                  child: child,
                ),
              ),
            ),
          )
        : child,
  );
}

Future<void> expectMeetsGuidelines(
  WidgetTester tester, {
  bool contrast = true,
}) async {
  await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
  await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
  await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
  if (contrast) {
    await expectLater(tester, meetsGuideline(textContrastGuideline));
  }
}
```

- [ ] **Step 2: Write the failing test**

Create `test/core/widgets/custom_badge_test.dart`:

```dart
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:oil/app/theme/app_colors.dart';
import 'package:oil/app/theme/app_tone.dart';
import 'package:oil/core/widgets/custom_badge.dart';

import '../../support/pump_app.dart';

BoxDecoration _decoration(WidgetTester tester) {
  final box = tester.widget<Container>(
    find.descendant(
      of: find.byType(CustomBadge),
      matching: find.byType(Container),
    ),
  );
  return box.decoration! as BoxDecoration;
}

void main() {
  for (final locale in testLocales) {
    group(locale.languageCode, () {
      testWidgets('a soft badge uses the tone container', (tester) async {
        await tester.pumpWidget(
          testApp(
            const CustomBadge(text: 'الحد 3', tone: AppTone.danger),
            locale: locale,
          ),
        );

        expect(_decoration(tester).color, AppColors.red050);
        expect(
          tester.widget<Text>(find.text('الحد 3')).style!.color,
          AppColors.red700,
        );
      });

      testWidgets('a solid badge is white on the tone fill', (tester) async {
        await tester.pumpWidget(
          testApp(
            const CustomBadge(text: 'بالسالب', tone: AppTone.danger, solid: true),
            locale: locale,
          ),
        );

        expect(_decoration(tester).color, AppColors.red600);
        expect(
          tester.widget<Text>(find.text('بالسالب')).style!.color,
          AppColors.white,
        );
      });

      testWidgets('every tone is readable', (tester) async {
        await tester.pumpWidget(
          testApp(
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final tone in AppTone.values) ...[
                  CustomBadge(text: tone.name, tone: tone),
                  CustomBadge(text: tone.name, tone: tone, solid: true),
                ],
              ],
            ),
            locale: locale,
          ),
        );

        await expectMeetsGuidelines(tester);
      });
    });
  }

  testWidgets('a badge grows with text scale instead of clipping', (
    tester,
  ) async {
    await tester.pumpWidget(
      testApp(
        const CustomBadge(text: 'آجل', tone: AppTone.warning),
        textScale: 2,
      ),
    );

    expect(tester.getSize(find.byType(CustomBadge)).height, greaterThan(20));
    expect(tester.takeException(), isNull);
  });
}
```

- [ ] **Step 3: Run it to confirm it fails**

Run: `flutter test test/core/widgets/custom_badge_test.dart`
Expected: FAIL — `Target of URI doesn't exist: 'package:oil/core/widgets/custom_badge.dart'`.

- [ ] **Step 4: Write the implementation**

Create `lib/core/widgets/custom_badge.dart`:

```dart
import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_radii.dart';
import '../../app/theme/app_spacing.dart';
import '../../app/theme/app_tone.dart';
import '../../app/theme/typography_styles.dart';

class CustomBadge extends StatelessWidget {
  final String text;
  final AppTone tone;
  final bool solid;
  final IconData? icon;

  const CustomBadge({
    super.key,
    required this.text,
    required this.tone,
    this.solid = false,
    this.icon,
  });

  @override
  Widget build(BuildContext context) {
    final colors = tone.colors;
    final foreground = solid ? AppColors.white : colors.onContainer;
    return Container(
      constraints: const BoxConstraints(minHeight: 20),
      padding: const EdgeInsetsDirectional.symmetric(
        horizontal: AppSpacing.s8,
        vertical: AppSpacing.s2,
      ),
      decoration: BoxDecoration(
        color: solid ? colors.solid : colors.container,
        borderRadius: BorderRadius.circular(AppRadii.pill),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        spacing: AppSpacing.s4,
        children: [
          if (icon != null) Icon(icon, size: 12, color: foreground),
          Text(text, style: TS.semi11.copyWith(color: foreground)),
        ],
      ),
    );
  }
}
```

- [ ] **Step 5: Run it to confirm it passes**

Run: `flutter test test/core/widgets/custom_badge_test.dart`
Expected: PASS, 7 tests.

- [ ] **Step 6: Commit**

```bash
git add test/support/pump_app.dart lib/core/widgets/custom_badge.dart test/core/widgets/custom_badge_test.dart
git commit -m "Add CustomBadge and the shared widget-test harness" -m "CustomBadge keeps wakil's name, text and icon but takes an AppTone instead of a raw colour pair, so every chip in the design resolves to tested palette pairs. pump_app.dart pumps the real lightTheme in a chosen locale and text scale and runs the four accessibility guidelines; one shared file replaces wakil's per-test copies because every kit test needs the same delegates." -m "Refs #3" -m "Co-Authored-By: Claude Opus 5.5 (1M context) <noreply@anthropic.com>"
```

---

### Task 10: Card surfaces and section headers

**Files:**
- Create: `lib/core/widgets/card_container.dart`, `lib/core/widgets/section_card.dart`, `lib/core/widgets/section_header.dart`, `lib/core/widgets/divided_list.dart`
- Test: `test/core/widgets/card_container_test.dart`, `test/core/widgets/section_card_test.dart`, `test/core/widgets/section_header_test.dart`, `test/core/widgets/divided_list_test.dart`

**Interfaces:**
- Produces: `CardContainer({required Widget child, EdgeInsetsGeometry? margin, VoidCallback? onTap})`; `SectionCard({required Widget child, EdgeInsetsGeometry padding = const EdgeInsetsDirectional.all(AppSpacing.s14)})`; `SectionHeader({required String title, Widget? badge, Widget? trailing})`; `DividedList({required List<Widget> children})`.

- [ ] **Step 1: Write the failing tests**

Create `test/core/widgets/card_container_test.dart`:

```dart
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:oil/core/widgets/card_container.dart';

import '../../support/pump_app.dart';

void main() {
  for (final locale in testLocales) {
    group(locale.languageCode, () {
      testWidgets('is the themed card with no margin', (tester) async {
        await tester.pumpWidget(
          testApp(const CardContainer(child: Text('محتوى')), locale: locale),
        );

        expect(tester.widget<Card>(find.byType(Card)).margin, isNull);
        expect(find.byType(InkWell), findsNothing);
      });

      testWidgets('a tappable card fires and reads as one button', (
        tester,
      ) async {
        var taps = 0;
        await tester.pumpWidget(
          testApp(
            CardContainer(
              onTap: () => taps++,
              child: const SizedBox(width: 200, height: 60, child: Text('كارت')),
            ),
            locale: locale,
          ),
        );

        await tester.tap(find.text('كارت'));
        expect(taps, 1);
        await expectMeetsGuidelines(tester);
      });
    });
  }
}
```

Create `test/core/widgets/section_card_test.dart`:

```dart
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:oil/core/widgets/section_card.dart';

import '../../support/pump_app.dart';

void main() {
  testWidgets('pads its child by 14 inside the themed card', (tester) async {
    const child = Key('child');
    await tester.pumpWidget(
      testApp(
        const SectionCard(child: SizedBox(key: child, width: 100, height: 20)),
        locale: const Locale('en'),
      ),
    );

    expect(
      tester.getTopLeft(find.byKey(child)) -
          tester.getTopLeft(find.byType(Card)),
      const Offset(14, 14),
    );
  });
}
```

Create `test/core/widgets/section_header_test.dart`:

```dart
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:oil/app/theme/app_tone.dart';
import 'package:oil/core/widgets/custom_badge.dart';
import 'package:oil/core/widgets/section_header.dart';

import '../../support/pump_app.dart';

void main() {
  for (final locale in testLocales) {
    group(locale.languageCode, () {
      testWidgets('the title is a semantic header', (tester) async {
        await tester.pumpWidget(
          testApp(const SectionHeader(title: 'قرب يخلص'), locale: locale),
        );

        expect(
          tester.getSemantics(find.text('قرب يخلص')),
          containsSemantics(label: 'قرب يخلص', isHeader: true),
        );
      });

      testWidgets('a long title ellipsizes beside a badge and an action', (
        tester,
      ) async {
        await tester.pumpWidget(
          testApp(
            SizedBox(
              width: 288,
              child: SectionHeader(
                title: 'عنوان طويل جدًا جدًا جدًا علشان نتأكد إنه بيتقطع صح',
                badge: const CustomBadge(text: '3', tone: AppTone.danger),
                trailing: TextButton(
                  onPressed: () {},
                  child: const Text('عرض الكل'),
                ),
              ),
            ),
            locale: locale,
          ),
        );

        expect(tester.takeException(), isNull);
        expect(find.text('3'), findsOneWidget);
        expect(find.text('عرض الكل'), findsOneWidget);
      });
    });
  }
}
```

Create `test/core/widgets/divided_list_test.dart`:

```dart
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:oil/core/widgets/divided_list.dart';

import '../../support/pump_app.dart';

void main() {
  testWidgets('separates its rows with dividers', (tester) async {
    await tester.pumpWidget(
      testApp(
        const DividedList(children: [Text('أ'), Text('ب'), Text('ج')]),
      ),
    );

    expect(find.byType(Divider), findsNWidgets(2));
    expect(find.byType(Card), findsOneWidget);
  });
}
```

- [ ] **Step 2: Run them to confirm they fail**

Run: `flutter test test/core/widgets/card_container_test.dart test/core/widgets/section_card_test.dart test/core/widgets/section_header_test.dart test/core/widgets/divided_list_test.dart`
Expected: FAIL — `Target of URI doesn't exist`.

- [ ] **Step 3: Write the implementation**

Create `lib/core/widgets/card_container.dart`:

```dart
import 'package:flutter/material.dart';

class CardContainer extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry? margin;
  final VoidCallback? onTap;

  const CardContainer({
    super.key,
    required this.child,
    this.margin,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: margin,
      clipBehavior: Clip.antiAlias,
      child: onTap == null
          ? child
          : MergeSemantics(
              child: Semantics(
                button: true,
                child: InkWell(onTap: onTap, child: child),
              ),
            ),
    );
  }
}
```

Create `lib/core/widgets/section_card.dart`:

```dart
import 'package:flutter/material.dart';

import '../../app/theme/app_spacing.dart';
import 'card_container.dart';

class SectionCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;

  const SectionCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsetsDirectional.all(AppSpacing.s14),
  });

  @override
  Widget build(BuildContext context) {
    return CardContainer(
      child: Padding(padding: padding, child: child),
    );
  }
}
```

Create `lib/core/widgets/section_header.dart`:

```dart
import 'package:flutter/material.dart';

import '../../app/theme/app_spacing.dart';
import '../../app/theme/color_scheme.dart';
import '../../app/theme/typography_styles.dart';

class SectionHeader extends StatelessWidget {
  final String title;
  final Widget? badge;
  final Widget? trailing;

  const SectionHeader({
    super.key,
    required this.title,
    this.badge,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Row(
            spacing: AppSpacing.s6,
            children: [
              Flexible(
                child: Semantics(
                  header: true,
                  child: Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TS.bold15.copyWith(
                      color: context.colorScheme.onSurface,
                    ),
                  ),
                ),
              ),
              ?badge,
            ],
          ),
        ),
        ?trailing,
      ],
    );
  }
}
```

Create `lib/core/widgets/divided_list.dart`:

```dart
import 'package:flutter/material.dart';

import '../../app/theme/app_spacing.dart';
import 'card_container.dart';

class DividedList extends StatelessWidget {
  final List<Widget> children;

  const DividedList({super.key, required this.children});

  @override
  Widget build(BuildContext context) {
    return CardContainer(
      child: Padding(
        padding: const EdgeInsetsDirectional.symmetric(
          horizontal: AppSpacing.s14,
          vertical: AppSpacing.s4,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final (index, child) in children.indexed) ...[
              if (index > 0) const Divider(),
              child,
            ],
          ],
        ),
      ),
    );
  }
}
```

- [ ] **Step 4: Run them to confirm they pass**

Run: `flutter test test/core/widgets/`
Expected: PASS.

- [ ] **Step 5: Commit**

```bash
git add lib/core/widgets/card_container.dart lib/core/widgets/section_card.dart lib/core/widgets/section_header.dart lib/core/widgets/divided_list.dart test/core/widgets/card_container_test.dart test/core/widgets/section_card_test.dart test/core/widgets/section_header_test.dart test/core/widgets/divided_list_test.dart
git commit -m "Add card surfaces and section headers" -m "CardContainer, SectionCard and SectionHeader keep wakil's names; the card comes from cardTheme with no baked-in margin and no shadow. SectionHeader ellipsizes a long title instead of overflowing and marks it as a semantic header. DividedList is the card-with-inset-dividers used by every list in the design." -m "Refs #3" -m "Co-Authored-By: Claude Opus 5.5 (1M context) <noreply@anthropic.com>"
```

---

### Task 11: `AppListTile`

**Files:**
- Create: `lib/core/widgets/app_list_tile.dart`
- Test: `test/core/widgets/app_list_tile_test.dart`

**Interfaces:**
- Consumes: `AppIcons.forward` (Task 4).
- Produces: `AppListTile({required String title, String? subtitle, Widget? meta, Widget? leading, Widget? trailing, VoidCallback? onTap})`.

- [ ] **Step 1: Write the failing test**

Create `test/core/widgets/app_list_tile_test.dart`:

```dart
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:oil/app/theme/app_icons.dart';
import 'package:oil/core/widgets/app_list_tile.dart';

import '../../support/pump_app.dart';

void main() {
  for (final locale in testLocales) {
    group(locale.languageCode, () {
      testWidgets('shows title, subtitle and meta', (tester) async {
        await tester.pumpWidget(
          testApp(
            const AppListTile(
              title: 'محمود عبد الله',
              subtitle: '01122334455 · 1 فاتورة',
              meta: Text('meta'),
            ),
            locale: locale,
          ),
        );

        expect(find.text('محمود عبد الله'), findsOneWidget);
        expect(find.text('01122334455 · 1 فاتورة'), findsOneWidget);
        expect(find.text('meta'), findsOneWidget);
        expect(find.byIcon(AppIcons.forward), findsNothing);
      });

      testWidgets('a tappable row shows a chevron and fires', (tester) async {
        var taps = 0;
        await tester.pumpWidget(
          testApp(
            AppListTile(title: 'كريم مصطفى', onTap: () => taps++),
            locale: locale,
          ),
        );

        expect(find.byIcon(AppIcons.forward), findsOneWidget);
        await tester.tap(find.text('كريم مصطفى'));
        expect(taps, 1);
        expect(
          tester.getSize(find.byType(AppListTile)).height,
          greaterThanOrEqualTo(48),
        );
        await expectMeetsGuidelines(tester);
      });

      testWidgets('a long title does not overflow at 320 wide', (tester) async {
        await tester.pumpWidget(
          testApp(
            SizedBox(
              width: 288,
              child: AppListTile(
                title:
                    'اسم عميل طويل جدًا علشان نتأكد إن السطر بيتقطع صح من غير ما يطلع برا الكارت خالص',
                trailing: const Text('4,850 ج.م'),
                onTap: () {},
              ),
            ),
            locale: locale,
          ),
        );

        expect(tester.takeException(), isNull);
      });
    });
  }
}
```

- [ ] **Step 2: Run it to confirm it fails**

Run: `flutter test test/core/widgets/app_list_tile_test.dart`
Expected: FAIL — `Target of URI doesn't exist`.

- [ ] **Step 3: Write the implementation**

Create `lib/core/widgets/app_list_tile.dart`:

```dart
import 'package:flutter/material.dart';

import '../../app/theme/app_icons.dart';
import '../../app/theme/app_spacing.dart';
import '../../app/theme/color_scheme.dart';
import '../../app/theme/typography_styles.dart';

class AppListTile extends StatelessWidget {
  final String title;
  final String? subtitle;
  final Widget? meta;
  final Widget? leading;
  final Widget? trailing;
  final VoidCallback? onTap;

  const AppListTile({
    super.key,
    required this.title,
    this.subtitle,
    this.meta,
    this.leading,
    this.trailing,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colorScheme;
    final row = ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 48),
      child: Padding(
        padding: const EdgeInsetsDirectional.symmetric(vertical: AppSpacing.s8),
        child: Row(
          spacing: AppSpacing.s10,
          children: [
            ?leading,
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: AppSpacing.s2,
                children: [
                  Text(
                    title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TS.semi14.copyWith(color: colors.onSurface),
                  ),
                  if (subtitle != null)
                    Text(
                      subtitle!,
                      style: TS.regular12.copyWith(
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                  ?meta,
                ],
              ),
            ),
            ?trailing,
            if (onTap != null)
              Icon(AppIcons.forward, size: 18, color: colors.onSurfaceVariant),
          ],
        ),
      ),
    );
    if (onTap == null) return row;
    return MergeSemantics(
      child: Semantics(
        button: true,
        child: InkWell(onTap: onTap, child: row),
      ),
    );
  }
}
```

- [ ] **Step 4: Run it to confirm it passes**

Run: `flutter test test/core/widgets/app_list_tile_test.dart`
Expected: PASS, 6 tests.

- [ ] **Step 5: Commit**

```bash
git add lib/core/widgets/app_list_tile.dart test/core/widgets/app_list_tile_test.dart
git commit -m "Add AppListTile" -m "One row covers the shortage, sale, product, debtor and settings lists: title, subtitle, a caller-composed meta line, a trailing slot, and a direction-aware chevron plus button semantics whenever the row is tappable. Minimum height 48, titles ellipsize after two lines." -m "Refs #3" -m "Co-Authored-By: Claude Opus 5.5 (1M context) <noreply@anthropic.com>"
```

---

### Task 12: `MoneyText`

**Files:**
- Create: `lib/core/widgets/money_text.dart`
- Test: `test/core/widgets/money_text_test.dart`

**Interfaces:**
- Consumes: `Money`, `AppFormat.money` (Task 5); `currencySymbol`, `moneySemantics` (Task 7); `TS.bold24/28/30`, `TS.regular13` (Task 2).
- Produces: `enum MoneySize { sm, md, lg, xl, xxl }`; `MoneyText(Money amount, {MoneySize size = MoneySize.md, AppTone? tone, TextStyle? inlineStyle, String? symbol})`.

- [ ] **Step 1: Write the failing test**

Create `test/core/widgets/money_text_test.dart`:

```dart
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:oil/app/theme/app_colors.dart';
import 'package:oil/app/theme/app_tone.dart';
import 'package:oil/app/theme/typography_styles.dart';
import 'package:oil/core/utils/money.dart';
import 'package:oil/core/widgets/money_text.dart';

import '../../support/pump_app.dart';

void main() {
  for (final locale in testLocales) {
    final arabic = locale.languageCode == 'ar';
    final symbol = arabic ? 'ج.م' : 'EGP';

    group(locale.languageCode, () {
      testWidgets('the symbol follows the amount in reading order', (
        tester,
      ) async {
        await tester.pumpWidget(
          testApp(const MoneyText(Money.pounds(12400)), locale: locale),
        );

        final amount = tester.getCenter(find.text('12,400')).dx;
        final currency = tester.getCenter(find.text(symbol)).dx;
        expect(arabic ? currency < amount : currency > amount, isTrue);
      });

      testWidgets('reads as one spoken amount', (tester) async {
        await tester.pumpWidget(
          testApp(const MoneyText(Money.pounds(12400)), locale: locale),
        );

        expect(
          find.bySemanticsLabel(arabic ? '12,400 جنيه' : '12,400 pounds'),
          findsOneWidget,
        );
      });

      testWidgets('the inline form is one text', (tester) async {
        await tester.pumpWidget(
          testApp(
            MoneyText(const Money.pounds(3190), inlineStyle: TS.bold13),
            locale: locale,
          ),
        );

        expect(find.text('3,190 $symbol'), findsOneWidget);
      });

      testWidgets('every size is readable', (tester) async {
        await tester.pumpWidget(
          testApp(
            Column(
              children: [
                for (final size in MoneySize.values)
                  MoneyText(const Money.pounds(1300), size: size),
              ],
            ),
            locale: locale,
          ),
        );

        await expectMeetsGuidelines(tester);
      });
    });
  }

  testWidgets('a tone colours the amount', (tester) async {
    await tester.pumpWidget(
      testApp(const MoneyText(Money.pounds(4850), tone: AppTone.danger)),
    );

    expect(
      tester.widget<Text>(find.text('4,850')).style!.color,
      AppColors.red700,
    );
  });

  testWidgets('zero and negatives keep their form', (tester) async {
    await tester.pumpWidget(
      testApp(
        const Column(
          children: [
            MoneyText(Money.zero),
            MoneyText(Money.pounds(-1300)),
          ],
        ),
      ),
    );

    expect(find.text('0'), findsOneWidget);
    expect(find.text('‎-1,300'), findsOneWidget);
  });

  testWidgets('a symbol override replaces the localized one', (tester) async {
    await tester.pumpWidget(
      testApp(const MoneyText(Money.pounds(5), symbol: 'LE')),
    );

    expect(find.text('LE'), findsOneWidget);
  });
}
```

- [ ] **Step 2: Run it to confirm it fails**

Run: `flutter test test/core/widgets/money_text_test.dart`
Expected: FAIL — `Target of URI doesn't exist`.

- [ ] **Step 3: Write the implementation**

Create `lib/core/widgets/money_text.dart`:

```dart
import 'package:flutter/material.dart';

import '../../app/theme/app_spacing.dart';
import '../../app/theme/app_tone.dart';
import '../../app/theme/color_scheme.dart';
import '../../app/theme/typography_styles.dart';
import '../constants/locale_info.dart';
import '../utils/app_format.dart';
import '../utils/money.dart';

enum MoneySize { sm, md, lg, xl, xxl }

class MoneyText extends StatelessWidget {
  final Money amount;
  final MoneySize size;
  final AppTone? tone;
  final TextStyle? inlineStyle;
  final String? symbol;

  const MoneyText(
    this.amount, {
    super.key,
    this.size = MoneySize.md,
    this.tone,
    this.inlineStyle,
    this.symbol,
  });

  static (TextStyle, TextStyle) _styles(MoneySize size) => switch (size) {
    MoneySize.sm => (TS.bold15, TS.regular11),
    MoneySize.md => (TS.bold22, TS.medium12),
    MoneySize.lg => (TS.bold24, TS.regular13),
    MoneySize.xl => (TS.bold28, TS.medium14),
    MoneySize.xxl => (TS.bold30, TS.medium14),
  };

  @override
  Widget build(BuildContext context) {
    final color = tone?.colors.color ?? context.colorScheme.onSurface;
    final formatted = AppFormat.money(amount);
    final currency = symbol ?? context.l10n.currencySymbol;
    final inline = inlineStyle;
    final Widget text;
    if (inline != null) {
      text = Text('$formatted $currency', style: inline.copyWith(color: color));
    } else {
      final (amountStyle, symbolStyle) = _styles(size);
      text = Row(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.baseline,
        textBaseline: TextBaseline.alphabetic,
        spacing: AppSpacing.s4,
        children: [
          Text(formatted, style: amountStyle.copyWith(color: color)),
          Text(currency, style: symbolStyle.copyWith(color: color)),
        ],
      );
    }
    return Semantics(
      label: context.l10n.moneySemantics(formatted),
      excludeSemantics: true,
      child: text,
    );
  }
}
```

- [ ] **Step 4: Run it to confirm it passes**

Run: `flutter test test/core/widgets/money_text_test.dart`
Expected: PASS, 11 tests.

- [ ] **Step 5: Commit**

```bash
git add lib/core/widgets/money_text.dart test/core/widgets/money_text_test.dart
git commit -m "Add MoneyText" -m "Five split sizes pair an amount style with a smaller symbol on the baseline, plus an inline form for list rows. The whole amount is one semantics node spoken as '12,400 جنيه', so a screen reader never spells the symbol letter by letter. The symbol comes from l10n until the currency setting exists." -m "Refs #3" -m "Co-Authored-By: Claude Opus 5.5 (1M context) <noreply@anthropic.com>"
```

---

### Task 13: `MetricTile`

**Files:**
- Create: `lib/core/widgets/metric_tile.dart`
- Test: `test/core/widgets/metric_tile_test.dart`

**Interfaces:**
- Consumes: `MoneyText`, `MoneySize` (Task 12).
- Produces: `enum MetricTileStyle { bordered, filled, tinted }`; `MetricTile({required String label, String? value, Money? money, IconData? icon, String? caption, AppTone? tone, MetricTileStyle style = MetricTileStyle.bordered, bool large = false})`.

- [ ] **Step 1: Write the failing test**

Create `test/core/widgets/metric_tile_test.dart`:

```dart
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:oil/app/theme/app_colors.dart';
import 'package:oil/app/theme/app_icons.dart';
import 'package:oil/app/theme/app_tone.dart';
import 'package:oil/core/utils/money.dart';
import 'package:oil/core/widgets/metric_tile.dart';
import 'package:oil/core/widgets/money_text.dart';

import '../../support/pump_app.dart';

Color? _background(WidgetTester tester) {
  final box = tester.widget<Container>(
    find
        .descendant(of: find.byType(MetricTile), matching: find.byType(Container))
        .first,
  );
  return (box.decoration! as BoxDecoration).color;
}

void main() {
  for (final locale in testLocales) {
    group(locale.languageCode, () {
      testWidgets('a large tile shows icon, value and caption', (tester) async {
        await tester.pumpWidget(
          testApp(
            const SizedBox(
              width: 174,
              child: MetricTile(
                label: 'العملاء',
                value: '143',
                icon: AppIcons.customers,
                caption: 'الشهر ده',
                large: true,
              ),
            ),
            locale: locale,
          ),
        );

        expect(find.byIcon(AppIcons.customers), findsOneWidget);
        expect(find.text('143'), findsOneWidget);
        expect(find.text('الشهر ده'), findsOneWidget);
        await expectMeetsGuidelines(tester);
      });

      testWidgets('a money tile renders MoneyText', (tester) async {
        await tester.pumpWidget(
          testApp(
            const SizedBox(
              width: 174,
              child: MetricTile(
                label: 'الديون المستحقة',
                money: Money.pounds(12400),
                tone: AppTone.danger,
                large: true,
              ),
            ),
            locale: locale,
          ),
        );

        expect(find.byType(MoneyText), findsOneWidget);
      });

      testWidgets('a tinted tile colours label and value on the container', (
        tester,
      ) async {
        await tester.pumpWidget(
          testApp(
            const SizedBox(
              width: 111,
              child: MetricTile(
                label: 'بعد البيع',
                value: 'سالب 2 لتر',
                tone: AppTone.danger,
                style: MetricTileStyle.tinted,
              ),
            ),
            locale: locale,
          ),
        );

        expect(_background(tester), AppColors.red050);
        expect(
          tester.widget<Text>(find.text('بعد البيع')).style!.color,
          AppColors.red700,
        );
        await expectMeetsGuidelines(tester);
      });
    });
  }

  testWidgets('a filled tile colours only the value with its tone', (
    tester,
  ) async {
    await tester.pumpWidget(
      testApp(
        const SizedBox(
          width: 104,
          child: MetricTile(
            label: 'المتبقي',
            value: '300',
            tone: AppTone.danger,
            style: MetricTileStyle.filled,
          ),
        ),
      ),
    );

    expect(_background(tester), AppColors.grey050);
    expect(tester.widget<Text>(find.text('300')).style!.color, AppColors.red700);
    expect(
      tester.widget<Text>(find.text('المتبقي')).style!.color,
      AppColors.grey500,
    );
  });

  testWidgets('a narrow tile scales a wide value down at 1.3x text', (
    tester,
  ) async {
    await tester.pumpWidget(
      testApp(
        const SizedBox(
          width: 90,
          child: MetricTile(label: 'الإجمالي', money: Money.pounds(1234567)),
        ),
        textScale: 1.3,
      ),
    );

    expect(tester.takeException(), isNull);
  });

  test('takes exactly one of value and money', () {
    expect(
      () => MetricTile(label: 'x', value: '1', money: Money.zero),
      throwsAssertionError,
    );
  });
}
```

- [ ] **Step 2: Run it to confirm it fails**

Run: `flutter test test/core/widgets/metric_tile_test.dart`
Expected: FAIL — `Target of URI doesn't exist`.

- [ ] **Step 3: Write the implementation**

Create `lib/core/widgets/metric_tile.dart`:

```dart
import 'package:flutter/material.dart';

import '../../app/theme/app_radii.dart';
import '../../app/theme/app_spacing.dart';
import '../../app/theme/app_tone.dart';
import '../../app/theme/color_scheme.dart';
import '../../app/theme/typography_styles.dart';
import '../utils/money.dart';
import 'money_text.dart';

enum MetricTileStyle { bordered, filled, tinted }

class MetricTile extends StatelessWidget {
  final String label;
  final String? value;
  final Money? money;
  final IconData? icon;
  final String? caption;
  final AppTone? tone;
  final MetricTileStyle style;
  final bool large;

  const MetricTile({
    super.key,
    required this.label,
    this.value,
    this.money,
    this.icon,
    this.caption,
    this.tone,
    this.style = MetricTileStyle.bordered,
    this.large = false,
  }) : assert((value == null) != (money == null)),
       assert(style != MetricTileStyle.tinted || tone != null);

  @override
  Widget build(BuildContext context) {
    final scheme = context.colorScheme;
    final toneColors = tone?.colors;
    final tinted = style == MetricTileStyle.tinted;
    final labelColor = tinted
        ? toneColors!.onContainer
        : scheme.onSurfaceVariant;
    final valueColor = tinted
        ? toneColors!.onContainer
        : toneColors?.color ?? scheme.onSurface;
    final amount = money;
    final valueWidget = amount != null
        ? MoneyText(amount, size: large ? MoneySize.md : MoneySize.sm, tone: tone)
        : Text(
            value!,
            style: (large ? TS.bold22 : TS.bold15).copyWith(color: valueColor),
          );
    return Container(
      padding: EdgeInsetsDirectional.symmetric(
        horizontal: large ? AppSpacing.s12 : AppSpacing.s8,
        vertical: large ? AppSpacing.s12 : AppSpacing.s10,
      ),
      decoration: BoxDecoration(
        color: switch (style) {
          MetricTileStyle.bordered => scheme.surfaceContainer,
          MetricTileStyle.filled => scheme.surface,
          MetricTileStyle.tinted => toneColors!.container,
        },
        borderRadius: BorderRadius.circular(
          style == MetricTileStyle.bordered ? AppRadii.card : AppRadii.button,
        ),
        border: style == MetricTileStyle.bordered
            ? Border.all(color: scheme.outlineVariant)
            : null,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: large
            ? CrossAxisAlignment.start
            : CrossAxisAlignment.center,
        spacing: large ? AppSpacing.s4 : AppSpacing.s2,
        children: [
          Row(
            mainAxisSize: MainAxisSize.min,
            spacing: AppSpacing.s6,
            children: [
              if (icon != null) Icon(icon, size: 16, color: labelColor),
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: (large ? TS.regular12 : TS.regular11).copyWith(
                    color: labelColor,
                  ),
                ),
              ),
            ],
          ),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: large
                ? AlignmentDirectional.centerStart
                : AlignmentDirectional.center,
            child: valueWidget,
          ),
          if (caption != null)
            Text(
              caption!,
              style: TS.regular11.copyWith(
                color: toneColors?.color ?? scheme.onSurfaceVariant,
              ),
            ),
        ],
      ),
    );
  }
}
```

- [ ] **Step 4: Run it to confirm it passes**

Run: `flutter test test/core/widgets/metric_tile_test.dart`
Expected: PASS, 9 tests.

- [ ] **Step 5: Commit**

```bash
git add lib/core/widgets/metric_tile.dart test/core/widgets/metric_tile_test.dart
git commit -m "Add MetricTile" -m "Covers the home stats, sales summary, stock sheet and statement tiles. Bordered and filled tiles colour only the value with the tone; a tinted tile sits on the tone container and colours label and value with its on-container shade, because grey500 on red050 is 4.23:1. The value scales down inside narrow tiles rather than overflowing." -m "Refs #3" -m "Co-Authored-By: Claude Opus 5.5 (1M context) <noreply@anthropic.com>"
```

---

### Task 14: `CalloutPanel`

**Files:**
- Create: `lib/core/widgets/callout_panel.dart`
- Test: `test/core/widgets/callout_panel_test.dart`

**Interfaces:**
- Produces: `CalloutPanel({required AppTone tone, String? title, IconData? icon, String? body, Widget? child, List<Widget> actions = const []})`.

- [ ] **Step 1: Write the failing test**

Create `test/core/widgets/callout_panel_test.dart`:

```dart
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:oil/app/theme/app_colors.dart';
import 'package:oil/app/theme/app_icons.dart';
import 'package:oil/app/theme/app_tone.dart';
import 'package:oil/core/widgets/callout_panel.dart';

import '../../support/pump_app.dart';

void main() {
  for (final locale in testLocales) {
    group(locale.languageCode, () {
      testWidgets('shows title, body, child and actions on the tone', (
        tester,
      ) async {
        await tester.pumpWidget(
          testApp(
            SizedBox(
              width: 358,
              child: CalloutPanel(
                tone: AppTone.warning,
                title: 'في منتج موقوف بنفس البيانات',
                icon: AppIcons.warning,
                body: 'تفعله بدل ما تضيف منتج جديد؟',
                actions: [
                  FilledButton(onPressed: () {}, child: const Text('تفعيل')),
                ],
                child: const Text('child'),
              ),
            ),
            locale: locale,
          ),
        );

        final panel = tester.widget<Container>(
          find
              .descendant(
                of: find.byType(CalloutPanel),
                matching: find.byType(Container),
              )
              .first,
        );
        final decoration = panel.decoration! as BoxDecoration;
        expect(decoration.color, AppColors.amber050);
        expect(
          tester.widget<Text>(find.text('في منتج موقوف بنفس البيانات')).style!.color,
          AppColors.amber700,
        );
        expect(find.text('child'), findsOneWidget);
        expect(find.text('تفعيل'), findsOneWidget);
        await expectMeetsGuidelines(tester);
      });

      testWidgets('the icon sits at the start', (tester) async {
        await tester.pumpWidget(
          testApp(
            const SizedBox(
              width: 358,
              child: CalloutPanel(
                tone: AppTone.danger,
                title: 'تحذير',
                icon: AppIcons.warning,
              ),
            ),
            locale: locale,
          ),
        );

        final icon = tester.getCenter(find.byIcon(AppIcons.warning)).dx;
        final title = tester.getCenter(find.text('تحذير')).dx;
        expect(locale.languageCode == 'ar' ? icon > title : icon < title, isTrue);
      });
    });
  }
}
```

- [ ] **Step 2: Run it to confirm it fails**

Run: `flutter test test/core/widgets/callout_panel_test.dart`
Expected: FAIL — `Target of URI doesn't exist`.

- [ ] **Step 3: Write the implementation**

Create `lib/core/widgets/callout_panel.dart`:

```dart
import 'package:flutter/material.dart';

import '../../app/theme/app_radii.dart';
import '../../app/theme/app_spacing.dart';
import '../../app/theme/app_tone.dart';
import '../../app/theme/color_scheme.dart';
import '../../app/theme/typography_styles.dart';

class CalloutPanel extends StatelessWidget {
  final AppTone tone;
  final String? title;
  final IconData? icon;
  final String? body;
  final Widget? child;
  final List<Widget> actions;

  const CalloutPanel({
    super.key,
    required this.tone,
    this.title,
    this.icon,
    this.body,
    this.child,
    this.actions = const [],
  });

  @override
  Widget build(BuildContext context) {
    final colors = tone.colors;
    return Container(
      padding: const EdgeInsetsDirectional.all(AppSpacing.s12),
      decoration: BoxDecoration(
        color: colors.container,
        border: Border.all(color: colors.border),
        borderRadius: BorderRadius.circular(AppRadii.button),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpacing.s8,
        children: [
          if (title != null)
            Row(
              spacing: AppSpacing.s8,
              children: [
                if (icon != null)
                  Icon(icon, size: 18, color: colors.onContainer),
                Expanded(
                  child: Text(
                    title!,
                    style: TS.bold13.copyWith(color: colors.onContainer),
                  ),
                ),
              ],
            ),
          if (body != null)
            Text(
              body!,
              style: TS.regular12.copyWith(
                color: context.colorScheme.onSurface,
              ),
            ),
          ?child,
          if (actions.isNotEmpty)
            Wrap(
              spacing: AppSpacing.s8,
              runSpacing: AppSpacing.s8,
              children: actions,
            ),
        ],
      ),
    );
  }
}
```

- [ ] **Step 4: Run it to confirm it passes**

Run: `flutter test test/core/widgets/callout_panel_test.dart`
Expected: PASS, 4 tests.

- [ ] **Step 5: Commit**

```bash
git add lib/core/widgets/callout_panel.dart test/core/widgets/callout_panel_test.dart
git commit -m "Add CalloutPanel" -m "The tinted panel behind the deferred-payment fields and the reactivate-product prompt: tone container, tone border, an optional start icon and title in the on-container shade, a body, embedded fields, and start-aligned actions." -m "Refs #3" -m "Co-Authored-By: Claude Opus 5.5 (1M context) <noreply@anthropic.com>"
```

---

### Task 15: `CustomElevatedButton`

**Files:**
- Create: `lib/core/widgets/custom_elevated_button.dart`
- Test: `test/core/widgets/custom_elevated_button_test.dart`

**Interfaces:**
- Consumes: `loading` string (Task 7), button themes (Task 8).
- Produces: `enum ButtonVariant { filled, tonal, ghost, text }`; `enum ButtonSize { compact(36), regular(40), xl(48) }` with `double height`; `CustomElevatedButton({required VoidCallback? onPressed, required Widget child, IconData? icon, ButtonVariant variant = ButtonVariant.filled, ButtonSize size = ButtonSize.regular, AppTone? tone, double? width, bool isLoading = false})`.

- [ ] **Step 1: Write the failing test**

Create `test/core/widgets/custom_elevated_button_test.dart`:

```dart
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:oil/app/theme/app_colors.dart';
import 'package:oil/app/theme/app_icons.dart';
import 'package:oil/app/theme/app_tone.dart';
import 'package:oil/core/widgets/custom_elevated_button.dart';

import '../../support/pump_app.dart';

Material _surface(WidgetTester tester) {
  return tester.widget<Material>(
    find
        .descendant(
          of: find.byType(CustomElevatedButton),
          matching: find.byType(Material),
        )
        .first,
  );
}

double _visualHeight(WidgetTester tester) {
  return tester
      .getSize(
        find
            .descendant(
              of: find.byType(CustomElevatedButton),
              matching: find.byType(Material),
            )
            .first,
      )
      .height;
}

void main() {
  for (final locale in testLocales) {
    group(locale.languageCode, () {
      testWidgets('fires when tapped', (tester) async {
        var taps = 0;
        await tester.pumpWidget(
          testApp(
            CustomElevatedButton(onPressed: () => taps++, child: const Text('حفظ')),
            locale: locale,
          ),
        );

        await tester.tap(find.text('حفظ'));
        expect(taps, 1);
      });

      testWidgets('loading shows a spinner and blocks taps', (tester) async {
        var taps = 0;
        await tester.pumpWidget(
          testApp(
            CustomElevatedButton(
              isLoading: true,
              onPressed: () => taps++,
              child: const Text('حفظ'),
            ),
            locale: locale,
          ),
        );

        expect(find.byType(CircularProgressIndicator), findsOneWidget);
        expect(find.text('حفظ'), findsNothing);
        await tester.tap(find.byType(CustomElevatedButton));
        expect(taps, 0);
      });

      testWidgets('every variant and size is accessible', (tester) async {
        await tester.pumpWidget(
          testApp(
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final variant in ButtonVariant.values)
                  for (final size in ButtonSize.values)
                    CustomElevatedButton(
                      variant: variant,
                      size: size,
                      icon: AppIcons.add,
                      onPressed: () {},
                      child: Text(variant.name),
                    ),
              ],
            ),
            locale: locale,
          ),
        );

        await expectMeetsGuidelines(tester);
      });
    });
  }

  testWidgets('a null callback disables the button', (tester) async {
    await tester.pumpWidget(
      testApp(const CustomElevatedButton(onPressed: null, child: Text('حفظ'))),
    );

    expect(tester.widget<FilledButton>(find.byType(FilledButton)).enabled, isFalse);
  });

  testWidgets('each variant builds its Material button', (tester) async {
    await tester.pumpWidget(
      testApp(
        Column(
          children: [
            CustomElevatedButton(onPressed: () {}, child: const Text('a')),
            CustomElevatedButton(
              variant: ButtonVariant.tonal,
              onPressed: () {},
              child: const Text('b'),
            ),
            CustomElevatedButton(
              variant: ButtonVariant.ghost,
              onPressed: () {},
              child: const Text('c'),
            ),
            CustomElevatedButton(
              variant: ButtonVariant.text,
              onPressed: () {},
              child: const Text('d'),
            ),
          ],
        ),
      ),
    );

    expect(find.byType(FilledButton), findsNWidgets(2));
    expect(find.byType(OutlinedButton), findsOneWidget);
    expect(find.byType(TextButton), findsOneWidget);
  });

  testWidgets('size sets the visual height; the hit area stays 48', (
    tester,
  ) async {
    for (final size in ButtonSize.values) {
      await tester.pumpWidget(
        testApp(
          CustomElevatedButton(size: size, onPressed: () {}, child: const Text('x')),
        ),
      );

      expect(_visualHeight(tester), size.height);
      expect(tester.getSize(find.byType(CustomElevatedButton)).height, 48);
    }
  });

  testWidgets('a success tone recolours a tonal button', (tester) async {
    await tester.pumpWidget(
      testApp(
        CustomElevatedButton(
          variant: ButtonVariant.tonal,
          tone: AppTone.success,
          onPressed: () {},
          child: const Text('المخزون'),
        ),
      ),
    );

    expect(_surface(tester).color, AppColors.green050);
  });
}
```

- [ ] **Step 2: Run it to confirm it fails**

Run: `flutter test test/core/widgets/custom_elevated_button_test.dart`
Expected: FAIL — `Target of URI doesn't exist`.

- [ ] **Step 3: Write the implementation**

Create `lib/core/widgets/custom_elevated_button.dart`:

```dart
import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_tone.dart';
import '../../app/theme/typography_styles.dart';
import '../constants/locale_info.dart';

enum ButtonVariant { filled, tonal, ghost, text }

enum ButtonSize {
  compact(36),
  regular(40),
  xl(48);

  const ButtonSize(this.height);

  final double height;
}

class CustomElevatedButton extends StatelessWidget {
  final VoidCallback? onPressed;
  final Widget child;
  final IconData? icon;
  final ButtonVariant variant;
  final ButtonSize size;
  final AppTone? tone;
  final double? width;
  final bool isLoading;

  const CustomElevatedButton({
    super.key,
    required this.onPressed,
    required this.child,
    this.icon,
    this.variant = ButtonVariant.filled,
    this.size = ButtonSize.regular,
    this.tone,
    this.width,
    this.isLoading = false,
  });

  TextStyle get _labelStyle => switch (size) {
    ButtonSize.compact => TS.bold13,
    ButtonSize.regular => TS.bold14,
    ButtonSize.xl => TS.bold15,
  };

  ButtonStyle get _style {
    final base = ButtonStyle(
      minimumSize: WidgetStatePropertyAll(Size(0, size.height)),
      textStyle: WidgetStatePropertyAll(_labelStyle),
      iconSize: const WidgetStatePropertyAll(18),
    );
    final colors = tone?.colors;
    if (colors == null) return base;
    return switch (variant) {
      ButtonVariant.filled => base.merge(
        FilledButton.styleFrom(
          backgroundColor: colors.solid,
          foregroundColor: AppColors.white,
        ),
      ),
      ButtonVariant.tonal => base.merge(
        FilledButton.styleFrom(
          backgroundColor: colors.container,
          foregroundColor: colors.onContainer,
        ),
      ),
      ButtonVariant.ghost || ButtonVariant.text => base,
    };
  }

  @override
  Widget build(BuildContext context) {
    final onTap = isLoading ? null : onPressed;
    final label = isLoading
        ? SizedBox.square(
            dimension: 18,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              semanticsLabel: context.l10n.loading,
            ),
          )
        : child;
    final leading = isLoading || icon == null ? null : Icon(icon);
    final style = _style;
    final button = switch (variant) {
      ButtonVariant.filled => FilledButton.icon(
        onPressed: onTap,
        style: style,
        icon: leading,
        label: label,
      ),
      ButtonVariant.tonal => FilledButton.tonalIcon(
        onPressed: onTap,
        style: style,
        icon: leading,
        label: label,
      ),
      ButtonVariant.ghost => OutlinedButton.icon(
        onPressed: onTap,
        style: style,
        icon: leading,
        label: label,
      ),
      ButtonVariant.text => TextButton.icon(
        onPressed: onTap,
        style: style,
        icon: leading,
        label: label,
      ),
    };
    final fixedWidth = width;
    return fixedWidth == null
        ? button
        : SizedBox(width: fixedWidth, child: button);
  }
}
```

- [ ] **Step 4: Run it to confirm it passes**

Run: `flutter test test/core/widgets/custom_elevated_button_test.dart`
Expected: PASS, 9 tests.

- [ ] **Step 5: Commit**

```bash
git add lib/core/widgets/custom_elevated_button.dart test/core/widgets/custom_elevated_button_test.dart
git commit -m "Add CustomElevatedButton" -m "Wakil's name, ButtonVariant and ButtonSize, with oil's 36/40/48 heights and a tonal variant. The widget only picks the Material button and its size; colour, shape and padding come from the button themes, so semantics, focus and ripple come for free. A tone recolours one instance, as the Excel export buttons need. Loading disables the button and shows a labelled spinner." -m "Refs #3" -m "Co-Authored-By: Claude Opus 5.5 (1M context) <noreply@anthropic.com>"
```

---

### Task 16: `CustomIconButton`

**Files:**
- Create: `lib/core/widgets/custom_icon_button.dart`
- Test: `test/core/widgets/custom_icon_button_test.dart`

**Interfaces:**
- Produces: `enum CustomIconButtonStyle { soft, filled, neutral, outlined, plain }`; `CustomIconButton({required IconData icon, required VoidCallback? onTap, required String tooltip, CustomIconButtonStyle style = CustomIconButtonStyle.soft, AppTone tone = AppTone.info, double size = 36})`.

- [ ] **Step 1: Write the failing test**

Create `test/core/widgets/custom_icon_button_test.dart`:

```dart
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:oil/app/theme/app_colors.dart';
import 'package:oil/app/theme/app_icons.dart';
import 'package:oil/core/widgets/custom_icon_button.dart';

import '../../support/pump_app.dart';

Finder _surface() => find
    .descendant(of: find.byType(IconButton), matching: find.byType(Material))
    .first;

void main() {
  for (final locale in testLocales) {
    group(locale.languageCode, () {
      testWidgets('fires and carries its tooltip', (tester) async {
        var taps = 0;
        await tester.pumpWidget(
          testApp(
            CustomIconButton(
              icon: AppIcons.phone,
              tooltip: 'اتصال',
              onTap: () => taps++,
            ),
            locale: locale,
          ),
        );

        await tester.tap(find.byTooltip('اتصال'));
        expect(taps, 1);
      });

      testWidgets('every style is accessible', (tester) async {
        await tester.pumpWidget(
          testApp(
            Wrap(
              spacing: 8,
              children: [
                for (final style in CustomIconButtonStyle.values)
                  CustomIconButton(
                    icon: AppIcons.phone,
                    tooltip: style.name,
                    style: style,
                    onTap: () {},
                  ),
              ],
            ),
            locale: locale,
          ),
        );

        await expectMeetsGuidelines(tester);
      });
    });
  }

  testWidgets('the hit area is 48 whatever the visual size', (tester) async {
    for (final size in [28.0, 34.0, 36.0]) {
      await tester.pumpWidget(
        testApp(
          CustomIconButton(
            icon: AppIcons.add,
            tooltip: 'add',
            size: size,
            onTap: () {},
          ),
        ),
      );

      expect(tester.getSize(find.byType(IconButton)), const Size(48, 48));
      expect(tester.getSize(_surface()), Size.square(size));
    }
  });

  testWidgets('soft uses the tone container', (tester) async {
    await tester.pumpWidget(
      testApp(
        CustomIconButton(icon: AppIcons.phone, tooltip: 'اتصال', onTap: () {}),
      ),
    );

    expect(tester.widget<Material>(_surface()).color, AppColors.blue100);
  });

  testWidgets('a null callback disables it', (tester) async {
    await tester.pumpWidget(
      testApp(
        const CustomIconButton(icon: AppIcons.add, tooltip: 'add', onTap: null),
      ),
    );

    expect(tester.widget<IconButton>(find.byType(IconButton)).onPressed, isNull);
  });
}
```

- [ ] **Step 2: Run it to confirm it fails**

Run: `flutter test test/core/widgets/custom_icon_button_test.dart`
Expected: FAIL — `Target of URI doesn't exist`.

- [ ] **Step 3: Write the implementation**

Create `lib/core/widgets/custom_icon_button.dart`:

```dart
import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_tone.dart';
import '../../app/theme/color_scheme.dart';

enum CustomIconButtonStyle { soft, filled, neutral, outlined, plain }

class CustomIconButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback? onTap;
  final String tooltip;
  final CustomIconButtonStyle style;
  final AppTone tone;
  final double size;

  const CustomIconButton({
    super.key,
    required this.icon,
    required this.onTap,
    required this.tooltip,
    this.style = CustomIconButtonStyle.soft,
    this.tone = AppTone.info,
    this.size = 36,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = context.colorScheme;
    final colors = tone.colors;
    return IconButton(
      onPressed: onTap,
      tooltip: tooltip,
      icon: Icon(icon),
      style: IconButton.styleFrom(
        fixedSize: Size.square(size),
        minimumSize: Size.square(size),
        padding: EdgeInsets.zero,
        iconSize: size < 32
            ? 16
            : style == CustomIconButtonStyle.outlined
            ? 20
            : 18,
        backgroundColor: switch (style) {
          CustomIconButtonStyle.soft => colors.container,
          CustomIconButtonStyle.filled => colors.solid,
          CustomIconButtonStyle.neutral => scheme.surface,
          CustomIconButtonStyle.outlined => scheme.surfaceContainer,
          CustomIconButtonStyle.plain => Colors.transparent,
        },
        foregroundColor: switch (style) {
          CustomIconButtonStyle.soft => colors.onContainer,
          CustomIconButtonStyle.filled => AppColors.white,
          CustomIconButtonStyle.neutral ||
          CustomIconButtonStyle.outlined => scheme.onSurface,
          CustomIconButtonStyle.plain => scheme.onSurfaceVariant,
        },
        side: style == CustomIconButtonStyle.outlined
            ? BorderSide(color: scheme.outline)
            : null,
      ),
    );
  }
}
```

- [ ] **Step 4: Run it to confirm it passes**

Run: `flutter test test/core/widgets/custom_icon_button_test.dart`
Expected: PASS, 7 tests.

- [ ] **Step 5: Commit**

```bash
git add lib/core/widgets/custom_icon_button.dart test/core/widgets/custom_icon_button_test.dart
git commit -m "Add CustomIconButton" -m "Wakil's name, soft/filled/neutral styles and onTap, plus outlined (the back button) and plain (the sale-line remove). The tooltip is required so every icon-only control has a label, and the Material IconButton pads its hit area to 48 whatever the 28-36 visual size." -m "Refs #3" -m "Co-Authored-By: Claude Opus 5.5 (1M context) <noreply@anthropic.com>"
```

---

### Task 17: Text and numeric inputs

**Files:**
- Create: `lib/core/widgets/custom_text_input.dart`, `lib/core/widgets/custom_numeric_input.dart`
- Test: `test/core/widgets/custom_text_input_test.dart`, `test/core/widgets/custom_numeric_input_test.dart`

**Interfaces:**
- Consumes: `CustomBadge` (Task 9), `DigitsInputFormatter` (Task 6), `optional`/`fieldRequired` (Task 7).
- Produces: `CustomTextInput({required String label, required TextEditingController controller, bool isRequired, bool isOptional, String? hint, String? helper, String? errorText, String? Function(String?)? validator, TextInputType? keyboardType, int? maxLines = 1, int? minLines, Widget? prefix, Widget? suffix, bool enabled = true, ValueChanged<String>? onChanged, ValueChanged<String>? onSubmitted, bool obscureText = false, List<TextInputFormatter>? inputFormatters, TextInputAction? textInputAction, FocusNode? focusNode, TextDirection? textDirection})`; `CustomNumericInput({required String label, required TextEditingController controller, bool isRequired, bool isOptional, String? hint, String? helper, String? errorText, String? Function(String?)? validator, bool allowDecimal = true, String? prefix, String? suffix, Widget? suffixIcon, bool enabled = true, ValueChanged<String>? onChanged, TextInputAction? textInputAction})`.

- [ ] **Step 1: Write the failing tests**

Create `test/core/widgets/custom_text_input_test.dart`:

```dart
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:oil/core/widgets/custom_text_input.dart';

import '../../support/pump_app.dart';

void main() {
  for (final locale in testLocales) {
    final arabic = locale.languageCode == 'ar';

    group(locale.languageCode, () {
      late TextEditingController controller;

      setUp(() => controller = TextEditingController());
      tearDown(() => controller.dispose());

      Widget field({
        bool isRequired = false,
        bool isOptional = false,
        String? helper,
        String? errorText,
        ValueChanged<String>? onChanged,
        TextDirection? textDirection,
      }) {
        return testApp(
          SizedBox(
            width: 328,
            child: CustomTextInput(
              label: 'اسم العميل',
              controller: controller,
              hint: 'أحمد',
              isRequired: isRequired,
              isOptional: isOptional,
              helper: helper,
              errorText: errorText,
              onChanged: onChanged,
              textDirection: textDirection,
            ),
          ),
          locale: locale,
        );
      }

      testWidgets('shows the label, the required marker and the hint', (
        tester,
      ) async {
        await tester.pumpWidget(field(isRequired: true));

        expect(find.text('اسم العميل'), findsOneWidget);
        expect(find.text('*'), findsOneWidget);
        expect(find.text('أحمد'), findsOneWidget);
      });

      testWidgets('the label is spoken with the field', (tester) async {
        await tester.pumpWidget(field(isRequired: true));

        expect(
          find.bySemanticsLabel(
            RegExp('اسم العميل, ${arabic ? 'مطلوب' : 'Required'}'),
          ),
          findsOneWidget,
        );
      });

      testWidgets('an optional field shows the chip', (tester) async {
        await tester.pumpWidget(field(isOptional: true));

        expect(find.text(arabic ? 'اختياري' : 'Optional'), findsOneWidget);
      });

      testWidgets('an error replaces the helper', (tester) async {
        await tester.pumpWidget(field(helper: 'افتراضي', errorText: 'مطلوب'));

        expect(find.text('مطلوب'), findsOneWidget);
        expect(find.text('افتراضي'), findsNothing);
      });

      testWidgets('typing reports each change', (tester) async {
        final values = <String>[];
        await tester.pumpWidget(field(onChanged: values.add));

        await tester.enterText(find.byType(TextField), 'أحمد سعيد');
        expect(values, ['أحمد سعيد']);
      });

      testWidgets('a forced direction applies to the field only', (
        tester,
      ) async {
        await tester.pumpWidget(field(textDirection: TextDirection.ltr));

        expect(
          tester.widget<EditableText>(find.byType(EditableText)).textDirection,
          TextDirection.ltr,
        );
        expect(
          Directionality.of(tester.element(find.text('اسم العميل'))),
          arabic ? TextDirection.rtl : TextDirection.ltr,
        );
      });

      testWidgets('is accessible', (tester) async {
        await tester.pumpWidget(field(isRequired: true, helper: 'افتراضي'));

        await expectMeetsGuidelines(tester);
      });
    });
  }
}
```

Create `test/core/widgets/custom_numeric_input_test.dart`:

```dart
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:oil/core/widgets/custom_numeric_input.dart';

import '../../support/pump_app.dart';

void main() {
  late TextEditingController controller;

  setUp(() => controller = TextEditingController());
  tearDown(() => controller.dispose());

  Widget field({bool allowDecimal = true, String? suffix}) {
    return testApp(
      SizedBox(
        width: 146,
        child: CustomNumericInput(
          label: 'سعر اللتر',
          controller: controller,
          allowDecimal: allowDecimal,
          suffix: suffix,
        ),
      ),
    );
  }

  testWidgets('normalises Arabic-Indic digits', (tester) async {
    await tester.pumpWidget(field());

    await tester.enterText(find.byType(TextField), '١٢٫٥');
    expect(controller.text, '12.5');
  });

  testWidgets('an integer field rejects a decimal point', (tester) async {
    await tester.pumpWidget(field(allowDecimal: false));

    await tester.enterText(find.byType(TextField), '1.5');
    expect(controller.text, isEmpty);
  });

  testWidgets('shows its suffix', (tester) async {
    await tester.pumpWidget(field(suffix: 'لتر'));

    expect(find.text('لتر'), findsOneWidget);
    await expectMeetsGuidelines(tester);
  });
}
```

- [ ] **Step 2: Run them to confirm they fail**

Run: `flutter test test/core/widgets/custom_text_input_test.dart test/core/widgets/custom_numeric_input_test.dart`
Expected: FAIL — `Target of URI doesn't exist`.

- [ ] **Step 3: Write the implementation**

Create `lib/core/widgets/custom_text_input.dart`:

```dart
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../app/theme/app_spacing.dart';
import '../../app/theme/app_tone.dart';
import '../../app/theme/color_scheme.dart';
import '../../app/theme/typography_styles.dart';
import '../constants/locale_info.dart';
import 'custom_badge.dart';

class CustomTextInput extends StatelessWidget {
  final String label;
  final TextEditingController controller;
  final bool isRequired;
  final bool isOptional;
  final String? hint;
  final String? helper;
  final String? errorText;
  final String? Function(String?)? validator;
  final TextInputType? keyboardType;
  final int? maxLines;
  final int? minLines;
  final Widget? prefix;
  final Widget? suffix;
  final bool enabled;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;
  final bool obscureText;
  final List<TextInputFormatter>? inputFormatters;
  final TextInputAction? textInputAction;
  final FocusNode? focusNode;
  final TextDirection? textDirection;

  const CustomTextInput({
    super.key,
    required this.label,
    required this.controller,
    this.isRequired = false,
    this.isOptional = false,
    this.hint,
    this.helper,
    this.errorText,
    this.validator,
    this.keyboardType,
    this.maxLines = 1,
    this.minLines,
    this.prefix,
    this.suffix,
    this.enabled = true,
    this.onChanged,
    this.onSubmitted,
    this.obscureText = false,
    this.inputFormatters,
    this.textInputAction,
    this.focusNode,
    this.textDirection,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = context.colorScheme;
    final l10n = context.l10n;
    final start = prefix;
    final end = suffix;
    return MergeSemantics(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpacing.s4,
        children: [
          Semantics(
            label: isRequired ? '$label, ${l10n.fieldRequired}' : label,
            excludeSemantics: true,
            child: Row(
              spacing: AppSpacing.s4,
              children: [
                Flexible(
                  child: Text(
                    label,
                    style: TS.medium12.copyWith(color: scheme.onSurfaceVariant),
                  ),
                ),
                if (isRequired)
                  Text('*', style: TS.medium12.copyWith(color: scheme.error)),
                if (isOptional)
                  CustomBadge(text: l10n.optional, tone: AppTone.neutral),
              ],
            ),
          ),
          TextFormField(
            controller: controller,
            focusNode: focusNode,
            enabled: enabled,
            keyboardType: keyboardType,
            textInputAction: textInputAction,
            textDirection: textDirection,
            obscureText: obscureText,
            autocorrect: !obscureText,
            enableSuggestions: !obscureText,
            maxLines: obscureText ? 1 : maxLines,
            minLines: obscureText ? null : minLines,
            inputFormatters: inputFormatters,
            validator: validator,
            onChanged: onChanged,
            onFieldSubmitted: onSubmitted,
            onTapOutside: (_) => FocusScope.of(context).unfocus(),
            style: TS.medium14.copyWith(color: scheme.onSurface),
            decoration: InputDecoration(
              hintText: hint,
              helperText: helper,
              errorText: errorText,
              prefixIcon: start == null ? null : _Adornment(child: start),
              suffixIcon: end == null ? null : _Adornment(child: end),
            ),
          ),
        ],
      ),
    );
  }
}

class _Adornment extends StatelessWidget {
  final Widget child;

  const _Adornment({required this.child});

  @override
  Widget build(BuildContext context) {
    final color = context.colorScheme.onSurfaceVariant;
    return Padding(
      padding: const EdgeInsetsDirectional.symmetric(
        horizontal: AppSpacing.s12,
      ),
      child: IconTheme.merge(
        data: IconThemeData(size: 18, color: color),
        child: DefaultTextStyle.merge(
          style: TS.regular12.copyWith(color: color),
          child: Center(widthFactor: 1, child: child),
        ),
      ),
    );
  }
}
```

Create `lib/core/widgets/custom_numeric_input.dart`:

```dart
import 'package:flutter/material.dart';

import '../utils/digits_input_formatter.dart';
import 'custom_text_input.dart';

class CustomNumericInput extends StatelessWidget {
  final String label;
  final TextEditingController controller;
  final bool isRequired;
  final bool isOptional;
  final String? hint;
  final String? helper;
  final String? errorText;
  final String? Function(String?)? validator;
  final bool allowDecimal;
  final String? prefix;
  final String? suffix;
  final Widget? suffixIcon;
  final bool enabled;
  final ValueChanged<String>? onChanged;
  final TextInputAction? textInputAction;

  const CustomNumericInput({
    super.key,
    required this.label,
    required this.controller,
    this.isRequired = false,
    this.isOptional = false,
    this.hint,
    this.helper,
    this.errorText,
    this.validator,
    this.allowDecimal = true,
    this.prefix,
    this.suffix,
    this.suffixIcon,
    this.enabled = true,
    this.onChanged,
    this.textInputAction,
  });

  @override
  Widget build(BuildContext context) {
    final start = prefix;
    final end = suffix;
    return CustomTextInput(
      label: label,
      controller: controller,
      isRequired: isRequired,
      isOptional: isOptional,
      hint: hint,
      helper: helper,
      errorText: errorText,
      validator: validator,
      enabled: enabled,
      onChanged: onChanged,
      textInputAction: textInputAction,
      keyboardType: TextInputType.numberWithOptions(decimal: allowDecimal),
      inputFormatters: [DigitsInputFormatter(decimal: allowDecimal)],
      prefix: start == null ? null : Text(start),
      suffix: suffixIcon ?? (end == null ? null : Text(end)),
    );
  }
}
```

- [ ] **Step 4: Run them to confirm they pass**

Run: `flutter test test/core/widgets/custom_text_input_test.dart test/core/widgets/custom_numeric_input_test.dart`
Expected: PASS, 17 tests.

- [ ] **Step 5: Commit**

```bash
git add lib/core/widgets/custom_text_input.dart lib/core/widgets/custom_numeric_input.dart test/core/widgets/custom_text_input_test.dart test/core/widgets/custom_numeric_input_test.dart
git commit -m "Add CustomTextInput and CustomNumericInput" -m "Wakil's names and parameters, restyled by inputDecorationTheme so the FocusNode fill-swap is gone. Added: errorText for Cubit-driven FieldErrors, helper, the optional chip, and a working textDirection (wakil's inputDirection was never wired). The label is merged into the field's semantics and speaks 'required'. The numeric input normalises Arabic-Indic digits through DigitsInputFormatter." -m "Refs #3" -m "Co-Authored-By: Claude Opus 5.5 (1M context) <noreply@anthropic.com>"
```

---

### Task 18: `AppSearchBar`

**Files:**
- Create: `lib/core/widgets/app_search_bar.dart`
- Test: `test/core/widgets/app_search_bar_test.dart`

**Interfaces:**
- Consumes: `DigitsInputFormatter.normalizeDigits` (Task 6), `searchHint`/`clear` (Task 7).
- Produces: `AppSearchBar({ValueChanged<String>? onChanged, String? hintText, Duration debounce = const Duration(milliseconds: 400)})`.

- [ ] **Step 1: Write the failing test**

Create `test/core/widgets/app_search_bar_test.dart`:

```dart
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:oil/core/widgets/app_search_bar.dart';

import '../../support/pump_app.dart';

void main() {
  for (final locale in testLocales) {
    final arabic = locale.languageCode == 'ar';

    group(locale.languageCode, () {
      testWidgets('reports a query once typing settles', (tester) async {
        final queries = <String>[];
        await tester.pumpWidget(
          testApp(
            SizedBox(width: 358, child: AppSearchBar(onChanged: queries.add)),
            locale: locale,
          ),
        );

        await tester.enterText(find.byType(TextField), 'أحمد');
        await tester.pump(const Duration(milliseconds: 399));
        expect(queries, isEmpty);
        await tester.pump(const Duration(milliseconds: 1));
        expect(queries, ['أحمد']);
      });

      testWidgets('clearing reports at once', (tester) async {
        final queries = <String>[];
        await tester.pumpWidget(
          testApp(
            SizedBox(width: 358, child: AppSearchBar(onChanged: queries.add)),
            locale: locale,
          ),
        );

        await tester.enterText(find.byType(TextField), 'x');
        await tester.pump(const Duration(milliseconds: 400));
        await tester.tap(find.byTooltip(arabic ? 'مسح' : 'Clear'));
        await tester.pump();
        expect(queries, ['x', '']);
      });

      testWidgets('shows the localized hint and is accessible', (tester) async {
        await tester.pumpWidget(
          testApp(const SizedBox(width: 358, child: AppSearchBar()), locale: locale),
        );

        expect(find.text(arabic ? 'ابحث' : 'Search'), findsOneWidget);
        await expectMeetsGuidelines(tester);
      });
    });
  }

  testWidgets('Arabic-Indic digits reach the Cubit as ASCII', (tester) async {
    final queries = <String>[];
    await tester.pumpWidget(
      testApp(SizedBox(width: 358, child: AppSearchBar(onChanged: queries.add))),
    );

    await tester.enterText(find.byType(TextField), 'فاتورة ١٠٤٢');
    await tester.pump(const Duration(milliseconds: 400));
    expect(queries, ['فاتورة 1042']);
  });
}
```

- [ ] **Step 2: Run it to confirm it fails**

Run: `flutter test test/core/widgets/app_search_bar_test.dart`
Expected: FAIL — `Target of URI doesn't exist`.

- [ ] **Step 3: Write the implementation**

Create `lib/core/widgets/app_search_bar.dart`:

```dart
import 'dart:async';

import 'package:flutter/material.dart';

import '../../app/theme/app_icons.dart';
import '../../app/theme/color_scheme.dart';
import '../../app/theme/typography_styles.dart';
import '../constants/locale_info.dart';
import '../utils/digits_input_formatter.dart';

class AppSearchBar extends StatefulWidget {
  final ValueChanged<String>? onChanged;
  final String? hintText;
  final Duration debounce;

  const AppSearchBar({
    super.key,
    this.onChanged,
    this.hintText,
    this.debounce = const Duration(milliseconds: 400),
  });

  @override
  State<AppSearchBar> createState() => _AppSearchBarState();
}

class _AppSearchBarState extends State<AppSearchBar> {
  final _controller = TextEditingController();
  Timer? _debounce;

  @override
  void dispose() {
    _debounce?.cancel();
    _controller.dispose();
    super.dispose();
  }

  void _onChanged(String raw) {
    setState(() {});
    _debounce?.cancel();
    final callback = widget.onChanged;
    if (callback == null) return;
    final value = DigitsInputFormatter.normalizeDigits(raw);
    if (value.isEmpty || widget.debounce == Duration.zero) {
      callback(value);
      return;
    }
    _debounce = Timer(widget.debounce, () {
      if (mounted) callback(value);
    });
  }

  void _clear() {
    _controller.clear();
    _onChanged('');
  }

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: _controller,
      onChanged: _onChanged,
      onTapOutside: (_) => FocusScope.of(context).unfocus(),
      textInputAction: TextInputAction.search,
      style: TS.medium14.copyWith(color: context.colorScheme.onSurface),
      decoration: InputDecoration(
        hintText: widget.hintText ?? context.l10n.searchHint,
        prefixIcon: const Icon(AppIcons.search, size: 18),
        suffixIcon: _controller.text.isEmpty
            ? null
            : IconButton(
                tooltip: context.l10n.clear,
                onPressed: _clear,
                icon: const Icon(AppIcons.close, size: 18),
              ),
      ),
    );
  }
}
```

- [ ] **Step 4: Run it to confirm it passes**

Run: `flutter test test/core/widgets/app_search_bar_test.dart`
Expected: PASS, 7 tests.

- [ ] **Step 5: Commit**

```bash
git add lib/core/widgets/app_search_bar.dart test/core/widgets/app_search_bar_test.dart
git commit -m "Add AppSearchBar" -m "Wakil's name, parameters and exact debounce semantics: empty or zero debounce fires at once, the timer checks mounted, dispose cancels it. Added a labelled clear action and digit normalisation, so a Cubit receives '1042' however the invoice number was typed." -m "Refs #3" -m "Co-Authored-By: Claude Opus 5.5 (1M context) <noreply@anthropic.com>"
```

---

### Task 19: `AppAutocompleteField`

**Files:**
- Create: `lib/core/widgets/app_autocomplete_field.dart`
- Test: `test/core/widgets/app_autocomplete_field_test.dart`

**Interfaces:**
- Consumes: `CustomTextInput` (Task 17).
- Produces: `AppAutocompleteField<T extends Object>({required String label, required TextEditingController controller, required FutureOr<Iterable<T>> Function(String query) optionsBuilder, required String Function(T option) displayString, required ValueChanged<T> onSelected, bool isRequired = false, String? hint, String? errorText, FocusNode? focusNode})`.

- [ ] **Step 1: Write the failing test**

Create `test/core/widgets/app_autocomplete_field_test.dart`:

```dart
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:oil/core/widgets/app_autocomplete_field.dart';

import '../../support/pump_app.dart';

const _brands = ['Mobil', 'Mobil 1', 'Castrol'];

void main() {
  for (final locale in testLocales) {
    group(locale.languageCode, () {
      late TextEditingController controller;

      setUp(() => controller = TextEditingController());
      tearDown(() => controller.dispose());

      Widget field(ValueChanged<String> onSelected) {
        return testApp(
          SizedBox(
            width: 200,
            child: AppAutocompleteField<String>(
              label: 'الماركة',
              controller: controller,
              optionsBuilder: (query) =>
                  _brands.where((brand) => brand.startsWith(query)),
              displayString: (brand) => brand,
              onSelected: onSelected,
            ),
          ),
          locale: locale,
        );
      }

      testWidgets('suggests matches and fills the field on selection', (
        tester,
      ) async {
        String? picked;
        await tester.pumpWidget(field((brand) => picked = brand));

        await tester.enterText(find.byType(TextField), 'Mob');
        await tester.pumpAndSettle();
        expect(find.text('Mobil 1'), findsOneWidget);
        expect(find.text('Castrol'), findsNothing);

        await tester.tap(find.text('Mobil 1'));
        await tester.pumpAndSettle();
        expect(picked, 'Mobil 1');
        expect(controller.text, 'Mobil 1');
      });

      testWidgets('options open below the field, as wide as it', (
        tester,
      ) async {
        await tester.pumpWidget(field((_) {}));

        await tester.enterText(find.byType(TextField), 'Mob');
        await tester.pumpAndSettle();
        final input = tester.getRect(find.byType(TextField));
        final option = tester.getRect(
          find.ancestor(of: find.text('Mobil'), matching: find.byType(InkWell)),
        );
        expect(option.top, greaterThanOrEqualTo(input.bottom));
        expect(option.height, greaterThanOrEqualTo(48));
        await expectMeetsGuidelines(tester);
      });
    });
  }
}
```

- [ ] **Step 2: Run it to confirm it fails**

Run: `flutter test test/core/widgets/app_autocomplete_field_test.dart`
Expected: FAIL — `Target of URI doesn't exist`.

- [ ] **Step 3: Write the implementation**

Create `lib/core/widgets/app_autocomplete_field.dart`:

```dart
import 'dart:async';

import 'package:flutter/material.dart';

import '../../app/theme/app_radii.dart';
import '../../app/theme/app_spacing.dart';
import '../../app/theme/color_scheme.dart';
import '../../app/theme/typography_styles.dart';
import 'custom_text_input.dart';

class AppAutocompleteField<T extends Object> extends StatefulWidget {
  final String label;
  final TextEditingController controller;
  final FutureOr<Iterable<T>> Function(String query) optionsBuilder;
  final String Function(T option) displayString;
  final ValueChanged<T> onSelected;
  final bool isRequired;
  final String? hint;
  final String? errorText;
  final FocusNode? focusNode;

  const AppAutocompleteField({
    super.key,
    required this.label,
    required this.controller,
    required this.optionsBuilder,
    required this.displayString,
    required this.onSelected,
    this.isRequired = false,
    this.hint,
    this.errorText,
    this.focusNode,
  });

  @override
  State<AppAutocompleteField<T>> createState() =>
      _AppAutocompleteFieldState<T>();
}

class _AppAutocompleteFieldState<T extends Object>
    extends State<AppAutocompleteField<T>> {
  FocusNode? _ownFocusNode;

  FocusNode get _focusNode =>
      widget.focusNode ?? (_ownFocusNode ??= FocusNode());

  @override
  void dispose() {
    _ownFocusNode?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return RawAutocomplete<T>(
      textEditingController: widget.controller,
      focusNode: _focusNode,
      displayStringForOption: widget.displayString,
      optionsBuilder: (value) => widget.optionsBuilder(value.text),
      onSelected: widget.onSelected,
      fieldViewBuilder: (context, controller, focusNode, onFieldSubmitted) =>
          CustomTextInput(
            label: widget.label,
            controller: controller,
            focusNode: focusNode,
            isRequired: widget.isRequired,
            hint: widget.hint,
            errorText: widget.errorText,
            onSubmitted: (_) => onFieldSubmitted(),
          ),
      optionsViewBuilder: (context, onSelected, options) => _Options<T>(
        options: options,
        displayString: widget.displayString,
        onSelected: onSelected,
      ),
    );
  }
}

class _Options<T extends Object> extends StatelessWidget {
  final Iterable<T> options;
  final String Function(T option) displayString;
  final AutocompleteOnSelected<T> onSelected;

  const _Options({
    required this.options,
    required this.displayString,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = context.colorScheme;
    final highlighted = AutocompleteHighlightedOption.of(context);
    return Align(
      alignment: AlignmentDirectional.topStart,
      child: Padding(
        padding: const EdgeInsetsDirectional.only(top: AppSpacing.s4),
        child: Material(
          color: scheme.surfaceContainer,
          clipBehavior: Clip.antiAlias,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadii.field),
            side: BorderSide(color: scheme.outlineVariant),
          ),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxHeight: 240),
            child: ListView(
              shrinkWrap: true,
              padding: const EdgeInsetsDirectional.all(AppSpacing.s4),
              children: [
                for (final (index, option) in options.indexed)
                  MergeSemantics(
                    child: Semantics(
                      button: true,
                      child: InkWell(
                        onTap: () => onSelected(option),
                        child: Container(
                          constraints: const BoxConstraints(minHeight: 48),
                          alignment: AlignmentDirectional.centerStart,
                          padding: const EdgeInsetsDirectional.symmetric(
                            horizontal: AppSpacing.s8,
                          ),
                          decoration: BoxDecoration(
                            color: index == highlighted
                                ? scheme.primaryContainer
                                : null,
                            borderRadius: BorderRadius.circular(
                              AppRadii.segment,
                            ),
                          ),
                          child: Text(
                            displayString(option),
                            style: TS.regular13.copyWith(
                              color: scheme.onSurface,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
```

- [ ] **Step 4: Run it to confirm it passes**

Run: `flutter test test/core/widgets/app_autocomplete_field_test.dart`
Expected: PASS, 4 tests.

- [ ] **Step 5: Commit**

```bash
git add lib/core/widgets/app_autocomplete_field.dart test/core/widgets/app_autocomplete_field_test.dart
git commit -m "Add AppAutocompleteField" -m "RawAutocomplete with CustomTextInput as its field, for the product brand and viscosity and the new-sale customer name. Options open below at the start edge, as wide as the field, with 48 dp labelled rows and the highlighted row on the primary container." -m "Refs #3" -m "Co-Authored-By: Claude Opus 5.5 (1M context) <noreply@anthropic.com>"
```

---

### Task 20: `CustomSegmentedControl`

**Files:**
- Create: `lib/core/widgets/custom_segmented_control.dart`
- Test: `test/core/widgets/custom_segmented_control_test.dart`

**Interfaces:**
- Produces: `CustomSegmentedControl<T>({required T selected, required List<(T, String)> segments, required ValueChanged<T> onSegmentChanged, bool compact = false})`.

- [ ] **Step 1: Write the failing test**

Create `test/core/widgets/custom_segmented_control_test.dart`:

```dart
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:oil/core/widgets/custom_segmented_control.dart';

import '../../support/pump_app.dart';

const _segments = [('cash', 'كاش'), ('deferred', 'آجل')];

void main() {
  for (final locale in testLocales) {
    group(locale.languageCode, () {
      Widget control(ValueChanged<String> onChanged, {bool compact = false}) {
        return testApp(
          SizedBox(
            width: 200,
            child: CustomSegmentedControl<String>(
              selected: 'cash',
              segments: _segments,
              onSegmentChanged: onChanged,
              compact: compact,
            ),
          ),
          locale: locale,
        );
      }

      testWidgets('selecting another segment reports its value', (
        tester,
      ) async {
        final picked = <String>[];
        await tester.pumpWidget(control(picked.add));

        await tester.tap(find.text('آجل'));
        expect(picked, ['deferred']);
      });

      testWidgets('tapping the selected segment does nothing', (tester) async {
        final picked = <String>[];
        await tester.pumpWidget(control(picked.add));

        await tester.tap(find.text('كاش'));
        expect(picked, isEmpty);
      });

      testWidgets('the first segment sits at the start', (tester) async {
        await tester.pumpWidget(control((_) {}));

        final first = tester.getCenter(find.text('كاش')).dx;
        final second = tester.getCenter(find.text('آجل')).dx;
        expect(locale.languageCode == 'ar' ? first > second : first < second, isTrue);
      });

      testWidgets('exposes selection to assistive technology', (tester) async {
        await tester.pumpWidget(control((_) {}));

        expect(
          tester.getSemantics(find.text('كاش')),
          containsSemantics(
            label: 'كاش',
            isButton: true,
            isSelected: true,
            isInMutuallyExclusiveGroup: true,
          ),
        );
      });

      testWidgets('is accessible full width and compact', (tester) async {
        await tester.pumpWidget(control((_) {}));
        await expectMeetsGuidelines(tester);

        await tester.pumpWidget(control((_) {}, compact: true));
        await expectMeetsGuidelines(tester);
      });
    });
  }
}
```

- [ ] **Step 2: Run it to confirm it fails**

Run: `flutter test test/core/widgets/custom_segmented_control_test.dart`
Expected: FAIL — `Target of URI doesn't exist`.

- [ ] **Step 3: Write the implementation**

Create `lib/core/widgets/custom_segmented_control.dart`:

```dart
import 'package:flutter/material.dart';

import '../../app/theme/app_radii.dart';
import '../../app/theme/app_spacing.dart';
import '../../app/theme/color_scheme.dart';
import '../../app/theme/typography_styles.dart';

class CustomSegmentedControl<T> extends StatelessWidget {
  final T selected;
  final List<(T, String)> segments;
  final ValueChanged<T> onSegmentChanged;
  final bool compact;

  const CustomSegmentedControl({
    super.key,
    required this.selected,
    required this.segments,
    required this.onSegmentChanged,
    this.compact = false,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = context.colorScheme;
    final items = [
      for (final (value, label) in segments)
        _Segment(
          label: label,
          selected: value == selected,
          compact: compact,
          onTap: value == selected ? null : () => onSegmentChanged(value),
        ),
    ];
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 48),
      child: Stack(
        children: [
          PositionedDirectional(
            top: AppSpacing.s4,
            bottom: AppSpacing.s4,
            start: 0,
            end: 0,
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: scheme.surface,
                border: Border.all(color: scheme.outline),
                borderRadius: BorderRadius.circular(AppRadii.field),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsetsDirectional.symmetric(
              horizontal: AppSpacing.s4,
            ),
            child: Row(
              mainAxisSize: compact ? MainAxisSize.min : MainAxisSize.max,
              spacing: AppSpacing.s2,
              children: [
                for (final item in items)
                  compact ? item : Expanded(child: item),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Segment extends StatelessWidget {
  final String label;
  final bool selected;
  final bool compact;
  final VoidCallback? onTap;

  const _Segment({
    required this.label,
    required this.selected,
    required this.compact,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = context.colorScheme;
    return MergeSemantics(
      child: Semantics(
        button: true,
        selected: selected,
        inMutuallyExclusiveGroup: true,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsetsDirectional.symmetric(
              vertical: AppSpacing.s8,
            ),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              constraints: const BoxConstraints(minHeight: 32),
              alignment: Alignment.center,
              padding: compact
                  ? const EdgeInsetsDirectional.symmetric(
                      horizontal: AppSpacing.s16,
                    )
                  : null,
              decoration: BoxDecoration(
                color: selected ? scheme.primary : Colors.transparent,
                borderRadius: BorderRadius.circular(AppRadii.segment),
              ),
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TS.bold13.copyWith(
                  color: selected ? scheme.onPrimary : scheme.onSurface,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
```

- [ ] **Step 4: Run it to confirm it passes**

Run: `flutter test test/core/widgets/custom_segmented_control_test.dart`
Expected: PASS, 10 tests.

- [ ] **Step 5: Commit**

```bash
git add lib/core/widgets/custom_segmented_control.dart test/core/widgets/custom_segmented_control_test.dart
git commit -m "Add CustomSegmentedControl" -m "Wakil's name, onSegmentChanged and compact, with typed values instead of an index so the language toggle can hold Locales. Custom because SegmentedButton cannot draw a pill inset in a track. Each segment is a selected-state, mutually-exclusive button with a 48 dp hit height around the 40 dp track; tapping the selected segment does nothing." -m "Refs #3" -m "Co-Authored-By: Claude Opus 5.5 (1M context) <noreply@anthropic.com>"
```

---

### Task 21: `QuantityStepper`

**Files:**
- Create: `lib/core/widgets/quantity_stepper.dart`
- Test: `test/core/widgets/quantity_stepper_test.dart`

**Interfaces:**
- Consumes: `CustomIconButton` (Task 16), `increase`/`decrease` (Task 7).
- Produces: `QuantityStepper({required int value, required ValueChanged<int> onChanged, int min = 0, int? max, String? unit})`.

- [ ] **Step 1: Write the failing test**

Create `test/core/widgets/quantity_stepper_test.dart`:

```dart
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:oil/core/widgets/quantity_stepper.dart';

import '../../support/pump_app.dart';

void main() {
  for (final locale in testLocales) {
    final arabic = locale.languageCode == 'ar';
    final increase = arabic ? 'زوّد' : 'Increase';
    final decrease = arabic ? 'قلّل' : 'Decrease';

    group(locale.languageCode, () {
      Widget stepper({int start = 2, int min = 0, int? max}) {
        var value = start;
        return testApp(
          StatefulBuilder(
            builder: (context, setState) => QuantityStepper(
              value: value,
              min: min,
              max: max,
              unit: 'لتر',
              onChanged: (next) => setState(() => value = next),
            ),
          ),
          locale: locale,
        );
      }

      testWidgets('plus and minus change the value', (tester) async {
        await tester.pumpWidget(stepper());

        await tester.tap(find.byTooltip(increase));
        await tester.pump();
        expect(find.text('3 لتر'), findsOneWidget);
        await tester.tap(find.byTooltip(decrease));
        await tester.pump();
        expect(find.text('2 لتر'), findsOneWidget);
      });

      testWidgets('the buttons disable at the bounds', (tester) async {
        await tester.pumpWidget(stepper(start: 1, min: 1, max: 1));

        final buttons = tester.widgetList<IconButton>(find.byType(IconButton));
        expect(buttons.every((button) => button.onPressed == null), isTrue);
      });

      testWidgets('minus stays on the left in both languages', (tester) async {
        await tester.pumpWidget(stepper());

        expect(
          tester.getCenter(find.byTooltip(decrease)).dx,
          lessThan(tester.getCenter(find.byTooltip(increase)).dx),
        );
      });

      testWidgets('exposes increase and decrease actions', (tester) async {
        await tester.pumpWidget(stepper());

        expect(
          tester.getSemantics(find.byType(QuantityStepper)),
          containsSemantics(
            value: '2 لتر',
            hasIncreaseAction: true,
            hasDecreaseAction: true,
          ),
        );
      });

      testWidgets('is accessible', (tester) async {
        await tester.pumpWidget(stepper());

        await expectMeetsGuidelines(tester);
      });
    });
  }
}
```

- [ ] **Step 2: Run it to confirm it fails**

Run: `flutter test test/core/widgets/quantity_stepper_test.dart`
Expected: FAIL — `Target of URI doesn't exist`.

- [ ] **Step 3: Write the implementation**

Create `lib/core/widgets/quantity_stepper.dart`:

```dart
import 'package:flutter/material.dart';

import '../../app/theme/app_icons.dart';
import '../../app/theme/color_scheme.dart';
import '../../app/theme/typography_styles.dart';
import '../constants/locale_info.dart';
import '../utils/app_format.dart';
import 'custom_icon_button.dart';

class QuantityStepper extends StatelessWidget {
  final int value;
  final ValueChanged<int> onChanged;
  final int min;
  final int? max;
  final String? unit;

  const QuantityStepper({
    super.key,
    required this.value,
    required this.onChanged,
    this.min = 0,
    this.max,
    this.unit,
  });

  String _label(int amount) {
    final number = AppFormat.decimal(amount);
    return unit == null ? number : '$number $unit';
  }

  @override
  Widget build(BuildContext context) {
    final upper = max;
    final canDecrease = value > min;
    final canIncrease = upper == null || value < upper;
    void decrease() => onChanged(value - 1);
    void increase() => onChanged(value + 1);
    return Semantics(
      container: true,
      value: _label(value),
      increasedValue: canIncrease ? _label(value + 1) : null,
      decreasedValue: canDecrease ? _label(value - 1) : null,
      onIncrease: canIncrease ? increase : null,
      onDecrease: canDecrease ? decrease : null,
      child: Directionality(
        textDirection: TextDirection.ltr,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            CustomIconButton(
              icon: AppIcons.remove,
              tooltip: context.l10n.decrease,
              size: 28,
              onTap: canDecrease ? decrease : null,
            ),
            ExcludeSemantics(
              child: Text(
                _label(value),
                style: TS.semi14.copyWith(color: context.colorScheme.onSurface),
              ),
            ),
            CustomIconButton(
              icon: AppIcons.add,
              tooltip: context.l10n.increase,
              size: 28,
              onTap: canIncrease ? increase : null,
            ),
          ],
        ),
      ),
    );
  }
}
```

- [ ] **Step 4: Run it to confirm it passes**

Run: `flutter test test/core/widgets/quantity_stepper_test.dart`
Expected: PASS, 10 tests.

- [ ] **Step 5: Commit**

```bash
git add lib/core/widgets/quantity_stepper.dart test/core/widgets/quantity_stepper_test.dart
git commit -m "Add QuantityStepper" -m "Two 28 dp soft buttons whose 48 dp hit boxes butt against the value, which reproduces the design's 10 dp visual gap. Always laid out left-to-right so minus stays left in Arabic, as the design and every keypad do (spec D10). Exposes value, increase and decrease to screen readers and disables at its bounds." -m "Refs #3" -m "Co-Authored-By: Claude Opus 5.5 (1M context) <noreply@anthropic.com>"
```

---

### Task 22: Error, empty and scrollable-centre views

**Files:**
- Create: `lib/core/widgets/custom_error_view.dart`, `lib/core/widgets/custom_empty_view.dart`, `lib/core/widgets/scrollable_center.dart`
- Test: `test/core/widgets/custom_error_view_test.dart`, `test/core/widgets/custom_empty_view_test.dart`, `test/core/widgets/scrollable_center_test.dart`

**Interfaces:**
- Consumes: `CustomElevatedButton` (Task 15), `retry` (Task 7).
- Produces: `CustomErrorView({required String message, required VoidCallback onRetry, IconData icon = AppIcons.error})`; `CustomEmptyView({required String title, String? message, IconData icon = AppIcons.empty, Widget? action})`; `ScrollableCenter({required Widget child, EdgeInsetsGeometry? padding})`.

- [ ] **Step 1: Write the failing tests**

Create `test/core/widgets/custom_error_view_test.dart`:

```dart
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:oil/core/widgets/custom_error_view.dart';

import '../../support/pump_app.dart';

void main() {
  for (final locale in testLocales) {
    group(locale.languageCode, () {
      testWidgets('shows the message and a localized retry', (tester) async {
        var retries = 0;
        await tester.pumpWidget(
          testApp(
            CustomErrorView(message: 'حصلت مشكلة', onRetry: () => retries++),
            locale: locale,
          ),
        );

        expect(find.text('حصلت مشكلة'), findsOneWidget);
        await tester.tap(
          find.text(locale.languageCode == 'ar' ? 'حاول تاني' : 'Try again'),
        );
        expect(retries, 1);
        await expectMeetsGuidelines(tester);
      });
    });
  }
}
```

Create `test/core/widgets/custom_empty_view_test.dart`:

```dart
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:oil/app/theme/app_icons.dart';
import 'package:oil/core/widgets/custom_empty_view.dart';

import '../../support/pump_app.dart';

void main() {
  for (final locale in testLocales) {
    group(locale.languageCode, () {
      testWidgets('shows its title, message, icon and action', (tester) async {
        await tester.pumpWidget(
          testApp(
            CustomEmptyView(
              title: 'مفيش ديون',
              message: 'كل العملاء دافعين',
              action: TextButton(onPressed: () {}, child: const Text('بيع جديد')),
            ),
            locale: locale,
          ),
        );

        expect(find.text('مفيش ديون'), findsOneWidget);
        expect(find.text('كل العملاء دافعين'), findsOneWidget);
        expect(find.byIcon(AppIcons.empty), findsOneWidget);
        expect(find.text('بيع جديد'), findsOneWidget);
        await expectMeetsGuidelines(tester);
      });
    });
  }
}
```

Create `test/core/widgets/scrollable_center_test.dart`:

```dart
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:oil/core/widgets/scrollable_center.dart';

import '../../support/pump_app.dart';

void main() {
  testWidgets('centres its child in a scrollable that fills the viewport', (
    tester,
  ) async {
    await tester.pumpWidget(
      testApp(
        const SizedBox(
          width: 300,
          height: 400,
          child: ScrollableCenter(child: Text('فاضي')),
        ),
      ),
    );

    final box = tester.getRect(find.byType(ScrollableCenter));
    expect(tester.getCenter(find.text('فاضي')).dy, closeTo(box.center.dy, 1));
    expect(
      tester.widget<SingleChildScrollView>(find.byType(SingleChildScrollView)).physics,
      isA<AlwaysScrollableScrollPhysics>(),
    );
  });
}
```

- [ ] **Step 2: Run them to confirm they fail**

Run: `flutter test test/core/widgets/custom_error_view_test.dart test/core/widgets/custom_empty_view_test.dart test/core/widgets/scrollable_center_test.dart`
Expected: FAIL — `Target of URI doesn't exist`.

- [ ] **Step 3: Write the implementation**

Create `lib/core/widgets/custom_error_view.dart`:

```dart
import 'package:flutter/material.dart';

import '../../app/theme/app_icons.dart';
import '../../app/theme/app_spacing.dart';
import '../../app/theme/color_scheme.dart';
import '../../app/theme/typography_styles.dart';
import '../constants/locale_info.dart';
import 'custom_elevated_button.dart';

class CustomErrorView extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;
  final IconData icon;

  const CustomErrorView({
    super.key,
    required this.message,
    required this.onRetry,
    this.icon = AppIcons.error,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = context.colorScheme;
    return Padding(
      padding: const EdgeInsetsDirectional.symmetric(vertical: AppSpacing.s20),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        spacing: AppSpacing.s12,
        children: [
          Icon(icon, size: 40, color: scheme.error),
          Text(
            message,
            textAlign: TextAlign.center,
            style: TS.regular13.copyWith(color: scheme.onSurfaceVariant),
          ),
          CustomElevatedButton(
            variant: ButtonVariant.text,
            icon: AppIcons.restore,
            onPressed: onRetry,
            child: Text(context.l10n.retry),
          ),
        ],
      ),
    );
  }
}
```

Create `lib/core/widgets/custom_empty_view.dart`:

```dart
import 'package:flutter/material.dart';

import '../../app/theme/app_icons.dart';
import '../../app/theme/app_spacing.dart';
import '../../app/theme/color_scheme.dart';
import '../../app/theme/typography_styles.dart';

class CustomEmptyView extends StatelessWidget {
  final String title;
  final String? message;
  final IconData icon;
  final Widget? action;

  const CustomEmptyView({
    super.key,
    required this.title,
    this.message,
    this.icon = AppIcons.empty,
    this.action,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = context.colorScheme;
    return Padding(
      padding: const EdgeInsetsDirectional.symmetric(vertical: AppSpacing.s20),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        spacing: AppSpacing.s8,
        children: [
          Icon(icon, size: 40, color: scheme.onSurfaceVariant),
          Text(
            title,
            textAlign: TextAlign.center,
            style: TS.bold15.copyWith(color: scheme.onSurface),
          ),
          if (message != null)
            Text(
              message!,
              textAlign: TextAlign.center,
              style: TS.regular13.copyWith(color: scheme.onSurfaceVariant),
            ),
          ?action,
        ],
      ),
    );
  }
}
```

Create `lib/core/widgets/scrollable_center.dart`:

```dart
import 'package:flutter/material.dart';

class ScrollableCenter extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry? padding;

  const ScrollableCenter({super.key, required this.child, this.padding});

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) => SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: padding,
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: constraints.maxHeight),
          child: Center(child: child),
        ),
      ),
    );
  }
}
```

- [ ] **Step 4: Run them to confirm they pass**

Run: `flutter test test/core/widgets/custom_error_view_test.dart test/core/widgets/custom_empty_view_test.dart test/core/widgets/scrollable_center_test.dart`
Expected: PASS, 5 tests.

- [ ] **Step 5: Commit**

```bash
git add lib/core/widgets/custom_error_view.dart lib/core/widgets/custom_empty_view.dart lib/core/widgets/scrollable_center.dart test/core/widgets/custom_error_view_test.dart test/core/widgets/custom_empty_view_test.dart test/core/widgets/scrollable_center_test.dart
git commit -m "Add the error, empty and scrollable-centre views" -m "CustomErrorView and ScrollableCenter keep wakil's names and shapes, with the retry label from l10n. CustomEmptyView is new: wakil has only a feature-local empty state, and the design has none, so every screen needed one." -m "Refs #3" -m "Co-Authored-By: Claude Opus 5.5 (1M context) <noreply@anthropic.com>"
```

---

### Task 23: Bottom sheets

**Files:**
- Create: `lib/core/widgets/app_bottom_sheet.dart`
- Test: `test/core/widgets/app_bottom_sheet_test.dart`

**Interfaces:**
- Consumes: `CustomIconButton` (Task 16), `AppTone` (Task 3).
- Produces: `SheetDragHandle()`; `SheetHeader({required String title, String? subtitle, IconData? icon, AppTone tone = AppTone.neutral, VoidCallback? onClose, Widget? action})`; `AppBottomSheet({required Widget child, String? title, String? subtitle, IconData? icon, AppTone tone = AppTone.neutral, Widget? headerAction, bool showClose = false, Widget? footer})`; `showAppBottomSheet<T>({required BuildContext context, required WidgetBuilder builder}) -> Future<T?>`.

- [ ] **Step 1: Write the failing test**

Create `test/core/widgets/app_bottom_sheet_test.dart`:

```dart
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:oil/app/theme/app_icons.dart';
import 'package:oil/app/theme/app_tone.dart';
import 'package:oil/core/widgets/app_bottom_sheet.dart';

import '../../support/pump_app.dart';

void main() {
  for (final locale in testLocales) {
    group(locale.languageCode, () {
      testWidgets('returns the value the sheet pops with', (tester) async {
        bool? result;
        await tester.pumpWidget(
          testApp(
            Builder(
              builder: (context) => TextButton(
                onPressed: () async {
                  result = await showAppBottomSheet<bool>(
                    context: context,
                    builder: (sheetContext) => AppBottomSheet(
                      title: 'المخزون مش كفاية',
                      child: TextButton(
                        onPressed: () => Navigator.of(sheetContext).pop(true),
                        child: const Text('تأكيد'),
                      ),
                    ),
                  );
                },
                child: const Text('افتح'),
              ),
            ),
            locale: locale,
          ),
        );

        await tester.tap(find.text('افتح'));
        await tester.pumpAndSettle();
        expect(find.text('المخزون مش كفاية'), findsOneWidget);
        await tester.tap(find.text('تأكيد'));
        await tester.pumpAndSettle();
        expect(result, isTrue);
      });

      testWidgets('the header shows the tone halo and a labelled close', (
        tester,
      ) async {
        await tester.pumpWidget(
          testApp(
            Builder(
              builder: (context) => TextButton(
                onPressed: () => showAppBottomSheet<void>(
                  context: context,
                  builder: (_) => const AppBottomSheet(
                    title: 'المخزون مش كفاية',
                    subtitle: 'Castrol GTX 20W-50',
                    icon: AppIcons.warning,
                    tone: AppTone.danger,
                    showClose: true,
                    child: Text('البيع هيتسجّل عادي'),
                  ),
                ),
                child: const Text('افتح'),
              ),
            ),
            locale: locale,
          ),
        );

        await tester.tap(find.text('افتح'));
        await tester.pumpAndSettle();
        final close = MaterialLocalizations.of(
          tester.element(find.byType(AppBottomSheet)),
        ).closeButtonTooltip;
        expect(find.byIcon(AppIcons.warning), findsOneWidget);
        expect(find.byTooltip(close), findsOneWidget);
        await expectMeetsGuidelines(tester);

        await tester.tap(find.byTooltip(close));
        await tester.pumpAndSettle();
        expect(find.byType(AppBottomSheet), findsNothing);
      });
    });
  }

  testWidgets('opens on the root navigator, above nested ones', (
    tester,
  ) async {
    await tester.pumpWidget(
      testApp(
        Navigator(
          onGenerateRoute: (_) => MaterialPageRoute<void>(
            builder: (context) => TextButton(
              onPressed: () => showAppBottomSheet<void>(
                context: context,
                builder: (_) =>
                    const AppBottomSheet(title: 'ورقة', child: SizedBox()),
              ),
              child: const Text('افتح'),
            ),
          ),
        ),
        framed: false,
      ),
    );

    await tester.tap(find.text('افتح'));
    await tester.pumpAndSettle();
    expect(
      find.ancestor(of: find.text('ورقة'), matching: find.byType(Navigator)),
      findsOneWidget,
    );
  });
}
```

- [ ] **Step 2: Run it to confirm it fails**

Run: `flutter test test/core/widgets/app_bottom_sheet_test.dart`
Expected: FAIL — `Target of URI doesn't exist`.

- [ ] **Step 3: Write the implementation**

Create `lib/core/widgets/app_bottom_sheet.dart`:

```dart
import 'package:flutter/material.dart';

import '../../app/theme/app_icons.dart';
import '../../app/theme/app_radii.dart';
import '../../app/theme/app_spacing.dart';
import '../../app/theme/app_tone.dart';
import '../../app/theme/color_scheme.dart';
import '../../app/theme/typography_styles.dart';
import 'custom_icon_button.dart';

class SheetDragHandle extends StatelessWidget {
  const SheetDragHandle({super.key});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Container(
        width: 40,
        height: 4,
        margin: const EdgeInsetsDirectional.only(top: AppSpacing.s12),
        decoration: BoxDecoration(
          color: context.colorScheme.outlineVariant,
          borderRadius: BorderRadius.circular(AppRadii.pill),
        ),
      ),
    );
  }
}

class SheetHeader extends StatelessWidget {
  final String title;
  final String? subtitle;
  final IconData? icon;
  final AppTone tone;
  final VoidCallback? onClose;
  final Widget? action;

  const SheetHeader({
    super.key,
    required this.title,
    this.subtitle,
    this.icon,
    this.tone = AppTone.neutral,
    this.onClose,
    this.action,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = context.colorScheme;
    final colors = tone.colors;
    return Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(
        AppSpacing.s20,
        AppSpacing.s14,
        AppSpacing.s20,
        0,
      ),
      child: Row(
        spacing: AppSpacing.s12,
        children: [
          if (icon != null)
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: colors.container,
                shape: BoxShape.circle,
              ),
              child: Icon(icon, size: 18, color: colors.color),
            ),
          Expanded(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Semantics(
                  header: true,
                  child: Text(
                    title,
                    style: TS.bold18.copyWith(color: scheme.onSurface),
                  ),
                ),
                if (subtitle != null)
                  Text(
                    subtitle!,
                    style: TS.regular13.copyWith(color: scheme.onSurfaceVariant),
                  ),
              ],
            ),
          ),
          ?action,
          if (onClose != null)
            CustomIconButton(
              icon: AppIcons.close,
              tooltip: MaterialLocalizations.of(context).closeButtonTooltip,
              style: CustomIconButtonStyle.plain,
              onTap: onClose,
            ),
        ],
      ),
    );
  }
}

class AppBottomSheet extends StatelessWidget {
  final Widget child;
  final String? title;
  final String? subtitle;
  final IconData? icon;
  final AppTone tone;
  final Widget? headerAction;
  final bool showClose;
  final Widget? footer;

  const AppBottomSheet({
    super.key,
    required this.child,
    this.title,
    this.subtitle,
    this.icon,
    this.tone = AppTone.neutral,
    this.headerAction,
    this.showClose = false,
    this.footer,
  });

  @override
  Widget build(BuildContext context) {
    final heading = title;
    final bottom = footer;
    return Padding(
      padding: EdgeInsetsDirectional.only(
        bottom: MediaQuery.viewInsetsOf(context).bottom,
      ),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const SheetDragHandle(),
            if (heading != null)
              SheetHeader(
                title: heading,
                subtitle: subtitle,
                icon: icon,
                tone: tone,
                action: headerAction,
                onClose: showClose ? () => Navigator.of(context).pop() : null,
              ),
            Flexible(
              child: SingleChildScrollView(
                padding: const EdgeInsetsDirectional.all(AppSpacing.s20),
                child: child,
              ),
            ),
            if (bottom != null)
              Padding(
                padding: const EdgeInsetsDirectional.fromSTEB(
                  AppSpacing.s20,
                  0,
                  AppSpacing.s20,
                  AppSpacing.s16,
                ),
                child: bottom,
              ),
          ],
        ),
      ),
    );
  }
}

Future<T?> showAppBottomSheet<T>({
  required BuildContext context,
  required WidgetBuilder builder,
}) {
  return showModalBottomSheet<T>(
    context: context,
    useRootNavigator: true,
    isScrollControlled: true,
    builder: builder,
  );
}
```

- [ ] **Step 4: Run it to confirm it passes**

Run: `flutter test test/core/widgets/app_bottom_sheet_test.dart`
Expected: PASS, 5 tests.

- [ ] **Step 5: Commit**

```bash
git add lib/core/widgets/app_bottom_sheet.dart test/core/widgets/app_bottom_sheet_test.dart
git commit -m "Add the bottom sheet kit" -m "Wakil's four symbols and parameters. Sheets open on the root navigator so they cover the bottom bar, which retires wakil's bottomOffset; they pad for the keyboard, use directional insets (wakil's header used fromLTRB), draw the design's tone halo, give the close button a tooltip and take a FormFooter as their footer. This is the vehicle of the confirm-then-continue pattern." -m "Refs #3" -m "Co-Authored-By: Claude Opus 5.5 (1M context) <noreply@anthropic.com>"
```

---

### Task 24: `CustomSnackBar`

**Files:**
- Create: `lib/core/widgets/custom_snackbar.dart`
- Test: `test/core/widgets/custom_snackbar_test.dart`

**Interfaces:**
- Produces: `abstract final class CustomSnackBar` with `static void showSuccess(BuildContext context, {required String message, Duration duration = const Duration(seconds: 3)})` and `static void showError(...)` (same parameters).

- [ ] **Step 1: Write the failing test**

Create `test/core/widgets/custom_snackbar_test.dart`:

```dart
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:oil/core/widgets/custom_snackbar.dart';

import '../../support/pump_app.dart';

Widget _host(Locale locale, void Function(BuildContext context) onTap) {
  return testApp(
    Builder(
      builder: (context) => TextButton(
        onPressed: () => onTap(context),
        child: const Text('احفظ'),
      ),
    ),
    locale: locale,
  );
}

Future<void> _settle(WidgetTester tester) async {
  await tester.pump(const Duration(seconds: 3));
  await tester.pumpAndSettle();
}

void main() {
  for (final locale in testLocales) {
    group(locale.languageCode, () {
      testWidgets('shows a message and dismisses itself', (tester) async {
        await tester.pumpWidget(
          _host(
            locale,
            (context) =>
                CustomSnackBar.showSuccess(context, message: 'اتسجلت الدفعة'),
          ),
        );

        await tester.tap(find.text('احفظ'));
        await tester.pumpAndSettle();
        expect(find.text('اتسجلت الدفعة'), findsOneWidget);
        await expectMeetsGuidelines(tester);

        await _settle(tester);
        expect(find.text('اتسجلت الدفعة'), findsNothing);
      });

      testWidgets('a second message replaces the first', (tester) async {
        var count = 0;
        await tester.pumpWidget(
          _host(
            locale,
            (context) =>
                CustomSnackBar.showError(context, message: 'خطأ ${++count}'),
          ),
        );

        await tester.tap(find.text('احفظ'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('احفظ'));
        await tester.pumpAndSettle();
        expect(find.text('خطأ 1'), findsNothing);
        expect(find.text('خطأ 2'), findsOneWidget);
        expect(tester.takeException(), isNull);

        await _settle(tester);
      });

      testWidgets('the close button dismisses it', (tester) async {
        await tester.pumpWidget(
          _host(
            locale,
            (context) => CustomSnackBar.showSuccess(context, message: 'تم'),
          ),
        );

        await tester.tap(find.text('احفظ'));
        await tester.pumpAndSettle();
        final close = MaterialLocalizations.of(
          tester.element(find.text('تم')),
        ).closeButtonTooltip;
        await tester.tap(find.byTooltip(close));
        await tester.pumpAndSettle();
        expect(find.text('تم'), findsNothing);
      });

      testWidgets('is announced as a live region', (tester) async {
        await tester.pumpWidget(
          _host(
            locale,
            (context) => CustomSnackBar.showSuccess(context, message: 'تم'),
          ),
        );

        await tester.tap(find.text('احفظ'));
        await tester.pumpAndSettle();
        expect(
          find.byWidgetPredicate(
            (widget) =>
                widget is Semantics && widget.properties.liveRegion == true,
          ),
          findsOneWidget,
        );

        await _settle(tester);
      });
    });
  }
}
```

- [ ] **Step 2: Run it to confirm it fails**

Run: `flutter test test/core/widgets/custom_snackbar_test.dart`
Expected: FAIL — `Target of URI doesn't exist`.

- [ ] **Step 3: Write the implementation**

Create `lib/core/widgets/custom_snackbar.dart`:

```dart
import 'dart:async';

import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_icons.dart';
import '../../app/theme/app_radii.dart';
import '../../app/theme/app_spacing.dart';
import '../../app/theme/app_tone.dart';
import '../../app/theme/typography_styles.dart';

abstract final class CustomSnackBar {
  static OverlayEntry? _current;

  static void showSuccess(
    BuildContext context, {
    required String message,
    Duration duration = const Duration(seconds: 3),
  }) => _show(
    context,
    message: message,
    tone: AppTone.success,
    icon: AppIcons.success,
    duration: duration,
  );

  static void showError(
    BuildContext context, {
    required String message,
    Duration duration = const Duration(seconds: 3),
  }) => _show(
    context,
    message: message,
    tone: AppTone.danger,
    icon: AppIcons.error,
    duration: duration,
  );

  static void _show(
    BuildContext context, {
    required String message,
    required AppTone tone,
    required IconData icon,
    required Duration duration,
  }) {
    final previous = _current;
    if (previous != null) {
      previous.remove();
      previous.dispose();
    }
    late final OverlayEntry entry;
    entry = OverlayEntry(
      builder: (_) => _SnackBar(
        message: message,
        tone: tone,
        icon: icon,
        duration: duration,
        onDismissed: () {
          if (!identical(_current, entry)) return;
          _current = null;
          entry.remove();
          entry.dispose();
        },
      ),
    );
    _current = entry;
    Overlay.of(context, rootOverlay: true).insert(entry);
  }
}

class _SnackBar extends StatefulWidget {
  final String message;
  final AppTone tone;
  final IconData icon;
  final Duration duration;
  final VoidCallback onDismissed;

  const _SnackBar({
    required this.message,
    required this.tone,
    required this.icon,
    required this.duration,
    required this.onDismissed,
  });

  @override
  State<_SnackBar> createState() => _SnackBarState();
}

class _SnackBarState extends State<_SnackBar>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 250),
  )..forward();
  late final Timer _timer = Timer(widget.duration, _dismiss);
  bool _dismissing = false;

  @override
  void initState() {
    super.initState();
    _timer;
  }

  Future<void> _dismiss() async {
    if (_dismissing) return;
    _dismissing = true;
    _timer.cancel();
    await _controller.reverse();
    if (mounted) widget.onDismissed();
  }

  @override
  void dispose() {
    _timer.cancel();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return PositionedDirectional(
      start: AppSpacing.s16,
      end: AppSpacing.s16,
      bottom: AppSpacing.s16 + MediaQuery.viewPaddingOf(context).bottom,
      child: SlideTransition(
        position: Tween(begin: const Offset(0, 1), end: Offset.zero).animate(
          CurvedAnimation(parent: _controller, curve: Curves.easeOut),
        ),
        child: FadeTransition(
          opacity: _controller,
          child: Semantics(
            liveRegion: true,
            child: Material(
              color: widget.tone.colors.solid,
              elevation: 3,
              borderRadius: BorderRadius.circular(AppRadii.button),
              child: Padding(
                padding: const EdgeInsetsDirectional.fromSTEB(
                  AppSpacing.s16,
                  AppSpacing.s4,
                  AppSpacing.s4,
                  AppSpacing.s4,
                ),
                child: Row(
                  spacing: AppSpacing.s12,
                  children: [
                    Icon(widget.icon, size: 20, color: AppColors.white),
                    Expanded(
                      child: Text(
                        widget.message,
                        style: TS.semi14.copyWith(color: AppColors.white),
                      ),
                    ),
                    IconButton(
                      tooltip: MaterialLocalizations.of(
                        context,
                      ).closeButtonTooltip,
                      onPressed: _dismiss,
                      icon: const Icon(
                        AppIcons.close,
                        size: 18,
                        color: AppColors.white,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
```

- [ ] **Step 4: Run it to confirm it passes**

Run: `flutter test test/core/widgets/custom_snackbar_test.dart`
Expected: PASS, 8 tests.

- [ ] **Step 5: Commit**

```bash
git add lib/core/widgets/custom_snackbar.dart test/core/widgets/custom_snackbar_test.dart
git commit -m "Add CustomSnackBar" -m "Wakil's showSuccess/showError API and one-at-a-time overlay, placed on the root overlay so a message from a tab screen paints above the bar and above a sheet's barrier. It slides vertically so direction never flips it, uses the solid success and danger tones, announces itself as a live region, and has a labelled close. Replacing a visible message removes and disposes its entry exactly once." -m "Refs #3" -m "Co-Authored-By: Claude Opus 5.5 (1M context) <noreply@anthropic.com>"
```

---

### Task 25: `DetailsScreenScaffold` and `FormFooter`

**Files:**
- Create: `lib/core/widgets/details_screen_scaffold.dart`, `lib/core/widgets/form_footer.dart`
- Test: `test/core/widgets/details_screen_scaffold_test.dart`, `test/core/widgets/form_footer_test.dart`

**Interfaces:**
- Consumes: `CustomIconButton` (Task 16), `CustomElevatedButton` (Task 15), `AppIcons.back` (Task 4).
- Produces: `DetailsScreenScaffold({required String title, String? subtitle, List<Widget> actions = const [], required Widget body, Widget? bottomBar})`; `FormFooter({required VoidCallback? onPrimary, required String primaryLabel, IconData? primaryIcon, VoidCallback? onSecondary, String? secondaryLabel, IconData? secondaryIcon, Widget? leading, bool isLoading = false, bool decorated = true})`.

- [ ] **Step 1: Write the failing tests**

Create `test/core/widgets/details_screen_scaffold_test.dart`:

```dart
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:oil/core/widgets/details_screen_scaffold.dart';

import '../../support/pump_app.dart';

String _backTooltip(WidgetTester tester) => MaterialLocalizations.of(
  tester.element(find.byType(DetailsScreenScaffold).last),
).backButtonTooltip;

void main() {
  for (final locale in testLocales) {
    group(locale.languageCode, () {
      testWidgets('a root screen has no back button', (tester) async {
        await tester.pumpWidget(
          testApp(
            const DetailsScreenScaffold(title: 'المبيعات', body: SizedBox()),
            locale: locale,
            framed: false,
          ),
        );

        expect(find.text('المبيعات'), findsOneWidget);
        expect(find.byTooltip(_backTooltip(tester)), findsNothing);
        expect(tester.getSize(find.byType(AppBar)).height, 58);
      });

      testWidgets('a pushed screen has a labelled back button that pops', (
        tester,
      ) async {
        await tester.pumpWidget(
          testApp(
            Builder(
              builder: (context) => TextButton(
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => const DetailsScreenScaffold(
                      title: 'بيع جديد',
                      subtitle: 'PDF · A5',
                      body: SizedBox(),
                    ),
                  ),
                ),
                child: const Text('افتح'),
              ),
            ),
            locale: locale,
          ),
        );

        await tester.tap(find.text('افتح'));
        await tester.pumpAndSettle();
        expect(tester.getSize(find.byType(AppBar)).height, 70);
        await expectMeetsGuidelines(tester);

        await tester.tap(find.byTooltip(_backTooltip(tester)));
        await tester.pumpAndSettle();
        expect(find.text('بيع جديد'), findsNothing);
      });

      testWidgets('the bottom bar sits below the body', (tester) async {
        await tester.pumpWidget(
          testApp(
            const DetailsScreenScaffold(
              title: 'منتج جديد',
              body: Text('body'),
              bottomBar: Text('footer'),
            ),
            locale: locale,
            framed: false,
          ),
        );

        expect(
          tester.getCenter(find.text('footer')).dy,
          greaterThan(tester.getCenter(find.text('body')).dy),
        );
      });
    });
  }
}
```

Create `test/core/widgets/form_footer_test.dart`:

```dart
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:oil/core/utils/money.dart';
import 'package:oil/core/widgets/form_footer.dart';
import 'package:oil/core/widgets/money_text.dart';

import '../../support/pump_app.dart';

void main() {
  for (final locale in testLocales) {
    final arabic = locale.languageCode == 'ar';

    group(locale.languageCode, () {
      testWidgets('a pair puts the primary first', (tester) async {
        await tester.pumpWidget(
          testApp(
            SizedBox(
              width: 390,
              child: FormFooter(
                onPrimary: () {},
                primaryLabel: 'طباعة',
                onSecondary: () {},
                secondaryLabel: 'مشاركة',
              ),
            ),
            locale: locale,
          ),
        );

        final primary = tester.getCenter(find.text('طباعة')).dx;
        final secondary = tester.getCenter(find.text('مشاركة')).dx;
        expect(arabic ? primary > secondary : primary < secondary, isTrue);
        await expectMeetsGuidelines(tester);
      });

      testWidgets('loading blocks both buttons', (tester) async {
        var taps = 0;
        await tester.pumpWidget(
          testApp(
            SizedBox(
              width: 390,
              child: FormFooter(
                onPrimary: () => taps++,
                primaryLabel: 'حفظ',
                onSecondary: () => taps++,
                secondaryLabel: 'إلغاء',
                isLoading: true,
              ),
            ),
            locale: locale,
          ),
        );

        expect(find.byType(CircularProgressIndicator), findsOneWidget);
        await tester.tap(find.text('إلغاء'));
        await tester.tap(find.byType(CircularProgressIndicator));
        expect(taps, 0);
      });

      testWidgets('a leading summary sits at the start', (tester) async {
        await tester.pumpWidget(
          testApp(
            SizedBox(
              width: 390,
              child: FormFooter(
                onPrimary: () {},
                primaryLabel: 'حفظ وإصدار الفاتورة',
                leading: const Text('3,190'),
              ),
            ),
            locale: locale,
          ),
        );

        final summary = tester.getCenter(find.text('3,190')).dx;
        final button = tester.getCenter(find.text('حفظ وإصدار الفاتورة')).dx;
        expect(arabic ? summary > button : summary < button, isTrue);
      });
    });
  }

  testWidgets('a wide summary scales down at 320 wide and 1.3x text', (
    tester,
  ) async {
    await tester.pumpWidget(
      testApp(
        SizedBox(
          width: 320,
          child: FormFooter(
            onPrimary: () {},
            primaryLabel: 'حفظ وإصدار الفاتورة',
            leading: const MoneyText(Money.pounds(1234567), size: MoneySize.lg),
          ),
        ),
        textScale: 1.3,
      ),
    );

    expect(tester.takeException(), isNull);
  });

  testWidgets('undecorated drops the bar', (tester) async {
    await tester.pumpWidget(
      testApp(
        SizedBox(
          width: 390,
          child: FormFooter(onPrimary: () {}, primaryLabel: 'حفظ', decorated: false),
        ),
      ),
    );

    expect(
      find.descendant(of: find.byType(FormFooter), matching: find.byType(SafeArea)),
      findsNothing,
    );
  });
}
```

- [ ] **Step 2: Run them to confirm they fail**

Run: `flutter test test/core/widgets/details_screen_scaffold_test.dart test/core/widgets/form_footer_test.dart`
Expected: FAIL — `Target of URI doesn't exist`.

- [ ] **Step 3: Write the implementation**

Create `lib/core/widgets/details_screen_scaffold.dart`:

```dart
import 'package:flutter/material.dart';

import '../../app/theme/app_icons.dart';
import '../../app/theme/app_spacing.dart';
import '../../app/theme/color_scheme.dart';
import '../../app/theme/typography_styles.dart';
import 'custom_icon_button.dart';

class DetailsScreenScaffold extends StatelessWidget {
  final String title;
  final String? subtitle;
  final List<Widget> actions;
  final Widget body;
  final Widget? bottomBar;

  const DetailsScreenScaffold({
    super.key,
    required this.title,
    this.subtitle,
    this.actions = const [],
    required this.body,
    this.bottomBar,
  });

  @override
  Widget build(BuildContext context) {
    final canPop = ModalRoute.of(context)?.canPop ?? false;
    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        toolbarHeight: subtitle == null ? null : 70,
        titleSpacing: canPop ? AppSpacing.s8 : AppSpacing.s16,
        actionsPadding: const EdgeInsetsDirectional.only(end: AppSpacing.s16),
        title: Row(
          spacing: AppSpacing.s4,
          children: [
            if (canPop)
              CustomIconButton(
                icon: AppIcons.back,
                style: CustomIconButtonStyle.outlined,
                size: 34,
                tooltip: MaterialLocalizations.of(context).backButtonTooltip,
                onTap: () => Navigator.of(context).maybePop(),
              ),
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, maxLines: 1, overflow: TextOverflow.ellipsis),
                  if (subtitle != null)
                    Text(
                      subtitle!,
                      style: TS.regular12.copyWith(
                        color: context.colorScheme.onSurfaceVariant,
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
        actions: actions,
      ),
      body: SafeArea(top: false, bottom: bottomBar == null, child: body),
      bottomNavigationBar: bottomBar,
    );
  }
}
```

Create `lib/core/widgets/form_footer.dart`:

```dart
import 'package:flutter/material.dart';

import '../../app/theme/app_spacing.dart';
import '../../app/theme/color_scheme.dart';
import 'custom_elevated_button.dart';

class FormFooter extends StatelessWidget {
  final VoidCallback? onPrimary;
  final String primaryLabel;
  final IconData? primaryIcon;
  final VoidCallback? onSecondary;
  final String? secondaryLabel;
  final IconData? secondaryIcon;
  final Widget? leading;
  final bool isLoading;
  final bool decorated;

  const FormFooter({
    super.key,
    required this.onPrimary,
    required this.primaryLabel,
    this.primaryIcon,
    this.onSecondary,
    this.secondaryLabel,
    this.secondaryIcon,
    this.leading,
    this.isLoading = false,
    this.decorated = true,
  });

  @override
  Widget build(BuildContext context) {
    final summary = leading;
    final secondary = secondaryLabel;
    final primary = CustomElevatedButton(
      onPressed: onPrimary,
      icon: primaryIcon,
      size: ButtonSize.xl,
      isLoading: isLoading,
      width: summary == null ? double.infinity : null,
      child: Text(primaryLabel),
    );
    final Widget content;
    if (summary != null) {
      content = Row(
        spacing: AppSpacing.s10,
        children: [
          Expanded(
            child: Align(
              alignment: AlignmentDirectional.centerStart,
              child: FittedBox(fit: BoxFit.scaleDown, child: summary),
            ),
          ),
          primary,
        ],
      );
    } else if (secondary != null) {
      content = Row(
        spacing: AppSpacing.s10,
        children: [
          Expanded(child: primary),
          Expanded(
            child: CustomElevatedButton(
              variant: ButtonVariant.ghost,
              size: ButtonSize.xl,
              icon: secondaryIcon,
              width: double.infinity,
              onPressed: isLoading ? null : onSecondary,
              child: Text(secondary),
            ),
          ),
        ],
      );
    } else {
      content = primary;
    }
    if (!decorated) return content;
    final scheme = context.colorScheme;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: scheme.surfaceContainer,
        border: Border(top: BorderSide(color: scheme.outlineVariant)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsetsDirectional.symmetric(
            horizontal: AppSpacing.s16,
            vertical: AppSpacing.s12,
          ),
          child: content,
        ),
      ),
    );
  }
}
```

- [ ] **Step 4: Run them to confirm they pass**

Run: `flutter test test/core/widgets/details_screen_scaffold_test.dart test/core/widgets/form_footer_test.dart`
Expected: PASS, 14 tests.

- [ ] **Step 5: Commit**

```bash
git add lib/core/widgets/details_screen_scaffold.dart lib/core/widgets/form_footer.dart test/core/widgets/details_screen_scaffold_test.dart test/core/widgets/form_footer_test.dart
git commit -m "Add DetailsScreenScaffold and FormFooter" -m "DetailsScreenScaffold keeps wakil's name and params but shows its outlined back button only when the route can pop, so one widget serves tab roots and pushed flows, and a subtitle lifts the toolbar from 58 to 70. FormFooter keeps wakil's names and puts the primary button first (spec D8, unlike wakil), scales a wide summary down instead of overflowing, and disables its secondary while loading." -m "Refs #3" -m "Co-Authored-By: Claude Opus 5.5 (1M context) <noreply@anthropic.com>"
```

---

### Task 26: Bottom navigation

**Files:**
- Create: `lib/core/widgets/custom_bottom_nav_bar.dart`, `lib/app/widgets/main_nav_scaffold.dart`
- Test: `test/core/widgets/custom_bottom_nav_bar_test.dart`, `test/app/widgets/main_nav_scaffold_test.dart`

**Interfaces:**
- Consumes: `navHome`…`navSettings` (#2), `AppIcons` (Task 4), `navigationBarTheme` (Task 8).
- Produces: `CustomBottomNavBar({required int currentIndex, required ValueChanged<int> onDestinationTap})`; `MainNavScaffold({required StatefulNavigationShell navigationShell})`.

- [ ] **Step 1: Write the failing tests**

Create `test/core/widgets/custom_bottom_nav_bar_test.dart`:

```dart
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:oil/core/widgets/custom_bottom_nav_bar.dart';

import '../../support/pump_app.dart';

void main() {
  for (final locale in testLocales) {
    final labels = locale.languageCode == 'ar'
        ? ['الرئيسية', 'المبيعات', 'المنتجات', 'المديونيات', 'الإعدادات']
        : ['Home', 'Sales', 'Products', 'Debts', 'Settings'];

    group(locale.languageCode, () {
      Widget bar(ValueChanged<int> onTap) => testApp(
        Scaffold(
          bottomNavigationBar: CustomBottomNavBar(
            currentIndex: 0,
            onDestinationTap: onTap,
          ),
        ),
        locale: locale,
        framed: false,
      );

      testWidgets('lists the five tabs, Home first in reading order', (
        tester,
      ) async {
        await tester.pumpWidget(bar((_) {}));

        final xs = [for (final label in labels) tester.getCenter(find.text(label)).dx];
        final ordered = [...xs]..sort();
        expect(
          xs,
          locale.languageCode == 'ar' ? ordered.reversed.toList() : ordered,
        );
      });

      testWidgets('reports the tapped destination', (tester) async {
        final taps = <int>[];
        await tester.pumpWidget(bar(taps.add));

        await tester.tap(find.text(labels[3]));
        expect(taps, [3]);
        await expectMeetsGuidelines(tester);
      });
    });
  }
}
```

Create `test/app/widgets/main_nav_scaffold_test.dart`:

```dart
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:oil/app/theme/light_theme.dart';
import 'package:oil/app/widgets/main_nav_scaffold.dart';
import 'package:oil/core/constants/app_locales.dart';
import 'package:oil/l10n/gen/app_localizations.dart';

GoRouter _router() => GoRouter(
  initialLocation: '/0',
  routes: [
    StatefulShellRoute.indexedStack(
      builder: (context, state, navigationShell) =>
          MainNavScaffold(navigationShell: navigationShell),
      branches: [
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: '/0',
              builder: (context, state) => const Text('root 0'),
              routes: [
                GoRoute(
                  path: 'detail',
                  builder: (context, state) => const Text('detail 0'),
                ),
              ],
            ),
          ],
        ),
        for (final index in [1, 2, 3, 4])
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/$index',
                builder: (context, state) => Text('root $index'),
              ),
            ],
          ),
      ],
    ),
  ],
);

Future<GoRouter> _pump(WidgetTester tester) async {
  final router = _router();
  addTearDown(router.dispose);
  await tester.pumpWidget(
    MaterialApp.router(
      routerConfig: router,
      theme: lightTheme,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocales.all,
      locale: AppLocales.arabic,
    ),
  );
  await tester.pumpAndSettle();
  return router;
}

void main() {
  testWidgets('tapping a destination switches branch', (tester) async {
    await _pump(tester);

    await tester.tap(find.text('المبيعات'));
    await tester.pumpAndSettle();
    expect(find.text('root 1'), findsOneWidget);
  });

  testWidgets('switching away and back keeps a branch stack', (tester) async {
    final router = await _pump(tester);

    router.go('/0/detail');
    await tester.pumpAndSettle();
    await tester.tap(find.text('المبيعات'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('الرئيسية'));
    await tester.pumpAndSettle();
    expect(find.text('detail 0'), findsOneWidget);
  });

  testWidgets('re-tapping the current tab pops it to its root', (
    tester,
  ) async {
    final router = await _pump(tester);

    router.go('/0/detail');
    await tester.pumpAndSettle();
    await tester.tap(find.text('الرئيسية'));
    await tester.pumpAndSettle();
    expect(find.text('root 0'), findsOneWidget);
    expect(find.text('detail 0'), findsNothing);
  });
}
```

- [ ] **Step 2: Run them to confirm they fail**

Run: `flutter test test/core/widgets/custom_bottom_nav_bar_test.dart test/app/widgets/main_nav_scaffold_test.dart`
Expected: FAIL — `Target of URI doesn't exist`.

- [ ] **Step 3: Write the implementation**

Create `lib/core/widgets/custom_bottom_nav_bar.dart`:

```dart
import 'package:flutter/material.dart';

import '../../app/theme/app_icons.dart';
import '../../app/theme/color_scheme.dart';
import '../constants/locale_info.dart';

class CustomBottomNavBar extends StatelessWidget {
  final int currentIndex;
  final ValueChanged<int> onDestinationTap;

  const CustomBottomNavBar({
    super.key,
    required this.currentIndex,
    required this.onDestinationTap,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return DecoratedBox(
      position: DecorationPosition.foreground,
      decoration: BoxDecoration(
        border: Border(
          top: BorderSide(color: context.colorScheme.outlineVariant),
        ),
      ),
      child: NavigationBar(
        selectedIndex: currentIndex,
        onDestinationSelected: onDestinationTap,
        destinations: [
          NavigationDestination(
            icon: const Icon(AppIcons.home),
            label: l10n.navHome,
          ),
          NavigationDestination(
            icon: const Icon(AppIcons.sales),
            label: l10n.navSales,
          ),
          NavigationDestination(
            icon: const Icon(AppIcons.products),
            label: l10n.navProducts,
          ),
          NavigationDestination(
            icon: const Icon(AppIcons.debts),
            label: l10n.navDebts,
          ),
          NavigationDestination(
            icon: const Icon(AppIcons.settings),
            label: l10n.navSettings,
          ),
        ],
      ),
    );
  }
}
```

Create `lib/app/widgets/main_nav_scaffold.dart`:

```dart
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/widgets/custom_bottom_nav_bar.dart';

class MainNavScaffold extends StatelessWidget {
  final StatefulNavigationShell navigationShell;

  const MainNavScaffold({super.key, required this.navigationShell});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: navigationShell,
      bottomNavigationBar: CustomBottomNavBar(
        currentIndex: navigationShell.currentIndex,
        onDestinationTap: (index) => navigationShell.goBranch(
          index,
          initialLocation: index == navigationShell.currentIndex,
        ),
      ),
    );
  }
}
```

- [ ] **Step 4: Run them to confirm they pass**

Run: `flutter test test/core/widgets/custom_bottom_nav_bar_test.dart test/app/widgets/main_nav_scaffold_test.dart`
Expected: PASS, 7 tests.

- [ ] **Step 5: Commit**

```bash
git add lib/core/widgets/custom_bottom_nav_bar.dart lib/app/widgets/main_nav_scaffold.dart test/core/widgets/custom_bottom_nav_bar_test.dart test/app/widgets/main_nav_scaffold_test.dart
git commit -m "Add CustomBottomNavBar and MainNavScaffold" -m "Wakil's names and params. The bar wraps M3 NavigationBar for selection semantics and safe-area handling, draws its top border in the foreground because a background border hides under the bar's opaque Material, and writes Home first so RTL puts it on the right. MainNavScaffold re-taps a tab to pop it to its root, as wakil does, without wakil's FAB or URL-based bar hiding." -m "Refs #3" -m "Co-Authored-By: Claude Opus 5.5 (1M context) <noreply@anthropic.com>"
```

---

### Task 27: The widget gallery

**Files:**
- Create: `lib/app/gallery/gallery_view.dart`
- Test: `test/app/gallery/gallery_view_test.dart`

**Interfaces:**
- Consumes: every kit widget (Tasks 9–26), `settingsGallery` (Task 7).
- Produces: `GalleryView()` (a `StatefulWidget`).

- [ ] **Step 1: Write the failing test**

Create `test/app/gallery/gallery_view_test.dart`:

```dart
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:oil/app/gallery/gallery_view.dart';

import '../../support/pump_app.dart';

Future<void> _loadFonts() async {
  final cairo = FontLoader('Cairo');
  for (final weight in ['Regular', 'Medium', 'SemiBold', 'Bold']) {
    cairo.addFont(rootBundle.load('assets/fonts/Cairo-$weight.ttf'));
  }
  await cairo.load();
  await (FontLoader(
    'Lucide',
  )..addFont(rootBundle.load('assets/fonts/Lucide.ttf'))).load();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(_loadFonts);

  for (final size in const [Size(390, 844), Size(320, 640)]) {
    for (final scale in const [1.0, 1.3]) {
      for (final locale in testLocales) {
        testWidgets(
          'renders at ${size.width.toInt()} wide, ${scale}x text, ${locale.languageCode}',
          (tester) async {
            tester.view.physicalSize = size;
            tester.view.devicePixelRatio = 1;
            addTearDown(tester.view.reset);

            await tester.pumpWidget(
              testApp(
                const GalleryView(),
                locale: locale,
                framed: false,
                textScale: scale,
              ),
            );
            await tester.pumpAndSettle();

            expect(tester.takeException(), isNull);
          },
        );
      }
    }
  }

  testWidgets('switches its own locale without the app', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(testApp(const GalleryView(), framed: false));

    await tester.tap(find.text('En'));
    await tester.pumpAndSettle();
    expect(
      Directionality.of(tester.element(find.text('Buttons'))),
      TextDirection.ltr,
    );
  });
}
```

- [ ] **Step 2: Run it to confirm it fails**

Run: `flutter test test/app/gallery/gallery_view_test.dart`
Expected: FAIL — `Target of URI doesn't exist`.

- [ ] **Step 3: Write the implementation**

Create `lib/app/gallery/gallery_view.dart`:

```dart
import 'package:flutter/material.dart';

import '../../core/constants/app_locales.dart';
import '../../core/constants/locale_info.dart';
import '../../core/error/field_error.dart';
import '../../core/presentation/utils/enum_localization.dart';
import '../../core/utils/app_format.dart';
import '../../core/utils/money.dart';
import '../../core/widgets/app_autocomplete_field.dart';
import '../../core/widgets/app_bottom_sheet.dart';
import '../../core/widgets/app_list_tile.dart';
import '../../core/widgets/app_search_bar.dart';
import '../../core/widgets/callout_panel.dart';
import '../../core/widgets/custom_badge.dart';
import '../../core/widgets/custom_elevated_button.dart';
import '../../core/widgets/custom_empty_view.dart';
import '../../core/widgets/custom_error_view.dart';
import '../../core/widgets/custom_icon_button.dart';
import '../../core/widgets/custom_numeric_input.dart';
import '../../core/widgets/custom_segmented_control.dart';
import '../../core/widgets/custom_snackbar.dart';
import '../../core/widgets/custom_text_input.dart';
import '../../core/widgets/details_screen_scaffold.dart';
import '../../core/widgets/divided_list.dart';
import '../../core/widgets/form_footer.dart';
import '../../core/widgets/metric_tile.dart';
import '../../core/widgets/money_text.dart';
import '../../core/widgets/quantity_stepper.dart';
import '../../core/widgets/section_card.dart';
import '../../core/widgets/section_header.dart';
import '../theme/app_icons.dart';
import '../theme/app_spacing.dart';
import '../theme/app_tone.dart';
import '../theme/typography_styles.dart';

class GalleryView extends StatefulWidget {
  const GalleryView({super.key});

  @override
  State<GalleryView> createState() => _GalleryViewState();
}

class _GalleryViewState extends State<GalleryView> {
  Locale _locale = AppLocales.arabic;

  @override
  Widget build(BuildContext context) {
    return DetailsScreenScaffold(
      title: context.l10n.settingsGallery,
      actions: [
        CustomSegmentedControl<Locale>(
          compact: true,
          selected: _locale,
          segments: const [(AppLocales.arabic, 'ع'), (AppLocales.english, 'En')],
          onSegmentChanged: (locale) => setState(() => _locale = locale),
        ),
      ],
      body: Localizations.override(
        context: context,
        locale: _locale,
        child: const _GalleryBody(),
      ),
    );
  }
}

class _GalleryBody extends StatefulWidget {
  const _GalleryBody();

  @override
  State<_GalleryBody> createState() => _GalleryBodyState();
}

class _GalleryBodyState extends State<_GalleryBody> {
  final _customer = TextEditingController();
  final _product = TextEditingController();
  final _phone = TextEditingController();
  final _price = TextEditingController(text: '950');
  final _brand = TextEditingController();
  String _payment = 'cash';
  int _quantity = 2;

  @override
  void dispose() {
    _customer.dispose();
    _product.dispose();
    _phone.dispose();
    _price.dispose();
    _brand.dispose();
    super.dispose();
  }

  Future<void> _openSheet(BuildContext context) async {
    await showAppBottomSheet<bool>(
      context: context,
      builder: (sheetContext) => AppBottomSheet(
        title: 'المخزون مش كفاية',
        subtitle: 'Castrol GTX 20W-50 — 4 لتر',
        icon: AppIcons.warning,
        tone: AppTone.danger,
        footer: FormFooter(
          decorated: false,
          onPrimary: () => Navigator.of(sheetContext).pop(true),
          primaryLabel: 'سجّل البيع برضه',
          onSecondary: () => Navigator.of(sheetContext).pop(false),
          secondaryLabel: 'عدّل الكمية',
        ),
        child: const Text(
          'البيع هيتسجّل عادي، والصنف هيظهر في «قرب يخلص» بعلامة «بالسالب».',
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return SingleChildScrollView(
      padding: const EdgeInsetsDirectional.all(AppSpacing.s16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpacing.s20,
        children: [
          _Section(
            title: 'Buttons',
            children: [
              Wrap(
                spacing: AppSpacing.s8,
                runSpacing: AppSpacing.s8,
                children: [
                  for (final variant in ButtonVariant.values)
                    CustomElevatedButton(
                      variant: variant,
                      onPressed: () {},
                      child: Text(variant.name),
                    ),
                  CustomElevatedButton(
                    size: ButtonSize.compact,
                    icon: AppIcons.add,
                    onPressed: () {},
                    child: const Text('منتج جديد'),
                  ),
                  CustomElevatedButton(
                    variant: ButtonVariant.tonal,
                    tone: AppTone.success,
                    size: ButtonSize.compact,
                    icon: AppIcons.spreadsheet,
                    onPressed: () {},
                    child: const Text('المخزون'),
                  ),
                  const CustomElevatedButton(
                    onPressed: null,
                    child: Text('disabled'),
                  ),
                  CustomElevatedButton(
                    isLoading: true,
                    onPressed: () {},
                    child: const Text('loading'),
                  ),
                ],
              ),
              CustomElevatedButton(
                size: ButtonSize.xl,
                width: double.infinity,
                icon: AppIcons.sales,
                onPressed: () {},
                child: const Text('حفظ وإصدار الفاتورة'),
              ),
            ],
          ),
          _Section(
            title: 'Icon buttons',
            children: [
              Wrap(
                spacing: AppSpacing.s8,
                children: [
                  for (final style in CustomIconButtonStyle.values)
                    CustomIconButton(
                      icon: AppIcons.phone,
                      tooltip: style.name,
                      style: style,
                      onTap: () {},
                    ),
                ],
              ),
            ],
          ),
          _Section(
            title: 'Badges',
            children: [
              Wrap(
                spacing: AppSpacing.s8,
                runSpacing: AppSpacing.s8,
                children: [
                  for (final tone in AppTone.values) ...[
                    CustomBadge(text: tone.name, tone: tone),
                    CustomBadge(text: tone.name, tone: tone, solid: true),
                  ],
                ],
              ),
            ],
          ),
          _Section(
            title: 'Money',
            children: [
              for (final size in MoneySize.values)
                MoneyText(const Money.pounds(12400), size: size),
              const MoneyText(
                Money.pounds(-1300),
                size: MoneySize.xl,
                tone: AppTone.danger,
              ),
              MoneyText(const Money(319050), inlineStyle: TS.bold13),
            ],
          ),
          const _Section(
            title: 'Metric tiles',
            children: [
              Row(
                spacing: AppSpacing.s10,
                children: [
                  Expanded(
                    child: MetricTile(
                      label: 'العملاء',
                      value: '143',
                      icon: AppIcons.customers,
                      caption: 'الشهر ده',
                      large: true,
                    ),
                  ),
                  Expanded(
                    child: MetricTile(
                      label: 'الديون المستحقة',
                      money: Money.pounds(12400),
                      icon: AppIcons.debts,
                      caption: 'على 5 عملاء',
                      tone: AppTone.danger,
                      large: true,
                    ),
                  ),
                ],
              ),
              Row(
                spacing: AppSpacing.s8,
                children: [
                  Expanded(
                    child: MetricTile(
                      label: 'المطلوب',
                      value: '6 لتر',
                      style: MetricTileStyle.filled,
                    ),
                  ),
                  Expanded(
                    child: MetricTile(
                      label: 'المتاح',
                      value: '4 لتر',
                      style: MetricTileStyle.filled,
                    ),
                  ),
                  Expanded(
                    child: MetricTile(
                      label: 'بعد البيع',
                      value: 'سالب 2 لتر',
                      tone: AppTone.danger,
                      style: MetricTileStyle.tinted,
                    ),
                  ),
                ],
              ),
            ],
          ),
          _Section(
            title: 'Cards and lists',
            children: [
              SectionCard(
                child: SectionHeader(
                  title: 'قرب يخلص',
                  badge: const CustomBadge(text: '3', tone: AppTone.danger),
                  trailing: CustomElevatedButton(
                    variant: ButtonVariant.text,
                    size: ButtonSize.compact,
                    onPressed: () {},
                    child: const Text('عرض الكل'),
                  ),
                ),
              ),
              DividedList(
                children: [
                  AppListTile(
                    title: '${AppFormat.isolate('Castrol GTX 20W-50')} — 4 لتر',
                    subtitle: '0 جركن مقفول · سالب 2 لتر سايب',
                    trailing: const CustomBadge(
                      text: 'بالسالب',
                      tone: AppTone.danger,
                      solid: true,
                    ),
                  ),
                  AppListTile(
                    title: 'محمود عبد الله',
                    subtitle: '01122334455 · 1 فاتورة',
                    trailing: const MoneyText(
                      Money.pounds(4850),
                      size: MoneySize.sm,
                      tone: AppTone.danger,
                    ),
                    onTap: () {},
                  ),
                  AppListTile(
                    title:
                        'اسم عميل طويل جدًا علشان نتأكد إن السطر بيتقطع صح من غير ما يطلع برا الكارت خالص',
                    onTap: () {},
                  ),
                ],
              ),
            ],
          ),
          _Section(
            title: 'Callouts',
            children: [
              CalloutPanel(
                tone: AppTone.warning,
                title: 'في منتج موقوف بنفس البيانات',
                icon: AppIcons.warning,
                body: 'تفعله بدل ما تضيف منتج جديد؟',
                actions: [
                  CustomElevatedButton(
                    size: ButtonSize.compact,
                    onPressed: () {},
                    child: const Text('تفعيل المنتج'),
                  ),
                  CustomElevatedButton(
                    size: ButtonSize.compact,
                    variant: ButtonVariant.ghost,
                    onPressed: () {},
                    child: const Text('لا، منتج جديد'),
                  ),
                ],
              ),
              const CalloutPanel(
                tone: AppTone.danger,
                body: 'المتاح 4 لتر بس (جركن واحد) · بعد البيع هيبقى سالب 2 لتر',
              ),
            ],
          ),
          _Section(
            title: 'Inputs',
            children: [
              CustomTextInput(
                label: 'اسم العميل',
                controller: _customer,
                isRequired: true,
                prefix: const Icon(AppIcons.customers),
              ),
              CustomTextInput(
                label: 'اسم المنتج',
                controller: _product,
                isOptional: true,
                hint: 'تلقائي',
              ),
              CustomTextInput(
                label: 'رقم التليفون',
                controller: _phone,
                isRequired: true,
                keyboardType: TextInputType.phone,
                textDirection: TextDirection.ltr,
                errorText: FieldError.required.localized(l10n),
              ),
              CustomNumericInput(
                label: 'سعر اللتر',
                controller: _price,
                isRequired: true,
                suffix: l10n.currencySymbol,
                helper: 'افتراضي',
              ),
              AppSearchBar(onChanged: (_) {}),
              AppAutocompleteField<String>(
                label: 'الماركة',
                controller: _brand,
                optionsBuilder: (query) => const [
                  'Mobil',
                  'Mobil 1',
                  'Castrol',
                  'Shell',
                ].where((brand) => brand.startsWith(query)),
                displayString: (brand) => brand,
                onSelected: (_) {},
              ),
              CustomSegmentedControl<String>(
                selected: _payment,
                segments: const [('cash', 'كاش'), ('deferred', 'آجل')],
                onSegmentChanged: (value) => setState(() => _payment = value),
              ),
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: QuantityStepper(
                  value: _quantity,
                  min: 1,
                  unit: 'لتر',
                  onChanged: (value) => setState(() => _quantity = value),
                ),
              ),
            ],
          ),
          _Section(
            title: 'Feedback',
            children: [
              Wrap(
                spacing: AppSpacing.s8,
                runSpacing: AppSpacing.s8,
                children: [
                  CustomElevatedButton(
                    variant: ButtonVariant.tonal,
                    onPressed: () => CustomSnackBar.showSuccess(
                      context,
                      message: 'اتسجلت الدفعة',
                    ),
                    child: const Text('success'),
                  ),
                  CustomElevatedButton(
                    variant: ButtonVariant.tonal,
                    tone: AppTone.danger,
                    onPressed: () => CustomSnackBar.showError(
                      context,
                      message: l10n.genericError,
                    ),
                    child: const Text('error'),
                  ),
                  CustomElevatedButton(
                    variant: ButtonVariant.ghost,
                    onPressed: () => _openSheet(context),
                    child: const Text('sheet'),
                  ),
                ],
              ),
              CustomErrorView(message: l10n.genericError, onRetry: () {}),
              CustomEmptyView(title: l10n.emptyTitle),
            ],
          ),
          _Section(
            title: 'Footer',
            children: [
              FormFooter(
                onPrimary: () {},
                primaryLabel: 'طباعة',
                primaryIcon: AppIcons.print,
                onSecondary: () {},
                secondaryLabel: 'مشاركة',
                secondaryIcon: AppIcons.share,
              ),
              FormFooter(
                onPrimary: () {},
                primaryLabel: 'حفظ وإصدار الفاتورة',
                primaryIcon: AppIcons.sales,
                leading: const MoneyText(Money.pounds(3190), size: MoneySize.lg),
              ),
              FormFooter(
                onPrimary: () {},
                primaryLabel: 'حفظ المنتج',
                isLoading: true,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Section extends StatelessWidget {
  final String title;
  final List<Widget> children;

  const _Section({required this.title, required this.children});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpacing.s8,
      children: [
        SectionHeader(title: title),
        ...children,
      ],
    );
  }
}
```

- [ ] **Step 4: Run it to confirm it passes**

Run: `flutter test test/app/gallery/gallery_view_test.dart`
Expected: PASS, 9 tests. If an overflow is reported, fix the widget that overflows (the gallery only composes kit widgets) and add a regression test to that widget's own test file.

- [ ] **Step 5: Commit**

```bash
git add lib/app/gallery/gallery_view.dart test/app/gallery/gallery_view_test.dart
git commit -m "Add the debug widget gallery" -m "Every kit widget in every variant, tone and state, in one scrollable page with its own Arabic/English switch through Localizations.override. The test pumps it with the real Cairo and Lucide fonts at 390x844 and 320x640, at 1x and 1.3x text, in both languages, and fails on any overflow." -m "Refs #3" -m "Co-Authored-By: Claude Opus 5.5 (1M context) <noreply@anthropic.com>"
```

---

### Task 28: The shell, tab views and the language toggle's move

**Files:**
- Modify: `lib/app/routes/app_routes.dart`, `lib/app/routes/app_router.dart`, `lib/features/home/view/home_view.dart`, `test/app/locale_switching_test.dart`
- Create: `lib/app/routes/route_error_view.dart`, `lib/features/sales/view/sales_view.dart`, `lib/features/products/view/products_view.dart`, `lib/features/debts/view/debts_view.dart`, `lib/features/settings/view/settings_view.dart`
- Test: `test/app/routes/app_router_test.dart`

**Interfaces:**
- Consumes: `MainNavScaffold` (Task 26), `GalleryView` (Task 27), `DetailsScreenScaffold` (Task 25), `CustomSegmentedControl` (Task 20), `LocaleCubit` (#2).
- Produces: `AppRoutes.{homePath, salesPath, productsPath, debtsPath, settingsPath, galleryPath}`; `AppRouter.router` (`static final GoRouter`) and `AppRouter.create() -> GoRouter`; `HomeView`, `SalesView`, `ProductsView`, `DebtsView`, `SettingsView`, `RouteErrorView`.

- [ ] **Step 1: Write the failing router test**

Create `test/app/routes/app_router_test.dart`:

```dart
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:oil/app/gallery/gallery_view.dart';
import 'package:oil/app/routes/app_router.dart';
import 'package:oil/app/routes/app_routes.dart';
import 'package:oil/app/routes/route_error_view.dart';
import 'package:oil/app/theme/light_theme.dart';
import 'package:oil/core/constants/app_locales.dart';
import 'package:oil/core/di/dependency_injection.dart';
import 'package:oil/core/presentation/manager/locale/locale_cubit.dart';
import 'package:oil/features/home/view/home_view.dart';
import 'package:oil/features/sales/view/sales_view.dart';
import 'package:oil/l10n/gen/app_localizations.dart';

import '../../support/hydrated_storage_stub.dart';

Finder _navLabel(String text) =>
    find.descendant(of: find.byType(NavigationBar), matching: find.text(text));

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    installHydratedStorageStub();
    await sl.reset();
    await initializeDependencies();
  });

  Future<GoRouter> pumpRouter(WidgetTester tester) async {
    final router = AppRouter.create();
    addTearDown(router.dispose);
    await tester.pumpWidget(
      BlocProvider.value(
        value: sl<LocaleCubit>(),
        child: MaterialApp.router(
          routerConfig: router,
          theme: lightTheme,
          locale: AppLocales.arabic,
          supportedLocales: AppLocales.all,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
        ),
      ),
    );
    await tester.pumpAndSettle();
    return router;
  }

  testWidgets('boots into five tabs, Home first in reading order', (
    tester,
  ) async {
    await pumpRouter(tester);

    final xs = [
      for (final label in [
        'الرئيسية',
        'المبيعات',
        'المنتجات',
        'المديونيات',
        'الإعدادات',
      ])
        tester.getCenter(_navLabel(label)).dx,
    ];
    expect(xs, [...xs]..sort((a, b) => b.compareTo(a)));
    expect(find.byType(HomeView), findsOneWidget);
  });

  testWidgets('switching tabs keeps the other branches alive', (tester) async {
    await pumpRouter(tester);

    await tester.tap(_navLabel('المبيعات'));
    await tester.pumpAndSettle();
    expect(find.byType(SalesView), findsOneWidget);
    await tester.tap(_navLabel('الرئيسية'));
    await tester.pumpAndSettle();
    expect(find.byType(HomeView), findsOneWidget);
    expect(find.byType(SalesView, skipOffstage: false), findsOneWidget);
  });

  testWidgets('routes are MaterialPages, so pushes animate', (tester) async {
    await pumpRouter(tester);

    expect(
      ModalRoute.of(tester.element(find.byType(HomeView)))!.settings,
      isA<MaterialPage<void>>(),
    );
  });

  testWidgets('the gallery covers the bar', (tester) async {
    final router = await pumpRouter(tester);

    router.push(AppRoutes.galleryPath);
    await tester.pumpAndSettle();
    expect(find.byType(GalleryView), findsOneWidget);
    expect(find.byType(NavigationBar).hitTestable(), findsNothing);
    expect(
      ModalRoute.of(tester.element(find.byType(GalleryView)))!.settings,
      isA<MaterialPage<void>>(),
    );
  });

  testWidgets('settings opens the gallery in debug builds', (tester) async {
    await pumpRouter(tester);

    await tester.tap(_navLabel('الإعدادات'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('معرض المكونات'));
    await tester.pumpAndSettle();
    expect(find.byType(GalleryView), findsOneWidget);
  });

  testWidgets('an unknown location shows the error view', (tester) async {
    final router = await pumpRouter(tester);

    router.go('/nowhere');
    await tester.pumpAndSettle();
    expect(find.byType(RouteErrorView), findsOneWidget);
  });
}
```

- [ ] **Step 2: Rewrite the locale-switching test for the shell**

Replace `test/app/locale_switching_test.dart`:

```dart
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:oil/app/app.dart';
import 'package:oil/app/routes/app_router.dart';
import 'package:oil/app/routes/app_routes.dart';
import 'package:oil/core/di/dependency_injection.dart';

import '../support/hydrated_storage_stub.dart';

TextDirection _direction(WidgetTester tester) =>
    Directionality.of(tester.element(find.byType(NavigationBar)));

Finder _navLabel(String text) =>
    find.descendant(of: find.byType(NavigationBar), matching: find.text(text));

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late InMemoryStorage storage;

  setUp(() async {
    storage = installHydratedStorageStub();
    await sl.reset();
    await initializeDependencies();
    AppRouter.router.go(AppRoutes.homePath);
  });

  Future<void> openSettings(WidgetTester tester) async {
    await tester.pumpWidget(const OilApp());
    await tester.pumpAndSettle();
    await tester.tap(_navLabel('الإعدادات'));
    await tester.pumpAndSettle();
  }

  testWidgets('starts in Arabic and right-to-left', (tester) async {
    await tester.pumpWidget(const OilApp());
    await tester.pumpAndSettle();

    expect(_direction(tester), TextDirection.rtl);
    expect(_navLabel('الرئيسية'), findsOneWidget);
  });

  testWidgets('switching to English flips direction and copy', (tester) async {
    await openSettings(tester);

    await tester.tap(find.text('English'));
    await tester.pumpAndSettle();

    expect(_direction(tester), TextDirection.ltr);
    expect(_navLabel('Home'), findsOneWidget);
    expect(find.text('الرئيسية'), findsNothing);
  });

  testWidgets('the chosen language is persisted', (tester) async {
    await openSettings(tester);

    await tester.tap(find.text('English'));
    await tester.pumpAndSettle();

    expect(storage.read('LocaleCubit'), {'code': 'en'});
  });

  testWidgets('switching back to Arabic restores RTL', (tester) async {
    await openSettings(tester);

    await tester.tap(find.text('English'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('العربية'));
    await tester.pumpAndSettle();

    expect(_direction(tester), TextDirection.rtl);
    expect(_navLabel('الرئيسية'), findsOneWidget);
  });
}
```

- [ ] **Step 3: Run both to confirm they fail**

Run: `flutter test test/app/routes/app_router_test.dart test/app/locale_switching_test.dart`
Expected: FAIL — `Target of URI doesn't exist: 'package:oil/app/routes/route_error_view.dart'`.

- [ ] **Step 4: Add the routes and the error view**

Replace `lib/app/routes/app_routes.dart`:

```dart
abstract final class AppRoutes {
  static const homePath = '/home';
  static const salesPath = '/sales';
  static const productsPath = '/products';
  static const debtsPath = '/debts';
  static const settingsPath = '/settings';
  static const galleryPath = '/gallery';
}
```

Create `lib/app/routes/route_error_view.dart`:

```dart
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/constants/locale_info.dart';
import '../../core/widgets/custom_error_view.dart';
import '../../core/widgets/details_screen_scaffold.dart';
import '../../core/widgets/scrollable_center.dart';
import 'app_routes.dart';

class RouteErrorView extends StatelessWidget {
  const RouteErrorView({super.key});

  @override
  Widget build(BuildContext context) {
    return DetailsScreenScaffold(
      title: context.l10n.appTitle,
      body: ScrollableCenter(
        child: CustomErrorView(
          message: context.l10n.genericError,
          onRetry: () => context.go(AppRoutes.homePath),
        ),
      ),
    );
  }
}
```

- [ ] **Step 5: Add the tab views**

Replace `lib/features/home/view/home_view.dart`:

```dart
import 'package:flutter/material.dart';

import '../../../core/constants/locale_info.dart';
import '../../../core/widgets/custom_empty_view.dart';
import '../../../core/widgets/details_screen_scaffold.dart';
import '../../../core/widgets/scrollable_center.dart';

class HomeView extends StatelessWidget {
  const HomeView({super.key});

  @override
  Widget build(BuildContext context) {
    return DetailsScreenScaffold(
      title: context.l10n.navHome,
      body: ScrollableCenter(
        child: CustomEmptyView(title: context.l10n.emptyTitle),
      ),
    );
  }
}
```

Create `lib/features/sales/view/sales_view.dart`:

```dart
import 'package:flutter/material.dart';

import '../../../core/constants/locale_info.dart';
import '../../../core/widgets/custom_empty_view.dart';
import '../../../core/widgets/details_screen_scaffold.dart';
import '../../../core/widgets/scrollable_center.dart';

class SalesView extends StatelessWidget {
  const SalesView({super.key});

  @override
  Widget build(BuildContext context) {
    return DetailsScreenScaffold(
      title: context.l10n.navSales,
      body: ScrollableCenter(
        child: CustomEmptyView(title: context.l10n.emptyTitle),
      ),
    );
  }
}
```

Create `lib/features/products/view/products_view.dart` — identical to `sales_view.dart` with the class `ProductsView` and the title `context.l10n.navProducts`:

```dart
import 'package:flutter/material.dart';

import '../../../core/constants/locale_info.dart';
import '../../../core/widgets/custom_empty_view.dart';
import '../../../core/widgets/details_screen_scaffold.dart';
import '../../../core/widgets/scrollable_center.dart';

class ProductsView extends StatelessWidget {
  const ProductsView({super.key});

  @override
  Widget build(BuildContext context) {
    return DetailsScreenScaffold(
      title: context.l10n.navProducts,
      body: ScrollableCenter(
        child: CustomEmptyView(title: context.l10n.emptyTitle),
      ),
    );
  }
}
```

Create `lib/features/debts/view/debts_view.dart`:

```dart
import 'package:flutter/material.dart';

import '../../../core/constants/locale_info.dart';
import '../../../core/widgets/custom_empty_view.dart';
import '../../../core/widgets/details_screen_scaffold.dart';
import '../../../core/widgets/scrollable_center.dart';

class DebtsView extends StatelessWidget {
  const DebtsView({super.key});

  @override
  Widget build(BuildContext context) {
    return DetailsScreenScaffold(
      title: context.l10n.navDebts,
      body: ScrollableCenter(
        child: CustomEmptyView(title: context.l10n.emptyTitle),
      ),
    );
  }
}
```

Create `lib/features/settings/view/settings_view.dart`:

```dart
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../app/routes/app_routes.dart';
import '../../../app/theme/app_spacing.dart';
import '../../../app/theme/color_scheme.dart';
import '../../../app/theme/typography_styles.dart';
import '../../../core/constants/app_locales.dart';
import '../../../core/constants/locale_info.dart';
import '../../../core/presentation/manager/locale/locale_cubit.dart';
import '../../../core/widgets/app_list_tile.dart';
import '../../../core/widgets/custom_segmented_control.dart';
import '../../../core/widgets/details_screen_scaffold.dart';
import '../../../core/widgets/divided_list.dart';
import '../../../core/widgets/section_card.dart';

class SettingsView extends StatelessWidget {
  const SettingsView({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return DetailsScreenScaffold(
      title: l10n.navSettings,
      body: ListView(
        padding: const EdgeInsetsDirectional.all(AppSpacing.s16),
        children: [
          SectionCard(
            child: Row(
              spacing: AppSpacing.s12,
              children: [
                Expanded(
                  child: Text(
                    l10n.settingsLanguage,
                    style: TS.semi14.copyWith(
                      color: context.colorScheme.onSurface,
                    ),
                  ),
                ),
                CustomSegmentedControl<Locale>(
                  compact: true,
                  selected: context.watch<LocaleCubit>().state,
                  segments: [
                    (AppLocales.arabic, l10n.languageArabic),
                    (AppLocales.english, l10n.languageEnglish),
                  ],
                  onSegmentChanged: (locale) =>
                      context.read<LocaleCubit>().setLocale(locale),
                ),
              ],
            ),
          ),
          if (kDebugMode) ...[
            const SizedBox(height: AppSpacing.s12),
            DividedList(
              children: [
                AppListTile(
                  title: l10n.settingsGallery,
                  onTap: () => context.push(AppRoutes.galleryPath),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
```

- [ ] **Step 6: Build the shell router**

Replace `lib/app/routes/app_router.dart`:

```dart
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../features/debts/view/debts_view.dart';
import '../../features/home/view/home_view.dart';
import '../../features/products/view/products_view.dart';
import '../../features/sales/view/sales_view.dart';
import '../../features/settings/view/settings_view.dart';
import '../gallery/gallery_view.dart';
import '../widgets/main_nav_scaffold.dart';
import 'app_routes.dart';
import 'route_error_view.dart';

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
        branches: [
          _branch('home', AppRoutes.homePath, const HomeView()),
          _branch('sales', AppRoutes.salesPath, const SalesView()),
          _branch('products', AppRoutes.productsPath, const ProductsView()),
          _branch('debts', AppRoutes.debtsPath, const DebtsView()),
          _branch('settings', AppRoutes.settingsPath, const SettingsView()),
        ],
      ),
    ],
  );

  static StatefulShellBranch _branch(String name, String path, Widget view) {
    return StatefulShellBranch(
      navigatorKey: GlobalKey<NavigatorState>(debugLabel: name),
      routes: [
        GoRoute(path: path, pageBuilder: (context, state) => _page(state, view)),
      ],
    );
  }

  static Page<void> _page(GoRouterState state, Widget child) {
    return MaterialPage(key: state.pageKey, child: child);
  }
}
```

- [ ] **Step 7: Run the app tests and the whole suite**

Run: `flutter test test/app/`
Expected: PASS, including #2's `app_shell_test.dart` and `widget_test.dart` unchanged.

Run: `flutter analyze && flutter test`
Expected: `No issues found!` and `All tests passed!`.

- [ ] **Step 8: Commit**

```bash
git add lib/app/routes/ lib/features/ test/app/routes/app_router_test.dart test/app/locale_switching_test.dart
git commit -m "Boot into the five-tab shell" -m "A StatefulShellRoute.indexedStack with home, sales, products, debts and settings branches, each with its own navigator, and /gallery as a debug-only top-level route that covers the bar. Every route uses a MaterialPage: go_router 18 builds builder: routes as zero-duration NoTransitionPages under the SDK MaterialApp (spec D3), and a router test pins it. AppRouter.create() builds fresh navigator keys so tests do not share the static router. The language toggle moves into Settings as a CustomSegmentedControl, as #2 promised, and its test now reaches it through the bar." -m "Refs #3" -m "Co-Authored-By: Claude Opus 5.5 (1M context) <noreply@anthropic.com>"
```

---

### Task 29: Rules, docs and skills

**Files:**
- Create: `.claude/rules/widgets.md`, `.claude/rules/routing-and-navigation.md`
- Modify: `.claude/rules/theming.md`, `.claude/rules/localization.md`, `.claude/rules/architecture.md`, `.claude/rules/state-management-patterns.md`, `CLAUDE.md`, `.claude/skills/new-screen/SKILL.md`, `.claude/skills/new-view-model/SKILL.md`

**Interfaces:**
- Consumes: every name built in Tasks 1–28 (the docs must match the code exactly).

- [ ] **Step 1: Write `widgets.md`**

Create `.claude/rules/widgets.md`:

````markdown
---
description: Core widget kit catalogue — check before writing any widget; kit rules, tone meanings, admission, gallery and tests
paths: ["lib/core/widgets/**/*.dart", "lib/app/widgets/**/*.dart", "lib/features/**/view/**/*.dart"]
---

# Widgets

Ported from wakil's `core-widgets.md`; named `widgets.md` because it covers `lib/core/widgets/`
and `lib/app/widgets/`. Design and reasoning:
`docs/superpowers/specs/2026-09-26-design-system-and-app-patterns-design.md`.

**Before creating ANY widget, check this list. If a match exists, use it.** Features never use
a raw `FilledButton`, `OutlinedButton`, `TextButton`, `IconButton`, `TextField`,
`SegmentedButton`, `SnackBar` or `showModalBottomSheet` — the kit wraps each one.

## Catalogue

### Scaffolding
- **MainNavScaffold** (`app/widgets/`) — the 5-tab shell (`navigationShell`)
- **CustomBottomNavBar** — the tab bar (`currentIndex, onDestinationTap`)
- **DetailsScreenScaffold** — every screen; back button only when the route can pop (`title, subtitle, actions, body, bottomBar`)
- **FormFooter** — sticky bottom bar, primary first (`onPrimary, primaryLabel, primaryIcon, onSecondary, secondaryLabel, secondaryIcon, leading, isLoading, decorated`)

### Buttons
- **CustomElevatedButton** — every text button (`onPressed, child, icon, variant: filled|tonal|ghost|text, size: compact 36|regular 40|xl 48, tone, width, isLoading`)
- **CustomIconButton** — every icon-only button, tooltip required (`icon, onTap, tooltip, style: soft|filled|neutral|outlined|plain, tone, size`)

### Inputs
- **CustomTextInput** (`label, controller, isRequired, isOptional, hint, helper, errorText, validator, keyboardType, prefix, suffix, textDirection, onChanged, onSubmitted, focusNode, textInputAction`)
- **CustomNumericInput** — normalises Arabic-Indic digits (`label, controller, allowDecimal, prefix, suffix, suffixIcon, …`)
- **AppSearchBar** — owns the debounce (`onChanged, hintText, debounce`)
- **AppAutocompleteField<T>** (`label, controller, optionsBuilder, displayString, onSelected, isRequired, hint, errorText`)
- **CustomSegmentedControl<T>** (`selected, segments, onSegmentChanged, compact`)
- **QuantityStepper** — always left-to-right (`value, onChanged, min, max, unit`)

### Surfaces and data
- **CardContainer** (`child, margin, onTap`) · **SectionCard** (`child, padding`) · **SectionHeader** (`title, badge, trailing`) · **DividedList** (`children`)
- **AppListTile** (`title, subtitle, meta, leading, trailing, onTap`)
- **CustomBadge** (`text, tone, solid, icon`)
- **MoneyText** (`amount, size: sm|md|lg|xl|xxl, tone, inlineStyle, symbol`)
- **MetricTile** (`label, value | money, icon, caption, tone, style: bordered|filled|tinted, large`)
- **CalloutPanel** (`tone, title, icon, body, child, actions`)

### Feedback
- **showAppBottomSheet · AppBottomSheet · SheetHeader · SheetDragHandle** — root navigator (`title, subtitle, icon, tone, headerAction, showClose, footer, child`)
- **CustomSnackBar.showSuccess · showError** (`message, duration`)
- **CustomErrorView** (`message, onRetry, icon`) · **CustomEmptyView** (`title, message, icon, action`) · **ScrollableCenter** (`child, padding`)

The debug-only gallery (Settings → "معرض المكونات", or `/gallery`) shows every one of them in
both languages.

## Rules for kit widgets

- Data in through the constructor, events out through callbacks. No `context.read`/`watch`,
  no `sl<T>()`, no feature imports.
- Strings arrive localized; default labels come from `context.l10n` inside `build`.
- Tokens only: `context.colorScheme` or `AppTone`, `TS`, `AppRadii`, `AppSpacing`, `AppIcons`.
  No hex, no bare radius, no bare padding or gap number, no `Icons.*`.
- Colour, shape and padding belong to the component themes in `light_theme.dart`; a widget
  picks variant, size and tone. Per-instance tone is the one colour a widget sets itself.
- Directional insets and alignment only; children in logical order.
- Every interactive element has a 48 × 48 hit area and a semantic label; icon-only controls
  take a `tooltip`. Group a row's texts and tap with `MergeSemantics`.
- Heights are minimums (`BoxConstraints(minHeight:)`), so text scaling grows a control.
- Values that can outgrow their box (money in tiles and footers) sit in
  `FittedBox(fit: BoxFit.scaleDown)`.

## Tone meanings

| Meaning | Tone |
|---|---|
| آجل (deferred payment) | `warning` |
| كاش, sale mode, "on the invoice" | `info` |
| errors, negative stock, shortage threshold | `danger` |
| plate, optional, other meta | `neutral` |
| success feedback | `success` |

## Admission to `core/widgets/`

A widget joins the kit when the design shows it in **two or more features** (03 and 03b are one
feature). Otherwise it lives in `features/<f>/view/widgets/` and is promoted on its second real
caller. The sheet file is the one exception: it carries the app-wide confirm-then-continue pattern.

## Adding a kit widget

1. Add it to the catalogue above.
2. Add a section to `lib/app/gallery/gallery_view.dart`.
3. Add `test/core/widgets/<file>_test.dart` that loops over `testLocales` and calls
   `expectMeetsGuidelines` from `test/support/pump_app.dart`.
````

- [ ] **Step 2: Write `routing-and-navigation.md`**

Create `.claude/rules/routing-and-navigation.md`:

````markdown
---
description: go_router shell, branches, root-navigator flows, route constants and MaterialPage page builders
paths: ["lib/app/routes/**/*.dart", "lib/app/widgets/**/*.dart", "lib/features/**/view/**/*.dart"]
---

# Routing and navigation

Re-ported from wakil's `routing-and-navigation.md` now that oil has a shell.

## Structure

- `AppRouter.router` is a `static final` built by `AppRouter.create()`. Tests call `create()`
  for a fresh router with fresh navigator keys.
- `StatefulShellRoute.indexedStack` holds five branches in logical order: home, sales,
  products, debts, settings. `MainNavScaffold` renders it.
- Full-screen flows (new sale, new product, customer statement, invoice) and `/gallery` are
  top-level `GoRoute`s beside the shell, so they render on the root navigator and cover the
  bar. Their `BlocProvider`s live in their route builders.

## Every route uses a `MaterialPage`

go_router 18 builds `builder:` routes as zero-duration `NoTransitionPage`s under the SDK
`MaterialApp`. Always use a page builder — inside `app_router.dart` through the `_page` helper:

```dart
GoRoute(
  path: AppRoutes.newSalePath,
  pageBuilder: (context, state) => _page(state, const NewSaleView()),
)
```

`test/app/routes/app_router_test.dart` pins this.

## Paths

- Every path is an `AppRoutes` constant named `<name>Path`, kebab-case: `/sales`,
  `/sales/new-sale`, `/debts/customer-statement`.
- Never a string literal at a `GoRoute` or a `go`/`push` call.
- Typed arguments travel in `state.extra` (an `int` id); a route redirects home when `extra`
  has the wrong type.

## Navigation calls

- `context.go` for tab roots, `context.push` for stacked screens, `context.pop(result)` to close.
  Never `Navigator.push(MaterialPageRoute(...))`.
- Navigation happens in callbacks or `BlocListener.listener`, never in `builder`.
- Tabs switch with `navigationShell.goBranch(i, initialLocation: i == navigationShell.currentIndex)`;
  re-tapping a tab pops it to its root.
- Sheets open with `showAppBottomSheet`, which uses the root navigator.
- `/gallery` is registered only under `kDebugMode`.
````

- [ ] **Step 3: Update `theming.md`**

In `.claude/rules/theming.md`:

Change the frontmatter `description` to `Theme structure — app/theme layout, colour naming, contrast, TS styles, AppSpacing, AppTone, AppIcons, component themes`.

Replace the tree block with:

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

After the line `Colours Material has no role for stay on \`AppColors\` and are read directly.` add: `Status colours go through \`AppTone\`, never a direct \`AppColors\` pick.`

After the bullet list of the typography section, add: `The widget kit added \`bold30\`, \`bold28\`, \`bold24\`, \`bold14\` and \`regular13\` — 19 styles.`

Append at the end of the file:

````markdown
## Contrast

Every text pairing meets WCAG AA (4.5:1) and every control boundary 3:1;
`test/app/theme/color_contrast_test.dart` and `app_tone_test.dart` enforce it.

- 600 shades are for fills, icons and borders. Text on a tint or on the grey page uses a 700
  shade: `blue700`, `red700`, `green700`, `amber700`.
- Control boundaries — fields, search, the segmented track, outlined buttons — use `outline`
  (`grey400`). Cards and dividers use `outlineVariant` (`grey200`).
- The darker shades await Figma sign-off on issue #3. Change them there, not by editing a test.

## Spacing

`AppSpacing` holds only values the design uses: `s2 s4 s6 s8 s10 s12 s14 s16 s20`. No bare
padding or gap number; prefer `Column(spacing:)` and `Row(spacing:)` to `SizedBox` gaps. A new
value gets a token when a design uses it.

## Tone

`AppTone` (`neutral`, `info`, `success`, `warning`, `danger`) resolves through `tone.colors` to
`color` (text or icon on white or the page), `solid` (a fill; its text is white), `container`,
`onContainer` and `border`. Tone meanings are in `widgets.md`.

## Icons

Only `AppIcons.x` — never `Icons.*` or a raw codepoint. Every entry is `static const`; a
non-const `IconData` fails the release build's icon tree-shaking. Directional icons set
`matchTextDirection: true`. Map by meaning (`back`), not by the glyph a frame drew. A new icon's
codepoint comes from `lucide_icons_flutter` 3.1.20's `assets/codepoints.json`.

## Component themes

`light_theme.dart` themes the app bar, card, divider, filled/outlined/text/icon buttons, input
decoration, navigation bar, bottom sheet and progress indicator. Every text slot names a `TS`
style. The theme owns colour, shape, padding and type; a kit widget picks variant, size and tone.
A widget whose text has no theme slot (`TextField` input text) passes `style: TS.x` itself.
````

- [ ] **Step 4: Update `localization.md`**

In `.claude/rules/localization.md`, add to the opening bullet list:

```markdown
- Pure-Dart enums a Cubit emits (`FieldError`, later a failure kind) are localized by
  extensions in `lib/core/presentation/utils/enum_localization.dart` with the signature
  `String localized(AppLocalizations l10n)` — never a global accessor.
- The debug-only gallery's sample data is the one exemption from "every string is localized";
  its kit labels still come from l10n.
```

Replace the first paragraph of `## Directional icons mirror themselves` with:

```markdown
Icons come from `AppIcons`, whose directional entries (`back`, `forward`) set
`matchTextDirection: true`, so they flip under RTL; `test/app/theme/app_icons_test.dart` pins it.
```

Append to `## Numbers and dates`:

```markdown
- Every amount goes through `AppFormat.money(Money)` (`MoneyText` does it). A negative carries
  U+200E so its sign stays on the left in RTL.
- Wrap user or brand text inside a composed string in `AppFormat.isolate` — `Castrol GTX 20W-50`
  inside `… — 4 لتر` renders scrambled in RTL without it.
- Numeric input goes through `DigitsInputFormatter` (`CustomNumericInput` does it); search goes
  through `DigitsInputFormatter.normalizeDigits`. #2's no-transliteration rule covers output only.
- Counts use ICU plurals with all six Arabic categories (`=0`, `one`, `two`, `few`, `many`,
  `other`): "فاتورتين", "3 فواتير", "11 فاتورة".
```

- [ ] **Step 5: Update `architecture.md`**

In `.claude/rules/architecture.md`, replace the diagram with:

```
View  ←→  ViewModel (Cubit)  →  Repository  →  LocalDataSource   →  AppDatabase (Drift)
                                            ↘  RemoteDataSource  →  Supabase     (later)
```

Add under the View bullet: `  - ✅ Builds from \`core/widgets/\` (see \`widgets.md\`) and owns \`TextEditingController\`s, focus nodes and the localization of \`FieldError\` and \`Failure\`.`

Add under the Repository bullet: `  - ✅ List methods named \`watch…\` return \`Stream<Either<Failure, T>>\` through \`guardStream()\`, which lands with the data layer.`

Insert before the RemoteDataSource bullet:

```markdown
- **LocalDataSource** (`features/<f>/data/<f>_local_data_source.dart`) — `AppDatabase` +
  models only. Maps Drift rows to plain models; throws on failure, never catches.
```

and prefix the RemoteDataSource bullet's text with `(later — a concrete Supabase class composed by the same repository, no interface)`.

Replace `Mockito mocks concrete classes.` with `mocktail mocks concrete classes, with no code generation.`

Add to `## Dependency injection`:

```markdown
- App-scoped Cubits shared above the router (`LocaleCubit`, later `BackupCubit`) are
  `registerLazySingleton` and provided once in `OilApp` with `BlocProvider.value`.
- Route builders and shell branch builders are the `BlocProvider` boundary where `sl<T>()` may
  be called.
```

Append:

```markdown
## Code generation

Only two generators run: `flutter gen-l10n` and, with the data layer, Drift for the schema under
`lib/core/database/` (restricted by `build.yaml`'s `generate_for`). Generated files are
committed. No json_serializable, freezed or mockito codegen.
```

- [ ] **Step 6: Update `state-management-patterns.md`**

In `.claude/rules/state-management-patterns.md`:

- Change `paths:` to `["lib/features/**/view/**/*.dart", "lib/features/**/view_model/**/*.dart", "lib/core/widgets/**/*.dart", "lib/app/widgets/**/*.dart", "lib/core/presentation/**/*.dart"]`.
- After the `Equatable` bullet add: `- \`equatable\` is added with \`flutter pub add equatable\` alongside the first sealed feature state. \`LocaleCubit\`'s \`Locale\` state is the one exemption.`
- Extend the `if (isClosed) return;` bullet with `— including inside stream \`listen\` callbacks.`
- Replace the bullet that begins `Don't put ephemeral UI state` with:

```markdown
- Form drafts: the validated values a submit needs live in the Cubit, changed through intent
  methods (`quantityChanged(int)`). `TextEditingController`s, focus and raw keystrokes stay in
  the View. Validation yields a `FieldError` per field; the View shows
  `error.localized(context.l10n)` through `CustomTextInput.errorText`. Other ephemeral UI state
  (expand/collapse, hover) stays in a `StatefulWidget` or `ValueNotifier`.
```

- Replace `Don't pre-place widgets in \`core/widgets/\` speculatively; promote on the second real caller.` with `The core kit (\`widgets.md\`) was admitted from a Figma audit with two or more features per widget; anything else is promoted on its second real caller.`
- In `## Side effects in builders — forbidden`, change `- Showing a \`SnackBar\`` to `- Showing a \`CustomSnackBar\`` and `- \`showDialog\`, \`showModalBottomSheet\`` to `- \`showDialog\`, \`showAppBottomSheet\` (never raw \`showModalBottomSheet\`)`.
- Replace the listener sample's `switch` body with:

```dart
    switch (state) {
      case FooSaved():
        CustomSnackBar.showSuccess(context, message: context.l10n.fooSaved);
        context.pop();
      case FooSaveError(:final failure):
        CustomSnackBar.showError(
          context,
          message: failure.localized(context.l10n),
        );
      default:
        break;
    }
```

- Insert at the start of `## ViewModel-to-ViewModel communication after writes`: `Local-first list Cubits subscribe to a repository \`Stream\`, so a write anywhere refreshes them with no listener and no pop result. The two patterns below are for data that is not a stream.`
- Insert before `## What \`flutter analyze\` won't catch`:

````markdown
## Stream-subscribing Cubits

```dart
class ProductsCubit extends Cubit<ProductsState> {
  final ProductsRepository _repository;
  StreamSubscription<Either<Failure, List<Product>>>? _subscription;

  ProductsCubit(this._repository) : super(const ProductsLoading());

  Future<void> watch() async {
    await _subscription?.cancel();
    _subscription = _repository.watchActive().listen((result) {
      if (isClosed) return;
      emit(result.fold(ProductsError.new, ProductsLoaded.new));
    });
  }

  @override
  Future<void> close() async {
    await _subscription?.cancel();
    return super.close();
  }
}
```

## Confirm-then-continue

`submit({bool confirmed = false})` emits a `NeedsConfirmation` variant that carries the draft. A
`BlocListener` opens `showAppBottomSheet<bool>`; `true` calls `submit(confirmed: true)`; anything
else calls `cancelConfirmation()`, which re-emits the editing state — without it an equal
`NeedsConfirmation` is dropped by `emit`'s equality check and the sheet never reopens.
`buildWhen` keeps the form rendered under the sheet.

## Search

`AppSearchBar` owns the debounce and normalises digits; the Cubit's `search(query)` receives
only the settled query.
````

- Append to the `## What \`flutter analyze\` won't catch` list: `- A stream subscription not cancelled in \`close()\``, `- A \`NeedsConfirmation\` state with no cancel path`, `- A Cubit emitting localized text instead of a \`FieldError\` or \`Failure\``.

- [ ] **Step 7: Update `CLAUDE.md`**

In `CLAUDE.md`:

- Replace the architecture diagram with the one from Step 5.
- Replace the `**RemoteDataSource**` bullet with:

```markdown
- **LocalDataSource** — Drift queries against `AppDatabase`, mapped to plain models. Throws;
  never catches. List methods return streams. **RemoteDataSource** (later) — a concrete
  Supabase class composed by the same repository.
```

- Change `- **Model** — plain data class with manual \`fromJson\`/\`toJson\`. No code generation.` to end `No code generation for models; the Drift schema is the one generated layer.`
- Change `Mockito mocks concrete classes fine.` to `mocktail mocks concrete classes fine.`
- In the folder tree add under `app/`: `│   ├── gallery/            # Debug-only widget gallery` and `│   ├── widgets/            # MainNavScaffold`; under `core/`: `│   ├── presentation/       # Shared cubits: manager/<name>/, enum localization: utils/` (replacing the existing `presentation/` line).
- In `## Key Patterns`, change `no \`build_runner\`` to `no \`build_runner\` outside the Drift schema`, and add:

```markdown
- **UI**: compose screens from the kit in `lib/core/widgets/` — see `.claude/rules/widgets.md`.
  Never a raw Material button, field, snackbar or sheet in a feature.
- **Routing**: a 5-tab `StatefulShellRoute`; every route uses a `MaterialPage` page builder —
  see `.claude/rules/routing-and-navigation.md`.
- **Money**: `Money` (integer piasters) and `MoneyText`; never a `double` amount.
```

- In `## Current state`, replace `There are no features beyond a placeholder \`HomeView\`, and no \`core/widgets/\`.` with `The widget kit (\`lib/core/widgets/\`), the 5-tab shell with placeholder tab views, and the debug gallery are built (issue #3). No feature has data yet.`
- In `## Rules and skills`, add `- \`widgets.md\` — the core widget kit catalogue; check it before writing any widget` and `- \`routing-and-navigation.md\` — shell branches, root flows, \`…Path\` constants, \`MaterialPage\``, extend the `theming.md` line with `, AppSpacing, AppTone, AppIcons, component themes`, and append ` (remote-first; rewritten with the data layer — do not use yet)` to the `/new-feature` line.

- [ ] **Step 8: Update the skills**

In `.claude/skills/new-screen/SKILL.md`:

- Replace the prerequisite blockquote with: `> **Prerequisite:** the widget kit (\`.claude/rules/widgets.md\`) and the shell (\`.claude/rules/routing-and-navigation.md\`) exist. Add \`equatable\` to \`pubspec.yaml\` before the first sealed state.`
- Insert before `## 1. Create the view file`:

```markdown
## 0. Compose from the kit

Read `.claude/rules/widgets.md` first. A screen is a `DetailsScreenScaffold`; rows are
`AppListTile`s in a `DividedList`; states use `CustomErrorView` and `CustomEmptyView` inside
`ScrollableCenter`.
```

- Replace the `_WellsBody.build` body with:

```dart
    return DetailsScreenScaffold(
      title: context.l10n.wellsTitle,
      body: BlocBuilder<WellsCubit, WellsState>(
        builder: (context, state) => switch (state) {
          WellsInitial() || WellsLoading() =>
            const Center(child: CircularProgressIndicator()),
          WellsError(:final failure) => ScrollableCenter(
            child: CustomErrorView(
              message: failure.localized(context.l10n),
              onRetry: () => context.read<WellsCubit>().load(),
            ),
          ),
          WellsLoaded(:final wells) when wells.isEmpty => ScrollableCenter(
            child: CustomEmptyView(title: context.l10n.emptyTitle),
          ),
          WellsLoaded(:final wells) => ListView(
            padding: const EdgeInsetsDirectional.all(AppSpacing.s16),
            children: [
              DividedList(
                children: [for (final well in wells) WellTile(well: well)],
              ),
            ],
          ),
        },
      ),
    );
```

- Append to `## 2. Side effects go in a BlocListener`: `Use \`CustomSnackBar.showSuccess\`/\`showError\`, and \`showAppBottomSheet\` for confirm-then-continue (see \`state-management-patterns.md\`).`
- Replace the body of `## 3. Add the route` with: `A tab root registers inside its \`StatefulShellBranch\` in \`lib/app/routes/app_router.dart\`; a full-screen flow registers as a top-level \`GoRoute\` beside the shell so it covers the bar. Always add an \`AppRoutes\` \`…Path\` constant, always use \`pageBuilder: (context, state) => _page(state, const XView())\`, and pass typed arguments through \`state.extra\`. See \`.claude/rules/routing-and-navigation.md\`.`
- Change the table row `| Public \`Foo\` | \`core/widgets/\` | used by 2+ features |` to `| Public \`Foo\` | \`core/widgets/\` | used by 2+ features — check \`widgets.md\` first; the kit may already have it |`.
- Append to the paragraph that begins `Never place a widget in \`core/widgets/\` speculatively`: ` A new kit widget also needs a gallery section and a test in \`test/core/widgets/\` (see \`widgets.md\`).`

In `.claude/skills/new-view-model/SKILL.md`:

- Replace the prerequisite blockquote (line 16) with: `> **Prerequisite:** \`lib/core/\` exists (\`guard()\`, \`Failure\`, \`sl\`). Add \`equatable\` with \`flutter pub add equatable\` before the first sealed state.`
- Delete the code lines `// wells_state.dart` and `// wells_cubit.dart`, and put `\`wells_state.dart\`:` and `\`wells_cubit.dart\`:` as a prose line before each of those code blocks.
- After the sentence that begins `ViewModels are always **Factory**`, add: `The exception is an app-scoped Cubit shared above the router (\`LocaleCubit\`, later \`BackupCubit\`): \`registerLazySingleton\`, provided once in \`OilApp\` with \`BlocProvider.value\`.`
- Replace `- Ephemeral UI state (focus, expand/collapse, form text) stays in the widget, not the Cubit` with `- Raw form text, controllers and focus stay in the widget; the validated draft and its \`FieldError\`s live in the Cubit (see \`state-management-patterns.md\`)`.

- [ ] **Step 9: Verify the docs against the code**

Run: `grep -rn "RemoteDataSource  →  ApiClient\|Mockito mocks\|no \`core/widgets/\`\|showModalBottomSheet\`$" CLAUDE.md .claude/rules/ .claude/skills/new-screen .claude/skills/new-view-model`
Expected: no output.

Run: `grep -rln "// " .claude/rules/widgets.md .claude/rules/routing-and-navigation.md`
Expected: no output (no comments in the Dart samples).

Run: `flutter analyze && flutter test`
Expected: `No issues found!` and `All tests passed!`.

- [ ] **Step 10: Commit**

```bash
git add .claude/rules/ CLAUDE.md .claude/skills/new-screen/SKILL.md .claude/skills/new-view-model/SKILL.md
git commit -m "Document the widget kit, the shell and the decided patterns" -m "widgets.md ports wakil's core-widgets catalogue with the kit rules, tone meanings and admission rule; routing-and-navigation.md is re-ported now that oil has a shell and records the MaterialPage requirement. theming, localization, architecture, state-management, CLAUDE.md and the new-screen and new-view-model skills now describe the tokens, contrast floor, local-first data chain, form drafts, stream Cubits and confirm-then-continue. new-feature is left for the data layer." -m "Refs #3" -m "Co-Authored-By: Claude Opus 5.5 (1M context) <noreply@anthropic.com>"
```

---

## After the last task

Run the whole suite and analyzer once more, then use `superpowers:finishing-a-development-branch`: push the branch and open the PR against `main`, linking issue #3 and listing the design questions from the spec for the design owner.
