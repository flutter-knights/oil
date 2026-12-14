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
- Full-screen flows (new sale, new product, restock, edit product, recount, customer statement, old debt,
  invoice, profits, oil reminders, new reminder, «الموردين», the supplier page) and `/gallery`
  are top-level `GoRoute`s beside the shell, so they render on the root navigator and cover the
  bar. Their `BlocProvider`s live in their page builders.
- The barcode scanner is the one full-screen surface that is not a route. `scanBarcode(context)`
  opens a `Dialog.fullscreen` with `showDialog` on the root navigator and returns the code to the
  field that opened it, from a page (05) or a sheet (03b), as a sheet launcher returns its
  result. The app bar's back, «اكتبه بإيدك» and Android's back close it alone.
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
- Typed arguments travel in `state.extra`: `/invoice` takes the sale id, `/customer-statement` the
  customer id, and `/restock`, `/edit-product` and `/recount` the product id, each an `int`. A route-level `redirect`
  sends a missing or wrongly typed `extra` to the flow's origin tab (`/invoice` → the sales tab,
  `/customer-statement` → the debts tab, `/restock`, `/edit-product` and `/recount` → the products tab), so the page
  builder can cast safely:
  `redirect: (context, state) => state.extra is int ? null : AppRoutes.salesPath`. A `go`
  lands on that tab; a `push` stacks the tab's page over the current branch, so callers always
  pass the `int`.
- `/profits` takes no `extra`; home's profit row pushes it. `/oil-reminders` takes none either: «عرض الكل»
  on home's reminders card and the sales tab's «معادهم للتغيير» row under its day navigator push it, and
  the list reads the app-scoped `RemindersCubit`, so there is nothing to pass. 02's row always shows, with
  its count badge only while something is due: it is the way to the list, where «تذكير جديد» lives, and to
  the «من غير رقم» rows home's card hides. 02's app bar keeps only «مصروف» and «بيع جديد»: a third action
  cut its title at 360 dp.
- `/new-sale` takes an optional `DateTime` in `extra`: the sales tab passes the day it shows when that is
  not today, so the sale is dated that day. `/new-reminder` takes an optional `int` in `extra`, the customer
  to preselect: 07's «ضيف تذكير» passes the customer's id and the list's «تذكير جديد» passes none, so
  its page builder reads `state.extra as int?` and, null being valid, has no `redirect`. `/opening-debt` takes none; 06's
  app-bar button pushes it, and a save replaces it with `/customer-statement`.
- `/suppliers` takes no `extra`; 06's app-bar store button (`AppIcons.store`, «الموردين») pushes it by
  `AppRoutes.suppliersPath`, so debts never imports a supplier view. `/supplier` takes the supplier id, an
  `int`, in `extra`, pushed from a row on `/suppliers`; a route-level `redirect` sends a missing or wrongly
  typed `extra` to the debts tab (`state.extra is int ? null : AppRoutes.debtsPath`).
- Home's quick actions and lists: «بيع جديد» pushes `/new-sale`, «تسجيل دفعة» goes to the debts tab
  (`go('/debts')`), a top-debtor row pushes `/customer-statement` with the customer id, and the
  hero's backup pill goes to the settings tab (`go(AppRoutes.settingsPath)`), where the backup card is.

## Navigation calls

- `context.go` for tab roots, `context.push` for stacked screens, `context.pop(result)` to close.
  Never `Navigator.push(MaterialPageRoute(...))`.
- A flow that ends by opening another screen replaces itself with `context.pushReplacement`, so
  back skips the finished flow: a saved sale replaces 03 with its invoice, and back lands on the
  sales tab.
- Navigation happens in callbacks or `BlocListener.listener`, never in `builder`.
- Tabs switch with `navigationShell.goBranch(i, initialLocation: i == navigationShell.currentIndex)`
  in `MainNavScaffold`; re-tapping a tab pops it to its root. A screen inside a branch has no
  `navigationShell`: it switches tabs with `context.go(<tab>Path)`, as home's «عرض الكل» goes to
  `AppRoutes.productsPath`. The shell shows the branch that owns the path and the bar follows, so
  the call names no branch index.
- Sheets open with `showAppBottomSheet`, which uses the root navigator.
- `/gallery` is registered only under `kDebugMode`.

## Testing a push

After a push, `pump()` once before pumping the transition. `HeroController` keeps the new route
offstage for its first frame, so a single `pump(duration)` leaves it invisible to finders.

Go back with `tester.binding.handlePopRoute()` (Android's back) or a tap on the app bar's back
tooltip («رجوع»), then assert the screen it lands on.
