---
description: Cubit-as-ViewModel usage patterns — BlocBuilder vs BlocSelector vs BlocListener, state design, side effects, cubit communication
paths: ["lib/features/**/view/**/*.dart", "lib/features/**/view_model/**/*.dart", "lib/core/widgets/**/*.dart"]
---

# State Management Patterns

The Cubit **is** the ViewModel. This rule complements `architecture.md` (layer boundaries and
DI registration); here we cover **how to USE** ViewModels and states in widgets.

## State class shape

- Use `sealed class` for the base state, `final class` for each variant. Do not use
  `abstract class` for new states.
- Every state class must extend `Equatable` (or override `==`/`hashCode`) and list all
  fields in `props`. Without this, `buildWhen` / `BlocSelector` / `listenWhen` cannot detect
  "no change" and the UI rebuilds on every `emit()`.
- Use `const` constructors for every variant.

```dart
sealed class FooState extends Equatable {
  const FooState();
  @override
  List<Object?> get props => const [];
}

final class FooLoading extends FooState { const FooLoading(); }

final class FooLoaded extends FooState {
  final Foo item;
  const FooLoaded({required this.item});
  @override
  List<Object?> get props => [item];
}
```

## ViewModel (Cubit) body rules

- **`if (isClosed) return;` before EVERY `emit()`** — required because async work outlives
  the screen. Apply both before the leading "loading" emit and inside `result.fold(...)`.
- One public method per user intent (`load()`, `refresh()`, `submit()`, `delete(id)`). The
  method calls the repository and maps `Either<Failure, T>` to states.
- No `BuildContext`, no widgets, no navigation, no snackbars inside a Cubit — see
  `architecture.md`. The Cubit emits a state; the View reacts.
- Don't put ephemeral UI state (focus, expand/collapse, transient form input, hover) in a
  Cubit. Use a local `StatefulWidget` or `ValueNotifier` instead.
- Don't `setState` for data that already lives in a Cubit reachable from the same scope.

## Choosing between BlocBuilder, BlocSelector, BlocListener, BlocConsumer

Decision rules (in order):

1. **Side effect only** (snackbar, navigation, dialog, focus) → `BlocListener` with a
   `listenWhen` predicate. NEVER call side effects from `builder`.
2. **Reactive UI tied to ONE narrow slice** of state → `BlocSelector<C, S, T>`. Required
   when the state has 3+ fields or multiple sealed variants and the widget only cares about
   one of them.
3. **Reactive UI tied to the whole state** (or 2+ slices that always change together) →
   `BlocBuilder` with `buildWhen` to filter unrelated emits.
4. **Both reactive UI AND side effects** → split into a sibling `BlocBuilder` +
   `BlocListener`, NOT a `BlocConsumer` — they're easier to scope and easier to read. Only
   use `BlocConsumer` when the listener and builder share a non-trivial closure.
5. **`BlocConsumer` whose builder is `const` / ignores state** → replace with plain
   `BlocListener`.

## Rebuild scoping

- A wide `BlocBuilder` (>30 lines or wrapping >5 direct children) is a code smell. Extract
  the reactive leaf into a **named widget** so siblings can stay `const`. Extraction is what
  buys the `const` — the file it lands in is a separate decision:
  - **private `_Foo` in the same file** — the default, for a one-off leaf nothing else uses
  - **`features/<f>/view/widgets/`** — used by 2+ places in the feature, or it's a list
    item/tile, or it needs its own widget test
  - **`core/widgets/`** — used by 2+ features

  Reuse and testability decide the file, not line count. Keep an extracted widget promotable:
  data in via the constructor, events out via callbacks — a widget that calls
  `context.read<C>()` internally is welded to one feature and can't move to `core/widgets/`.
  Don't pre-place widgets in `core/widgets/` speculatively; promote on the second real caller.
  See `.claude/skills/new-screen/SKILL.md` §5.
- Mark every leaf widget inside a reactive subtree `const` whenever its arguments are
  compile-time constants — otherwise it rebuilds on every emit for no reason.
- Wrap list items inside scrollables in `RepaintBoundary` when they contain images, shadows,
  gradients, or animations.

## `context.read` vs `context.watch` vs `BlocSelector`

- **`context.read<C>()`** inside callbacks (`onPressed`, `onChanged`, `onTap`). NEVER
  `watch` in a callback — the closure captures stale state.
- **`context.watch<C>()`** for reading state in `build()` only when you need the entire
  state object. Prefer `BlocSelector` when you only need one slice.
- **`BlocSelector`** for a slice that changes independently of the rest of the state.

## Side effects in builders — forbidden

These ALL belong in `BlocListener`, never inside `builder`:

- Showing a `SnackBar`
- `Navigator.*`, `context.go`, `context.push`, `context.pop`
- `showDialog`, `showModalBottomSheet`
- `FocusScope.of(context).requestFocus(...)`
- Any method that mutates another Cubit (`context.read<X>().doThing()`)

The standard pattern after a successful action (save, publish, delete):

```dart
BlocListener<FooCubit, FooState>(
  listenWhen: (prev, next) => next is FooSaved || next is FooSaveError,
  listener: (context, state) {
    switch (state) {
      case FooSaved():
        ScaffoldMessenger.of(context)
            .showSnackBar(const SnackBar(content: Text('Saved')));
        context.pop();
      case FooSaveError(:final message):
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(message)));
      default:
        break;
    }
  },
  child: ...,
)
```

## ViewModel-to-ViewModel communication after writes

After a create / update / delete, the list ViewModel driving the previous screen must
resync. Two acceptable patterns:

1. **Listener-driven** (preferred when both Cubits live in the same `MultiBlocProvider`): in
   the screen that owns the action, place a `BlocListener` for the action Cubit's success
   state and call the list Cubit's method:
   ```dart
   BlocListener<WellEditCubit, WellEditState>(
     listenWhen: (_, n) => n is WellSaved,
     listener: (context, _) => context.read<WellsCubit>().load(),
     child: ...,
   )
   ```
2. **Pop-with-result** (when the Cubits live in different scopes): the action screen calls
   `context.pop(result)`; the previous screen handles the returned value and updates its own
   Cubit.

Never call `setState` on the previous screen to refresh — let the Cubit own list state.

## What `flutter analyze` won't catch

Check these by hand in review:

- Missing `if (isClosed) return;`
- `BlocBuilder` without `buildWhen` on a 3+ field state
- Side effects inside `builder`
- State class missing `Equatable` / incomplete `props`
- `BlocConsumer` with a trivial builder
- `setState` duplicating a Cubit's data
- A Cubit importing `material.dart` or touching `BuildContext`
