# Locale and Theming — Design

**Date:** 2026-09-26
**Status:** Approved for planning · revised to the wakil pattern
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

## The wakil pattern

This spec was revised on 2026-09-26 to follow `~/Documents/flutter_projects/wakil/mobile`, the
project oil's `.claude` config was seeded from. The user reads wakil daily; matching it is the
point. Where this spec now diverges from wakil, it says so and why.

| Concern | wakil | oil |
|---|---|---|
| Theme location | `lib/app/theme/` | **same** |
| Theme files | `app_colors` · `color_scheme` · `light_theme` · `typography_styles` | **same** |
| Palette naming | named by colour (`brilliantAzure`) | **same** |
| Colour access | `context.colorScheme` extension | **same** |
| Type styles | `TS.bold16`, one `_base(size, weight)` call each | **same**, plus a `height` argument |
| `textTheme` on `ThemeData` | not set | **same** |
| Fonts | vendored TTFs, declared per weight | **same**, Cairo |
| Locale state | `HydratedCubit<Locale>`, `registerLazySingleton` | **same** |
| `locale_info.dart` | `core/constants/` | **same** — no move |
| Dark theme | `dark_theme.dart` + `ThemeCubit` | **dropped** — no dark design exists |
| l10n tooling | `flutter_intl` → `S.of(context)` | **`gen-l10n` → `context.l10n`** (user's call) |

Two deliberate divergences:

**`gen-l10n`, not `flutter_intl`.** Chosen by the user. `flutter_intl` regenerates from an IDE
save hook, which this environment has no way to trigger. `gen-l10n` runs as an explicit command
and as part of `flutter run`. It also removes a whole bug class — see `localization.md`.

**A `height` argument on the type styles.** Wakil's `_baseExpoArabic(size, weight)` takes no line
height. The oil Figma design specifies leading per style (22/1.36, 14/1.50, …), so dropping it
would visibly miss the design.

## Dependencies

`flutter_localizations` (sdk) · `intl` · `flutter_bloc` · `hydrated_bloc` · `path_provider`

`flutter_bloc` is not in `pubspec.yaml` yet despite `CLAUDE.md` mandating Cubits; this adds it.
`hydrated_bloc` + `path_provider` replace `shared_preferences` — wakil persists locale by
extending `HydratedCubit`, not through a preferences wrapper. `equatable` is deliberately **not**
added, and neither is `google_fonts`: Cairo is vendored.

Add `intl` with `flutter pub add intl`, never a hand-written caret range.
`flutter_localizations` pins `intl` to one exact version per Flutter release, and a literal
`intl: ^0.x.y` in `pubspec.yaml` is the most common way to break the first `pub get` here.

## Decisions

### D1 — Token layer follows wakil: `AppColors` + `ColorScheme` + `context.colorScheme`

Wakil splits this across two files and oil now does the same.

`app_colors.dart` holds the raw palette **named by colour**, not by role — `azureBlue`, not
`primary`. One hex gets one name however many roles it plays, and this is the only file in the
repo containing a hex literal.

`color_scheme.dart` maps those entries onto Material roles in a `const ColorScheme`, so `AppBar`,
`Divider` and `Card` theme themselves. It also carries the accessor every widget uses:
`context.colorScheme`, never `Theme.of(context).colorScheme`.

Colours Material has no role for stay on `AppColors` and are read directly. A `ThemeExtension`
was considered and rejected: it needs hand-written `copyWith` and `lerp` — ~40 lines of ceremony
to hold seven single-valued colours — and wakil does not use one.

### D2 — Light theme only, no `ThemeCubit`

The Figma file has no dark specification. Building a dark palette would mean inventing fourteen
colours the designer has not chosen.

Wakil has `dark_theme.dart` and a `ThemeCubit`; oil gets neither. `light_theme.dart` is named as
wakil names it, so `dark_theme.dart` lands beside it as a sibling — and `ThemeCubit` arrives with
it — the day a dark palette is designed.

### D3 — ARB + `flutter gen-l10n`, not hand-rolled maps

`CLAUDE.md` says "no code generation", but that rule is scoped to **models** — "plain data
class with manual `fromJson`/`toJson`". `gen-l10n` is not `build_runner`; it is a first-party
Flutter tool that runs as part of `flutter run` and `flutter build`. Hand-rolling a
`Map<String, String>` lookup would lose plural/gender/placeholder support and compile-time key
checking for nothing.

Generated output is **committed** to the repo so `flutter analyze` is clean on a fresh clone
before anyone runs a build.

### D4 — Arabic is the source of truth, and the unconditional default

`app_ar.arb` is the template ARB. `AppLocales.all` lists `ar` first.

**The device locale is ignored.** Wakil's `LocaleCubit` is `HydratedCubit<Locale>` with
`super(const Locale('ar'))` — it reads storage and otherwise starts Arabic, never consulting
`PlatformDispatcher`. Oil matches that.

This is a deliberate change from an earlier draft of this spec, which resolved
saved → device → Arabic. It drops behaviour: someone on an English phone now gets Arabic on
first launch and must switch once. For a single Egyptian shop that is the right default, it is
what wakil concluded for the same Arabic-first situation, and it removes the `deviceLocale`
injection seam the earlier draft needed purely for testability.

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

### D6 — Cairo vendored, wakil-style

Wakil vendors ExpoArabic as per-weight TTF/OTF entries in `pubspec.yaml`; oil vendors Cairo the
same way. The user supplied the files on 2026-09-26.

Eight weights were supplied and **four are committed** — 400/500/600/700, the weights the design
uses. ExtraLight, Light, ExtraBold and Black were dropped so the repo carries no font binary
nothing renders. All four were verified as genuine Cairo before committing: family name `Cairo`,
matching `usWeightClass`, full Arabic coverage.

`google_fonts` is therefore **not** a dependency. This also retires the weight-resolution hazard
an earlier draft of this spec documented at length: that hazard was specific to `google_fonts`
resolving a variant into `fontFamily` at call time. With all four weights declared in
`pubspec.yaml`, Flutter picks the right file from `fontWeight` alone.

The "build every style with its own call" rule in the Typography section **still stands** — but
now because it is wakil's shape and keeps styles greppable, not because `copyWith` is unsafe.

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
lives above the router and must be shared — a factory would hand each provider its own instance
and switching would not propagate. **Confirmed as the wakil pattern:** wakil registers it
`sl.registerLazySingleton<LocaleCubit>(() => LocaleCubit())`.

**`LocaleCubit` persists itself, with no Repository, no data source and no `guard()`.**
The layer chain in `architecture.md` exists for **remote** data. Locale is a device preference.
Wakil extends `HydratedCubit<Locale>` and implements `fromJson`/`toJson` on the cubit itself;
oil does the same. There is no `LocalePreferences`, no `Either<Failure, Locale>` — a missing
stored value is not a failure, it is "use Arabic".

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

Named by colour, not by role — but on a **numeric scale**, not wakil's evocative names. Wakil
writes `brilliantAzure` and `snowWhite`; oil writes `blue600` and `white`. The shared principle
is what matters: a name says *what the colour is*, never where it is used, so one hex gets one
name however many roles it plays. The scale reads better for a palette this size and makes a
missing step obvious. `app_colors.dart` is the only file in the repo containing a hex literal.

| `AppColors` | Hex | Where the design uses it |
|---|---|---|
| `blue600` | `#1F6FEB` | header, active tab, primary actions |
| `blue100` | `#E8F0FE` | tonal button, chip, stepper button |
| `blue050` | `#D6E4FF` | date line on the blue header |
| `grey950` | `#111827` | primary text |
| `grey500` | `#6B7280` | secondary text, inactive tab |
| `grey200` | `#E5E7EB` | card border, divider |
| `grey050` | `#F5F7FA` | page background, segmented track |
| `white` | `#FFFFFF` | cards, app bar, bottom nav |
| `red600` | `#DC2626` | debt amounts, negative stock, required-field marker |
| `red050` | `#FDECEC` | warning chip, alert icon halo |
| `green700` | `#15803D` | backup-succeeded text |
| `green050` | `#E8F5EC` | Excel export buttons |
| `amber700` | `#B45309` | "بيانات الآجل · إجبارية" heading |
| `amber050` | `#FFF7E6` | deferred-payment panel fill |
| `amber200` | `#F3D9A4` | deferred-payment panel border |

### `ColorScheme` mapping

Material 3 uses `surface` for the scaffold background and the `surfaceContainer*` family for
raised surfaces, which matches this design exactly: a `#F5F7FA` page with `#FFFFFF` cards.

| `ColorScheme` role | `AppColors` |
|---|---|
| `primary` / `onPrimary` | `blue600` / `white` |
| `primaryContainer` / `onPrimaryContainer` | `blue100` / `blue600` |
| `secondary` / `onSecondary` | `blue600` / `white` |
| `secondaryContainer` / `onSecondaryContainer` | `blue100` / `blue600` |
| `error` / `onError` | `red600` / `white` |
| `errorContainer` / `onErrorContainer` | `red050` / `red600` |
| `tertiary` / `onTertiary` | `green700` / `white` |
| `surface` / `onSurface` | `grey050` / `grey950` |
| `surfaceContainerLowest` … `surfaceContainerHighest` | `white` |
| `onSurfaceVariant` | `grey500` |
| `outline` / `outlineVariant` | `grey200` |

`tertiary` carries the success green, as wakil maps `tertiary: AppColors.successGreen`.

The design has no distinct secondary colour; mapping it to the same blue is intentional so a
stray `colorScheme.secondary` cannot introduce an off-palette hue.

### Colours read straight off `AppColors`

Four of the design's colours have no Material role, so widgets read them by name:
`blue050` (the header's date line), `amber700`, `amber050` and `amber200` (the
deferred-payment panel's text, fill and border).

Wakil groups a background and its foreground when they only ever travel together
(`availableBg` / `availableFg`). Oil needs no such group: the scale names already pair by
reading — `amber700` on `amber050` is self-evident in a way `featuredFg` on `featuredBg` is not.

There is no `textSecondary` alias for `grey500`: a colour has one name, and
`context.colorScheme.onSurfaceVariant` already covers the role.

### Radii

`AppRadii` in `lib/app/theme/app_radii.dart`, five named constants:

`segment` 8 · `field` 10 · `button` 12 · `card` 14 · `pill` 999

`lightTheme` uses `card` for `cardTheme`; the rest are read at call sites. Never write a bare
`BorderRadius.circular(14)`.

## Typography

`TypographyStyles`, aliased `TS` — wakil's shape exactly, with a `height` argument added because
the Figma design specifies leading per style.

```dart
typedef TS = TypographyStyles;

@immutable
abstract final class TypographyStyles {
  static final TextStyle bold22 = _cairo(22, FontWeight.w700, 1.36);

  static TextStyle _cairo(double size, FontWeight weight, double height) =>
      TextStyle(fontFamily: 'Cairo', fontSize: size, fontWeight: weight, height: height);
}
```

Named `<weight><size>`, as in wakil: `bold22`, `semi14`, `medium12`, `regular11`. Call sites read
`TS.bold22`, not a `TextTheme` slot.

Styles carry **size, weight and height only — never a colour**, so the same style works on a
white card and on the blue header. `TS.bold22.copyWith(color: ...)` is expected and correct.

**Every style is its own `_cairo` call; never derive one from another with
`.copyWith(fontWeight:)`.** With all four weights declared in `pubspec.yaml` this is no longer a
correctness hazard, it is wakil's convention — it keeps every style greppable and stops a
half-defined style inheriting a weight nobody chose.

`ThemeData` sets **no** `textTheme` and **no** `fontFamily`, matching wakil. Every call site
names the style it wants.

| Style | Size / leading | Weight | Design usage |
|---|---|---|---|
| `TS.bold22` | 22 / 1.36 | 700 | stat numbers (`143`, `12,400`) |
| `TS.bold20` | 20 / 1.50 | 700 | store name on the blue header |
| `TS.bold19` | 19 / 1.47 | 700 | app bar title |
| `TS.bold18` | 18 / 1.56 | 700 | sheet title |
| `TS.bold15` | 15 / 1.47 | 700 | card section header ("قرب يخلص") |
| `TS.bold13` | 13 / 1.54 | 700 | button label, segmented control |
| `TS.semi14` | 14 / 1.50 | 600 | list item title |
| `TS.semi12` | 12 / 1.50 | 600 | chip label ("على الفاتورة") |
| `TS.semi11` | 11 / 1.45 | 600 | small chip ("الحد 3", "بالسالب") |
| `TS.medium14` | 14 / 1.50 | 500 | input field text |
| `TS.medium12` | 12 / 1.50 | 500 | field label |
| `TS.medium11` | 11 / 1.45 | 500 | bottom-nav label |
| `TS.regular12` | 12 / 1.50 | 400 | list item subtitle |
| `TS.regular11` | 11 / 1.45 | 400 | caption, footnote |

Fourteen styles, each its own `_cairo` call. Need a size or weight not listed? Add a named
static; do not `copyWith` a neighbour.

## Files

```
lib/app/theme/app_colors.dart           raw palette, named by colour
lib/app/theme/app_radii.dart            AppRadii
lib/app/theme/color_scheme.dart         lightColorScheme + context.colorScheme
lib/app/theme/light_theme.dart          final ThemeData lightTheme
lib/app/theme/typography_styles.dart    TypographyStyles, aliased TS
lib/app/config/hydrated_cubit_config.dart   initHydratedCubit()
lib/core/presentation/manager/locale/locale_cubit.dart
lib/core/constants/app_locales.dart     supported locales, fallback
lib/core/constants/locale_info.dart     UNCHANGED — gains context.l10n
lib/core/utils/app_format.dart          number/date formatting, digit policy
lib/l10n/arb/app_ar.arb                 template
lib/l10n/arb/app_en.arb
lib/l10n/gen/                           generated, committed
l10n.yaml
```

Every path mirrors wakil. Three things changed from an earlier draft of this spec:

**Theme moved from `lib/core/theme/` to `lib/app/theme/`.** This is where wakil puts it, and
where oil's own `CLAUDE.md` target tree already said it belonged (`app/` — "MaterialApp, router,
theme"). The earlier draft simply had this wrong.

**`locale_info.dart` no longer moves.** Wakil keeps it at `core/constants/locale_info.dart`; oil
already has it there. It stays put and gains a `l10n` getter.

**`LocalePreferences` is gone**, replaced by `HydratedCubit` — see D7. `LocaleCubit` sits at
`core/presentation/manager/locale/`, wakil's path for a shared cubit.

## Components

### `AppLocales`

Imports `dart:ui` only. Holds `arabic`, `english`, `all` (Arabic first), `fallback`, and
`isSupported(String languageCode)`. This is the single canonical list; `MaterialApp` is fed
`AppLocales.all`, and a test asserts it matches the generated
`AppLocalizations.supportedLocales` so the two cannot drift.

### `LocaleCubit`

`HydratedCubit<Locale>` at `core/presentation/manager/locale/locale_cubit.dart`, wakil's shape:

```dart
class LocaleCubit extends HydratedCubit<Locale> {
  LocaleCubit() : super(AppLocales.fallback);

  void setLocale(Locale locale) {
    if (isClosed) return;
    if (!AppLocales.all.contains(locale)) return;
    if (locale == state) return;
    emit(locale);
  }

  @override
  Locale? fromJson(Map<String, dynamic> json) {
    final code = json['code'] as String?;
    if (code == null || !AppLocales.isSupported(code)) return null;
    return Locale(code);
  }

  @override
  Map<String, dynamic>? toJson(Locale state) => {'code': state.languageCode};
}
```

Persistence is the cubit's own `fromJson`/`toJson` — no preferences wrapper, no repository. A
`fromJson` returning null means "unreadable or unsupported", and `HydratedCubit` then keeps the
`super(...)` seed, which is how a stale `fr` in storage falls back to Arabic for free.

The method is `setLocale`, wakil's name — not `select`.

Wakil's `_isExplicit` flag is **dropped**: it exists to tell a backend language-sync service
whether the user chose the locale or inherited it, and oil has no backend.

The cubit imports `dart:ui` for `Locale` and `hydrated_bloc` — never `material.dart`, so the
layer rule in `architecture.md` holds.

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

### `lightTheme`

A top-level `final ThemeData lightTheme` in `light_theme.dart` — wakil's shape, not a
`AppTheme.light` static getter.

It sets `useMaterial3`, `colorScheme`, and the component themes this scope actually exercises:

`scaffoldBackgroundColor` · `appBarTheme` · `cardTheme` · `dividerTheme`

It sets **no `textTheme` and no `fontFamily`**, matching wakil — call sites name the style they
want via `TS`.

Buttons, inputs, chips and navigation are **not** themed here. Nothing in the plumbing+proof
scope renders them, and pre-configuring them is the speculative abstraction
`design-principles.md` rules out. When the bottom nav is built, note it is M3 `NavigationBar` /
`navigationBarTheme`, not the M2 `bottomNavigationBarTheme`.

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

### `initHydratedCubit()` and `initializeDependencies()`

Wakil bootstraps hydration in its own config file, called from `main` **before** DI:

```dart
Future<void> initHydratedCubit() async {
  final directory = await getApplicationDocumentsDirectory();

  HydratedBloc.storage = await HydratedStorage.build(
    storageDirectory: HydratedStorageDirectory(directory.path),
  );
}
```

Oil copies it verbatim into `lib/app/config/hydrated_cubit_config.dart`. `main.dart` becomes:

```dart
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initHydratedCubit();
  await initializeDependencies();
  runApp(const OilApp());
}
```

Order matters: `HydratedBloc.storage` must be set before any `HydratedCubit` is constructed, and
`initializeDependencies` registers one.

```dart
Future<void> initializeDependencies() async {
  await initializeDateFormatting();
  sl.registerLazySingleton<LocaleCubit>(() => LocaleCubit());
}
```

Registered directly rather than in a `<feature>_di.dart` because locale is core infrastructure,
not a feature. `registerLazySingleton` is wakil's exact registration.

### `OilApp`

Wakil reads the locale with `context.watch<LocaleCubit>().state` directly on `MaterialApp`
rather than wrapping it in a `BlocBuilder`. Oil matches:

```dart
BlocProvider.value(
  value: sl<LocaleCubit>(),
  child: const _OilAppView(),
)
```

```dart
MaterialApp.router(
  onGenerateTitle: (context) => context.l10n.appTitle,
  debugShowCheckedModeBanner: false,
  locale: context.watch<LocaleCubit>().state,
  supportedLocales: AppLocales.all,
  localizationsDelegates: AppLocalizations.localizationsDelegates,
  theme: lightTheme,
  routerConfig: AppRouter.router,
)
```

The split into a `_OilAppView` child is required, not cosmetic: `context.watch` only subscribes
to a provider found **above** the widget doing the watching, so it cannot run in the same `build`
that creates the `BlocProvider`. Wakil has the same split as `MyApp` / `AppView`.

`BlocProvider.value` rather than `BlocProvider(create:)` because the cubit is a GetIt singleton —
`.value` will not close it on dispose. This is the one `sl<T>()` call in the widget tree and it
sits at the provider boundary the rules name.

`AppLocalizations.localizationsDelegates` already bundles the three `Global*Localizations`
delegates. Wakil lists them by hand because `flutter_intl`'s `S.delegate` does not.

`AppRouter.router` being `static final` is load-bearing: the router instance survives the
locale rebuild, so the current route and its history are preserved across a language switch.

## RTL

Governed by `.claude/rules/localization.md`, ported from wakil on 2026-09-26. In short:

`EdgeInsetsDirectional` over `EdgeInsets`, `PositionedDirectional` over `Positioned`,
`AlignmentDirectional.centerStart` over `Alignment.centerLeft`.

**Children are written in logical order, never visual order.** The Figma export lists the
bottom-nav tabs الإعدادات → الرئيسية because that is RTL paint order; writing them that way in
Dart would double-flip and put Settings first in English. Home is written first and
`Directionality` does the rest.

**Directional icons already mirror themselves.** `Icons.chevron_right_rounded` and
`Icons.arrow_back_rounded` carry `matchTextDirection: true` in the SDK. Never wrap one in a
`Directionality.of(context) == TextDirection.rtl ? … : …` ternary — wakil's rule records that
this double-flips and points the arrow the wrong way in Arabic. An earlier draft of this spec
said to "use `Icons.chevron_left` with `matchTextDirection`", which is the same mistake wakil
documented; it is corrected here.

## The proof toggle

A private `_LanguageToggle` in `home_view.dart`, placed in `AppBar.actions`: a two-segment pill
styled from the tokens, mirroring the design's `2067:657` segmented control. It reads the
active language with the existing `context.isArabic` and dispatches
`context.read<LocaleCubit>().setLocale(...)`. It does not need its own `BlocBuilder` — the
`context.watch` on `MaterialApp` already rebuilds the tree on change.

Private to that file, not `core/widgets/`, per `state-management-patterns.md`: promote on the
second real caller, not speculatively.

## Testing

`test/widget_test.dart` currently pumps `const OilApp()` with no DI and **will break** once
`OilApp` resolves `sl<LocaleCubit>()`. Every widget test needs a `setUp` that installs hydrated
storage, resets GetIt and runs `initializeDependencies()`.

Hydration needs a storage stub rather than `SharedPreferences.setMockInitialValues`. A shared
`test/support/hydrated_storage_stub.dart` provides an in-memory `Storage` assigned to
`HydratedBloc.storage`, so a test can seed a stored locale and read back what was written.

| Test | Asserts |
|---|---|
| `test/core/constants/app_locales_test.dart` | `AppLocales.all` and `AppLocalizations.supportedLocales` are equal **as sets** (drift), and `AppLocales.all.first == AppLocales.arabic` (D4). Sets, because generated ordering is not ours to control, and the two failures mean different things |
| `test/core/presentation/manager/locale/locale_cubit_test.dart` | seeds Arabic with no stored value; `fromJson` restores a stored `en`; a stored `fr` and a malformed map both fall back to Arabic; `setLocale` emits and writes; `setLocale` with the current locale emits nothing; an unsupported locale is ignored |
| `test/core/utils/app_format_test.dart` | D5 holds — `date(DateTime(2026, 9, 25), 'ar')` is `الجمعة 25 سبتمبر 2026`; `decimal(12400)` is `12,400`; zero and negatives; an unsupported code falls back to Arabic |
| `test/app/theme/app_colors_test.dart` | the `ColorScheme` roles carry the design's hex values; page background differs from card surface |
| `test/app/theme/typography_styles_test.dart` | the fourteen `TS` styles carry the right size, weight and height; every style resolves `fontFamily: 'Cairo'`; no style carries a colour |
| `test/app/app_shell_test.dart` | `LocaleCubit` is a shared singleton; `MaterialApp` carries `lightTheme` and the cubit's locale |
| `test/app/locale_switching_test.dart` | app pumps in `ar` with `Directionality` RTL; tapping the toggle gives LTR and English copy; the choice is written to hydrated storage; switching back restores RTL |
| `test/widget_test.dart` | unchanged intent — still boots at the home route |

`flutter analyze` and `flutter test` must both be clean before this is considered done.

## Risks

**Cairo renders in tests.** `flutter test` uses a stub font unless a real one is loaded, so the
typography tests assert the `TextStyle` fields — size, weight, `fontFamily` — not painted glyph
metrics. That is deliberate: it is what the tests can honestly check. Visual confirmation is the
`flutter run` step at the end of the plan.

**`intl` numbering system.** ~~Unverified.~~ **Resolved** — see D5. `intl` 0.20.3 emits Latin
digits for `ar`, so no transliteration is built. Residual risk: a future `intl` bump could
switch `ar` to the `arab` numbering system. The `app_format_test.dart` assertions fail loudly
if that happens.

**`gen-l10n` config keys.** ~~Unverified.~~ **Resolved** — see the `l10n.yaml` section. All
keys accepted on 3.44.6.

**`google_fonts` weight resolution.** ~~Open.~~ **Moot** — `google_fonts` is no longer a
dependency. Cairo is vendored with all four weights declared in `pubspec.yaml`, so Flutter picks
the file from `fontWeight` alone and the call-time variant-resolution hazard cannot occur. The
"one `_cairo` call per style" rule survives as wakil's convention, not as a workaround.

**Hydrated storage in tests.** `HydratedBloc.storage` is global mutable state. A test that sets
it and does not reset leaks into the next test in the same file. The shared stub must be
installed in `setUp` and cleared in `tearDown`, not assigned once at file scope.
