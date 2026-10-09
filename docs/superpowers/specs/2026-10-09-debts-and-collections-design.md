# Debts and Collections — Design

**Date:** 2026-10-09
**Status:** Approved 2026-10-09 (every open question settled with its recommended answer, as the user authorized)
**Issue:** #16 · branch `16-debts-the-debts-tab-customer-statement-and-collections-06-07` · PR → `main`
**Source design:** row 7 PDF ("الصف 7 · الأبسط + الآجل + سعر الصنف"), frames 06 (debts tab), 07 (customer statement),
07b (record a payment), 07c (after a payment) and 02's «خالصة» badge; rules from 10 (data model) and 11 (screen map)
**Builds on:** `2026-10-08-sales-and-expenses-design.md` (D3, D6, D7, D9, D10), `2026-10-08-invoice-design.md` (D7) and
`docs/review/2026-10-03-row-7-widget-audit.md`

## Intent

Let the shop see who owes what and take a payment against it. Sales created every table this needs; debts reads them
and adds one write, a collection: one `payments` row spread over the customer's open invoices, oldest first.

**Success:**

- The debts tab lists every customer who owes, by debt, with the total and the count; it searches by name, phone and
  plate, and opens a customer's statement.
- The statement shows the balance, the open invoices (paid, remaining, latest payment), the paid-off invoices and the
  payment history. It dials the customer and opens any invoice (08).
- «تسجيل دفعة» previews the split before confirming; a confirmed payment saves once, in one transaction, and 06, 07
  and 02 update at once with no pop result.
- `flutter analyze` and `flutter test` are clean, CI is green, a local `flutter build apk --debug` succeeds, and the
  flow works on an Android phone in both languages.

## Scope

**In:** the debts model, data source, repository, three Cubits and DI; the debts tab (06), the statement (07/07c) and
the payment sheet (07b); the `/customer-statement` route; `allocate`; `SaleBadge.paidOff` on 02; `AppFormat.dayMonthYear`;
the shared relative day; `FieldError.aboveRemaining`; `url_launcher` and `launchExternalUri`; strings in both
languages; rule and doc updates; tests.

**Out:** home (01) — the next phase, which reuses `watchDebtors` for «الديون المستحقة» and «على 6 عملاء»; «اختيار فاتورة
معينة» (D10); voiding or editing a payment (D10); a payment dated other than now; merging or renaming customers;
editing a phone outside a sale; the inline success banner (D9); thermal printing; settings, Excel, backup; indexes;
a schema change.

## Decisions

### D1 — Debts now, home next

Frames 06, 07, 07b and 07c ship first; home (01) follows and composes this phase's stream for its debt tiles.

### D2 — A debts feature over sales' tables

`lib/features/debts/` gets its own `DebtsLocalDataSource` and `DebtsRepository`. It reads `customers`, `sales`,
`payments` and `payment_allocations`, and writes the last two. Imports run one way, debts → sales → products: debts
imports sales' `Customer` and nothing else. No table changes; the schema stays at version 1.

### D3 — One ledger query, folded in Dart

Every read is one Drift join, `_ledger()`: customers, left-joined to their آجل sales (`is_debt` sits in the join
condition, so a customer without one still yields a row), to those sales' allocations and to each allocation's
payment. The rows multiply on purpose: nothing is summed in SQL, a pure fold walks them once. `watchDay`'s correlated
subquery is not reused, because the statement needs the allocations themselves, not only their sum.

Every payment has at least one allocation (a sale-time payment has exactly one, a collection one per invoice it
reaches), so the join reaches every payment. The fold relies on that invariant.

Because the join names all four tables, Drift's stream re-runs after any write to them: 06 and 07 refresh after a
sale or a collection with no pop result.

### D4 — One allocation function

`allocate(amount, open)` (Rules under "Debts data") is pure. 07b runs it for the preview; `addCollection` runs it
again inside its transaction over the open invoices it has just read. The screen and the saved rows agree, as
`stockAfter` makes them agree for stock.

### D5 — Who is a debtor, and in what order

A debtor is a customer whose remaining is above 0 (`Σ (total − paid)` over their آجل sales). 06 lists debtors by
remaining, highest first, ties by name; a customer who pays off drops out live. The search folds both sides with
`SearchText.fold` and matches the name, the phone and the plates of the open invoices (the plates 07 shows). The
summary always covers every debtor, whatever the search, like 02's metrics.

### D6 — One statement screen

07c is the full layout and 07 is the same screen with less in it: each section shows only when it has a row.

- **Order:** open invoices oldest first (`created_at, id`, the allocation order); paid-off invoices newest first by
  sale date; history newest first (`created_at DESC, id DESC`). No caps.
- **Paid-off** means a آجل sale whose remaining is 0. A cash sale never appears.
- **History** lists every payment, sale-time ones included, with no source tag (sales D3).
- **Remaining 0** (a payment that clears everything, with 07 still open): the balance shows 0, «تسجيل دفعة» hides, and
  «الفواتير المفتوحة» hides with its last card.
- **The caption** «الدفعة بتتوزع تلقائي…» shows when two or more invoices are open: 07 draws it with two, 07c drops it
  with one, and with one invoice there is nothing to spread.
- **Taps:** an invoice card and a paid-off row push `/invoice` with the sale id, chevronless (11: «الضغط على أي فاتورة
  يفتحها»). History rows open nothing.

### D7 — Dates

- A sale's date on a card or a paid-off row: `AppFormat.dayMonthYear` («12 سبتمبر 2026»).
- A payment's day (card footers, «آخر دفعة», history) and a sale's day on 07b's rows: the relative day — «النهارده»,
  «امبارح», else `AppFormat.dayMonth` («15 سبتمبر»). Its text moves out of `DayNavigator` into one shared helper.
- «آخر دفعة {day}» takes 07's form, without the colon 07c draws. It is the latest payment of either source, hidden when
  there is none.
- `StatementCubit` takes an injectable clock like `SalesCubit`; each emission stamps `today`. A screen left open past
  midnight keeps yesterday's «النهارده» until its next emission; that is accepted.

### D8 — The phone button dials

`url_launcher` opens `tel:<phone>` in the dialer. The button and the app bar's subtitle hide when the phone is null.
When nothing can dial, `url_launcher_android` throws `PlatformException(code: 'ACTIVITY_NOT_FOUND')` and other
platforms may return `false`; both count as a failure and show the generic error, as wakil's `launchExternalUri` does.

### D9 — Success is a snackbar

07c's green banner becomes `CustomSnackBar.showSuccess` with the frame's text: it is the app's success pattern
(«اتسجل المصروف») and keeps no banner state. The wording follows how many invoices the payment closed: none →
«اتسجلت دفعة 1,000 ج.م»; one → «… · فاتورة 1042 اتقفلت»; two or more → an ICU plural («… · فاتورتين اتقفلوا», «3 فواتير
اتقفلت»).

### D10 — The payment sheet

- **Bounds** (frame 10, rule 4): `0 < amount ≤` the customer's remaining, whole pounds. Equal is allowed: «كل المتبقي»
  fills it.
- **Pills:** «كل المتبقي · {remaining}» always, then fixed «500» and «1,000», each only when below the remaining.
- **Errors:** «مطلوب», «رقم مش صحيح» and «أكبر من المتبقي عليه», all on submit, as 02b's amount and 03's paid-now
  limit (`tooLarge`) are; typing clears the error.
- **Preview:** the allocation panel and «المتبقي عليه بعد الدفعة» show only while the amount is valid, and list only the
  invoices that receive more than 0 (a zero allocation cannot be stored).
- **Left out, flagged to the design owner:** «اختيار فاتورة معينة» (11 and the notes promise it; no frame draws where it
  goes) and voiding or editing a payment (no frame; the kit spec lists it as not possible).

### D11 — 02's «خالصة»

`SaleBadge` gains `paidOff` (success, «خالصة») for a آجل sale with something paid and nothing remaining; its paid line
hides, as it already does for every badge but `partial`. 07's paid-off rows show the same badge and string.

### D12 — Frame choices settled here

- **«#»:** no invoice number shows it («فاتورة 1042», «على 1042»), sales D10.
- **«بدون تليفون»** is `AppListTile.badge`, on the title line; the frame puts the pill on the subtitle line, which takes
  a `String`.
- **Counts** use ICU plurals («فاتورتين مفتوحتين», «3 فواتير»), where the frames write «2 فاتورة».
- **Undrawn states** (06, 07): a spinner, `CustomErrorView` with retry, «مفيش ديون», and «مفيش نتايج» while searching.
- **Success badges** («خالصة» on 02 and 07, «هتتقفل» on 07b) take the kit's dark text on the green tint, where the
  frames draw green text: green700 on green050 is 4.47:1, under the kit's contrast floor.

## Base (`lib/core/`)

- **`AppFormat.dayMonthYear(DateTime, languageCode)`** — pattern `d MMMM y`: «12 سبتمبر 2026», "12 September 2026".
- **`lib/core/presentation/utils/relative_day.dart`** — `String relativeDay(AppLocalizations l10n, String languageCode,
  DateTime day, {required DateTime today})`: `dayToday` on the same calendar day, `dayYesterday` the day before, else
  `AppFormat.dayMonth`. `DayNavigator`'s title calls it.
- **`FieldError.aboveRemaining`** — «أكبر من المتبقي عليه», localized in `enum_localization.dart`.
- **`lib/core/presentation/utils/url_launching.dart`** — `Future<void> launchExternalUri(BuildContext context, Uri
  uri)`, wakil's helper: `launchUrl(uri, mode: LaunchMode.externalApplication)`; `false` or a throw shows
  `CustomSnackBar.showError(context, message: context.l10n.genericError)` when still mounted.
- **Where they sit:** both helpers go to `core/presentation/utils/`, beside `enum_localization.dart`, because they read
  `AppLocalizations` or show a widget; `core/utils/` imports neither. Wakil keeps `url_launching.dart` in `core/utils`;
  oil's `core/utils` has stayed free of l10n and widgets, so the helper moves.
- **`pubspec.yaml`:** `url_launcher: ^6.3.2`. An offline dry run on Flutter 3.44.6 adds the eight `url_launcher*`
  packages and changes none; `url_launcher_android` 6.3.33 needs minSdk 24, Flutter 3.44.6's `flutter.minSdkVersion`.
- **`android/app/src/main/AndroidManifest.xml`:** the existing `<queries>` gains
  `<intent><action android:name="android.intent.action.VIEW"/><data android:scheme="tel"/></intent>` (Android 11+
  package visibility, as the url_launcher README gives it).

### Kit changes

None. Every frame composes from the kit as it stands after 08 (`AppListTile(showChevron:)` included). The feature-local
widgets the kit spec and the row 7 audit named are built here: `DeferredInvoiceCard` (with `PaymentProgressBar`, a
private part of it, one caller) and `PaymentAllocationPreview`, without its «اختيار فاتورة معينة» link.

## Debts data (`lib/features/debts/`)

- **`model/`**
  - `typedef LatestAllocation = ({Money amount, DateTime paidAt});`
  - `DebtInvoice(id, createdAt, plate, total, paid, latest?)` — `plate` is a `String` (the `sales` CHECK makes a آجل
    sale's plate non-null); `latest` is a `LatestAllocation?`; getter `remaining` (`total − paid`).
  - `Allocation(saleId, amount)`.
  - `Payment(id, createdAt, amount, allocations)` — allocations in insertion order, which is oldest invoice first.
  - `Statement(customer, open, paidOff, payments)` — `customer` is sales' `Customer`; getters `remaining` (Σ `open`'s
    remaining) and `lastPaymentAt` (`payments.firstOrNull?.createdAt`). 06's rows are statements too; there is no
    separate debtor model.
  - `allocation.dart`: `List<Allocation> allocate(Money amount, List<DebtInvoice> open)`.
- **`allocate` rules:**
  1. `open` comes oldest first (`created_at, id`), as the fold builds it; every entry has remaining above 0.
  2. It walks `open` in that order; each invoice takes `min(left, remaining)`; it stops when nothing is left.
  3. It never returns a zero allocation, so the result is a prefix of `open`: allocation *i* belongs to `open[i]`, and
     all but the last close.
  4. It throws `ArgumentError` when `amount ≤ 0` or above `Σ remaining`. The Cubit never calls it with such an amount;
     the throw guards the transaction.
- **`data/debts_local_data_source.dart`** — `DebtsLocalDataSource({required this.db})`. The shared query:

  ```dart
  JoinedSelectStatement _ledger() {
    final customers = db.customers;
    final sales = db.sales;
    final allocations = db.paymentAllocations;
    final payments = db.payments;
    return db.select(customers).join([
        leftOuterJoin(
          sales,
          sales.customerId.equalsExp(customers.id) & sales.isDebt.equals(true),
        ),
        leftOuterJoin(allocations, allocations.saleId.equalsExp(sales.id)),
        leftOuterJoin(payments, payments.id.equalsExp(allocations.paymentId)),
      ])
      ..orderBy([
        OrderingTerm.asc(sales.createdAt),
        OrderingTerm.asc(sales.id),
        OrderingTerm.asc(allocations.id),
      ]);
  }
  ```

  **`_fold(List<TypedResult> rows)` → `List<Statement>`**, one per customer, in one pass; the three left-joined tables
  are read with `readTableOrNull`:
  - a customer's آجل sales in row order (oldest first); `paid` = Σ its allocation rows; `latest` = the allocation
    whose payment is latest by `(created_at, id)`, the key history and «آخر دفعة» use, with that payment's
    `created_at`;
  - payments grouped by payment id, each with its `(sale_id, amount)` allocations in row order, then sorted
    `created_at DESC, id DESC`;
  - `open` = sales with remaining above 0, oldest first; `paidOff` = remaining 0, sorted `created_at DESC, id DESC`.

  **Methods** (throw; never catch):
  - `Stream<List<Statement>> watchDebtors()` — `_ledger().watch()` folded, kept where `remaining` is above 0, sorted
    by remaining descending, then by name.
  - `Stream<Statement> watchStatement(int customerId)` — `(_ledger()..where(db.customers.id.equals(customerId)))
    .watch().map((rows) => _fold(rows).single)`: `List.single` on each emission, so an unknown id folds to nothing and
    throws `StateError` inside the stream, which `guardStream` turns into `Left(UnknownFailure)` while the stream stays
    live.
  - `Future<List<int>> addCollection(int customerId, Money amount)` — one `db.transaction`: read the same filtered
    `_ledger()` with `get()` and fold it; `allocate(amount, statement.open)`; insert `PaymentsCompanion.insert(customerId:,
    amount:, createdAt: DateTime.now(), source: 'collection')`; insert one `PaymentAllocationsCompanion.insert(paymentId:,
    saleId:, amount:)` per allocation, in order. Returns the ids whose allocation equals their remaining, oldest first.
- **`data/debts_repository.dart`** — `DebtsRepository({required this.local})`: `watchDebtors()` and
  `watchStatement(int)` through `guardStream`, `addCollection(int, Money)` through `guard` → `Either<Failure,
  List<int>>`.
- **`view/widgets/debt_text.dart`** — the wording, as `sale_text.dart` keeps sales': the debtor subtitle, a card's
  footer, the paid-off subtitle (`paidOffSubtitle` over `plateLabel`, as `debtorSubtitle` composes), a payment's title
  and allocation line, a preview row's subtitle, and `String collectionMessage(AppLocalizations l10n, Money amount,
  List<int> closed)` for D9's snackbar.
- **`debts_di.dart`** — `initDebts()`, called after `initSales()`: the data source and repository as lazy singletons;
  `DebtsCubit`, `StatementCubit` and `CollectionCubit` as factories.

## Debts tab (06)

Built at its branch as `BlocProvider(create: (_) => sl<DebtsCubit>()..watch(), child: const DebtsView())`, replacing
the placeholder.

- `AppScaffold(title: navDebts)`; the body switches on the state: a spinner; `CustomErrorView` (retry → `watch()`);
  with no debtors, `CustomEmptyView(title: debtsEmpty, icon: AppIcons.debts)` alone in a `ScrollableCenter`.
- Loaded with debtors, one scroll view:
  - **Summary:** a `SectionCard` holding a `Wrap(alignment: WrapAlignment.spaceBetween)`: «إجمالي الديون» (`TS.regular12`,
    `onSurfaceVariant`) over `MoneyText(total, size: MoneySize.xl, tone: AppTone.danger)` in a `FittedBox`; at the end
    a `Column(crossAxisAlignment: CrossAxisAlignment.end)` of «عدد العملاء» (`TS.regular12`, `onSurfaceVariant`) over
    the count in `TS.bold28`, `onSurface`.
  - `AppSearchBar(hintText: debtsSearchHint, onChanged: cubit.search)`.
  - «مرتبين من الأعلى مديونية» (`TS.regular12`, `onSurfaceVariant`), then a `DividedList` of `DebtorTile`s; while
    searching with no match, `CustomEmptyView(title: noResults, icon: AppIcons.search)` replaces both.
- **`DebtorTile(statement, onTap)`** (`view/widgets/`): `AppListTile(title: name, badge: phone == null ?
  CustomBadge(text: noPhone, tone: AppTone.neutral) : null, subtitle: «01122334455 · فاتورة واحدة» or «فاتورة واحدة»,
  trailing: MoneyText(remaining, size: MoneySize.sm, tone: AppTone.danger), onTap:)`, with the chevron. The phone is
  isolated (`AppFormat.isolate`); the count is `invoiceCount(open.length)`. A tap pushes
  `AppRoutes.customerStatementPath` with `extra: customer.id`.

**`DebtsCubit({required this.repository})`** — `watch()` subscribes to `watchDebtors()` as `ProductsCubit.watch()`
does; `search(query)` filters in memory (D5); `close()` cancels. `sealed DebtsState`: `DebtsLoading()`,
`DebtsLoaded(debtors, matches, query)` with getters `total` (Σ `debtors` remaining) and `count` (`debtors.length`),
`DebtsError(failure)`.

## Customer statement (07, 07c)

`AppRoutes.customerStatementPath = '/customer-statement'`, a flat root route covering the tab bar, the customer id an
`int` in `extra`; `redirect: state.extra is int ? null : AppRoutes.debtsPath`. The page is
`BlocProvider(create: (_) => sl<StatementCubit>()..watch(id), child: StatementView(id: id))`.

- `AppScaffold` in every state: title `statementTitle` («كشف حساب») until loaded, then the customer's name; subtitle the
  phone; `actions` a `CustomIconButton(icon: AppIcons.phone, style: CustomIconButtonStyle.soft, tone: AppTone.info,
  tooltip: callCustomer, onTap: () => launchExternalUri(context, Uri(scheme: 'tel', path: phone)))` only with a phone.
- Loading: a spinner. Error: `CustomErrorView`, retry → `watch(id)`.
- Loaded, one scroll view with `AppSpacing.s12` between blocks:
  1. **Summary** (`SectionCard`): a `Wrap(spaceBetween)` of «المتبقي عليه» over `MoneyText(remaining, size:
     MoneySize.xxl, tone: AppTone.danger)` (0 included), and at the end a `Column(crossAxisAlignment:
     CrossAxisAlignment.end)` of `openInvoiceCount(n)` (`TS.medium12`) over «آخر دفعة {relative day}» (`TS.regular12`,
     hidden with no payment), both `onSurfaceVariant`. Under it, while remaining is above 0,
     `CustomElevatedButton(icon: AppIcons.add, size: ButtonSize.xl, width: double.infinity, child: Text(recordPayment))`
     opening 07b, and with two or more open invoices the centred grey caption `allocationRule` (D6).
  2. **«الفواتير المفتوحة»** — `SectionHeader`, then one `DeferredInvoiceCard` per open invoice.
  3. **«فواتير خالصة»** — `SectionHeader`, then a `DividedList` of `AppListTile(title: invoiceTitle(id), subtitle: «12
     سبتمبر 2026 · لوحة س ب ع 2190», trailing: CustomBadge(text: saleBadgePaidOff, tone: AppTone.success), onTap: push
     /invoice, showChevron: false)`.
  4. **«سجل الدفعات»** — `SectionHeader`, then a `DividedList` of `AppListTile(title: «1,000 ج.م · النهارده», subtitle:
     «300 على 1042 · 700 على 1057»)`; one allocation reads «على 1042». No tap.
- **`DeferredInvoiceCard(invoice, today, onTap)`** (`view/widgets/`): `CardContainer(onTap:)` (its ink and button
  semantics; no chevron), padded `AppSpacing.s14`:
  - title row: `invoiceTitle(id)` (`TS.bold15`) over `AppFormat.dayMonthYear(createdAt)` (`TS.regular12` grey), and at
    the end `CustomBadge(text: plateLabel(plate), tone: AppTone.neutral)`;
  - three `Expanded` `MetricTile(style: MetricTileStyle.filled, label:, value: AppFormat.money(x), tone:)`: «الإجمالي»
    (`total`, no tone), «المدفوع» (`invoicePaid`, success), «المتبقي» (danger) — `value`, not `money`, because the
    frame draws bare numbers;
  - `_PaymentProgressBar(paid / total)`: a `LinearProgressIndicator(value:, minHeight: 6, color:
    AppTone.success.colors.color, borderRadius: BorderRadius.circular(AppRadii.pill))` in `ExcludeSemantics` (the tiles
    say it); the track comes from the theme;
  - footer (`TS.regular12` grey): «دفعة 200 ج.م · 15 سبتمبر» from `latest`, else «لسه مفيش دفعات».
- `_record()` awaits `showCollectionSheet(context, statement: state.statement, today: state.today)`; a non-null
  outcome shows `CustomSnackBar.showSuccess(context, message: collectionMessage(l10n, outcome.amount,
  outcome.closed))`. The stream redraws the screen.

**Numbers:** «المتبقي عليه» = Σ open remaining; the count = `open.length`; «آخر دفعة» = `payments.first.createdAt`;
a card's «المدفوع» = Σ its allocations, «المتبقي» = total − paid, the bar = paid ÷ total (a total is never 0: prices and
quantities are above 0).

**`StatementCubit({required this.repository, this.now = DateTime.now})`** — `watch(int customerId)` swaps its
subscription as `ProductsCubit.watch()` does; `close()` cancels. `sealed StatementState`: `StatementLoading()`,
`StatementLoaded(statement, today)` (`today` from `now()` at each emission, date only), `StatementError(failure)`.

## Record a payment (07b)

`Future<CollectionOutcome?> showCollectionSheet(BuildContext context, {required Statement statement, required
DateTime today})` creates `sl<CollectionCubit>()..start(statement)` (sales D7) and returns
`typedef CollectionOutcome = ({Money amount, List<int> closed});` or null. The State owns the amount controller.

- `AppBottomSheet(title: recordPayment, subtitle: «أحمد سعيد · عليه 1,300 ج.م», footer: FormFooter(decorated: false,
  onPrimary: cubit.submit, primaryLabel: confirmPayment, isLoading: state.isBusy))`. The name is isolated.
- `CustomNumericInput(label: amount, controller:, isRequired: true, allowDecimal: false, suffix:
  currencySymbol, errorText: state.error?.localized(l10n))` at normal size (07b does not emphasize it).
- `ChoiceChips<Money>(options:, selected: state.typed, onSelected: (amount) => _amount.text =
  DigitsInputFormatter.grouped('${amount.piasters ~/ 100}'))`, options in the frame's order (D10).
- While the amount is valid:
  - **`PaymentAllocationPreview(open, allocations, today)`** (`view/widgets/`): a borderless panel (`scheme.surface`,
    `AppRadii.button`, `AppSpacing.s12`) with `SectionHeader(title: allocationHeader)` and the rows divided by
    `Divider()`. Each row is `AppListTile(title: invoiceTitle(id), subtitle: «12 سبتمبر · متبقي 300», trailing:)` where
    the trailing column, end-aligned, holds `MoneyText(amount, tone: AppTone.success, inlineStyle: TS.bold15)` over
    `CustomBadge(text: allocationCloses, tone: AppTone.success)` or, when the invoice stays open, «يفضل 300 ج.م»
    (`TS.regular12`, `AppTone.danger.colors.color`). `rows` pairs `open[i]` with `allocations[i]` (rule 3).
  - `SummaryRow(label: owesAfterPayment, amount: after, tone: AppTone.danger)`, 0 included.
- A `BlocListener` on `status`: `saved` pops `(amount: state.value!, closed: state.closed)`; `failed` shows the
  localized failure and stays.

**`CollectionCubit({required this.repository})`** — `start(Statement)`; `amountChanged(String)` ignores an unchanged
text and clears the error; `submit()` does nothing while busy, validates (empty → `required`; not a whole number above
0 → `invalidNumber`; above the remaining → `aboveRemaining`), emits `inProgress`, calls `addCollection(customer.id,
amount)`, then `saved` with `closed` or `failed` with the failure, keeping the amount. One `CollectionState(statement,
amount, error, status, failure, closed)` with `CollectionStatus { editing, inProgress, saved, failed }` and getters
`typed` (the parsed `Money?`, `DigitsInputFormatter.wholeNumber`), `value` (`typed` when above 0 and at most the
remaining, else null), `allocations` (`allocate(value, statement.open)`, else empty), `after` (remaining − value) and
`isBusy` (`inProgress` or `saved`).

## Sales tab (02) change

`SaleBadge { cash, debt, partial, paidOff }`; `badge`: not a debt → `cash`; nothing paid → `debt`; nothing remaining →
`paidOff`; else `partial`. `badgeLabel` maps `paidOff` to `saleBadgePaidOff`. `SaleTile`'s tone becomes a switch:
`cash` → info, `debt`/`partial` → warning, `paidOff` → success. `paidLine` is unchanged and already null for it.

## Strings

New keys, Arabic template with descriptions and English (38). Amounts arrive formatted (`AppFormat.money`); a name,
phone or plate inside a sentence arrives isolated.

| Key | Arabic | English |
|---|---|---|
| `debtsTotal` | إجمالي الديون | Total owed |
| `debtsCustomers` | عدد العملاء | Customers |
| `debtsSearchHint` | ابحث بالاسم أو التليفون أو اللوحة | Search by name, phone or plate |
| `debtsOrder` | مرتبين من الأعلى مديونية | Highest debt first |
| `debtsEmpty` | مفيش ديون | No debts |
| `debtorSubtitle` | {phone} · {invoices} | {phone} · {invoices} |
| `noPhone` | بدون تليفون | No phone |
| `statementTitle` | كشف حساب | Statement |
| `callCustomer` | اتصال | Call |
| `statementOwes` | المتبقي عليه | Owes |
| `openInvoiceCount` | {count, plural, =0{مفيش فواتير مفتوحة} =1{فاتورة واحدة مفتوحة} =2{فاتورتين مفتوحتين} few{{count} فواتير مفتوحة} many{{count} فاتورة مفتوحة} other{{count} فاتورة مفتوحة}} | {count, plural, =0{No open invoices} =1{1 open invoice} other{{count} open invoices}} |
| `lastPayment` | آخر دفعة {day} | Last payment {day} |
| `recordPayment` | تسجيل دفعة | Record payment |
| `allocationRule` | الدفعة بتتوزع تلقائي على الفواتير من الأقدم للأحدث | A payment goes to the oldest invoices first |
| `openInvoicesHeader` | الفواتير المفتوحة | Open invoices |
| `plateLabel` | لوحة {plate} | Plate {plate} |
| `invoiceRemaining` | المتبقي | Remaining |
| `invoiceLatestPayment` | دفعة {amount} ج.م · {day} | Paid {amount} EGP · {day} |
| `invoiceNoPayments` | لسه مفيش دفعات | No payments yet |
| `paidOffHeader` | فواتير خالصة | Paid-off invoices |
| `paidOffSubtitle` | {date} · {plate} | {date} · {plate} |
| `paymentsHeader` | سجل الدفعات | Payments |
| `paymentTitle` | {amount} ج.م · {day} | {amount} EGP · {day} |
| `paymentAllocation` | {amount} على {number} | {amount} to {number} |
| `paymentSingleAllocation` | على {number} | To {number} |
| `saleBadgePaidOff` | خالصة | Paid off |
| `recordPaymentSubtitle` | {name} · عليه {amount} ج.م | {name} · owes {amount} EGP |
| `payAll` | كل المتبقي · {amount} | All of it · {amount} |
| `allocationHeader` | التوزيع · الأقدم الأول | Allocation · oldest first |
| `allocationSubtitle` | {day} · متبقي {amount} | {day} · {amount} left |
| `allocationCloses` | هتتقفل | Closes |
| `allocationLeft` | يفضل {amount} ج.م | {amount} EGP left |
| `owesAfterPayment` | المتبقي عليه بعد الدفعة | Owes after this payment |
| `confirmPayment` | تأكيد الدفعة | Confirm payment |
| `fieldAboveRemaining` | أكبر من المتبقي عليه | More than the customer owes |
| `collectionSaved` | اتسجلت دفعة {amount} ج.م | Payment of {amount} EGP recorded |
| `collectionSavedClosedOne` | اتسجلت دفعة {amount} ج.م · فاتورة {number} اتقفلت | Payment of {amount} EGP recorded · invoice {number} closed |
| `collectionSavedClosedMany` | اتسجلت دفعة {amount} ج.م · {count, plural, =0{0 فاتورة اتقفلت} =1{فاتورة واحدة اتقفلت} =2{فاتورتين اتقفلوا} few{{count} فواتير اتقفلت} many{{count} فاتورة اتقفلت} other{{count} فاتورة اتقفلت}} | Payment of {amount} EGP recorded · {count, plural, =1{1 invoice} other{{count} invoices}} closed |

`collectionSavedClosedMany` embeds its plural after plain text; a throwaway `gen-l10n` run on Flutter 3.44.6
generated it cleanly. Its `=0` and `=1` branches are unreachable but kept: every count carries all six categories.

**Reused:** `navDebts`, `noResults`, `retry`, `genericError`, `currencySymbol`, `invoiceCount` (06's «فاتورة واحدة»),
`invoiceTitle` (cards, paid-off rows, 07b rows), `total` (the «الإجمالي» tile), `invoicePaid` (the «المدفوع» tile),
`dayToday` and `dayYesterday` (through `relativeDay`). `expenseAmount` («المبلغ») is renamed `amount`, its one
caller in `expense_sheet.dart` updated, as #12 merged `saleLineSaveEdit` into `saveEdit`. The `@` descriptions of
`invoiceTitle`, `invoicePaid`, `amount`, `dayToday` and `dayYesterday` become generic. `emptyTitle` stays for home
(until 01) and the gallery.

Each `collectionSaved*` key is one whole sentence, so «اتسجلت دفعة {amount} ج.م» is written three times: a translator
sees every sentence entire, as `saleSubtitle` writes «فاتورة» out beside `invoiceTitle`.

## Rules and docs

| File | Change |
|---|---|
| `CLAUDE.md` | Current state: debts (06, 07, 07b, 07c) built; `url_launcher` a dependency; home (01) next; the debts tab is no longer a placeholder; the Built list names `core/presentation/utils/relative_day.dart` and `url_launching.dart` beside `enum_localization.dart`, and the folder map's `core/presentation/utils` entry adds the relative day and URL launching |
| `architecture.md` | Debts imports sales' `Customer` (debts → sales → products); a data source may serve several streams from one join folded in Dart (D3) |
| `routing-and-navigation.md` | `/customer-statement` with an `int` `extra`; a bad `extra` redirects to the debts tab |
| `localization.md` | `relativeDay` and `AppFormat.dayMonthYear` under "Numbers and dates" |
| `widgets.md` | Tone meanings gain a row: an amount still owed (الباقي, المتبقي) → `danger`; آجل badges and labels stay `warning`. It records what sales' `DeferredRemainderField` already does |
| `docs/review/2026-10-03-row-7-widget-audit.md` | `PaymentAllocationPreview` built without its link; the relative day and the short date in the `AppFormat` row built; grouping reused by 07b |
| `docs/superpowers/specs/2026-09-26-design-system-and-app-patterns-design.md` | Feature table: `PaymentProgressBar` is private to `DeferredInvoiceCard`; the "Tone meanings, fixed app-wide" paragraph gains the same owed-amount sentence |

## Testing

Test paths mirror `lib/`. `test/support/debts.dart` holds sample statements and invoices and `MockDebtsRepository`.

| Test | Asserts |
|---|---|
| `test/core/utils/app_format_test.dart` (extended) | `dayMonthYear` in ar and en |
| `test/core/presentation/utils/relative_day_test.dart` | today, yesterday, an older day, across a month and a year boundary, ar and en |
| `test/core/presentation/utils/enum_localization_test.dart` (extended) | `aboveRemaining` |
| `test/features/debts/model/allocation_test.dart` | one invoice partly; one exactly (closes); 1,000 over 300 and 1,000 → 300 and 700 (07b); the whole remaining closes all; the result is a prefix of `open`; 0, negative and above the total throw |
| `test/features/debts/model/statement_test.dart` | `remaining`, `lastPaymentAt` (none, one, several), `DebtInvoice.remaining` |
| `test/features/debts/data/debts_local_data_source_test.dart` | in-memory database, rows inserted with set times: debtors exclude cash-only and paid-off customers, sum several invoices, count open ones, carry only open plates, order by debt then name; the statement splits open (oldest first) and paid-off (newest first), computes paid and `latest` (amount and payment day) per invoice, `latest` following the payment's `(created_at, id)` when a later-dated payment has the lower id, lists payments newest first with their allocations, a sale-time payment included; 07c's split folds once: a 1,000 collection of 300 and 700 over 1042 and 1057 is one history entry of 1,000 with `[(1042, 300), (1057, 700)]`, and 1042's paid sums its two allocations; two آجل sales with the same `created_at` list and allocate by id; an unknown id errors; `addCollection` writes one `collection` payment and its allocations in `(created_at, id)` order and returns the closed ids; an amount equal to the remaining closes all; above it throws and writes nothing; a forced failure rolls back: `db.customStatement("CREATE TEMP TRIGGER fail_allocation BEFORE INSERT ON payment_allocations BEGIN SELECT RAISE(ABORT, 'forced'); END")`, then `addCollection` throws `SqliteException` and `payments` and `payment_allocations` are both empty; both streams emit after `addCollection` and after a sale; a `StreamIterator` on `watchDebtors` drops a customer from the emission after a collection equal to their remaining |
| `test/features/debts/data/debts_repository_test.dart` | mocked data source: `Right` and `Left` per method; the streams through `guardStream` |
| `test/features/debts/view_model/debts_cubit_test.dart` | Loading → Loaded; search by a folded name, a phone and a plate; `total` and `count` ignore the search; error and retry; `close()` cancels |
| `test/features/debts/view_model/statement_cubit_test.dart` | Loading → Loaded with `today` from the injected clock; error; retry swaps the subscription; `close()` |
| `test/features/debts/view_model/collection_cubit_test.dart` | no preview until valid, none above the remaining; `required`, `invalidNumber` and `aboveRemaining` on submit, cleared by typing; equal to the remaining is valid; `inProgress` → `saved` with `closed`; a double tap saves once; a failure keeps the amount |
| `test/features/debts/view/debts_view_test.dart` | fake Cubit; rows, the «بدون تليفون» badge, a tap pushes the statement; empty, no results, error; ar and en at 320 wide and 1.3× text |
| `test/features/debts/view/statement_view_test.dart` | 07 and 07c layouts; empty sections hide; remaining 0 hides the button; the caption only with two open; no phone hides the button and subtitle; the dial calls `launch` on `plugins.flutter.io/url_launcher` with `tel:01012345678`, and a `false` reply shows the error snackbar; a card and a paid-off row push `/invoice`; the snackbar for 0, 1 and 2 closed; ar and en at 320 × 640 and 1.3× text |
| `test/features/debts/view/widgets/collection_sheet_test.dart` | pills (500 and 1,000 only below the remaining; a pill fills «1,000» grouped); preview rows with «هتتقفل» and «يفضل»; the summary row; the error; saving pops the outcome |
| `test/features/sales/view/widgets/sale_text_test.dart`, `sale_tile_test.dart` (extended) | `paidOff` badge, success tone, no paid line |
| `test/app/routes/app_router_test.dart` (updated) | `/customer-statement` covers the bar; a missing `extra` lands on the debts tab; the debts tab reads the database |
| `test/features/debts/debts_di_test.dart` | singletons and factories |

Before the PR: `flutter analyze`, `flutter test`, `flutter build apk --debug`, a whole-branch review with its report in
`docs/review/`, and a run on an Android phone in both languages: a part-paid آجل sale, a collection that closes one
invoice and leaves another, one that clears the customer (06 drops them), a customer without a phone, a dial, opening an
invoice from a card, and 02 showing «خالصة».

## Review focus

The five inputs most likely to bite a user:

1. **An amount equal to the remaining** (the «كل المتبقي» pill): valid, closes every open invoice, the plural snackbar;
   07 shows 0 and no button; 06 drops the customer; 02's rows turn «خالصة».
2. **A customer with no phone** («محمد فتحي»): no subtitle and no dial button on 07, the badge on 06, and the phone search
   skips them without error.
3. **A payment that closes several invoices**: allocations oldest first by `(created_at, id)`, including two sales in
   the same second (Drift stores whole seconds, so the id decides); one history row lists every split.
4. **A statement whose remaining hits 0 while open**: the sections, button and caption hide without a jump, the stream
   keeps the screen alive, and back lands on 06 without the customer (or on «مفيش ديون»).
5. **The same person under two spellings**: `SearchText.fold` makes «أحمد سعيد» and «احمد سعيد» one customer at sale
   time (sales D6), but «محمود» and «محمود عبد الله» stay two rows with two balances; nothing merges them in this phase.

## Risks

- **The fold's invariant:** a payment with no allocation would vanish from history. Both writers always allocate; a
  future writer must too, and the data-source test pins the history for both sources.
- **`guard()`'s bare catch** turns `allocate`'s `ArgumentError` into `UnknownFailure` («حصلت مشكلة، حاول تاني»). A safety
  net only: the Cubit validates first, and the modal sheet leaves no other writer.
- **The dialer** cannot run in tests; the channel mock covers the call and the phone run covers the intent.
- **06 refolds every customer's ledger on each write.** One shop's volume is small; an index stays free to add before
  the first release.
- **Whole pounds** hold because prices, litre quantities and the paid-now amount are whole. A half-litre line would
  leave piasters no collection can clear, so revisit D10's bound and the «كل المتبقي» fill when 0.5 L lands.
- **08 reprints the current paid:** the invoice's «المدفوع» is Σ allocations, so a reprint after a collection shows the
  new figure. That matches the statement.
- **Flagged to the design owner:** D10's two omissions, D9's snackbar for the banner, the caption rule (D6), «آخر دفعة»
  without the colon (D7) and D12's choices.
