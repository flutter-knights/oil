# Home extras — Design

**Date:** 2026-10-18
**Status:** Approved 2026-10-18 (every open question settled with its recommended answer, as the user authorized)
**Issue:** #34 · "Home extras: quick actions, today so far, top debtors, this month vs last (01)" ·
branch `34-home-extras-quick-actions-today-so-far-top-debtors-this-month-vs-last` · PR → `main`
**Source design:** none drawn. The issue picks four blocks for frame 01; this spec designs them against the kit at
320 dp and 1.3× text. The home note `2067:752` («زرار البيع اتنقل لتاب المبيعات الجديد») is reversed by block 1 (D1).
**Builds on:** `2026-10-09-home-design.md` (D1 home composes and owns no data, D7 today/month refresh, D8 the tiles),
`2026-10-17-profits-design.md` (D2 live period reads, D3 `ProfitPeriod`, D7 the home profit row, D8 `/profits`),
`2026-10-09-debts-and-collections-design.md` (`watchDebtors()`, the by-debt order),
`2026-10-08-sales-and-expenses-design.md` (`CostedSale`, the كاش/آجل split)

## Intent

Make the home tab earn its space. The owner lands on home and can act in one tap («بيع جديد», «تسجيل دفعة»), read
the day so far (how many sales, how much, كاش against آجل), see who owes the most, and read this month's net against
last month's. Every number already has a stream; home keeps composing and owns no data (home D1). No schema change, no
new table.

**Success:**

- Home shows, under the hero: two quick-action buttons, the two tiles, the top three debtors, the day-and-month money
  card (today so far · today's net · this month vs last), and «قرب يخلص» — one scroll that still reads.
- «بيع جديد» opens `/new-sale`; «تسجيل دفعة» switches to the debts tab; a top-debtor row opens that customer's
  statement.
- A sale, an expense or a collection updates every block live; a backup restore updates last month too.
- Each block reads on a quiet day: zero sales, no debtors, a month with nothing yet.
- `dart format --set-exit-if-changed lib test`, `flutter analyze` and `flutter test` are clean and CI is green. The
  debug APK and the phone run in both languages are the user's checks on the merged `test` branch.

## Scope

**In:** `HomeCubit`, `HomeState` and `HomeView` (the body only); two watched month streams and their partition; the
quick-action buttons; the «النهارده لحد دلوقتي» and «الشهر ده مقابل اللي فات» rows folded into #27's one card; the
top-debtors list; strings in both languages; rule and doc updates; tests.

**Out** (the issue's Out, kept): charts, a date range, **a fourth card** (the blocks fold into the existing card or
sit as one list), **moving the hero, the two tiles, the debts figures or «قرب يخلص»** (each stays where #18/#27 put
it), a sixth tab, a schema change. Also out: a standalone payment-entry screen (none exists — D1), «عرض الكل» on the
top-debtors list (D3), a lower bound or period picker for the month comparison, picking which invoice a collection
pays (debts D10 stays deferred).

## Decisions

### D1 — Quick actions: «بيع جديد» and «تسجيل دفعة»

A `Row` of two `Expanded` `CustomElevatedButton`s is the first child of `_HomeBody`, above the tiles, so it reads as
primary without touching the hero (the hero is fixed above the scroll; the buttons sit at the top of the scroll body).

- **«بيع جديد»** — `ButtonVariant.filled`, `context.push(AppRoutes.newSalePath)`, reusing `newSale`. It mirrors the
  Sales tab's own new-sale button (filled, pushes `/new-sale`).
- **«تسجيل دفعة»** — `ButtonVariant.tonal`, `context.go(AppRoutes.debtsPath)`, reusing `recordPayment`. **There is no
  standalone payment route**: a payment is recorded from a customer's statement (07b), reached from the debts tab
  (06). So the smallest correct target is the debts tab, where the owner picks the customer — `context.go` for a tab
  root, as home's «عرض الكل» goes to products (home D5, routing rule). **My call:** the debts tab is the nearest real
  target; flagged, because it lands a step before the actual payment sheet.
- **No icon, `ButtonSize.xl` (my call).** At 320 dp the two `Expanded` buttons are ~140 dp each; the Sales button
  carries `AppIcons.add`, but at 1.3× the English «Record payment» plus an icon overflows. `CustomElevatedButton`'s
  `icon` is optional (null → label only, no kit change), so dropping it buys the room, and `ButtonSize.xl` (48 dp) sizes
  the pair as the primary landing actions, like the statement screen's save. The two `Expanded` buttons sit in an
  `IntrinsicHeight` `Row` with `crossAxisAlignment: stretch`, like the tiles below (#34 review), so they share the taller
  height when «تسجيل دفعة» / «Record payment» wraps at 1.3× — **measured** against the real kit and fonts (a throwaway
  pump at 320 × {1.3×, 2×}); no stacked fallback is needed. A widget test pins no overflow and equal button heights.
- **Why `push` vs `go`:** `/new-sale` is a root flow over the bar (push, as the Sales tab pushes it); the debts tab is
  a branch root (go, so the bar follows). routing-and-navigation.md.

Block 1 re-adds a sell affordance to home, which note `2067:752` («زرار البيع اتنقل لتاب المبيعات الجديد», home spec
intro) had moved to the Sales tab. The issue asks for it, so it is built, and flagged — the way #27 flagged its own
reversal of note 12 (profit off home).

**Touches:** `home_view.dart` (`_HomeBody`), `app_routes.dart` (read only). Strings: `newSale`, `recordPayment`
(reused).

### D2 — «النهارده لحد دلوقتي»: today's sales, split كاش and آجل

`HomeCubit` already watches today's sales as `_todaySales` (`List<CostedSale>`, profits D7). Block 2 adds no read: it
derives the count and the split from that list.

- **Split by sale type, not by money collected (my call).** كاش total is Σ `total` over `!isDebt` sales; آجل total is
  Σ `total` over `isDebt` sales. The two partition the day's total exactly. This matches the كاش/آجل badges
  (`saleBadgeCash`/`saleBadgeDebt`) and 02's «آجل» metric, and — unlike a collected/remaining split — it does **not
  move when a collection lands** (`CostedSale.paid` comes from `payment_allocations`; `total` and `isDebt` do not). So
  when the sales stream re-delivers today's sales after a collection (only `paid` changed), the derived split and net are
  equal and `Equatable` drops that re-emit; the debtors stream's own re-delivery still re-emits and updates the debts
  tile's total. Flagged: a part-paid آجل sale shows its whole total under آجل, even though the down-payment is كاش in the
  till.
- **Shown as one non-tappable row** in #27's card (D5): `AppListTile` with `title: homeTodaySoFar` «النهارده لحد
  دلوقتي», `subtitle: invoiceCount(count)` = «{n} فاتورة», a `meta:` caption `Text(homeCashDebt(cash, debt))` = «كاش
  {cash} · آجل {debt}» (styled like the subtitle — `TS.regular12`, `onSurfaceVariant` — as `LowStockCard`'s `meta` is;
  plain figures, no «ج.م», as `salePaidLine` and `profitsDayLine` write them), and `trailing:` the day's total as
  `MoneyText(size: sm)`. **Not a title `CustomBadge` (spec fix).** A badge sits beside the `Expanded` title as its own
  min-width child; its inner `Text` does not wrap, so a badge carrying a word or an amount overflows the row at 320 dp —
  the English «invoices» even at 1.3× — no matter how the title ellipsizes. The count and the split are therefore
  wrapping caption lines (`subtitle` + `meta`), both of which the kit lets grow onto a second line. Measured safe at
  320 × {1.3×, 2×} in both languages. `AppListTile`'s `title`, `subtitle`, `meta` and `trailing` are its existing slots
  (no kit change).
- **Quiet day:** «0 فاتورة», «كاش 0 · آجل 0», total «0» — reads clean.

**Touches:** `home_state.dart` (`todaySalesCount`, `todayCash`, `todayDebt` on `HomeLoaded`), `home_cubit.dart`
(`_emitLoaded` derives them from `_todaySales`), `home_view.dart`. Strings: `homeTodaySoFar`, `homeCashDebt`;
`invoiceCount` (reused).

### D3 — «أكتر ناس عليهم فلوس»: the top three debtors

`HomeCubit` already watches `_debtors` (`List<Statement>`), and `watchDebtors()` returns them **already sorted by what
they owe**, largest first (`_byDebtThenName`: remaining desc, then name, then id). So the top three are
`_debtors.take(3)`; no sort, no new read.

- **A short list under the debts tile, not a fourth card (my call, the issue's offered option).** A `DividedList` with
  `header: SectionHeader(title: homeTopDebtors)` and one `AppListTile` per top debtor, placed directly after the two
  tiles so it reads as the debts tile expanded. It is the only new surface the four blocks add.
- **Each row:** `title: statement.customer.name`, `trailing: MoneyText(statement.remaining, size: sm, tone:
  AppTone.danger)`, `onTap: () => context.push(AppRoutes.customerStatementPath, extra: statement.customer.id)` — the
  same call the debts tab's `DebtorTile` makes. Name and amount only: lighter than `DebtorTile` (no phone badge, no
  subtitle), because home is a teaser and the debts tab carries the detail (my call).
- **No `DebtorTile` reuse:** across features only models, repositories and `<name>_text.dart` helpers may be imported
  (architecture.md); `DebtorTile` is a debts view widget. Home builds its own `AppListTile`s, as `LowStockCard` builds
  its own rows from `ProductText`. Home may still import `StatementText` from `debt_text.dart` if a subtitle is ever
  wanted; this spec does not.
- **No «عرض الكل» (my call).** «تسجيل دفعة» already lands on the debts tab, which lists every debtor; a second path
  would be noise, and the debts tile already shows the count.
- **Hidden when there is no debtor**, as `LowStockCard` hides when nothing is low; the debts tile then reads «مفيش
  ديون» (home D8).

**Touches:** `home_state.dart` (`List<Statement> topDebtors` on `HomeLoaded`, from `_debtors.take(3)`),
`home_cubit.dart`, `home_view.dart` (the new `view/widgets/top_debtors_card.dart`, a `DividedList` with a
`SectionHeader` title and one `AppListTile` per debtor, built like `low_stock_card.dart`). Strings: `homeTopDebtors`.

### D4 — «الشهر ده مقابل اللي فات»: watched, partitioned from one range

This month's net next to last month's, with the difference. Two watched streams, one partition.

- **Watch, not one-shot (code wins over the task's "on `getProfit`").** `getProfit` is a one-shot `Future`; home stays
  alive in the `IndexedStack`, so a one-shot this-month figure goes stale after any sale (profits D2), and — the
  stronger reason — **a one-shot last-month figure would never refresh**, because home's Cubit never re-watches, so a
  backup restore (which re-runs every watcher through `markTablesUpdated`) would leave the old database's last month on
  screen. So both months come from live streams.
- **One pair of streams over two months, then partition (my call).** `_watchMonths(today)` subscribes
  `salesRepository.watchPeriodSales(lastStart, nextStart)` and `watchPeriodExpenses(lastStart, nextStart)`, holding
  `_monthSales` and `_monthExpenses`. `_emitLoaded` partitions each list at `thisStart` (stored on the Cubit, **not**
  read from `state.today`): a sale with `createdAt` before `thisStart` is last month's, otherwise this month's; an
  expense splits the same way on `spentAt`. Two `Profit` objects give `monthNet` and `lastMonthNet`. One range is two
  subscriptions, not four, and one re-fold; the boundaries are first-instant local, so a sale at 23:59:59 on the last
  of a month counts in that month (the repo's `_between` convention, profits D3).
  - `thisStart = ProfitPeriod.month.startOf(today)`, `lastStart = ProfitPeriod.month.shift(thisStart, -1)`, `nextStart
    = ProfitPeriod.month.shift(thisStart, 1)` (D7). `DateTime(y, 0)` normalises to December, `DateTime(y, 13)` to
    January.
- **The figures (D5):** one non-tappable `AppListTile` — `title: homeMonthVsLast` «الشهر ده مقابل اللي فات» (the longest
  of the three titles, `Expanded` with `maxLines: 2` + ellipsis); `subtitle:` the **difference worded, never a minus**:
  `d = monthNet − lastMonthNet`, `homeMonthUp(money)` when `d > 0`, `homeMonthDown(money)` when `d < 0` (the absolute),
  `homeMonthSame` when equal (my call, following #27's loss-wording rule: never a bare minus). The delta reads in the
  plain caption colour, not a tone: a smaller-but-still-profit month is a decline, not a loss, so it is not `danger` —
  `danger` stays reserved for an actual loss (#27; widgets.md tones a loss `danger`). A `meta:` caption
  `Text(homeLastMonth(net))` = «الشهر اللي فات {net}» sits under it, where a losing last month is composed
  «{profitsLoss} {abs}» inline as #27 composes its loss, never a raw minus. Trailing: this month's net with #27's exact
  idiom — `MoneyText(loss ? -monthNet : monthNet, size: sm, tone: loss ? AppTone.danger : null)`; the net-profit row
  right above it in the same card teaches the red-means-loss reading.
  - **Not a title `CustomBadge` (spec fix, same reason as D2).** The delta carries an amount, and an amount badge
    overflows the row at 320 dp × 2× (and «Same as last month» even at 1.3×), because the badge's `Text` does not wrap.
    As a wrapping `subtitle` line it is safe — measured at 320 × {1.3×, 2×} in both languages. The this-month net stays
    in the trailing `MoneyText`, aligned under #27's net so the red-means-loss reading carries.
- **Refresh:** `_watchMonths` hooks into `refreshDay`'s existing `newMonth` branch, beside `_watchCustomers`, and
  clears its two held lists on every swap, as `_watchDay` does, so no frame mixes two months. **No new guard:**
  `_emitLoaded`'s `_day != state.today` early return already covers a month roll-over, since a new month is always a
  new day (my call).
- **The plain reading (my call):** month-to-date against all of last month. Flagged: early in a month the difference
  always reads as a drop, because a few days face a whole month.

**Touches:** `home_state.dart` (`Money monthNet`, `Money lastMonthNet` on `HomeLoaded`), `home_cubit.dart`
(`_watchMonths`, two subscriptions, `_monthSales`/`_monthExpenses`/`_thisStart` held fields, the partition in
`_emitLoaded`, `close()`), `home_view.dart`, `profit_period.dart` (imported, D7). Strings: `homeMonthVsLast`,
`homeLastMonth`, `homeMonthUp`, `homeMonthDown`, `homeMonthSame`; `profitsLoss` (reused).

### D5 — Layout: fold into the existing card, add one list

The issue's Out bars a fourth card and bars moving the hero, the tiles, the debts figures or «قرب يخلص». So the four
blocks integrate rather than stack:

`_HomeBody` (one `SingleChildScrollView`, `Column(stretch, spacing: s12)`):

1. **Quick actions** — the two-button `Row` (D1). Not a card.
2. **The two tiles** — `IntrinsicHeight` + `Row`, Debts then Customers, unchanged (home D8).
3. **Top debtors** — the `DividedList` of D3, only when `topDebtors` is not empty. The one new surface, under the
   debts tile.
4. **The day-and-month card** — #27's one `DividedList`, now three rows, so no new card is born:
   - **«النهارده لحد دلوقتي»** (D2) — non-tappable.
   - **«صافي ربح النهارده» / «خسارة النهارده»** (#27 D7) — **kept byte-identical**, tappable to `/profits`, with its
     chevron.
   - **«الشهر ده مقابل اللي فات»** (D4) — non-tappable.
5. **«قرب يخلص»** — `LowStockCard`, unchanged (home D4), still last.

A non-tappable `AppListTile` (no `onTap`) renders without a chevron and without button semantics, so its `MoneyText`
trailing keeps its own semantics node (findable by label); #27's tappable row is `MergeSemantics`-wrapped, so its
amount is read through the merged node (its test is unchanged). Keeping #27's row identical means its `home_view`
assertions pass; the sibling rows only add to the counts the router and view tests make (Testing).

### D6 — `HomeLoaded` holds derived values, and `refreshDay` carries them all

`HomeLoaded` gains, beside `today`, `debt`, `debtors`, `customers`, `profit`, `lowStock`: `List<Statement> topDebtors`,
`int todaySalesCount`, `Money todayCash`, `Money todayDebt`, `Money monthNet`, `Money lastMonthNet`.

- **Derived, not raw (my call).** The state holds the counts and `Money` totals, never the sales lists, so when the
  sales stream re-delivers after a collection (only `paid` changed) `Equatable` drops that re-emit — the split and the
  nets do not change. `topDebtors` holds `Statement`s, so a payment that changes a top debtor's remaining re-emits the
  list with new content; a payment to a non-top debtor leaves `topDebtors` `Equatable`-equal, so although the body still
  rebuilds (its `debt` total changed — and the `debtors` count too, if the payment cleared them — repainting the debts
  tile), the top-debtors list rebuilds with identical content and shows no change.
- **The six new `HomeLoaded` fields are `required` (no default).** A required field makes a missing one in the
  `refreshDay` arm a compile error, not a block silently blanked across midnight — exactly the bug class #27's review
  caught. "Widen, don't break" means adding fields and renaming none, not defaulting them.
- **`refreshDay` rebuilds `HomeLoaded` field by field** (home D7), so it must carry every new field from `current.*`,
  passing `current.topDebtors` through as the **same instance** — `buildWhen` compares lists by identity (as it already
  does for `lowStock`), so the same instance keeps the top-debtors list from a needless repaint on a date-only change.
- `_emitLoaded` now waits for seven held values (products, debtors, customers, today-sales, today-expenses,
  month-sales, month-expenses); any `null` returns. `_fail` clears all of them; `close()` cancels all of them. The
  existing `_day != state.today` guard is unchanged.

### D7 — The month boundaries come from `ProfitPeriod` (a new, sanctioned edge)

Home computes the two month ranges with `ProfitPeriod.month.startOf` / `.shift` (D4), so home's "this month" is the
**same month** the profits screen and the Excel file use (profits' one-computation goal). This adds `home → profits`
(a model import, which architecture.md allows across features), **superseding** architecture.md's two lines "nothing
imports home, export or profits" and "Home pushes `/profits` by its path and imports nothing from profits", and the
profits spec's "Neither imports profits" (D3 there). Only `home → profits` for one `enum` changes; the router and DI
still import profits as before, nothing imports home, and home still imports no profits view or view-model. The task
asks to reuse the range and not reinvent it. Flagged in Rules and docs.

The alternative — computing `DateTime(y, m − 1)`, `(y, m)`, `(y, m + 1)` inline, as `_watchDay` computes its day — was
rejected: it would duplicate the month definition that already lives on `ProfitPeriod`, and the task says reuse it.

## Base (`lib/core/`, `lib/app/`)

None. No kit widget, no route, no `AppFormat` entry is added or changed; `AppRoutes` is read only. Home composes
`CustomElevatedButton`, `DividedList`, `SectionHeader`, `AppListTile` and `MoneyText` as they are. (The folded rows drop
the title `CustomBadge` the first draft used — it overflowed at 320 dp; the count and the delta are wrapping caption
lines instead, D2/D4.)

### Kit changes

None.

## Data outside home

None. Block 2 reuses `_todaySales` (profits D7). Block 3 reuses `DebtsRepository.watchDebtors()` (already by-debt
sorted). Block 4 reuses `SalesRepository.watchPeriodSales` / `watchPeriodExpenses` (profits D2) over a two-month
range. `CostedSale`, `Expense`, `Profit`, `Statement` and `ProfitPeriod` are read as they are.

## Home (01)

Files: `lib/features/home/view_model/home_state.dart`, `view_model/home_cubit.dart`, `view/home_view.dart`
(`_HomeBody`), and one new `view/widgets/top_debtors_card.dart` (the D3 list; the two folded rows live inline in
`_HomeBody` beside #27's, as #27's row does).

**`HomeCubit`** gains two subscriptions (`_monthSalesSubscription`, `_monthExpensesSubscription`), three held fields
(`_monthSales`, `_monthExpenses`, `_thisStart`), and `_watchMonths(today)` (new first, then cancel; clears the two
lists), called from `watch()` and from `refreshDay`'s `newMonth` branch. `_emitLoaded` folds the day split, the top
three debtors, and the two month nets (D2, D3, D4). `watch()`, `_fail` and `close()` cover all seven streams (D6).

**`HomeView`** keeps the hero selectors and the `buildWhen` (which already rebuilds on `today`, `debt`, `debtors`,
`customers`, `profit`, `lowStock`); it gains `previous.topDebtors != current.topDebtors`, `... todaySalesCount`,
`... todayCash`, `... todayDebt`, `... monthNet`, `... lastMonthNet`, so a changed block repaints and a no-op
collection does not. `_HomeBody` composes the five items of D5.

## Strings

New keys, each with its `@description` in `app_ar.arb` (the template) and its translation in `app_en.arb` only
(localization.md); money placeholders are preformatted `String`s, as `salePaidLine`'s are (8 keys). Block 1 adds none —
`newSale` and `recordPayment` already exist. Placed in one block right after #18's home block, which ends at
`lowStockFooter`, not at the end (my call, as profits did); #27's `homeProfit`/`homeLoss` sit in a separate later block
by `profitsLoss`:

| Key | Arabic | English |
|---|---|---|
| `homeTopDebtors` | أكتر ناس عليهم فلوس | Who owes the most |
| `homeTodaySoFar` | النهارده لحد دلوقتي | Today so far |
| `homeCashDebt` | كاش {cash} · آجل {debt} | Cash {cash} · Deferred {debt} |
| `homeMonthVsLast` | الشهر ده مقابل اللي فات | This month vs last |
| `homeLastMonth` | الشهر اللي فات {net} | Last month {net} |
| `homeMonthUp` | أكتر بـ {amount} | Up {amount} |
| `homeMonthDown` | أقل بـ {amount} | Down {amount} |
| `homeMonthSame` | زي اللي فات | Same as last month |

`cash`, `debt`, `net` and `amount` are `String`s: preformatted money without «ج.م», as
`salePaidLine`/`profitsDayLine` pass them. `homeLastMonth`'s `{net}` is composed in the view — a plain figure, or
«{profitsLoss} {abs}» for a losing month, never a raw minus.

**Reused:** `newSale` and `recordPayment` (D1, the buttons); `invoiceCount` (D2, the count line); `profitsLoss`
(«خسارة», D4, the last-month and this-month loss wording); `currencySymbol` and `moneySemantics` (through `MoneyText`);
`retry`, `genericError` and `databaseError` (through `Failure.localized`). The كاش/آجل words are inlined in
`homeCashDebt` rather than reusing `saleBadgeCash`/`saleBadgeDebt`, because one ICU message with the «·» separator
reads better than two composed badges (my call); the inlined words copy the badges' vocabulary exactly — «كاش»/«آجل»
in Arabic, «Cash»/«Deferred» in English — so home and 02 read the same (not «Credit», which the badge never uses).

## Rules and docs

| File | Change |
|---|---|
| `CLAUDE.md` | Built: home now also shows quick actions, today's كاش/آجل split, the top three debtors and this-month-vs-last; `HomeCubit` watches seven streams and imports `ProfitPeriod`. The issue list gains #34 |
| `architecture.md` | Imports: add `home → profits` for `ProfitPeriod` (a model) to the import-graph line, **superseding** "nothing imports home, export or profits" and "Home … imports nothing from profits"; nothing imports home still. `HomeCubit` watches seven streams |
| `state-management-patterns.md` | `HomeCubit` now waits for seven streams; a new month swaps the two month streams (clearing their held lists) in the same `newMonth` branch as the customer count; the two-month range is partitioned at the stored month start, never `state.today` |
| `routing-and-navigation.md` | Navigation from home: «بيع جديد» `push('/new-sale')`; «تسجيل دفعة» and the debtor rows reach the debts tab / a statement (`go('/debts')`, `push('/customer-statement', extra: id)`) |
| `docs/superpowers/specs/2026-10-17-profits-design.md` | One line under D3 and D7: since #34, home imports `ProfitPeriod.month` for its month comparison, and `_todaySales` also feeds the day's كاش/آجل split |
| `docs/superpowers/specs/2026-10-09-home-design.md` | One line under Out and D7: #34 adds quick actions, the day split, the top debtors and the month comparison, folded into the existing card and one list |

## Testing

Test paths mirror `lib/`. `MockProductsRepository`, `MockSalesRepository` and `MockDebtsRepository` are in
`test/support/`; `sampleCostedSale` (profits), `sampleStatement`/`sampleCustomer` (debts) and `sampleProduct`
(products) exist. `sampleToday` is 2026-09-25 (a Friday). The home cubit test already keys the day's
`watchPeriodSales`/`watchPeriodExpenses` controllers by range start (profits D7); the month's two subscriptions use the
**same** two mocked methods, keyed by `lastStart` (Aug 1 for the September clocks, Sep 1 after the October roll-over),
which can never collide with the day's `today` key — so `deliver`/`loadOn` reach the month streams through the existing
`day:` parameter (passing the month's start) and deliver empty month lists on load.

- `_loaded` (the view test) gains the six new fields with `topDebtors = const []`, the counts `0` and `Money.zero`.
- `_home` (the cubit test) gains them too, but its `topDebtors` default is **the first three of the delivered debtors**
  (`_owing.take(3)`), not `const []`, because every `loadOn`/`deliver` feeds the six-debtor `_owing`; the day split and
  the two nets default to `0`/`Money.zero` because `loadOn` delivers empty day and month lists.

A `MoneyText` inside a tappable (merged) row is read through the merged node; inside a non-tappable row it keeps its
own node, so block 2's total and block 4's net are found by `find.bySemanticsLabel('… جنيه')`, #27's by the merged node.
Because those two non-tappable amounts carry their own nodes, a label the debt tile also shows is no longer unique: on a
quiet home `bySemanticsLabel('0 جنيه')` matches **three** nodes (debt tile, day total, this-month net) and `find.text('0')`
**five** (those three plus the customers count and #27's net); after the one آجل sale `bySemanticsLabel('950 جنيه')`
matches **two** (debt tile and day total — the top-debtor row is merged). Tests that need one amount scope by its row (its
composed `subtitle`/`meta` text is unique) rather than by the shared label.

| Test | Asserts |
|---|---|
| `test/features/home/view_model/home_cubit_test.dart` (extended) | Loaded now waits for seven streams (six delivered stays Loading). `todaySalesCount`, `todayCash`, `todayDebt` from `_todaySales`: a كاش and an آجل sale split by `isDebt`, a part-paid آجل sale's full total under آجل, count over both; re-delivering the sales stream after a collection on an آجل sale (only `paid` changed) emits no new `HomeLoaded`, because the split and nets are equal (the debtors stream, re-delivered, is what re-emits a real collection). `topDebtors` = the first three of `watchDebtors()`'s order, and fewer than three when so; a payment reordering the top three re-emits. `monthNet`/`lastMonthNet` from one two-month stream pair partitioned at the month start: a sale at the last of last month 23:59:59 counts last month, one at 00:00 on the first counts this month; `watchPeriodSales`/`watchPeriodExpenses` are subscribed with `[lastStart, nextStart)`. `refreshDay`: same day emits nothing; a new day in the month keeps the month streams; a new month re-subscribes both month streams (and customers), clears their lists, and the re-emitted `HomeLoaded` carries every field (topDebtors, split, nets) until the new month delivers. A `Left` on either month stream → Error; retry re-subscribes all seven. `close()` cancels all seven |
| `test/features/home/view/widgets/top_debtors_card_test.dart` (new) | The header «أكتر ناس عليهم فلوس»; one row per top debtor with the name and the remaining in danger; a row tap pushes `/customer-statement` with `customer.id` (stub router through `testRouterApp`); no phone badge, no subtitle; ar and en, `expectMeetsGuidelines` |
| `test/features/home/view/home_view_test.dart` (extended) | `_loaded` gains the six fields (defaults in Testing above). Quick actions: «بيع جديد» pushes `/new-sale`, «تسجيل دفعة» goes to `/debts` (stub router), and the quick-action `Row` is the body's first child — the existing «the hero takes the top inset once» test now measures the `Row`'s top (not `MetricTile.first`) at header bottom + `s12`, with the tiles below it. The quiet-home «no debtor» test scopes its `0`-colour check to the debt tile's `MoneyText` (or uses non-zero day/month figures), because `find.text('0')` now also matches the day total and the this-month net. «النهارده لحد دلوقتي» shows the count line «{n} فاتورة», the «كاش x · آجل y» meta, and the total (`bySemanticsLabel`, with the day total non-zero so its node is unique); a quiet day reads «0 فاتورة», «كاش 0 · آجل 0», «0». #27's net row stays tappable to `/profits`. «الشهر ده مقابل اللي فات»: the trailing this-month net, the «الشهر اللي فات {n}» meta, and the delta line «أكتر بـ d» / «أقل بـ d» / «زي اللي فات» for `monthNet` above, below and equal to `lastMonthNet`; a losing month shows the absolute in danger and a losing last month reads «خسارة {abs}», neither with a minus. Top-debtors shows with debtors (a row per `topDebtor`) and is gone with none. **`buildWhen` covers every new field:** a state that differs only in `topDebtors`, only in `todaySalesCount`, only in `todayCash`/`todayDebt`, only in `monthNet` or only in `lastMonthNet` repaints the body (one small case per field — an *equal* re-emit can't be tested through a fake Cubit, which drops it before `buildWhen`). The 320 × 640 layout loop at 1.3× (both languages) pumps `_loaded` with long debtor names, large cash/debt/net figures and an **unequal** delta (never «Same as last month»): `expectMeetsGuidelines`, no overflow |
| `test/features/home/home_di_test.dart` (unchanged) | `HomeCubit` is a factory |
| `test/app/routes/app_router_test.dart` (updated) | A fresh home reads the database: quick actions navigate (`/new-sale`, the debts tab), no debtor list, zeros in every block. Update the existing quiet-home counts: `bySemanticsLabel('0 جنيه')` 1 → 3 (debt tile, day total, this-month net) and `find.text('0')` 3 → 5 (those three plus the customers count and #27's net). A آجل sale through `SalesLocalDataSource.add` then shows the day split and the month comparison via their unique composed lines («كاش 0 · آجل 950», «أكتر بـ 130») and the top-debtor row (the customer's name), rather than the now-ambiguous `bySemanticsLabel('950 جنيه')` (which matches two); a collection clears the debtor from the list and the debts tile, and leaves the day split and the month comparison lines unchanged |

Before the PR: `dart format --set-exit-if-changed lib test`, `flutter analyze`, `flutter test`. On the merged `test`
branch the user builds the debug APK, runs the whole-branch review with its report in `docs/review/`, and checks on an
Android phone in both languages: tap «بيع جديد» and «تسجيل دفعة»; sell كاش then آجل and watch the day split and the
month comparison follow; tap a top debtor; resume after midnight and after a month's end.

## Review focus

1. **The day split after a collection:** a part-paid آجل sale sits wholly under آجل, and a later collection does not
   move the split or re-emit (D2).
2. **The month boundary:** a sale at 23:59:59 on the last of last month stays in last month; one at 00:00 on the first
   is this month; the partition reads the stored month start, not `state.today` (D4).
3. **Midnight and the 1st:** resume moves the date and, on the 1st, re-subscribes both month streams and re-reads the
   top debtors and the day; no block blanks, because `refreshDay` carries every field (D6).
4. **A quiet day and a losing month:** zeros read in every block; a losing month shows the absolute in danger with the
   delta worded «أقل بـ …», never a minus (D2, D4).
5. **A backup restore:** last month updates because it is watched, not one-shot (D4).

## Risks

- **Seven streams on home.** Every sale re-runs the day join, the month join and the debtor ledger; every collection
  re-runs the ledger and the two sales joins (the `paid` subquery). One shop's volume is small (profits Risks).
- **Reading two months live** holds ~two months of costed sales in memory and re-folds them on every write; acceptable
  for one shop, and the figures are `Money`, so no-op writes drop at `Equatable`.
- **Early in a month** the comparison always reads as a drop (a few days against a whole month) — D4, flagged.
- **A screen kept on across midnight** stays on the old day until a resume, as 02 and home already do.
- **The `home → profits` edge** means a change to `ProfitPeriod.month` now also moves home's month (D7).
- **Merge on `test`:** #34 rewrites `HomeCubit`/`HomeView`/`HomeState` and adds ARB keys and a `CLAUDE.md` line; merge
  the ARB and docs by hand and rerun `flutter gen-l10n` rather than merging generated files.

## Flagged

**To the user and the design owner:**

- **Block 1 re-adds a sell affordance to home**, which note `2067:752` had moved to the Sales tab (D1).
- **«تسجيل دفعة» lands on the debts tab**, one step before the payment sheet, because no standalone payment screen
  exists (D1).
- **The day split is by sale type**: a part-paid آجل sale's full total reads as آجل, not split into the down-payment
  (D2).
- **The month comparison is month-to-date against all of last month**, so it reads as a drop early in a month (D4).
- **A better month is not green**: the delta line reads in the plain caption colour, no tone; `danger` is kept for an actual loss (D4, #27).
- **Top debtors is name-and-amount only**, lighter than the debts tab's row, with no «عرض الكل» (D3).

**Invented here (my calls):**

- «تسجيل دفعة» → the debts tab, the nearest real target (D1).
- No icon and `ButtonSize.xl` on the quick-action buttons, measured to fit 320 × {1.3×, 2×} English, so no stacked
  fallback (D1).
- The day split is by `isDebt`, not by money collected (D2).
- The top three are a short list under the debts tile, the issue's offered option, not a fourth card (D3); no
  «عرض الكل» (D3).
- One two-month stream pair, partitioned, rather than four streams or a one-shot `getProfit` (D4).
- The difference is worded «أكتر/أقل بـ …» as a plain caption line (not a badge — a badge overflows 320 dp); losses keep #27's idiom (D4).
- Home imports `ProfitPeriod` rather than reinventing the month range, superseding #27's no-import line (D7).

**Where the code steered the plan:**

- The task's "on `getProfit`" is one-shot; home is live, so block 4 watches instead — code wins (D4).
- `watchDebtors()` already sorts by debt, so "top three" is `take(3)`, no sort (D3).
- `CostedSale` carries `isDebt`, `total`, `paid` and `cost` (with `remaining`/`collected`/`profit` getters); the split
  uses `isDebt`+`total` for a collection-stable, exact partition (D2).
- A throwaway pump at 320 × {1.3×, 2×} showed a title `CustomBadge` carrying the count or the delta overflows the row
  («Same as last month» even at 1.3×), while the `ButtonSize.xl` quick-action `Row` holds; so D2/D4 moved the count and
  the delta to wrapping `subtitle`/`meta` lines, and D1 kept the plain `Row` with no fallback (spec fix).
