---
name: new-feature
description: Scaffold a complete new feature following MVVM (model, data source, repository, ViewModel, view, DI)
user-invocable: true
argument-hint: "<feature-name>"
---

# New Feature Scaffold

Scaffolds one feature under `lib/features/<feature_name>/` following MVVM. There is no
domain layer and there are no use cases — the ViewModel calls the repository directly.

> **Prerequisite:** this skill emits code that depends on `core/` already existing —
> `core/utils/guard.dart`, `core/error/failure.dart`, `core/network/api_client.dart`,
> `core/network/api_constants.dart`, and `core/di/dependency_injection.dart` (exporting
> `sl`) — plus `flutter_bloc`, `equatable`, `dartz`, `get_it`, and `dio` in `pubspec.yaml`.
> None of that exists yet. If `lib/core/` is absent, stop and build it first; scaffolding a
> feature on top of nothing produces code that will not compile.

## Target structure

```
lib/features/<feature_name>/
├── model/
│   ├── <model>.dart
│   └── enums/
├── data/
│   ├── <feature_name>_remote_data_source.dart
│   └── <feature_name>_repository.dart
├── view/
│   ├── <name>_view.dart
│   ├── widgets/
│   └── utils/                  # presentation extensions on enums/models
├── view_model/
│   ├── <name>_cubit.dart
│   └── <name>_state.dart
└── <feature_name>_di.dart
```

## Steps

Invoke these sub-skills in order using the Skill tool:

1. **`/new-model`** — the model(s) this feature reads and writes
2. Data source and repository — see below
3. **`/new-view-model`** — the Cubit + state
4. **`/new-screen`** — the view and its route

### 2. Data source

`data/<feature_name>_remote_data_source.dart` — concrete class, no abstract interface. It
throws; it never catches. `guard()` in the repository does the catching.

```dart
class WellsRemoteDataSource {
  final ApiClient _client;

  const WellsRemoteDataSource({required ApiClient client}) : _client = client;

  Future<List<Well>> getWells() async {
    final response = await _client.get(ApiConstants.wells);
    return (response.data['results'] as List)
        .map((e) => Well.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<void> deleteWell(int id) async {
    await _client.delete('${ApiConstants.wells}$id/');
  }
}
```

### 2b. Repository

`data/<feature_name>_repository.dart` — concrete class. Every method body is a `guard()`
call returning `Either<Failure, T>`. Never write `try`/`catch` by hand here.

```dart
class WellsRepository {
  final WellsRemoteDataSource _remote;

  const WellsRepository({required WellsRemoteDataSource remote})
      : _remote = remote;

  Future<Either<Failure, List<Well>>> getWells() =>
      guard(() => _remote.getWells());

  Future<Either<Failure, void>> deleteWell(int id) =>
      guard(() => _remote.deleteWell(id));
}
```

### 5. Dependency injection (`<feature_name>_di.dart`)

```dart
void initWellsFeature() {
  // Data source
  sl.registerLazySingleton(() => WellsRemoteDataSource(client: sl()));

  // Repository
  sl.registerLazySingleton(() => WellsRepository(remote: sl()));

  // ViewModels — Factory, never Singleton
  sl.registerFactory(() => WellsCubit(repository: sl()));
}
```

### 6. Register in `core/di/dependency_injection.dart`

Call `initWellsFeature()` alongside the other feature inits.

### 7. Add the endpoints to `ApiConstants`

Every URL lives in `core/network/api_constants.dart`. Never hardcode one in a data source.

### 8. Add the route

Register the feature's entry screen in `lib/app/routes/`, using a route constant.

## Rules

- Concrete repositories and data sources — no `Foo` / `FooImpl` interface pair
- Data sources & repositories: `registerLazySingleton`. ViewModels: `registerFactory`
- Dependency direction is one-way: `view → view_model → data → model`
- See `.claude/rules/architecture.md` for the full layer boundaries
