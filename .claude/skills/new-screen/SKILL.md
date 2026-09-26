---
name: new-screen
description: Add a new screen to an existing feature, wired to its ViewModel and routed
user-invocable: true
argument-hint: "<screen-name>"
---

# Add New Screen

> **Prerequisite:** assumes `lib/core/` exists (`guard()`, `Failure`, `ApiClient`, `sl`) and
> that `flutter_bloc`, `equatable`, `dartz`, and `get_it` are in `pubspec.yaml`. Neither is
> true yet — see CLAUDE.md "Current state".

## 1. Create the view file

Place it at `lib/features/<feature>/view/<name>_view.dart`. Sub-widgets start as private
classes in that same file — see "5. Where widgets live" for when one earns its own file.

The outer widget resolves the ViewModel from GetIt and provides it; the body consumes it.
Splitting the two means the body can `context.read` the Cubit and stays easy to test.

```dart
class WellsView extends StatelessWidget {
  const WellsView({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => sl<WellsCubit>()..load(),
      child: const _WellsBody(),
    );
  }
}

class _WellsBody extends StatelessWidget {
  const _WellsBody();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Wells')),
      body: BlocBuilder<WellsCubit, WellsState>(
        builder: (context, state) => switch (state) {
          WellsInitial() || WellsLoading() =>
            const Center(child: CircularProgressIndicator()),
          WellsError(:final message) => Center(child: Text(message)),
          WellsLoaded(:final wells) => ListView.builder(
              itemCount: wells.length,
              itemBuilder: (context, i) => WellTile(well: wells[i]),
            ),
        },
      ),
    );
  }
}
```

## 2. Side effects go in a BlocListener

Never call a snackbar, dialog, or navigation from `builder`. Add a sibling `BlocListener`
with a `listenWhen` predicate — see `.claude/rules/state-management-patterns.md`.

## 3. Add the route

Register the screen in the router config under `lib/app/routes/`, using a route constant —
never a hardcoded path string at the call site.

## 4. Reaching the ViewModel

- In callbacks: `context.read<WellsCubit>().delete(id)`
- For a narrow slice of state: `BlocSelector<WellsCubit, WellsState, T>`
- Never `context.watch` inside a callback

## 5. Where widgets live

Do **not** give every small widget its own file. Three tiers, promoted on demand:

| Tier | Where | When |
| --- | --- | --- |
| Private `_Foo` | same file as the screen | a one-off structural split nothing else uses — `_WellsBody`, an app bar, a form section, a header |
| Public `Foo` | `features/<f>/view/widgets/` | used by 2+ places in the feature, **or** it's a list item/tile, **or** it needs its own widget test |
| Public `Foo` | `core/widgets/` | used by 2+ features |

The discriminator is **reuse and testability, not line count**. A private `_Foo` can't be
imported by another file and can't be instantiated from `test/` — that is the real reason to
promote it. The "~30 lines" threshold below is a smell that tells you to *look*, not a rule
that mandates a file.

The example above shows both tiers on purpose: `_WellsBody` is a one-off split and stays
private; `WellTile` is a list item and lives in `view/widgets/`.

Fifteen one-off 12-line files under `widgets/` is the same ceremony CLAUDE.md rejects when it
kills the abstract-interface + `Impl` pairing. See `.claude/rules/design-principles.md` (KISS).

### Keep the promotion path open

Promotion (private → feature `widgets/` → `core/widgets/`) is a file move plus an import
change **as long as the widget stays promotable**. Write every extracted widget so it is:

- **Fed by its constructor** — plain data in, `VoidCallback`/`ValueChanged` out. A widget that
  calls `context.read<WellsCubit>()` internally is welded to one feature and cannot move to
  `core/widgets/` without a rewrite. Keep the `context.read` in the screen and pass the
  callback down.
- **Free of feature imports** — a candidate for `core/` must not import a feature's models or
  state. If it needs `Well`, it belongs in `features/wells/view/widgets/`, not `core/`.

Never place a widget in `core/widgets/` speculatively on the theory that another feature might
want it. Promote on the *second* real caller, not the first guess.

## Rules

- The View imports its ViewModel and models only — **never** a repository, data source, or
  `ApiClient`
- No business logic and no JSON parsing in a widget
- Extract any reactive subtree over ~30 lines into a **named widget** so siblings stay
  `const` — extraction is what buys the `const`, not the file it lands in. `const _Foo()`
  works fine in the same file
- `sl<T>()` is called at the `BlocProvider` boundary only, never inside `build()` of a leaf
