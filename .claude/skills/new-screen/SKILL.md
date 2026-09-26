---
name: new-screen
description: Add a new screen to an existing feature, wired to its ViewModel and routed
user-invocable: true
argument-hint: "<screen-name>"
---

# Add New Screen

> **Prerequisite:** the widget kit (`.claude/rules/widgets.md`) and the shell
> (`.claude/rules/routing-and-navigation.md`) exist. Add `equatable` to `pubspec.yaml` before
> the first sealed state.

## 0. Compose from the kit

Read `.claude/rules/widgets.md` first. A screen is a `DetailsScreenScaffold`; rows are
`AppListTile`s in a `DividedList`; states use `CustomErrorView` and `CustomEmptyView` inside
`ScrollableCenter`.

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
    return DetailsScreenScaffold(
      title: context.l10n.wellsTitle,
      body: BlocBuilder<WellsCubit, WellsState>(
        builder: (context, state) => switch (state) {
          WellsInitial() || WellsLoading() =>
            const Center(child: CircularProgressIndicator()),
          WellsError(:final failure) => ScrollableCenter(
            child: CustomErrorView(
              message: failure.localized(context.l10n),
              onRetry: () => context.read<WellsCubit>().load(),
            ),
          ),
          WellsLoaded(:final wells) when wells.isEmpty => ScrollableCenter(
            child: CustomEmptyView(title: context.l10n.emptyTitle),
          ),
          WellsLoaded(:final wells) => ListView(
            padding: const EdgeInsetsDirectional.all(AppSpacing.s16),
            children: [
              DividedList(
                children: [for (final well in wells) WellTile(well: well)],
              ),
            ],
          ),
        },
      ),
    );
  }
}
```

`failure.localized(context.l10n)` lands with the data layer — see
`.claude/rules/state-management-patterns.md`.

## 2. Side effects go in a BlocListener

Never call a snackbar, dialog, or navigation from `builder`. Add a sibling `BlocListener`
with a `listenWhen` predicate — see `.claude/rules/state-management-patterns.md`.
Use `CustomSnackBar.showSuccess`/`showError`, and `showAppBottomSheet` for confirm-then-continue
(see `state-management-patterns.md`).

## 3. Add the route

A tab root registers inside its `StatefulShellBranch` in `lib/app/routes/app_router.dart`; a
full-screen flow registers as a top-level `GoRoute` beside the shell so it covers the bar.
Always add an `AppRoutes` `…Path` constant, always use
`pageBuilder: (context, state) => _page(state, const XView())`, and pass typed arguments
through `state.extra`. See `.claude/rules/routing-and-navigation.md`.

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
| Public `Foo` | `core/widgets/` | used by 2+ features — check `widgets.md` first; the kit may already have it |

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
want it. Promote on the *second* real caller, not the first guess. A new kit widget also needs
a gallery section and a test in `test/core/widgets/` (see `widgets.md`).

## Rules

- The View imports its ViewModel and models only — **never** a repository, data source, or
  `ApiClient`
- No business logic and no JSON parsing in a widget
- Extract any reactive subtree over ~30 lines into a **named widget** so siblings stay
  `const` — extraction is what buys the `const`, not the file it lands in. `const _Foo()`
  works fine in the same file
- `sl<T>()` is called at the `BlocProvider` boundary only, never inside `build()` of a leaf
