# CLAUDE.md

Guidance for Claude Code (claude.ai/code) when working in this repository.

`oil` is an Arabic-first Flutter application for an Egyptian oil shop. The app shell, theme and
localization are built; the data layer is not. The architecture below is partly built and partly
the **target** — see "Current state" for which is which before assuming anything is there.

## Build & Run Commands

```bash
flutter pub get                      # Fetch dependencies
flutter run                          # Run the app
flutter analyze                      # Static analysis (flutter_lints ^6.0.0)
flutter test                         # Run all tests
flutter test test/widget_test.dart   # Run a single test file
flutter build apk                    # Build Android APK
flutter build web                    # Build the web target
```

`pubspec.yaml` declares `environment: sdk: ^3.12.2` (Flutter 3.44.x or newer).

There is no CI workflow yet — run `flutter analyze` and `flutter test` locally before
pushing. Both must be clean.

## Architecture — MVVM

**MVVM, not Clean Architecture.** There is no domain layer and there are no use cases. A
ViewModel talks to a Repository directly.

```
View  ←→  ViewModel (Cubit)  →  Repository  →  RemoteDataSource  →  ApiClient
```

- **View** — screens and widgets. Renders state, dispatches user intent to the ViewModel.
  Never reaches past the ViewModel.
- **ViewModel** — a `Cubit`. Holds screen state, exposes intent methods (`load()`,
  `submit()`, `delete(id)`), calls the repository. Knows nothing about widgets.
- **Repository** — the data-layer entry point for one feature. Wraps every call in `guard()`
  and returns `Either<Failure, T>`.
- **RemoteDataSource** — raw HTTP via `ApiClient`, returns models. Throws; never catches.
- **Model** — plain data class with manual `fromJson`/`toJson`. No code generation.

Repositories and data sources are **concrete classes** — no abstract interface + `Impl`
pair. That pairing exists to let a domain layer depend on an abstraction; with no domain
layer it is ceremony. Mockito mocks concrete classes fine.

### Target folder structure (partly built — see "Current state")

```
lib/
├── app/                    # MaterialApp, router, theme
│   ├── config/             # initHydratedCubit()
│   ├── routes/
│   └── theme/
├── core/                   # Shared across all features
│   ├── di/                 # GetIt service locator (sl) setup
│   ├── error/              # Failure
│   ├── network/            # ApiClient (Dio), api_constants.dart
│   ├── presentation/       # Shared cubits: manager/<name>/
│   ├── utils/              # guard() → Either<Failure, T>, app_format.dart
│   └── widgets/            # Shared UI components
└── features/<feature>/
    ├── model/              # Plain models, manual fromJson/toJson
    ├── data/               # <feature>_remote_data_source.dart
    │                       # <feature>_repository.dart
    ├── view/               # Screens + feature-local widgets
    ├── view_model/         # <name>_cubit.dart + <name>_state.dart
    └── <feature>_di.dart   # Feature DI registration
```

## Key Patterns

- **State management**: `flutter_bloc` (Cubit). The Cubit *is* the ViewModel — there is no
  separate ViewModel class. See `.claude/rules/state-management-patterns.md`.
- **Error handling**: repository methods wrap calls in `guard()` and return
  `Either<Failure, T>` (dartz). Never `try`/`catch` by hand in a repository. `guard()` lives
  in `core/utils/guard.dart` and has the shape:

  ```dart
  Future<Either<Failure, T>> guard<T>(Future<T> Function() call);
  ```

  It runs `call()`, returns `Right(value)` on success, and maps any thrown
  `DioException`/`Exception` to `Left(Failure(...))`. `Failure` carries a user-facing
  `message`.
- **DI**: GetIt (`sl`). Data sources and repositories are `registerLazySingleton`; Cubits are
  `registerFactory` (a fresh instance per screen). Each feature registers in its own
  `<feature>_di.dart`, called from `core/di/dependency_injection.dart`.
- **Models**: manual `fromJson`/`toJson`, no `build_runner`. API keys are `snake_case`, Dart
  fields are `camelCase`. Handle nulls defensively — the API may return null.
- **API**: every endpoint lives in `core/network/api_constants.dart`. Never hardcode a URL.

## Current state

The app shell, theme and localization are built. `flutter analyze` is clean and the suite
passes.

**Built:**
- `lib/app/theme/` — `app_colors.dart` (the only file with hex literals, named on a numeric
  scale), `app_radii.dart`, `color_scheme.dart` (`lightColorScheme` + the `context.colorScheme`
  extension), `light_theme.dart` (`lightTheme`), `typography_styles.dart` (`TypographyStyles`,
  aliased `TS`). Light theme only; no `ThemeCubit`. See `.claude/rules/theming.md`.
- `lib/app/config/hydrated_cubit_config.dart` — `initHydratedCubit()`, called from `main()`
  **before** `initializeDependencies()`.
- `lib/l10n/` — ARB sources under `arb/`, generated output under `gen/` (committed). Arabic is
  the template. Read strings with `context.l10n`. See `.claude/rules/localization.md`.
- `lib/core/presentation/manager/locale/locale_cubit.dart` — `HydratedCubit<Locale>`,
  registered `registerLazySingleton`. Seeds Arabic; the device locale is ignored.
- `lib/core/constants/` — `app_locales.dart`, `locale_info.dart` (`context.locale`,
  `context.isArabic`, `context.l10n`), `assets_dir.dart`, `device_size_info.dart`.
- `lib/core/utils/` — `guard.dart`, `dio_error_handler.dart`, `app_format.dart` (all number and
  date formatting; no screen calls `NumberFormat`/`DateFormat` directly).
- `lib/core/error/failures.dart` — `Failure` and its subclasses.
- Cairo is vendored at `assets/fonts/` in four weights (400/500/600/700) and declared per weight
  in `pubspec.yaml`. `google_fonts` is deliberately not a dependency.

**Not built yet:** `core/network/` — so `ApiClient` and `ApiConstants` are still names the docs
use that the code has not defined. There are no features beyond a placeholder `HomeView`, and no
`core/widgets/`.

`equatable` is **not** in `pubspec.yaml`, though
`.claude/rules/state-management-patterns.md` mandates it for every state class — add it with the
first real Cubit state. `LocaleCubit` does not need it: its state is a `Locale`, which already
has value equality.

Two known issues in `core/`, neither a blocker: every `Failure.message` is a hardcoded English
literal in an Arabic-first app, and `guard()`'s bare `catch (e)` also catches `Error` subtypes
and drops the stack trace, so a bad `fromJson` presents as a generic `UnknownFailure`.

Issue #1 tracks the remaining bootstrap work (platform trimming, CI, README, and the
`flutter create` defaults — `com.example.oil`, debug-key release signing, the placeholder web
manifest).

The design lives in Figma `mUmZTRKRYhOp2bUMrQWm5D`, node `2067-2`. The spec and plan for this
work are in `docs/superpowers/`.

## Rules and skills

Reference rules live in `.claude/rules/`. They are **not** auto-loaded by the harness — read
the relevant one before working in that area (the `paths:` frontmatter documents which files
each one governs):

- `architecture.md` — MVVM layer boundaries, DI, naming
- `state-management-patterns.md` — how to use Cubits and states in widgets
- `design-principles.md` — KISS, DRY, separation of concerns
- `localization.md` — Arabic-first, `gen-l10n`, RTL, directional icons
- `theming.md` — `app/theme/` layout, colour naming, `TS` styles, `context.colorScheme`

Skills in `.claude/skills/` are user-invocable:

- `/new-feature` — scaffold a full feature (model, data, view, view_model, DI)
- `/new-model` — add a model with manual JSON mapping
- `/new-view-model` — add a Cubit + state to an existing feature
- `/new-screen` — add a screen to an existing feature
