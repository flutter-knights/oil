---
name: new-screen
description: Add a new screen to an existing feature, wired to its ViewModel and routed
user-invocable: true
argument-hint: "<screen-name>"
---

# Add New Screen

> **Prerequisite:** the widget kit (`.claude/rules/widgets.md`) and the shell
> (`.claude/rules/routing-and-navigation.md`) exist, and so does the screen's ViewModel
> (`/new-view-model`).

## 0. Compose from the kit

Read `.claude/rules/widgets.md` first. A screen is a `AppScaffold`; rows are
`AppListTile`s in a `DividedList`; states use `CustomErrorView` and `CustomEmptyView` inside
`ScrollableCenter`.

## 1. Create the view file

Place it at `lib/features/<feature>/view/<name>_view.dart`. Sub-widgets start as private
classes in that same file — see "5. Where widgets live" for when one earns its own file.

The route creates the ViewModel (step 3) and the view consumes it, so a test can pump the view
with a fake Cubit.

```dart
class WellsView extends StatelessWidget {
  const WellsView({super.key});

  @override
  Widget build(BuildContext context) {
    return AppScaffold(
      title: context.l10n.wellsTitle,
      body: BlocBuilder<WellsCubit, WellsState>(
        buildWhen: (previous, current) =>
            previous is! WellsLoaded ||
            current is! WellsLoaded ||
            previous.wells != current.wells,
        builder: (context, state) => switch (state) {
          WellsLoading() => const Center(child: CircularProgressIndicator()),
          WellsError(:final failure) => ScrollableCenter(
            child: CustomErrorView(
              message: failure.localized(context.l10n),
              onRetry: () => context.read<WellsCubit>().watch(),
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

`failure.localized(context.l10n)` is in `core/presentation/utils/enum_localization.dart`.
`lib/features/products/view/products_view.dart` is the full reference.

## 2. Side effects go in a BlocListener

Never call a snackbar, dialog, or navigation from `builder`. Add a sibling `BlocListener`
with a `listenWhen` predicate — see `.claude/rules/state-management-patterns.md`.
Use `CustomSnackBar.showSuccess`/`showError`, and `showAppBottomSheet` for confirm-then-continue
(see `state-management-patterns.md`).

## 3. Add the route

A tab root registers inside its `StatefulShellBranch` in `lib/app/routes/app_router.dart`; a
full-screen flow registers as a top-level `GoRoute` beside the shell so it covers the bar. The
route is the `BlocProvider` boundary. A root flow uses
`pageBuilder: (context, state) => _page(state, BlocProvider(create: (_) => sl<WellsCubit>()..watch(), child: const WellsView()))`;
a tab root passes that same `BlocProvider` as the `view` of `_branch(name, path, view)`. Always
add an `AppRoutes` `…Path` constant and pass typed arguments through `state.extra`. See
`.claude/rules/routing-and-navigation.md`.

## 4. Reaching the ViewModel

- In callbacks: `context.read<WellsCubit>().delete(id)`
- For a narrow slice of state: `BlocSelector<WellsCubit, WellsState, T>`
- Never `context.watch` inside a callback

## 5. Where widgets live

Do **not** give every small widget its own file. Three tiers, promoted on demand:

| Tier | Where | When |
| --- | --- | --- |
| Private `_Foo` | same file as the screen | a one-off structural split nothing else uses — an app bar, a form section, a header |
| Public `Foo` | `features/<f>/view/widgets/` | used by 2+ places in the feature, **or** it's a list item/tile, **or** it needs its own widget test |
| Public `Foo` | `core/widgets/` | used by 2+ features — check `widgets.md` first; the kit may already have it |

The discriminator is **reuse and testability, not line count**. A private `_Foo` can't be
imported by another file and can't be instantiated from `test/` — that is the real reason to
promote it. The "~30 lines" threshold below is a smell that tells you to *look*, not a rule
that mandates a file.

`WellTile` in the example is a list item, so it lives in `view/widgets/`; a one-off section of
the screen stays a private class in the view's file.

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

- The View imports its ViewModel and models only — **never** a repository or data source
- No business logic and no JSON parsing in a widget
- Extract any reactive subtree over ~30 lines into a **named widget** so siblings stay
  `const` — extraction is what buys the `const`, not the file it lands in. `const _Foo()`
  works fine in the same file
- `sl<T>()` is called at the `BlocProvider` boundary only, never inside `build()` of a leaf
