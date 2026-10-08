# Sales and Expenses — Design

**Date:** 2026-10-08
**Status:** Draft for review
**Issue:** #12 · branch `12-sales-the-sales-tab-new-sale-and-expenses` · PR → `main`
**Source design:** row 7 PDF ("الصف 7 · الأبسط + الآجل + سعر الصنف"), frames 02 (sales tab), 02b (new
expense), 03 (new sale), 03b (add item), 03c (stock shortage), and the rules in 10 (data model) and 11
(screen map)
**Builds on:** `2026-10-04-data-layer-and-products-design.md` (D2, D3, D7, D9) and
`docs/review/2026-10-03-row-7-widget-audit.md`

## Intent

Let the shop record a sale and the day's expenses, and see any day's invoices. Every table frame 10
draws for a sale lands here, so debts (06–07c) later adds only collections on top of it.

**Success:**

- A sale with any mix of container and litre lines saves in one transaction, and the Products tab
  shows the new stock at once.
- A آجل sale keeps the plate, the phone and the amount paid now; 02 shows it as «آجل جزئي» with
  «مدفوع · باقي».
- Adding more than the stock offers 03c; «أضِف برضه» adds the line in red, «عدّل الكمية» goes back to
  03b with its values.
- The sales tab shows today or any earlier day, live: invoices, three metrics and expenses. Expenses
  are added, edited and deleted from 02b.
- `flutter analyze` and `flutter test` are clean, CI is green, and the app runs on an Android phone in
  both languages.

## Scope

**In:** six tables and the sale transaction; `stockAfter`; the sales model, data source, repository and
four Cubits; the sales tab (02), the expense sheet (02b), the new-sale screen (03), the add-item sheet
(03b) and the shortage sheet (03c); the kit changes those frames need; three `ProductText`
additions (D9); `Money * int`;
`AppFormat.time`; `FieldError.tooLarge`; strings in both languages; rule and doc updates; tests.

**Out:** the invoice (08) and its packages; debts and collections (06, 07, 07b, 07c); home (01);
settings (09) and the `settings` table; profits (12) and `profit_entries`; editing or voiding a saved
sale; restock and recount (no frame); `AppListTile(showChevron:)`; indexes.

## Decisions

### D1 — Sales and expenses now, the invoice next

The user chose frames 02, 02b, 03, 03b and 03c over adding 08 now. 08 only reads a saved sale, so it
splits off cleanly. Until it lands, 03's button reads «حفظ الفاتورة» (not «حفظ وإصدار الفاتورة»),
saving returns to 02, and 02's invoice rows do not open anything.

### D2 — Six tables; no `profit_entries`, no `settings`, no indexes

`profit_entries` holds sums that `sale_lines` already carries (`unit_price`, `cost_snapshot`) and has
no `sale_id`, yet frame 12 lists profit per invoice; 12 computes it from `sale_lines` when the export
is built. `settings` waits for 09. One shop's volume needs no index, and before the first release an
index is free to add later.

### D3 — A cash sale writes no payment rows

Only a آجل sale with something paid now writes a `payments` row (`source = 'sale'`) and one
`payment_allocations` row for the same sale (frame 10, rule 2). An invoice's remaining amount is
`is_debt ? total − Σ allocations : 0`, computed when read and never stored (rule 1). A cash sale
adds no payment rows, so 07c's payment history will need no source filter.

### D4 — Prices and cost per unit; litres in millilitres

`list_price`, `unit_price` and `cost_snapshot` are per container or per litre, as 03b prints «سعر
الجركن 900» and 08 prints «السعر 900». `qty` is a count for a container line and millilitres for a
litre line (frame 10: «عدد أو مللي»). A litre's cost is `cost × 1000 / size_ml`, rounded to the
piaster. Quantities step by whole units, as drawn; storing millilitres leaves 0.5 L possible later
without a schema change.

A line total is `unit_price × qty` for containers and `unit_price × qty ~/ 1000` for litres, exact for
whole litres.

### D5 — A litre sale opens sealed containers

The user chose this. A container line takes `qty` from `sealed_qty`. A litre line takes from
`loose_ml`; when that is short and sealed containers exist, it opens just enough of them
(`ceil(missing / size_ml)`, at most the sealed count) into loose before subtracting. Whatever is still
missing makes the stock negative, which frame 11 allows («المخزون بيروح بالسالب»). Frame 04's «لتر بس»
Shell Helix with «6 جركن · 1 لتر سايب» only works this way: without it a litre-only product's sealed
count could never fall.

One pure function, `stockAfter`, applies a line to a stock. The transaction uses it on the product row
it reads; 03c and the red line card use it over the invoice's earlier lines for the same product, so
the screen and the saved stock always agree.

### D6 — A customer's name is their identity

The user chose this. A typed name that matches an existing customer under `SearchText.fold` reuses
that customer; a second person with the same name must be typed differently. One person's debt stays
on one row in 06. Picking or matching a customer fills an empty phone field with their phone, and
losing the match clears a phone filled that way unless it was edited. A non-empty phone on a آجل sale
is saved on the customer; a كاش sale's draft carries no phone, plate or payment.

### D7 — One Cubit per screen and per form sheet

The user chose this over sheets with local state or a parent Cubit owning them. `SalesCubit` (02),
`NewSaleCubit` (03), `SaleLineCubit` (03b) and `ExpenseCubit` (02b) each hold one form or list, shaped
like `ProductsCubit` and `NewProductCubit`. One `SalesLocalDataSource` and one `SalesRepository`
serve all four, as wakil's crm data source serves contacts and deals. A sheet launcher creates its
sheet's Cubit, which makes the launcher a `BlocProvider` boundary like a route builder.

### D8 — Confirm-then-continue with a status

03c is the first caller of the confirm-then-continue pattern. `NewSaleState` is one form class, so the
confirmation is a status (`confirmShortage`) carrying the pending line, not a sealed variant;
`cancelShortage()` returns to `editing` so an equal confirmation can fire again.
`state-management-patterns.md` says so.

### D9 — Sales imports Products

`NewSaleCubit` takes `ProductsRepository` and reads products with `getAll()`. Sales imports `Product`,
`SaleMode` and `ProductText`, the way wakil's crm and properties import each other. `ProductText`
gains what 03, 03b and 03c draw, so no product wording is copied into sales:

- `sizedTitle(l10n)` — the name, or brand and grade, always followed by the size («Mobil Super 5W-30 —
  4 لتر»), through the existing `productAutoName`; every sales line, picker and sheet shows it;
- a public `countsBottles` (the جركن/عبوة rule);
- `stockLine(l10n, [stock])`, taking an optional `({int sealedQty, int looseMl})` from `stockAfter`
  so 03b can print the stock left after the invoice's earlier lines.

The sale transaction writes the `products` stock columns itself, because the update must be inside the
sale's transaction. Sales owns `Customer`; debts will import it.

### D10 — Frame choices settled here

- **«#»:** invoice numbers show without it («فاتورة 1065»), as the kit spec decided and the gallery
  shows. The number is `sales.id`, starting at 1.
- **Tones:** آجل is amber everywhere on screen (the kit's tone table), and «حذف» is an outlined button,
  not red: the frames give it no colour, and red marks errors here.
- **Badges** come from the current allocations: «كاش» (info) for a cash sale; «آجل» (warning) with
  nothing paid; «آجل جزئي» (warning) and «مدفوع X · باقي Y» when partly paid. A paid-off invoice's
  badge («خالصة», success) arrives with collections (07b).
- **Defaults:** payment method كاش; «المدفوع دلوقتي» 0; a new line's quantity 1 and its price the list
  price.
- **A sale is always now**, even when 02 shows an earlier day; an expense is saved on the shown day at
  the current clock time, and editing keeps its time.
- **Search** covers the shown day's invoices only, in memory.
- **«إلغاء» and back** on 03 both discard without asking.
- **Multiplication lines keep the digit** («2 جركن × 900»); counts use ICU plurals («فاتورتين»).

### D11 — The schema stays at version 1

As D2 of the data-layer spec set, until the first release. A phone that ran #6 has a version-1
database without the new tables; clear the app's data once.

## Base (`lib/core/`)

- **`Money`** gains `operator *(int)`.
- **`AppFormat.time(DateTime, languageCode)`** — «3:40 م», «11:10 ص».
- **`FieldError.tooLarge`** — «لازم يكون أقل من الإجمالي».
- **Tables** in `lib/core/database/tables/`, one file each, row classes named `…Row`; enums as text
  with a `CHECK`; dates as Drift `DateTime`:

  | Table | Columns |
  |---|---|
  | `customers` | `id`, `name`, `phone?` |
  | `sales` | `id`, `customer_id → customers`, `created_at`, `total`, `is_debt`, `plate?`; `CHECK (is_debt = 0 OR plate IS NOT NULL)` |
  | `sale_lines` | `id`, `sale_id → sales`, `product_id → products`, `unit IN ('whole','liter')`, `qty > 0`, `list_price`, `unit_price > 0`, `cost_snapshot` |
  | `payments` | `id`, `customer_id → customers`, `amount > 0`, `created_at`, `source IN ('sale','collection')` |
  | `payment_allocations` | `id`, `payment_id → payments`, `sale_id → sales`, `amount > 0` |
  | `expenses` | `id`, `spent_at`, `amount > 0`, `title?` |

  `AppDatabase` lists all seven tables; `app_database.g.dart` is regenerated and committed.

### Kit changes

Each gets its `widgets.md` line, a gallery entry and a test.

| Change | Frames |
|---|---|
| `CustomTextInput`/`CustomNumericInput(emphasized:)` — a large bold value in a taller field | 02b amount, 03b price |
| `CustomNumericInput` groups whole numbers with commas while typing, keeping the caret after the same digit; one parse helper drops the commas, and `NewProductCubit` switches to it | 03 «1,000» |
| `FormFooter(caption:)` — a line above the primary button | 03 «وفّر 100 ج.م» |
| `CustomElevatedButton`'s text variant honours `tone` | 03 grey «إلغاء» |
| `CustomIconButton`'s outlined style draws its icon in its tone's colour; the app bar's back button keeps its current look | 03 blue pencil |
| `MetricTile` draws money on one line, amount and «ج.م» at one size, behind a flag | 02 metrics |
| `QuantityStepper(framed:)` — bordered, and stretches to fill its slot | 03b |

## Sales data (`lib/features/sales/`)

- **`model/`**
  - `Customer(id, name, phone?)`.
  - `enum LineUnit { whole, liter }` — not `SaleMode`, which also has `both`.
  - `SaleLine(product, unit, qty, listPrice, unitPrice)` with `total`, `listTotal`, `discount` (per
    unit) and `unitCost` (D4).
  - `SaleDraft(customerId?, customerName, phone?, isDebt, plate?, paidNow, lines)` with `total`.
  - `SaleSummary(id, customerName, createdAt, total, isDebt, plate?, paid, lineCount)` with
    `remaining`.
  - `Expense(id, spentAt, amount, title?)` and `ExpenseDraft(spentAt, amount, title?)`.
  - `stock.dart`: `stockAfter(...)` (D5), returning `({int sealedQty, int looseMl})`, and
    `shortageFor(line, earlierLines)`, returning `Shortage(line, requested, available, after)` in the
    line's unit, or null when the stock covers it. `after` is what `stockAfter` leaves for that unit
    once the earlier lines of the same product are applied in order, and `available = requested +
    after`, so a litre line counts the sealed litres it may open; a stock already negative reads as a
    negative «المتاح».
- **`data/sales_local_data_source.dart`** — `SalesLocalDataSource({required this.db})`:
  - `watchDay(DateTime day)` — the day's sales, newest first (`created_at DESC, id DESC`), each with
    its customer name, paid (Σ allocations) and line count, in one query with correlated subqueries
    (a join across lines and allocations would multiply rows).
  - `watchExpenses(DateTime day)` — oldest first (`spent_at, id`).
  - `getCustomers()` — by name.
  - `recentExpenseTitles()` — the four most recent distinct non-empty titles.
  - `add(SaleDraft)` — one `db.transaction`:
    1. insert the customer when `customerId` is null; otherwise, on a آجل sale, save a non-empty
       phone on it;
    2. insert the sale (`created_at` now) and its lines with `cost_snapshot`;
    3. for each line, read the product row, apply `stockAfter`, write `sealed_qty` and `loose_ml`;
    4. on a آجل sale with `paidNow > 0`, insert the payment and its allocation.

    Returns the sale id.
  - `addExpense(ExpenseDraft)`, `updateExpense(int id, ExpenseDraft)`, `deleteExpense(int id)`.
  - A day is `[DateTime(y, m, d), DateTime(y, m, d + 1))` in local time, never `+ 24 h`. Throws;
    never catches.
- **`view/widgets/sale_text.dart`** — the quantity texts («2 جركن × 900», «6 لتر سايب × 215») and the
  badge choice (D10), beside `ProductText` in the way Products keeps its wording.
- **`data/sales_repository.dart`** — `SalesRepository({required this.local})`: the same methods, each
  one `guard()` or `guardStream()`.
- **`sales_di.dart`** — `initSales()`, called after `initProducts()`: the data source and repository
  as lazy singletons, the four Cubits as factories.

## Sales tab (02)

`SalesView`, created at its branch as
`BlocProvider(create: (_) => sl<SalesCubit>()..watch(), child: const SalesView())`.

- `AppScaffold(title: المبيعات)`, actions «+ مصروف» (ghost, opens 02b for the shown day) and «+ بيع
  جديد» (filled, pushes `AppRoutes.newSalePath`).
- The search bar and `DayNavigator` render in every state from `state.day`; only the content below
  them switches on loading, loaded and error. On `SalesLoaded` the metrics and the expenses section
  always show.
- `AppSearchBar` «ابحث باسم العميل أو رقم الفاتورة أو اللوحة», pinned above the content, matching the
  folded customer name, the invoice number and the plate.
- **`DayNavigator(day, isToday, onPrevious, onNext)`** (`view/widgets/`): a card with the previous
  arrow (`AppIcons.back`) at the start and the next arrow (`AppIcons.forward`) at the end, disabled on
  today. The title is «النهارده», «امبارح» or the day and month («23 سبتمبر»); the full date sits under
  it.
- **Metrics:** «إجمالي اليوم» (the day's invoiced total), «مصروفات» (danger), «آجل» (warning, a count:
  «فاتورتين»), over the whole day whatever the search.
- **«الفواتير · N»** and a `DividedList` of **`SaleTile(sale)`** on `AppListTile`: the customer name,
  the badge (D10), «فاتورة 1065 · 3:40 م», the amber «مدفوع 1,000 · باقي 2,090» line when partly
  paid, and «صنفين» with the bold total. No tap. N counts the invoices shown (the matches while
  searching). A day with no sales shows `CustomEmptyView` («مفيش فواتير في اليوم ده») and no matches
  show the no-results view, each in place of the header and its list only.
- **«مصروفات اليوم · N»** with «الإجمالي» and the red total at the end; rows show the title (or
  «مصروف»), the time and the red amount, and open 02b in edit mode. Hidden when the day has none.
- A sheet's outcome shows «اتسجل المصروف» or «اتمسح المصروف».

**`SalesCubit({required this.repository})`** — `watch()` subscribes to `watchDay` and `watchExpenses`
for the selected day (today at first), swapping both subscriptions as `ProductsCubit.watch()` does;
`previousDay()`; `nextDay()` (nothing on today); `search(query)`; `close()` cancels both. Every state
carries `day`: `SalesLoading(day)` (also after a day change), `SalesLoaded(day, sales, matches,
expenses, query)` once both streams have delivered for that day, with the metrics as getters over
`sales`, and `SalesError(day, failure)`, whose retry calls `watch()`.

## Expense sheet (02b)

`Future<ExpenseOutcome?> showExpenseSheet(context, {required DateTime day, Expense? expense})` creates
`sl<ExpenseCubit>()..start(day, expense)` and returns `saved`, `deleted` or null.

- Header «مصروف جديد», or «تعديل المصروف»; subtitle «الجمعة 25 سبتمبر 2026 · بيتسجل على اليوم
  المعروض».
- «المبلغ *» — `CustomNumericInput(emphasized: true, suffix: ج.م, allowDecimal: false)`.
- «الوصف» (optional) and, when there are any, `ChoiceChips` «اتكتب قبل كده» over the recent titles,
  selecting the one that equals the field; the helper «لو الوصف فاضي هيتسجل «مصروف»».
- Footer «حفظ المصروف»; in edit mode «حفظ التعديل» and an outlined «حذف», with no confirmation. A
  `BlocListener` pops with the outcome, or shows the localized failure and stays.

**`ExpenseCubit({required this.repository})`** — `start(day, [expense])` seeds the fields and loads the
recent titles (a failed read leaves the chips out); `amountChanged`, `titleChanged`, `submit()`,
`delete()`. One `ExpenseState(amount, title, titles, errors, editing, status, failure)` with
`ExpenseStatus { editing, inProgress, saved, deleted, failed }`. The amount is required, whole pounds,
above 0. A new expense's `spent_at` is the shown day at the current clock time.

## New sale (03)

A root route, `AppRoutes.newSalePath = '/new-sale'`, covering the tab bar; created as
`BlocProvider(create: (_) => sl<NewSaleCubit>()..start(), child: const NewSaleView())`. The State owns
the text controllers and calls the Cubit's setters. Where a Cubit sets a field's text (the phone a
match fills here; 03b's price on `productSelected`, `unitChanged` and `resetPrice()`), a
`BlocListener` on that value writes `controller.text` when it differs, grouped like typed input; the
setters ignore an unchanged value, so nothing echoes back.

- `AppScaffold(title: بيع جديد)` with the back button and a grey text «إلغاء» that pops.
- Loading shows a spinner; a failed read shows `CustomErrorView` with retry (`start()`), unlike 05,
  which ignores it.
- **Card 1:** «اسم العميل *» — `AppAutocompleteField<Customer>` with `AppIcons.customers`, matching
  folded names.
- **Card 2:** «الأصناف · N» with a text «+ إضافة صنف» that opens 03b; under it, an error «ضيف صنف واحد
  على الأقل» after a submit with no lines. **`SaleLineCard(line, shortage, onEdit)`**: «Mobil Super
  5W-30 — 4 لتر» (`sizedTitle`), «2 جركن × 900» or «6 لتر سايب × 215», a
  **`StruckPrice`** «950» and «خصم 50» when discounted, the line total without «ج.م», and an outlined
  info-tone pencil that opens 03b with `editing: true`. With a shortage the card is danger-tinted and adds
  «المتاح 4 لتر بس · بعد البيع هيبقى سالب 2 لتر».
- **Card 3:** «طريقة الدفع» with `CustomSegmentedControl` كاش / آجل. آجل shows a warning `CalloutPanel`
  «بيانات الآجل» with two paired rows, built like 05's `row()`: «المدفوع دلوقتي» (`suffix: ج.م`, whole
  pounds, empty means 0, below the total) beside **`DeferredRemainderField`** «الباقي آجل»
  (read-only, danger tint); then «رقم اللوحة *» beside «رقم التليفون» (optional, hint «01xxxxxxxxx»).
  While the phone is empty, the amber «من غير تليفون هيبقى صعب تتابع الدين» runs under both rows.
- **Footer:** `FormFooter(leading:)` with «الأصناف 3,190 قبل الخصم» (only with a discount), «الإجمالي»
  and the total; `caption` «وفّر 100 ج.م» (only with a discount); primary «حفظ الفاتورة» with
  `AppIcons.sales`, rebuilt by a `BlocSelector` on the busy flag and the two totals.
- A `BlocListener` on `status`: `saved` → «اتحفظت الفاتورة» and pop; `failed` → the localized failure;
  `confirmShortage` → 03c.

**`NewSaleCubit({required this.repository, required this.productsRepository})`** — `start()` loads
customers and the active products; `fieldChanged(SaleField, String)`; `paymentChanged(bool isDebt)`;
`addLine(SaleLine)`, `updateLine(int, SaleLine)` and `removeLine(int)`; `confirmShortage()` and
`cancelShortage()`; `submit()`, which does nothing while a save is in progress. One
`NewSaleState(customers, products, input, isDebt, lines, errors, pending, pendingIndex, status,
failure)` with `NewSaleStatus { loading, loadFailed, editing, confirmShortage, inProgress, saved,
failed }` and getters for the matched customer, the totals and each line's shortage. A failure keeps the
input.

**Validation:** the name is required; at least one line; on آجل the plate is required and «المدفوع
دلوقتي» is a whole number from 0 to below the total (`FieldError.tooLarge` at or above it).

## Add item (03b)

`Future<SaleLineResult?> showSaleLineSheet(context, {required products, required earlierLines,
SaleLine? initial, bool editing = false})` creates `sl<SaleLineCubit>()..start(...)` and returns
`LineSaved(line)`, `LineRemoved()` or null. `initial` only prefills; `editing` alone switches the
header, the footer and «حذف». `earlierLines` are the invoice's lines before the one being added or
edited. The sheet's State owns the price controller as 03 owns its fields.

- Header «إضافة صنف», or «تعديل الصنف».
- «الصنف *» — `AppAutocompleteField<Product>` over the active products, labelled with `sizedTitle`, a
  search icon at the start and a ✕ that clears it; helper «متاح: 12 جركن · 2.5 لتر سايب», the stock
  left after the invoice's earlier lines.
- «نوع البيع» — `CustomSegmentedControl` جركن (or عبوة for 1 L or less) / لتر, only for products sold
  both ways — beside «الكمية» — `QuantityStepper(framed: true, min: 1)`, in one row of equal halves
  like 05's `row()`; without the unit control the stepper takes the whole row.
- «سعر الجركن», «سعر العبوة» or «سعر اللتر» — `CustomNumericInput(emphasized: true, suffix: ج.م)`, prefilled with
  the list price for the unit. When it differs: «السعر الأساسي» + `StruckPrice` + «رجوع للأساسي»; a
  lower price adds «خصم 50 على الجركن».
- `SummaryRow` «إجمالي الصنف» with «وفّر 100» when discounted.
- Footer «إضافة للفاتورة»; in edit mode «حفظ التعديل» and an outlined «حذف».

**`SaleLineCubit()`** — `start(products, earlierLines, [initial])`; `productSelected(Product)` picks the
first unit the product sells and its list price; `productCleared()`; `unitChanged(LineUnit)` resets the
price; `qtyChanged(int)`; `priceChanged(String)`; `resetPrice()`; `submit()` validates (product
required; price required, whole pounds, above 0) and emits the line, which the sheet's listener pops
with; `remove()`. No repository: the products come from 03. The stepper holds a whole count: a litre
`initial` shows `qty ~/ 1000`, `unitChanged` keeps the count, and the built line's `qty` is the count,
× 1000 for a litre line.

## Stock shortage (03c)

`Future<bool?> showStockShortageSheet(context, shortage)`, shaped like `showStopProductSheet`:
`AppBottomSheet(icon: AppIcons.warning, tone: danger)` «المخزون مش كفاية» with the line's
`sizedTitle`;
`MetricTile`s «المطلوب» and «المتاح» (filled) and «بعد البيع» (tinted danger); the text «الصنف هيتضاف
عادي، وهيظهر في «قرب يخلص» بعلامة «بالسالب» لحد ما تراجع العدّ أو تزوّد المخزون.»; footer «أضِف
برضه» / «عدّل الكمية».

The flow (D8): `addLine` or `updateLine` checks `shortageFor`; a shortage emits `confirmShortage` with
the pending line; the listener opens the sheet; `true` → `confirmShortage()` applies the line; anything
else → the view keeps `pending` and `pendingIndex`, calls `cancelShortage()` and reopens 03b with
`initial: pending, editing: pendingIndex != null`, then sends the result to `addLine`, or to
`updateLine`/`removeLine(pendingIndex)`. Stock is not checked again at save.

## Strings

Arabic template with descriptions, then English: the copy above; the badges; «فاتورة {number} ·
{time}»; the day titles; the expense outcomes; `fieldTooLarge`; plurals for invoices
(«فاتورتين»), items («صنف واحد», «صنفين») and the «آجل» metric; the quantity texts («2 جركن × 900»,
«6 لتر سايب × 215») with the digit kept; «متاح: {stock}».

## Rules and docs

| File | Change |
|---|---|
| `CLAUDE.md` | Current state: sales, expenses and the six tables are built; 08 is next |
| `architecture.md` | A feature may import another's model, repository and view text helpers (sales → products); a sheet launcher is a `BlocProvider` boundary |
| `state-management-patterns.md` | Confirm-then-continue in a form Cubit is a status with the pending value (D8) |
| `widgets.md` | The kit changes above |
| `docs/review/2026-10-03-row-7-widget-audit.md` | The sales rows marked built |

## Testing

Test paths mirror `lib/`. `test/support/sales.dart` holds sample models and the mock repositories.

| Test | Asserts |
|---|---|
| `test/core/utils/money_test.dart`, `app_format_test.dart` | `*`; `time` in ar and en |
| `test/core/widgets/*` (extended) | each kit change, its semantics and the existing guideline checks; grouping keeps the caret |
| `test/core/database/app_database_test.dart` | foreign keys reject an unknown customer or product; the CHECKs reject a آجل sale without a plate, a non-positive amount or quantity, an unknown unit or source |
| `test/features/sales/model/stock_test.dart` | containers; loose only; opening one and several containers; nothing sealed, so loose goes negative; containers going negative; `shortageFor` over earlier lines |
| `test/features/products/view/widgets/product_text_test.dart` (extended) | `sizedTitle` carries the size for a named and an unnamed product; `stockLine` over a given stock |
| `test/features/sales/data/sales_local_data_source_test.dart` | against an in-memory database: a sale writes every table and the stock; a draft without `customerId` inserts the customer, one with it reuses that row and saves a آجل sale's non-empty phone; payment rows only for a part-paid آجل sale; a forced failure rolls back (no sale, stock unchanged); `watchDay` keeps to the day's bounds (rows inserted with set times), orders newest first and computes paid, remaining and line count on a sale with two lines and a partial payment; it emits after a sale; expenses add, update, delete, `watchExpenses` and the recent titles |
| `test/features/sales/data/sales_repository_test.dart` | mocked data source: `Right` and `Left` for each method; the streams through `guardStream` |
| `test/features/sales/view_model/*_cubit_test.dart` | `SalesCubit`: Loading → Loaded once both streams deliver, day swap cancels the old subscriptions, search, metrics over the whole day, `close()`; `NewSaleCubit`: load failure, customer match, a matched phone cleared when the match is lost, validation, totals, shortage confirm and cancel firing twice, save → `inProgress` then `saved`, a double tap saves once, a failure keeps the input; `SaleLineCubit`: unit and price defaults, discount, edit and remove; `ExpenseCubit`: add, edit, delete, validation, the shown day's time |
| `test/features/sales/view/*_test.dart` | fake Cubits; ar and en; 320 wide at 1.3× text in the densest state (a partial invoice, expenses, the آجل panel with errors, a shortage card); the sheets' results; 03c's buttons |
| `test/app/routes/app_router_test.dart` (updated) | `/new-sale` covers the bar; the sales tab reads the database |
| `test/features/sales/sales_di_test.dart` | singletons and factories |

Before the PR: `flutter analyze`, `flutter test`, `/code-review` with its report in `docs/review/`,
and a run on an Android phone in
both languages: a cash sale, a part-paid آجل sale, a shortage confirmed and one edited, and an expense
added, edited and deleted, with the Products tab showing the new stock.

## Risks

- **Size:** about two to two and a half times #6. If the plan runs long, ask before dropping anything;
  the order is grouping while typing, then one-line `MetricTile` money, then 02b and its parts of 02.
- **The first transaction and foreign keys.** On a device a failed write arrives as
  `DriftRemoteException`, and `guard()`'s bare `catch` makes it `UnknownFailure`, so a failed sale shows
  «حصلت مشكلة، حاول تاني». The rollback test is what proves nothing partial stays behind.
- **Stock only goes down.** No frame restocks, recounts or edits a product; that blocks real use and
  goes to the design owner.
- **Clearing the app data** on the dev phone (D11).
- **Grouping while typing** changes every numeric field, 05's included; its tests must cover a pasted
  value and a caret in the middle.
- **Settled frame choices** (D10) go to the design owner with the stop flow and the unit-noun rule from
  #6.
