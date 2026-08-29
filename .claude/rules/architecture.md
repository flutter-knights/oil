---
description: MVVM enforcement — layer boundaries and dependency direction (no domain layer, no use cases)
paths: ["lib/**/*.dart"]
---

# Architecture Rules — MVVM

This project uses **MVVM, not Clean Architecture**. There is no `domain/` layer and there are
no use cases. A ViewModel calls a Repository directly.

```
View  ←→  ViewModel (Cubit)  →  Repository  →  RemoteDataSource  →  ApiClient
```

## Layer boundaries (STRICT)

- **View** (`features/<f>/view/`) — may import its ViewModel and models.
  - ❌ Never imports `data/` — no repository, no data source, no `ApiClient`.
  - ❌ No business logic, no JSON parsing, no HTTP.
  - ✅ Renders state; dispatches intent via `context.read<FooCubit>().doThing()`.
- **ViewModel** (`features/<f>/view_model/`) — may import `data/` and `model/`.
  - ❌ No `package:flutter/material.dart`, no `BuildContext`, no widgets, no `Color`,
    no `Navigator`/`context.go`. A ViewModel that imports a widget is a bug.
  - ✅ `package:flutter_bloc`, models, repositories, `Failure`.
  - Navigation and snackbars are the View's job — the ViewModel emits a state, the View
    reacts to it in a `BlocListener`.
- **Repository** (`features/<f>/data/<f>_repository.dart`) — may import `model/` and its
  data source.
  - ❌ Never imports `view/` or `view_model/`.
  - ✅ Returns `Either<Failure, T>`; every method body is a `guard()` call.
- **RemoteDataSource** (`features/<f>/data/<f>_remote_data_source.dart`) — `ApiClient` +
  models only. Throws on failure; never catches. `guard()` in the repository does the
  catching.

Dependencies point one direction only: `view → view_model → data → model`. Nothing below
ever imports something above it.

## Concrete classes, not interface + Impl

Repositories and data sources are **concrete**. Do not create a
`FooRepository` / `FooRepositoryImpl` pair — the abstraction exists in Clean Architecture so
`domain/` can depend on it, and we have no `domain/`. Mockito mocks concrete classes.

## Dependency injection

- Data sources & repositories: **`registerLazySingleton`**
- Cubits (ViewModels): **`registerFactory`** — a fresh instance per screen
- Register in `features/<f>/<f>_di.dart`, call it from `core/di/dependency_injection.dart`
- A ViewModel receives its repository through its constructor. Never call `sl<T>()` from
  inside a ViewModel or a widget's `build()` — resolve at the `BlocProvider` boundary.

## Naming conventions

| Thing | Convention | Example |
|---|---|---|
| ViewModel | noun + `Cubit` | `WellsCubit`, `WellDetailsCubit` |
| State | ViewModel name + `State` | `WellsState` (sealed base) |
| Repository | `<Feature>Repository` | `WellsRepository` |
| Data source | `<Feature>RemoteDataSource` | `WellsRemoteDataSource` |
| Model | plain noun, no suffix | `Well`, `WellReading` |
| View | noun + `View` | `WellsView`, `WellDetailsView` |

Models carry no `Model` suffix — there is no entity to disambiguate them from.

## API

- ALL endpoints live in `core/network/api_constants.dart` — never hardcode a URL
- ALL repository methods use `guard()` — never write `try`/`catch` by hand in a repository
