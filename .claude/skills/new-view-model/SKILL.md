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

> **Prerequisite:** the feature's repository exists, with a `watch…` stream for its list
> (`guardStream()`) and `guard()` writes.

A list screen subscribes to the repository's stream, so a write anywhere refreshes it. A write's
outcome is a write-status field on the loaded state (`write`), never a separate state. The full reference is
`lib/features/products/view_model/products_cubit.dart`; a form Cubit is
`new_product_cubit.dart`.

## State file

`wells_state.dart`:

```dart
enum WellWrite { idle, inProgress, deleted, failed }

sealed class WellsState extends Equatable {
  const WellsState();

  @override
  List<Object?> get props => const [];
}

final class WellsLoading extends WellsState {
  const WellsLoading();
}

final class WellsLoaded extends WellsState {
  final List<Well> wells;
  final WellWrite write;
  final Failure? writeFailure;

  const WellsLoaded({
    required this.wells,
    this.write = WellWrite.idle,
    this.writeFailure,
  });

  @override
  List<Object?> get props => [wells, write, writeFailure];
}

final class WellsError extends WellsState {
  final Failure failure;

  const WellsError({required this.failure});

  @override
  List<Object?> get props => [failure];
}
```

An empty list is `WellsLoaded`, not a separate variant.

## ViewModel file

`wells_cubit.dart`:

```dart
class WellsCubit extends Cubit<WellsState> {
  final WellsRepository repository;
  StreamSubscription<Either<Failure, List<Well>>>? _subscription;
  List<Well> _wells = const [];
  WellWrite _write = WellWrite.idle;
  Failure? _writeFailure;

  WellsCubit({required this.repository}) : super(const WellsLoading());

  void watch() {
    final previous = _subscription;
    _subscription = repository.watchAll().listen((result) {
      if (isClosed) return;
      result.fold((failure) => emit(WellsError(failure: failure)), (wells) {
        _wells = wells;
        _emitLoaded();
      });
    });
    previous?.cancel();
  }

  Future<void> delete(int id) async {
    _setWrite(WellWrite.inProgress);
    final result = await repository.delete(id);
    if (isClosed) return;
    result.fold(
      (failure) => _setWrite(WellWrite.failed, failure),
      (_) => _setWrite(WellWrite.deleted),
    );
  }

  void _setWrite(WellWrite write, [Failure? failure]) {
    _write = write;
    _writeFailure = failure;
    _emitLoaded();
  }

  void _emitLoaded() {
    emit(WellsLoaded(wells: _wells, write: _write, writeFailure: _writeFailure));
  }

  @override
  Future<void> close() async {
    await _subscription?.cancel();
    return super.close();
  }
}
```

The route creates it with a cascade: `BlocProvider(create: (_) => sl<WellsCubit>()..watch())`.
The stream refreshes the list after `delete`; the Cubit never patches `_wells` by hand.

## DI registration

ViewModels are always **Factory** (a fresh instance per screen), never Singleton. Add to the
feature's `<feature>_di.dart`:

```dart
sl.registerFactory(() => WellsCubit(repository: sl()));
```

The exception is an app-scoped Cubit shared above the router (`LocaleCubit`, `SettingsCubit`,
`BackupCubit`): `registerLazySingleton`, provided once in `OilApp` with `BlocProvider.value`. A
stream-watching one is started by its registration (`..watch()`, `..start()`) with a `dispose:`
that closes it. get_it disposes the last registered first, so `sl.reset()` closes it before the
database; `initBackup()` runs last, so `sl.reset()` closes `BackupCubit` first:

```dart
sl.registerLazySingleton(
  () => SettingsCubit(repository: sl())..watch(),
  dispose: (cubit) => cubit.close(),
);
```

## Rules

- `if (isClosed) return;` before EVERY `emit()` after an `await` and inside a stream's
  `listen` callback
- Every write emits `inProgress` first, so a repeated failure is still a change and reaches the
  View's `BlocListener`, whose `listenWhen` compares the write status
- A list state is a `sealed class` base with `final class` variants; a form state is one
  `final class` with `copyWith` and a status. Both extend `Equatable` with complete `props`
- The repository comes in through the constructor — never call `sl<T>()` inside a Cubit
- **No `material.dart`, no `BuildContext`, no navigation, no snackbars.** The Cubit emits a
  state; the View reacts to it in a `BlocListener`. A Cubit that imports a widget is a bug.
- One public method per user intent, named for the intent (`load`, `refresh`, `submit`,
  `delete`) — not for the HTTP verb
- Raw form text, controllers and focus stay in the widget; the validated draft and its
  `FieldError`s live in the Cubit (see `state-management-patterns.md`)

See `.claude/rules/state-management-patterns.md` for how the View consumes this.
