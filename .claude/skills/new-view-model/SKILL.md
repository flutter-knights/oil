---
name: new-view-model
description: Create a new ViewModel (Cubit) + State for an existing feature
user-invocable: true
argument-hint: "<view-model-name>"
---

# Add ViewModel

In this project the **Cubit is the ViewModel**. It holds screen state, exposes one method
per user intent, and calls a repository directly — there are no use cases.

Place the files at `lib/features/<feature>/view_model/<name>_cubit.dart` and
`<name>_state.dart`.

> **Prerequisite:** `lib/core/` exists (`guard()`, `Failure`, `sl`). Add `equatable` with
> `flutter pub add equatable` before the first sealed state.

## State file

`wells_state.dart`:

```dart
sealed class WellsState extends Equatable {
  const WellsState();

  @override
  List<Object?> get props => const [];
}

final class WellsInitial extends WellsState {
  const WellsInitial();
}

final class WellsLoading extends WellsState {
  const WellsLoading();
}

final class WellsLoaded extends WellsState {
  final List<Well> wells;
  const WellsLoaded({required this.wells});

  @override
  List<Object?> get props => [wells];
}

final class WellsError extends WellsState {
  final Failure failure;
  const WellsError({required this.failure});

  @override
  List<Object?> get props => [failure];
}
```

## ViewModel file

`wells_cubit.dart`:

```dart
class WellsCubit extends Cubit<WellsState> {
  final WellsRepository _repository;

  WellsCubit({required WellsRepository repository})
      : _repository = repository,
        super(const WellsInitial());

  Future<void> load() async {
    if (isClosed) return;
    emit(const WellsLoading());

    final result = await _repository.getWells();

    if (isClosed) return;
    result.fold(
      (failure) => emit(WellsError(failure: failure)),
      (wells) => emit(WellsLoaded(wells: wells)),
    );
  }

  Future<void> delete(int id) async {
    if (isClosed) return;
    final current = state;

    final result = await _repository.deleteWell(id);

    if (isClosed) return;
    result.fold(
      (failure) => emit(WellsError(failure: failure)),
      (_) {
        if (current is WellsLoaded) {
          emit(WellsLoaded(
            wells: current.wells.where((w) => w.id != id).toList(),
          ));
        }
      },
    );
  }
}
```

## DI registration

ViewModels are always **Factory** (a fresh instance per screen), never Singleton. The exception
is an app-scoped Cubit shared above the router (`LocaleCubit`, later `BackupCubit`):
`registerLazySingleton`, provided once in `OilApp` with `BlocProvider.value`. Add to the
feature's `<feature>_di.dart`:

```dart
sl.registerFactory(() => WellsCubit(repository: sl()));
```

## Rules

- `if (isClosed) return;` before EVERY `emit()` — both before the loading emit and inside
  `result.fold(...)`
- `sealed class` base, `final class` variants, all extending `Equatable` with complete `props`
- The repository comes in through the constructor — never call `sl<T>()` inside a Cubit
- **No `material.dart`, no `BuildContext`, no navigation, no snackbars.** The Cubit emits a
  state; the View reacts to it in a `BlocListener`. A Cubit that imports a widget is a bug.
- One public method per user intent, named for the intent (`load`, `refresh`, `submit`,
  `delete`) — not for the HTTP verb
- Raw form text, controllers and focus stay in the widget; the validated draft and its
  `FieldError`s live in the Cubit (see `state-management-patterns.md`)

See `.claude/rules/state-management-patterns.md` for how the View consumes this.
