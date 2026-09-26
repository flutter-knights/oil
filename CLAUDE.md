# CLAUDE.md

Guidance for Claude Code (claude.ai/code) when working in this repository.

`oil` is a Flutter application. The repo currently holds a bare `flutter create` scaffold —
the architecture described below is the **target** we are building toward, not what exists on
disk today. See "Current state" before assuming any of it is there.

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

### Target folder structure (not yet built)

```
lib/
├── app/                    # MaterialApp, router, theme
│   ├── routes/
│   └── theme/
├── core/                   # Shared across all features
│   ├── di/                 # GetIt service locator (sl) setup
│   ├── error/              # Failure
│   ├── network/            # ApiClient (Dio), api_constants.dart
│   ├── utils/              # guard() → Either<Failure, T>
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

The repo is a `flutter create` scaffold: `lib/main.dart` (counter demo),
`test/widget_test.dart` (smoke test), and platform folders for Android, iOS, web, macOS,
Linux, and Windows.

`pubspec.yaml` has **no** `flutter_bloc`, `equatable`, `dartz`, `get_it`, or `dio` yet, and
`lib/core/` does not exist — so `guard()`, `Failure`, `ApiClient`, `ApiConstants`, and `sl`
are all names the docs use but the code has not defined. Standing up `core/` and adding
those deps is the first real task, not something to assume is done.

Issue #1 tracks the remaining bootstrap work (platform trimming, app shell, folder
structure, CI, README).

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
