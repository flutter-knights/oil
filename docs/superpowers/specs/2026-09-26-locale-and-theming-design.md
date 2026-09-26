# Locale and Theming — Design

**Date:** 2026-09-26
**Status:** Approved for planning
**Source design:** Figma `mUmZTRKRYhOp2bUMrQWm5D`, node `2067-2` —
"6 · الأبسط — رئيسية أخف + تاب المبيعات (Minimal Home + Sales Tab)"

## Intent

`oil` is an Arabic-first shop-management app for an Egyptian oil retailer. The Figma design
is RTL throughout, and screen `09 · الإعدادات` contains a live `English | العربية` segmented
control — so locale is a runtime, persisted user choice, not a startup constant.

This work stands up two foundations every later feature depends on: a colour/type token layer
taken from the design, and the localization plumbing (ARB, delegates, a locale store, RTL).
It does **not** build the screens those foundations are for.

Success: a fresh `flutter run` opens in Arabic with the design's palette and Cairo type;
tapping a language toggle flips the whole app to English and LTR; killing and relaunching the
app keeps the chosen language. `flutter analyze` and `flutter test` are clean.

## Scope

**In:** theme tokens, `ThemeData`, ARB + `gen-l10n` wiring, `LocaleCubit`, persistence, a
central number/date formatter, one language toggle on `HomeView` that proves switching works,
and tests for all of it.

**Out:** building `01 · الرئيسية` or `09 · الإعدادات`, the bottom navigation bar, icon assets,
dark theme, currency formatting beyond what the formatter test needs.

`HomeView` stays a placeholder apart from the toggle. The toggle is a throwaway proof — it
moves into the real Settings screen when that screen is built.

## Dependencies

`flutter_localizations` (sdk) · `intl` · `flutter_bloc` · `shared_preferences` · `google_fonts`

`flutter_bloc` is not in `pubspec.yaml` yet despite `CLAUDE.md` mandating Cubits; this adds it.
`equatable` is deliberately **not** added — see D7.

Add `intl` with `flutter pub add intl`, never a hand-written caret range.
`flutter_localizations` pins `intl` to one exact version per Flutter release, and a literal
`intl: ^0.x.y` in `pubspec.yaml` is the most common way to break the first `pub get` here.

## Decisions

### D1 — Token layer: `ColorScheme` for the slots M3 owns, statics for the rest

Three shapes were considered.

*Statics only* — every widget reads `AppColors.primary`. Material widgets then theme nothing
automatically and dark mode later means touching every call site.

*Full `ColorScheme` + `ThemeExtension`* — idiomatic and dark-ready, but a `ThemeExtension`
needs hand-written `copyWith` and `lerp` (this repo bans codegen), which is ~40 lines of
boilerplate to hold seven colours that each have exactly one value. That is the same
"interface + Impl" ceremony `architecture.md` already rejects.

**Chosen:** a private `_Palette` of raw hex feeds a hand-built `ColorScheme` for the slots
Material owns, so `AppBar`, `Divider`, `Card`, buttons and `TextField` theme themselves. The
seven slots Material has no home for stay plain statics on `AppColors`. If dark mode ever
lands, the `ColorScheme` half comes free and only those seven need promoting to a
`ThemeExtension` — not the whole app.

### D2 — Light theme only

The Figma file has no dark specification. Building a dark palette would mean inventing
fourteen colours the designer has not chosen. The structure above makes dark additive.

### D3 — ARB + `flutter gen-l10n`, not hand-rolled maps

`CLAUDE.md` says "no code generation", but that rule is scoped to **models** — "plain data
class with manual `fromJson`/`toJson`". `gen-l10n` is not `build_runner`; it is a first-party
Flutter tool that runs as part of `flutter run` and `flutter build`. Hand-rolling a
`Map<String, String>` lookup would lose plural/gender/placeholder support and compile-time key
checking for nothing.

Generated output is **committed** to the repo so `flutter analyze` is clean on a fresh clone
before anyone runs a build.

### D4 — Arabic is the source of truth

`app_ar.arb` is the template ARB. `AppLocales.all` lists `ar` first, so `ar` is what
`basicLocaleListResolution` falls back to for any unsupported device locale.

### D5 — Latin digits inside Arabic text

The design renders `143`, `12,400`, `2:14 م` and `الجمعة 25 سبتمبر 2026` — Arabic month and
day names with **Latin** numerals.

**Verified 2026-09-26 against `intl` 0.20.3 — no transliteration is needed.** `intl` already
uses the `latn` numbering system for `ar`:

```
NumberFormat.decimalPattern('ar').format(12400)   ->  12,400
DateFormat('EEEE d MMMM y', 'ar').format(...)     ->  الجمعة 25 سبتمبر 2026
DateFormat.jm('ar').format(...)                   ->  2:14 م
DateFormat.yMMMMEEEEd('ar').format(...)           ->  الجمعة، 25 سبتمبر 2026
```

All three match the design exactly. The U+0660–U+0669 transliteration helper an earlier draft
of this spec called for is **not built** — it would be dead code. The tests still pin the
behaviour so a future `intl` bump that switches `ar` to `arab` fails loudly.

Note the last line: the `yMMMMEEEEd` skeleton inserts a comma the design does not have, which
is why `AppFormat.date` uses the explicit `EEEE d MMMM y` pattern.

The policy lives in exactly one place, `core/utils/app_format.dart`. No screen formats a
number or date by hand.

### D6 — Cairo via `google_fonts`

Chosen by the user over vendoring TTFs. Trade-off accepted: the first launch on a device with
no network falls back to the system font until the font is fetched and cached. If that becomes
a problem in the field, the fix is to vendor the four TTFs into `assets/fonts/` and swap the
body of `AppTextStyles` — no call site changes.

### D7 — Deliberate deviations from the repo rules

Four, each a case where the rule's own stated rationale does not apply here.

**`LocaleCubit extends Cubit<Locale>`, not a sealed `Equatable` state.**
`state-management-patterns.md` requires `Equatable` because "without this,
`buildWhen`/`BlocSelector` cannot detect 'no change'". `Locale` already implements `==` and
`hashCode`, so that rationale is satisfied. A sealed hierarchy plus an `equatable` dependency
to wrap a single field is the over-engineering `design-principles.md` forbids. **`equatable`
is not added to `pubspec.yaml`.**

**`LocaleCubit` is `registerLazySingleton`, not `registerFactory`.**
`architecture.md` says Cubits are factories to get "a fresh instance per screen". `LocaleCubit`
lives above the router and must be shared — a factory would hand each provider its own
instance and switching would not propagate.

**`LocaleCubit` talks to `LocalePreferences` directly, with no Repository or `guard()`.**
The layer chain in `architecture.md` is `ViewModel → Repository → RemoteDataSource → ApiClient`
and exists for **remote** data. `SharedPreferences` is local. Wrapping one string key in
`guard()` and `Either<Failure, Locale>` buys nothing: a missing key is not a failure, it is
"fall back to the device locale". When a real local-persistence layer arrives for domain data,
it gets its own design — this does not set that precedent.

**`OilApp.build` calls `sl<LocaleCubit>()`.**
`architecture.md` says never call `sl<T>()` from a widget's `build()`. The rationale is to stop
service location scattering through the tree; the rule's own escape hatch is "resolve at the
`BlocProvider` boundary", which is exactly where this sits. The alternative — resolving in
`main.dart` and passing the cubit through `OilApp`'s constructor — was considered and rejected
because it costs `const OilApp()` at every test call site to move one lookup up one frame.
This is the only `sl<T>()` call in the widget tree and it must stay that way.

These four are recorded here so a later reader does not "fix" them back.

## Palette

Extracted from nodes `2067:3` (home), `2067:640` (settings) and `2067:175` (deferred-payment
panel). The Figma file defines **no** variables, so these are ours to name.

| Token | Hex | Source |
|---|---|---|
| `blue600` | `#1F6FEB` | header, active tab, primary actions |
| `blue100` | `#E8F0FE` | tonal button, chip, stepper button |
| `blue050` | `#D6E4FF` | date line on the blue header |
| `grey950` | `#111827` | primary text |
| `grey500` | `#6B7280` | secondary text, inactive tab |
| `grey200` | `#E5E7EB` | card border, divider |
| `grey050` | `#F5F7FA` | page background, segmented track |
| `white`   | `#FFFFFF` | cards, app bar, bottom nav |
| `red600`  | `#DC2626` | debt amounts, negative stock, required-field marker |
| `red050`  | `#FDECEC` | warning chip, alert icon halo |
| `green700`| `#15803D` | backup-succeeded text |
| `green050`| `#E8F5EC` | Excel export buttons |
| `amber700`| `#B45309` | "بيانات الآجل · إجبارية" heading |
| `amber050`| `#FFF7E6` | deferred-payment panel fill |
| `amber200`| `#F3D9A4` | deferred-payment panel border |

### `ColorScheme` mapping

Material 3 uses `surface` for the scaffold background and the `surfaceContainer*` family for
raised surfaces, which matches this design exactly: a `#F5F7FA` page with `#FFFFFF` cards.

| `ColorScheme` slot | Token |
|---|---|
| `primary` / `onPrimary` | `blue600` / `white` |
| `primaryContainer` / `onPrimaryContainer` | `blue100` / `blue600` |
| `secondary` / `onSecondary` | `blue600` / `white` |
| `secondaryContainer` / `onSecondaryContainer` | `blue100` / `blue600` |
| `error` / `onError` | `red600` / `white` |
| `errorContainer` / `onErrorContainer` | `red050` / `red600` |
| `surface` / `onSurface` | `grey050` / `grey950` |
| `surfaceContainerLowest` … `surfaceContainerHighest` | `white` |
| `onSurfaceVariant` | `grey500` |
| `outline` / `outlineVariant` | `grey200` |

The design has no distinct secondary colour; mapping it to the same blue is intentional so a
stray `colorScheme.secondary` cannot introduce an off-palette hue.

### `AppColors` statics

Seven slots Material has no home for:

`success` `#15803D` · `successContainer` `#E8F5EC` · `warning` `#B45309` ·
`warningContainer` `#FFF7E6` · `warningBorder` `#F3D9A4` · `textSecondary` `#6B7280` ·
`onPrimarySubtle` `#D6E4FF`

`textSecondary` duplicates `onSurfaceVariant` deliberately — it reads better at call sites and
guarantees the two never drift.

### Radii

`AppRadii` in `lib/core/theme/app_radii.dart`, five named constants:

`segment` 8 · `field` 10 · `button` 12 · `card` 14 · `pill` 999

`ThemeData` consumes them so components pick the right radius up without call sites repeating
the numbers.

## Typography

Cairo at weights 400/500/600/700. Styles carry **size, weight and height only** — colour
always comes from context, so the same style works on white cards and the blue header.

**Every style is built by its own explicit `GoogleFonts.cairo(fontSize:, fontWeight:, height:)`
call.** Not `GoogleFonts.cairoTextTheme()` followed by `.copyWith(fontWeight:)`. This is a
consequence of D6 and it is not a style preference: `google_fonts` bakes the resolved variant
into the returned style's `fontFamily` at call time and only registers the weights actually
requested. A later `.copyWith(fontWeight: FontWeight.w600)` changes `fontWeight` but leaves
`fontFamily` pointing at the variant that was already loaded, so Flutter renders the wrong
weight or a synthesised fake bold — silently, with no analyzer or test failure.

With vendored TTFs all four families are declared in `pubspec.yaml` and always available, so
`copyWith` would have been fine. Choosing `google_fonts` moved weight availability from
load-time to call-time. A later reader must not "simplify" this back.

Implementation shape: a private
`_cairo(double size, FontWeight weight, double height)` helper wrapping the `GoogleFonts.cairo`
call, used for every entry below.

| Slot | Size / leading | Weight | Design usage |
|---|---|---|---|
| `headlineMedium` | 22 / 1.36 | 700 | stat numbers (`143`, `12,400`) |
| `titleLarge` | 20 / 1.50 | 700 | store name on header |
| `titleMedium` | 19 / 1.47 | 700 | app bar title |
| `titleSmall` | 15 / 1.47 | 700 | card section header |
| `bodyLarge` | 14 / 1.50 | 600 | list item title |
| `bodyMedium` | 12 / 1.50 | 400 | list item subtitle |
| `bodySmall` | 11 / 1.45 | 400 | caption, footnote |
| `labelLarge` | 13 / 1.54 | 700 | button label |
| `labelMedium` | 12 / 1.50 | 500 | field label |
| `labelSmall` | 11 / 1.45 | 500 | bottom-nav label |

The design's four remaining weight variants cannot ride on `copyWith` for the reason above, so
they are named statics on `AppTextStyles`, each its own `_cairo` call:

`fieldText` 14/500 · `chipLabel` 12/600 · `chipLabelSmall` 11/600 · `sheetTitle` 18/700

**Rule for call sites: never `.copyWith(fontWeight:)` on a style from this file.** Need a weight
that is not here? Add a named static.

Verify before building the rest: render one string via `GoogleFonts.cairo(fontWeight: w600)` and
the same string via `cairoTextTheme().bodyLarge!.copyWith(fontWeight: w600)` and compare painted
width. If they match, this concern is void and the spec should be corrected.

## Files

```
lib/core/theme/app_colors.dart          _Palette, AppColors, colour scheme
lib/core/theme/app_radii.dart           AppRadii
lib/core/theme/app_text_styles.dart     Cairo text theme
lib/core/theme/app_theme.dart           AppTheme.light
lib/core/localization/app_locales.dart  supported locales, fallback
lib/core/localization/locale_cubit.dart
lib/core/localization/locale_preferences.dart
lib/core/localization/locale_info.dart  MOVED from core/constants/
lib/core/utils/app_format.dart          number/date formatting, digit policy
lib/l10n/arb/app_ar.arb                 template
lib/l10n/arb/app_en.arb
lib/l10n/gen/                           generated, committed
l10n.yaml
```

`locale_info.dart` moves to sit beside what it now depends on. Nothing imports it today, so
the move costs nothing.

## Components

### `AppLocales`

Imports `dart:ui` only. Holds `arabic`, `english`, `all` (Arabic first), `fallback`, and
`isSupported(String languageCode)`. This is the single canonical list; `MaterialApp` is fed
`AppLocales.all`, and a test asserts it matches the generated
`AppLocalizations.supportedLocales` so the two cannot drift.

### `LocalePreferences`

Wraps `SharedPreferences` behind `read()` / `write(String languageCode)` against the key
`locale_language_code`. Takes an already-resolved `SharedPreferences` through its constructor,
so it is synchronous and trivially fakeable.

### `LocaleCubit`

`Cubit<Locale>`. Imports `dart:ui` for `Locale` and `PlatformDispatcher` — never
`material.dart`, so the layer rule holds.

The initial locale resolves **synchronously in the constructor** via a static helper, in this
precedence: saved preference if supported → device locale if supported → `AppLocales.fallback`
(`ar`). Resolving synchronously means there is no loading state and no flash of the wrong
language at startup.

`select(Locale)` ignores unsupported locales and no-ops when the locale is unchanged,
otherwise persists then emits. `if (isClosed) return;` guards the emit as the rules require,
even though this instance is a singleton that is never closed.

### `AppFormat`

`core/utils/app_format.dart`, all static. Two entry points:

- `decimal(num value)` — **takes no locale by design.** Under D5 digits and grouping are always
  Latin, so there is nothing for a locale to vary.
- `date(DateTime value, String languageCode)` — takes a locale, because month and day *names*
  are translated even though the digits are not. Uses the explicit pattern `EEEE d MMMM y`, not
  the `yMMMMEEEEd` skeleton: the design renders `الجمعة 25 سبتمبر 2026` with no comma, and the
  stock Arabic skeleton inserts one.

Requires `initializeDateFormatting()` from `package:intl/date_symbol_data_local.dart` at
startup, or `DateFormat` throws for `ar` (see below).

### `AppTheme.light`

Builds `ThemeData` from the token layer. Beyond `colorScheme` and `textTheme` it sets exactly
the component themes this scope actually exercises:

`scaffoldBackgroundColor` · `appBarTheme` · `cardTheme` · `dividerTheme`

Buttons, inputs, chips and navigation are **not** themed here. Nothing in the plumbing+proof
scope renders them, and pre-configuring them is the speculative abstraction
`design-principles.md` rules out — the tokens are recorded in the Palette and Radii sections and
the themes arrive with the screens that need them. When the bottom nav is built, note it is M3
`NavigationBar` / `navigationBarTheme`, not the M2 `bottomNavigationBarTheme`.

Anything not in that list keeps its Material default. Adding to the list is a normal change;
overriding a component's look at a call site instead is not.

### `context.l10n`

`locale_info.dart` keeps its existing `locale` and `isArabic` getters and gains
`AppLocalizations get l10n`. With `nullable-getter: false` in `l10n.yaml` the getter is
non-null, so call sites never write `!`.

## Wiring

### `l10n.yaml`

```yaml
arb-dir: lib/l10n/arb
template-arb-file: app_ar.arb
output-dir: lib/l10n/gen
output-localization-file: app_localizations.dart
output-class: AppLocalizations
nullable-getter: false
```

`pubspec.yaml` gains `flutter: generate: true`.

**Verified 2026-09-26 against Flutter 3.44.6.** `flutter gen-l10n --help` accepts every key
above, including `nullable-getter`. `synthetic-package` is listed as "DEPRECATED. This flag
cannot be enabled and should be removed", confirming it must stay out.

### ARB seed

Minimal on purpose; it grows per feature. `appTitle`, the five nav labels (`navHome`,
`navSales`, `navProducts`, `navDebts`, `navSettings`), and `settingsLanguage`,
`languageArabic`, `languageEnglish`. Every key carries an `@key` description in the template.

`languageArabic` is `العربية` and `languageEnglish` is `English` in **both** files — a language
picker always names each language in its own language.

### `initializeDependencies()`

Already `async` and already awaited in `main.dart`, so startup work lands here:

```dart
Future<void> initializeDependencies() async {
  await initializeDateFormatting();
  final preferences = await SharedPreferences.getInstance();
  sl.registerLazySingleton(() => LocalePreferences(preferences));
  sl.registerLazySingleton(() => LocaleCubit(sl()));
}
```

Registered directly rather than in a `<feature>_di.dart` because locale is core infrastructure,
not a feature.

### `OilApp`

```dart
BlocProvider.value(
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
)
```

`BlocProvider.value` rather than `BlocProvider(create:)` because the cubit is a singleton owned
by GetIt — `.value` will not close it. This is the one `sl<T>()` call in the widget tree and it
sits at the provider boundary the rules name.

`AppRouter.router` being `static final` is load-bearing: the router instance survives the
locale rebuild, so the current route and its history are preserved across a language switch.

## RTL

Direction is never hardcoded. `EdgeInsetsDirectional` over `EdgeInsets`, `start`/`end` over
`left`/`right`, `Alignment.centerStart` over `centerLeft`.

**Children are written in logical order, never visual order.** The Figma export lists the
bottom-nav tabs الإعدادات → الرئيسية because that is RTL paint order; writing them that way in
Dart would double-flip and put Settings first in English. Home is written first and
`Directionality` does the rest. Directional icons (the `icon/chevL` chevrons in the design) use
`Icons.chevron_left` with `matchTextDirection`, or the directional variant.

## The proof toggle

A private `_LanguageToggle` in `home_view.dart`, placed in `AppBar.actions`: a two-segment pill
styled from the tokens, mirroring the design's `2067:657` segmented control. It reads the
active language with the existing `context.isArabic` and dispatches
`context.read<LocaleCubit>().select(...)`. It does not need its own `BlocBuilder` — the root
one already rebuilds the tree on change.

Private to that file, not `core/widgets/`, per `state-management-patterns.md`: promote on the
second real caller, not speculatively.

## Testing

`test/widget_test.dart` currently pumps `const OilApp()` with no DI and **will break** once
`OilApp` resolves `sl<LocaleCubit>()`. It gains a `setUp` with
`SharedPreferences.setMockInitialValues({})`, `await sl.reset()` and
`await initializeDependencies()`. Every widget test below uses the same `setUp`.

| Test | Asserts |
|---|---|
| `test/core/localization/locale_cubit_test.dart` | resolution precedence: saved beats device beats fallback; unsupported saved value is ignored; `select` persists and emits; `select` with the current locale emits nothing |
| `test/core/localization/app_locales_test.dart` | two separate assertions: `AppLocales.all` and `AppLocalizations.supportedLocales` are equal **as sets** (drift), and `AppLocales.all.first == AppLocales.arabic` (D4). Compared as sets because generated ordering is not ours to control, and the two failures mean different things |
| `test/core/utils/app_format_test.dart` | D5 holds — `date(DateTime(2026, 9, 25), 'ar')` contains ASCII `25` and `2026` alongside the Arabic month name; `decimal(12400)` is `12,400` |
| `test/app/locale_switching_test.dart` | app pumps in `ar` with `Directionality` RTL; tapping the toggle gives LTR and an English label; the new value is written to preferences |
| `test/widget_test.dart` | unchanged intent — still boots at the home route |

`flutter analyze` and `flutter test` must both be clean before this is considered done.

## Risks

**`google_fonts` first-run network.** Accepted per D6. Mitigation is documented there.

**`intl` numbering system.** ~~Unverified.~~ **Resolved** — see D5. `intl` 0.20.3 emits Latin
digits for `ar`, so no transliteration is built. Residual risk: a future `intl` bump could
switch `ar` to the `arab` numbering system. The `app_format_test.dart` assertions fail loudly
if that happens.

**`gen-l10n` config keys.** ~~Unverified.~~ **Resolved** — see the `l10n.yaml` section. All
keys accepted on 3.44.6.

**`google_fonts` weight resolution.** The claim in the Typography section is reasoned from how
`google_fonts` resolves a variant into `fontFamily` at call time, not from a render comparison.
It has **not** been confirmed empirically. This carries no risk to the plan, because building
every style with an explicit `GoogleFonts.cairo` call is correct whether or not `copyWith`
would also have worked. The verification step exists to let the spec be corrected, not to
choose between two implementations.
