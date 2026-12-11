---
description: Cubit-as-ViewModel usage patterns — BlocBuilder vs BlocSelector vs BlocListener, state design, side effects, cubit communication
paths: ["lib/features/**/view/**/*.dart", "lib/features/**/view_model/**/*.dart", "lib/core/widgets/**/*.dart", "lib/app/widgets/**/*.dart", "lib/core/presentation/**/*.dart"]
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
- `LocaleCubit`'s `Locale` state is the one exemption: `Locale` already has value equality.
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

- **`if (isClosed) return;` before every `emit()` that follows an `await`, and first thing
  inside a stream's `listen` callback** — async work outlives the screen. A synchronous emit
  inside an intent method needs no check.
- One public method per user intent (`load()`, `refresh()`, `submit()`, `delete(id)`). The
  method calls the repository and maps `Either<Failure, T>` to states.
- No `BuildContext`, no widgets, no navigation, no snackbars inside a Cubit — see
  `architecture.md`. The Cubit emits a state; the View reacts.
- Form drafts: the validated values a submit needs live in the Cubit, changed through intent
  methods (`quantityChanged(int)`). `TextEditingController`s, focus and raw keystrokes stay in
  the View. Validation yields a `FieldError` per field; the View shows
  `error.localized(context.l10n)` through `CustomTextInput.errorText`. Other ephemeral UI state
  (expand/collapse, hover) stays in a `StatefulWidget` or `ValueNotifier`.
- A form Cubit that fills a field after `start()` reads it (`NewProductCubit` seeds «حد النقص»
  from the default threshold) seeds it only while the user has not touched it: `input` has no
  key for that field. The View built its controllers before the read landed, so a
  `BlocListener` on that field writes the seeded text into the controller, as 03's `_syncPhone`
  and 05's `_syncMinSealed` do.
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
  The core kit (`widgets.md`) was admitted from a Figma audit with two or more features per
  widget; anything else is promoted on its second real caller.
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

- Showing a `CustomSnackBar`
- `Navigator.*`, `context.go`, `context.push`, `context.pop`
- `showDialog`, `showAppBottomSheet` (never raw `showModalBottomSheet`)
- `FocusScope.of(context).requestFocus(...)`
- Any method that mutates another Cubit (`context.read<X>().doThing()`)

The standard pattern after a write (save, stop, reactivate). A state a write can change carries a
`status` (`idle`/`editing`, `inProgress`, the outcomes, `failed`) and the `Failure`. Every write
emits `inProgress` first, so a repeated failure is still a change and reaches the listener:

```dart
BlocListener<NewProductCubit, NewProductState>(
  listenWhen: (previous, current) => previous.status != current.status,
  listener: (context, state) {
    switch (state.status) {
      case NewProductStatus.saved:
        CustomSnackBar.showSuccess(context, message: context.l10n.productSaved);
        context.pop();
      case NewProductStatus.failed:
        CustomSnackBar.showError(
          context,
          message: state.failure?.localized(context.l10n) ?? context.l10n.genericError,
        );
      default:
        break;
    }
  },
  child: ...,
)
```

A form state is one `final class` with `copyWith` and a status; a list state is sealed, and its
`Loaded` variant carries the write status (`ProductsLoaded.write`). This replaces wakil's signal
states (`FooSaved`, then a restore), which need every builder to exclude them.

A result that ends in a View side effect which itself takes time (a share) keeps the Cubit busy
until the View says it is done. `ExportCubit.export` emits `inProgress`, then `ready` with the
loaded data or `failed`; `isBusy` is `inProgress` or `ready`, so a second `export` returns at once
and the card's five buttons stay disabled. The card's `BlocListener` builds the file from
`ready`'s data, shares it, and then calls `done()`, which returns to `idle` whether the share
returned or threw. A double tap shares once. `StatementCubit.send(full:)` has the same shape for
07's WhatsApp PDF: `StatementLoaded.send` (`inProgress`/`ready`/`failed`), `isSending` true for
`inProgress` and `ready`, the view's `BlocListener` builds and sends the PDF on `ready` then calls
`done()`, and a statement emission mid-send keeps the held `send`, `full` and `invoices` fields.

`Failure.localized(AppLocalizations)` lives in `core/presentation/utils/enum_localization.dart`.

**The one exception to "a failure lives in state"** is `RemindersCubit`'s writes. It is app-scoped, and
home's `RemindersCard` and `RemindersView` (pushed over the shell, which stays mounted) use it at the same
time, so a write failure kept in state would be shown on both screens. Its write intents (`markSent`,
`unmarkSent`, `remove`, `restore`) return `Future<Failure?>` instead: null on success, the `Failure`
otherwise, and the widget that called the intent shows it (`reminder_actions.dart`). Do not copy the shape
for a Cubit one screen owns. The sheet that edits a reminder (`ReminderCubit`) is such a Cubit and uses the
status form: `editing`, `inProgress`, `saved` and `failed`, where `isBusy` holds for `saved` too, so the
sheet stays shut while it pops.

## ViewModel-to-ViewModel communication after writes

Local-first list Cubits subscribe to a repository `Stream`, so a write anywhere refreshes them
with no listener and no pop result. The two patterns below are for data that is not a stream.

After a create / update / delete, the list ViewModel driving the previous screen must
resync. Two acceptable patterns:

1. **Listener-driven** (preferred when both Cubits live in the same `MultiBlocProvider`): in
   the screen that owns the action, place a `BlocListener` for the action Cubit's success
   status and call the list Cubit's method:
   ```dart
   BlocListener<WellEditCubit, WellEditState>(
     listenWhen: (previous, current) =>
         previous.status != current.status && current.status == WellEditStatus.saved,
     listener: (context, _) => context.read<WellsCubit>().load(),
     child: ...,
   )
   ```
2. **Pop-with-result** (when the Cubits live in different scopes): the action screen calls
   `context.pop(result)`; the previous screen handles the returned value and updates its own
   Cubit.

Never call `setState` on the previous screen to refresh — let the Cubit own list state.

## Stream-subscribing Cubits

```dart
class ProductsCubit extends Cubit<ProductsState> {
  final ProductsRepository repository;
  StreamSubscription<Either<Failure, List<Product>>>? _subscription;
  List<Product> _all = const [];

  ProductsCubit({required this.repository}) : super(const ProductsLoading());

  void watch() {
    final previous = _subscription;
    _subscription = repository.watchAll().listen((result) {
      if (isClosed) return;
      result.fold((failure) => emit(ProductsError(failure: failure)), (
        products,
      ) {
        _all = products;
        _emitLoaded();
      });
    });
    previous?.cancel();
  }

  @override
  Future<void> close() async {
    await _subscription?.cancel();
    return super.close();
  }
}
```

The whole Cubit — `_emitLoaded()`, search and the write status — is
`lib/features/products/view_model/products_cubit.dart`. `watch()` swaps the subscription synchronously and cancels the old one afterwards. Awaiting the
cancel first leaves a gap in which `close()` or a second `watch()` strands a live subscription
that nothing ever cancels.

`SalesCubit` watches two streams, the day's sales and its expenses, the same way. A day change
swaps both subscriptions and emits `SalesLoading` for the new day. `SalesLoaded` waits until both
streams have delivered for that day, and `close()` cancels both.

`ProfitsCubit` watches a period's sales and expenses the same way, over
`[start, period.shift(start, 1))`. A kind switch (`select`) lands on the current period of the new
kind, and `previous` and `next` swap both subscriptions. `next` reads the injected clock, as
`SalesCubit.nextDay` does, so it never steps past the current period, even after midnight with a
stale `today`.

`HomeCubit` waits for seven streams, the products, the debtors, this month's customers, today's
sales and expenses, and a two-month sales and expenses pair (`watchPeriodSales`/`watchPeriodExpenses`
over `[lastStart, nextStart)`, partitioned in Dart at the stored month start `_thisStart`, never
`state.today`), as `SalesCubit` waits for two. A failure on any of them shows `HomeError`, and
retry's `watch()` subscribes all seven again. Its `refreshDay()`, called on resume, re-emits the
state with the new `today`, carrying every derived field (the top debtors by the same instance, the
day split and the two month nets) so no block blanks across midnight. On a new month it swaps the
customers stream and the two month streams in the same `newMonth` branch, subscribing to the new
month first and cancelling the old ones afterwards and clearing the two month lists, and `HomeLoaded`
keeps the last figures until they deliver, so a resume never flashes a spinner. On a new day it swaps
the two day streams the same way and clears their held lists, so no `HomeLoaded` folds one day's sales
with another day's expenses. The re-emitted state keeps the last profit until both deliver. In
`HomeError` it moves `today` and subscribes to nothing; retry subscribes all seven for the new day.
`_emitLoaded` returns while the held day is not `today`, so the old day's streams never load home
under the new date.

`SettingsCubit` watches the one settings row the same way, and is app-scoped: its registration
starts it, so 09, home's hero, the invoice, the WhatsApp captions on 07 and 08 and the statement
PDF's header share one stream. `SettingsLoaded` carries a write
status for the threshold stepper, as `ProductsLoaded` does: a step emits `inProgress`, then
`idle` or `failed` with the failure, and a stream emission keeps the held status. The stream
redraws the stepper's value; nothing is optimistic.

`RemindersCubit` is app-scoped too, a plain Cubit over `SalesRepository.watchReminders()`: its registration
starts it (`..watch()`), and `OilApp`'s lifecycle listener calls `refreshDay()` on resume beside backup's
`appResumed()`. `RemindersState` holds the stream's list (`all`, null until it delivers), `today` from an
injected clock, the stream's `failure` (read failures only, retried with `watch()`) and `sending`, the sale
ids whose WhatsApp is opening (`beginSend` returns false for one already in it). What is due, what can be
sent and what has no phone are getters over those fields, so `refreshDay()` moves `today` and nothing else
and a stream emission keeps `sending`. Its writes are the exception above.

`BackupCubit` is app-scoped too, and a `HydratedCubit`: `lastBackupAt`, `linked`, `pending` and
`health` survive a restart (a state stored before `health` reads `ok`). Its registration calls `start()`, which subscribes to the database's changes;
each marks `pending`, and a change count read before an upload lets success clear `pending` only
if no write landed meanwhile. `watchChanges()` starts listening only once the database is open, so
a fresh database's first open, whose `onCreate` seeds the settings row, is not a change and a new
install's first restore warns of nothing unsaved. A tap ends in an outcome status the card's
listener turns into a snackbar (`backedUp`, `restored`, `failed`). On a linked install each change
also restarts a `debounce` timer (`BackupCubit.quiet`, 30 seconds); when it fires the Cubit backs up,
or waits another `debounce` while busy, so a change made mid-upload is copied once the upload ends.
`close()` cancels the timer. While the app is away (`appPaused()` until `appResumed()`), an upload
that succeeds with a change saved during it still pending starts the next at once instead, while
Android still keeps the process alive for it; a failure never does, or a lasting failure would retry
back to back. `isDue` is linked, pending and not busy: the moment an automatic run could start. An
automatic run (`autoBackingUp`, from `start()`, `appPaused()`, `appResumed()`, that timer, the
follow-up while away or a return online) ends `idle` and leaves its
result only in `health`, which the card's status line and home's pill draw; a backup or a restore
that succeeds sets it back to `ok`. `linked` gates both the first-backup
question and automatic runs, and no failure clears it. A network or timeout failure subscribes to
`watchOnline()` once per offline episode: the subscription is held until a backup succeeds or the
Cubit closes, never made again by a failed retry, and each `true` retries. `close()` cancels both
subscriptions.

## Confirm-then-continue

`submit({bool confirmed = false})` emits a `NeedsConfirmation` variant that carries the draft. A
`BlocListener` opens `showAppBottomSheet<bool>`; `true` calls `submit(confirmed: true)`; anything
else calls `cancelConfirmation()`, which re-emits the editing state — without it an equal
`NeedsConfirmation` is dropped by `emit`'s equality check and the sheet never reopens.
`buildWhen` keeps the form rendered under the sheet.

A form Cubit, whose state is one class, makes the confirmation a status that carries the pending
value instead of a variant. `NewSaleCubit.addLine` and `updateLine` check `shortageFor`; a shortage
emits `status: NewSaleStatus.confirmShortage` with `pending`, plus `pendingIndex` for an edited
line. The listener opens 03c with `showStockShortageSheet`; `true` calls `confirmShortage()`, which
applies the pending line and returns to `editing`. For anything else, the View keeps its own copy of
`pending` and `pendingIndex` and calls `cancelShortage()`, which clears both and returns to `editing`,
so an equal confirmation fires again. The View then reopens 03b with the pending line. `buildWhen` keeps the form under the
sheet here too.

`BackupCubit`'s restore chain is a status carrying the copies: `found` (the account already has
copies; the first-backup question) and `choosing` (the copies sheet, then the destructive
confirmation). The card's listener opens the sheets and calls `restoreInstead()`, `backUpOver()`
or `restore(copy)`; anything else calls `cancelRestore()`, which returns to `idle`, so an equal
`found` or `choosing` opens the sheets again.

## Search

`AppSearchBar` owns the debounce and normalises digits; the Cubit's `search(query)` receives
only the settled query.

## What `flutter analyze` won't catch

Check these by hand in review:

- Missing `if (isClosed) return;`
- `BlocBuilder` without `buildWhen` on a 3+ field state
- Side effects inside `builder`
- State class missing `Equatable` / incomplete `props`
- `BlocConsumer` with a trivial builder
- `setState` duplicating a Cubit's data
- A Cubit importing `material.dart` or touching `BuildContext`
- A stream subscription not cancelled in `close()`
- A `NeedsConfirmation` state or a confirmation status with no cancel path
- A write that does not emit `inProgress` before its result
- A Cubit emitting localized text instead of a `FieldError` or `Failure`
