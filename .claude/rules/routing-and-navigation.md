---
description: go_router shell, branches, root-navigator flows, route constants and MaterialPage page builders
paths: ["lib/app/routes/**/*.dart", "lib/app/widgets/**/*.dart", "lib/features/**/view/**/*.dart"]
---

# Routing and navigation

Re-ported from wakil's `routing-and-navigation.md` now that oil has a shell.

## Structure

- `AppRouter.router` is a `static final` built by `AppRouter.create()`. Tests call `create()`
  for a fresh router with fresh navigator keys.
- `StatefulShellRoute.indexedStack` holds five branches in logical order: home, sales,
  products, debts, settings. `MainNavScaffold` renders it.
- Full-screen flows (new sale, new product, customer statement, invoice) and `/gallery` are
  top-level `GoRoute`s beside the shell, so they render on the root navigator and cover the
  bar. Their `BlocProvider`s live in their page builders.
- An unknown location renders `RouteErrorView` through `errorPageBuilder`.

## Every route uses a `MaterialPage`

go_router 18 builds `builder:` routes as zero-duration `NoTransitionPage`s under the SDK
`MaterialApp`. Always use a page builder — inside `app_router.dart` through the `_page` helper:

```dart
GoRoute(
  path: AppRoutes.newSalePath,
  pageBuilder: (context, state) => _page(state, const NewSaleView()),
)
```

The `StatefulShellRoute` uses `pageBuilder` too; with `builder:` the shell never animates out
when a root flow is pushed over it. `test/app/routes/app_router_test.dart` pins both.

## Paths

- Every path is an `AppRoutes` constant named `<name>Path`, kebab-case: `/sales`,
  `/new-product`, `/new-sale`. A root flow is a flat top-level path, not nested under its tab.
- Never a string literal at a `GoRoute` or a `go`/`push` call.
- Typed arguments travel in `state.extra` (an `int` id); a route redirects home when `extra`
  has the wrong type.

## Navigation calls

- `context.go` for tab roots, `context.push` for stacked screens, `context.pop(result)` to close.
  Never `Navigator.push(MaterialPageRoute(...))`.
- Navigation happens in callbacks or `BlocListener.listener`, never in `builder`.
- Tabs switch with `navigationShell.goBranch(i, initialLocation: i == navigationShell.currentIndex)`;
  re-tapping a tab pops it to its root.
- Sheets open with `showAppBottomSheet`, which uses the root navigator.
- `/gallery` is registered only under `kDebugMode`.

## Testing a push

After a push, `pump()` once before pumping the transition. `HeroController` keeps the new route
offstage for its first frame, so a single `pump(duration)` leaves it invisible to finders.
