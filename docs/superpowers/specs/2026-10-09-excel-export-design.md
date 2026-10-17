# Excel export — Design

**Date:** 2026-10-09
**Status:** Approved 2026-10-09 (every open question settled with its recommended answer, as the user authorized)
**Issue:** #22 · "Excel export: profits, sales, stock, shortages and customers (12)" · PR → `main`
**Source design:** row 7 PDF frame 12 (the profit file «الأرباح_سبتمبر_2026.xlsx», its sheets «ملخص يومي» · «الأرباح
بالفاتورة» · «المصروفات» and the «الحساب» notes), frame 09's «تصدير Excel» card (five buttons), frame 10 (data model and
«القواعد»), row 6's screen map
**Builds on:** `2026-10-09-settings-design.md` (D2), `2026-10-08-sales-and-expenses-design.md` (D2, D3, D4),
`2026-10-08-invoice-design.md` (D4; D2, whose "`share_plus` is not added" this supersedes),
`2026-10-09-home-design.md` (D3), `2026-10-09-debts-and-collections-design.md`
(D3), the kit spec's "Documents" line and feature table, and `docs/review/2026-10-03-row-7-widget-audit.md` (line 43)

## Intent

Hand the shop its numbers as spreadsheets it can open, send or keep: this month's profit and sales, today's stock and
shortages, and every customer's balance. Each button on 09 builds one `.xlsx` from the database and opens Android's
share sheet. Profit appears nowhere else (12: «مكانه الملف ده بس»). Since #27 it also shows on «الأرباح» and home's
row, and the month's reads live in sales (`2026-10-17-profits-design.md` D1).

**Success:**

- 09 shows «تصدير Excel» under the preferences card, with «المخزون، النواقص، العملاء، المبيعات، الأرباح».
- «الأرباح» shares «الأرباح_سبتمبر_2026.xlsx» with 12's three right-to-left sheets and their numbers; the other four
  share one sheet each.
- A tap disables all five until the share sheet returns; a double tap shares once; a failure shows a snackbar.
- `flutter analyze` and `flutter test` are clean, CI is green, a local `flutter build apk --debug` succeeds, and each
  file opens on an Android phone in Excel and Google Sheets, right to left with its Arabic sheet names.

## Scope

**In:** `lib/features/export/` (models, data source, repository, `ExportCubit`, `ExportCard`, the xlsx writer and the
five files, DI); `excel_plus` and `share_plus`; `SettingsView`'s slot and the settings branch; `AppFormat.fileMonth`
and `fileDate`; the tonal button's icon colour and `CustomElevatedButton.iconSize`; `runningLow` on products' model; `getStatements()` on debts; strings in
both languages; rule and doc updates; tests.

**Out:** Google Drive backup, its card and `BackupStatusChip`; a period picker, filters, charts; opening a file inside
the app; import; total rows beyond 12's; a schema change.

## Decisions

### D1 — A feature nothing imports, composed by the router

`lib/features/export/` imports products, sales and debts (models, repositories, text helpers), one way, as home does;
nothing imports export. Settings stays a leaf (settings D2): `SettingsView` gains one optional `Widget? extraCard`,
drawn after the preferences card and before the debug gallery row, and the settings branch fills it with
`BlocProvider(create: (_) => sl<ExportCubit>(), child: const ExportCard())`. A slot is the leanest shape: settings
names no feature, and the route builder stays the one `BlocProvider` boundary. The card lives in `_SettingsBody`, so it
shows only while settings are loaded.

### D2 — `excel_plus`, not `excel`

`excel` does not resolve beside `pdf` 3.13 (Packages); the kit spec already chose `excel_plus` for this reason.
`excel_plus` 2.27.1 has the sheet's right-to-left flag, fills, bold, font colours and number formats, so nothing falls
back to plain cells. `share_plus` 13.3.1 shares the file; `Printing.sharePdf` stays the invoice's alone.

### D3 — The ViewModel loads; the View writes and shares

A Cubit must not import `AppLocalizations` (localization.md), and the file is always Arabic, built with
`lookupAppLocalizations(const Locale('ar'))`. So export follows the invoice exactly (invoice D4): `ExportCubit` loads
plain models and emits `ready` with them; the View's `BlocListener` builds the bytes and the file name with `ar` through
pure functions in `view/xlsx/`, shares, then calls `done()`. `ready` counts as busy, so the five buttons stay disabled
from the tap until the share returns. The computed task asked for a ready state carrying bytes and a file name;
flagged.

### D4 — Profit (12's «الحساب»)

- A sale's **cost** is Σ `LineUnit.times(Money(costSnapshot), qty)` over its lines (`cost_snapshot` per container or
  per litre, `qty` in millilitres for a litre line: sales D4); its **price** is `sales.total`, which is Σ
  `LineUnit.times(unitPrice, qty)` (`SaleDraft.total`). Its **profit** is price − cost, which equals Σ
  `LineUnit.times(unitPrice − costSnapshot, qty)` exactly, since every saved quantity is a whole container or litre.
  A discount below cost gives a negative profit.
- **ربح المبيعات** of a day is Σ profit over that day's sales, كاش and آجل alike; collections do not matter.
  **المصروفات** is Σ the expenses spent that day. **الصافي** = ربح المبيعات − المصروفات, negative when it is.
- A day is local time by `sales.created_at` and `expenses.spent_at`, from midnight to the next (as `_onDay`).
- «ملخص يومي»: التاريخ · ربح المبيعات · المصروفات · الصافي, one row per day of the month with a sale or an expense,
  newest first as drawn, then «الإجمالي» in the التاريخ column over the three sums. «الأرباح بالفاتورة»: one row per
  sale, newest first: التاريخ · فاتورة · التكلفة · السعر (12's note «تاريخ · تكلفة · سعر» plus the invoice number, a
  plain number under «فاتورة», flagged; no profit column). «المصروفات»: التاريخ · الوصف · المبلغ, newest first; an
  empty title reads «مصروف», as `ExpenseTile` words it.
- The arithmetic lives on the model, as `Invoice.remaining` does: `ExportSale.profit` and `ProfitsExport.days` with
  its three sums (Export data). The sheet builders only lay rows out.

### D5 — Periods and file names

- «الأرباح» and «المبيعات» cover the current calendar month in local time, from the first to the first of the next
  (as `watchMonthCustomers`): «الأرباح_سبتمبر_2026.xlsx», «المبيعات_سبتمبر_2026.xlsx». An empty month still exports the
  headers, and «ملخص يومي» a zero «الإجمالي» row. A month can be exported only while it is current: from the 1st, the
  month that just closed, and its profit, which the app shows nowhere else, cannot be reached until a period picker
  exists (flagged; the picker is the follow-up). «الأرباح» reaches a closed month since #27; the file still does not.
- «المخزون», «النواقص» and «العملاء» are snapshots named with today: «المخزون_25-09-2026.xlsx». Day-month-year with
  hyphens, Latin digits: a file name cannot hold «/».
- `{stem}_{period}.xlsx`; the stem is the button's label, the period `AppFormat.fileMonth` or `fileDate`.

### D6 — The four undrawn files (flagged to the design owner)

One sheet each, named as its stem, columns from what the app already shows:

| File | Rows | Columns |
|---|---|---|
| المخزون | active products, in `watchAll()`'s order | الصنف (`sizedTitle`) · المقفول · لتر سايب · حد النقص · سعر الجركن/العبوة · سعر اللتر |
| النواقص | `runningLow(products)`: home's list, negatives first | the same six · المخزون (`stockLine`) |
| العملاء | every customer, 06's order (debt first, then name) | اسم العميل · التليفون · المتبقي عليه · الفواتير المفتوحة |
| المبيعات | this month's sales, newest first | التاريخ · الوقت · فاتورة · العميل · النوع · الإجمالي · المدفوع · المتبقي |

- **المبيعات:** «النوع» is «آجل» when `is_debt`, else «كاش» (a paid-off آجل still reads «آجل»). «المتبقي» is `total −
  Σ allocations` for آجل and 0 for كاش (sales D3); «المدفوع» is الإجمالي − المتبقي, so a كاش sale, which writes no
  payment rows, reads fully paid. Both reflect collections made since.
- **العملاء:** «المتبقي عليه» is `Statement.remaining` and «الفواتير المفتوحة» its `open.length`, from debts' one fold
  (debts D3), so the file and 06 cannot disagree. A walk-in كاش customer reads 0 and 0.
- An absent price or phone is an empty cell.

### D7 — Cells

- **Money** in pounds, as a number: whole pounds an `IntCellValue` formatted `#,##0` (built-in id 3), otherwise a
  `DoubleCellValue(piasters / 100)` formatted `#,##0.00` (id 4), as `AppFormat.money` groups. A negative carries its
  sign. A cell gets its format through `updateCell(index, value, cellStyle: CellStyle(numberFormat: …))`.
- **Dates** are real dates (`DateCellValue`) formatted `dd/mm/yyyy` (a custom format, id 164), as 12 draws
  «25/09/2026», so a sheet sorts and filters by them. «الوقت» is text, `AppFormat.time(createdAt, 'ar')` («2:14 م»).
- **Counts** (invoice number, sealed, threshold, open invoices) are `IntCellValue` without grouping; **litres** a
  `DoubleCellValue(ml / 1000)` in `General` («6», «2.5»).
- **Text** is written as the app composes it, so `sizedTitle` keeps `AppFormat.isolate`'s U+2068/2069.
  Without them a right-to-left cell shows «Mobil Super 5W-30 — 4 لتر» as «لتر Mobil Super 5W-30 — 4», and excel_plus
  has no per-cell reading order to force. The marks change no sort (every title starts with one) and no substring
  search; the phone run checks that no viewer draws them.
- **Every cell is centred**, as 12 draws its dates, numbers and «الإجمالي»: one `horizontalAlign: Center` on every
  style the writer builds, in all five files.

### D8 — Sharing

`SharePlus.instance.share(ShareParams(files: [XFile.fromData(bytes, mimeType: xlsxMimeType)], fileNameOverrides:
[name]))`, with `xlsxMimeType = 'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet'`. share_plus
writes the bytes to `getTemporaryDirectory()/<uuid>/<name>` through path_provider, so the View holds no `dart:io` and
two files never collide; on Android the channel's mime comes from the `.xlsx` extension (mime 2.1.0), verified equal.
The plugin's own manifest declares its `FileProvider`; the app's manifest does not change. The share's result is
ignored, as the invoice's is; an untyped catch shows `genericError`.

### D9 — Frame choices settled here

- **The grid:** equal-width buttons, at most three per row, as many as fit the widest of the five labels on one line
  in the current language and text scale. 09 draws three per row at 390 dp with a smaller label (an 18 dp text box,
  44 dp wide for «المبيعات») and a 16 dp icon in 104 dp buttons; the kit's compact button is 13 px bold with an 18 dp
  icon and the theme's 16 dp padding, so «المبيعات» needs 109.1 dp and «Customers» 118.5 dp (probed with Cairo). The
  card's inside is the width − 60, so three per row appear from about 406 dp in Arabic and 433 dp in English; at 09's
  own 390 dp, and at 412 dp in English, the card is 2-2-1. Narrower padding would be a theme change for every filled button (widgets.md keeps
  padding in the component themes), so it is not made here. Flagged.
  Rows take no run spacing, because the theme's padded 48 dp tap targets already leave 12 dp between the 36 dp fills;
  09 draws about 8, which would need targets under 48 dp.
- **Buttons:** `CustomElevatedButton(variant: tonal, tone: success, size: compact, icon: AppIcons.spreadsheet)`,
  green icon and dark label as drawn (Kit changes). The tapped one shows the kit's spinner.
- **Styles:** every cell centred (D7); header row bold `green700` on `green050`; «الإجمالي» row bold on `grey050`;
  «المصروفات» in `red700` and «الصافي» bold in «ملخص يومي». 12 draws that red as `red600`, which is 4.49:1 on the
  `grey050` total row; theming.md puts text on a tint in a 700 shade. No other colour, no frozen panes, no total rows
  elsewhere.
- **Card gap** `AppSpacing.s12` (kit D7); header to buttons `s12`.
- **Undrawn states:** a load failure shows `failure.localized(l10n)` in `CustomSnackBar.showError`; a share failure
  `genericError`. Success says nothing: the share sheet is the confirmation.

## Base (`lib/core/`, `lib/app/`)

- **`core/utils/app_format.dart`** — two file-name pieces, always Arabic and Latin digits:

  ```dart
  static String fileMonth(DateTime value) => DateFormat('MMMM_y', 'ar').format(value);

  static String fileDate(DateTime value) => DateFormat('dd-MM-yyyy', 'en').format(value);
  ```

  Probed on intl 0.20.2: «سبتمبر_2026», «05-09-2026».
- **`core/di/dependency_injection.dart`** — `initExport()` after `initHome()`.
- **`app/routes/app_router.dart`** — `_branch('settings', AppRoutes.settingsPath, SettingsView(extraCard:
  BlocProvider(create: (_) => sl<ExportCubit>(), child: const ExportCard())))`.
- **`features/settings/view/settings_view.dart`** — `const SettingsView({super.key, this.extraCard})`; `_SettingsBody`
  takes it and, when not null, adds `SizedBox(height: AppSpacing.s12)` and it after the preferences card.

### Kit changes

`CustomElevatedButton`: a tonal button with a tone draws its icon in the tone's `color` and its label in `onContainer`
(audit line 43, 09's green icon over a dark label): the tonal branch's `FilledButton.styleFrom` gains `iconColor:
colors.color`. A button resolves its own `iconColor`, then the theme's, then its own `foregroundColor`
(`button_style_button.dart:396–402`), so today the icon takes `onContainer`. Success (`green700` icon, `grey950`
label) and neutral (`grey500` icon; no caller) change; info, warning and danger already share both colours. A disabled
button keeps the theme's disabled colours. `green700` on `green050` is 4.47:1, above 3:1 for a graphic. The
gallery's «المخزون» sample shows it.

It also gains `static const iconSize = 18.0`, which its `iconSize` style and its spinner's `dimension` use in place
of today's two bare `18`s, so `ExportCard` measures a button without copying the number.

## Data outside export

- **`products/model/product.dart`** — `HomeCubit._runningLow` moves verbatim beside `isRunningLow` as a top-level
  `List<Product> runningLow(List<Product> products)` (negatives first, then the rest, each in input order; home D3),
  since nothing may import home. `HomeCubit` calls it.
- **`debts/data/debts_local_data_source.dart`** — `Future<List<Statement>> getStatements() async =>
  _fold(await _ledger().get())..sort(_byDebtThenName);`. The left joins already yield every customer, with or without a
  debt. **`debts_repository.dart`** — `getStatements()` through `guard`.
- **Reused unchanged:** `ProductsRepository.getAll()`, `ProductText.sizedTitle` and `stockLine`, `LineUnit.times`,
  `Expense`.

## Export data (`lib/features/export/`)

- **`model/export_kind.dart`** — `enum ExportKind { stock, shortages, customers, sales, profits }`, 09's order.
- **`model/export_sale.dart`** — `ExportSale(id, createdAt, customerName, isDebt, total, paid, cost)`, `Equatable`;
  `remaining => isDebt ? total - paid : Money.zero`, `collected => total - remaining`, `profit => total - cost`.
- **`model/day_profit.dart`** — `DayProfit(day, salesProfit, expenses)`, `Equatable`; `net => salesProfit - expenses`.
- **`model/export_data.dart`** — sealed `ExportData extends Equatable` with `ExportKind get kind`: `StockExport(day,
  products)`, `ShortagesExport(day, products)`, `CustomersExport(day, customers: List<Statement>)`, `SalesExport(month,
  sales)`, `ProfitsExport(month, sales, expenses: List<Expense>)`. `ProfitsExport` folds 12's «الحساب»:

  ```dart
  List<DayProfit> get days {
    final profit = <DateTime, Money>{};
    final spent = <DateTime, Money>{};
    for (final sale in sales) {
      final day = _day(sale.createdAt);
      profit[day] = (profit[day] ?? Money.zero) + sale.profit;
    }
    for (final expense in expenses) {
      final day = _day(expense.spentAt);
      spent[day] = (spent[day] ?? Money.zero) + expense.amount;
    }
    final newestFirst = {...profit.keys, ...spent.keys}.toList()
      ..sort((a, b) => b.compareTo(a));
    return [
      for (final day in newestFirst)
        DayProfit(
          day: day,
          salesProfit: profit[day] ?? Money.zero,
          expenses: spent[day] ?? Money.zero,
        ),
    ];
  }

  Money get salesProfit => sales.fold(Money.zero, (sum, sale) => sum + sale.profit);

  Money get expenseTotal => expenses.fold(Money.zero, (sum, expense) => sum + expense.amount);

  Money get net => salesProfit - expenseTotal;

  static DateTime _day(DateTime value) => DateTime(value.year, value.month, value.day);
  ```

  Every sale counts, كاش or آجل, paid or not; `paid` never enters the sums.
- **`data/export_local_data_source.dart`** — `ExportLocalDataSource({required this.db})`, one-shot reads, throws:
  - `getSales(DateTime month)` — two queries over the month window inside one `db.transaction`, so they read one
    snapshot (as `DebtsLocalDataSource.addCollection` reads): the sales joined to their customer with Σ allocations,
    newest first (`created_at`, then `id`); then their lines joined to sales, folded into a map of `cost` by sale id
    with `LineUnit.values.byName(unit).times(Money(costSnapshot), qty)`. Every `ExportSale` comes from the first read,
    its `cost` from the map `?? Money.zero`. The window and the paid subquery are private copies of sales' `_inMonth`
    and `_paid()`.
  - `getExpenses(DateTime month)` — `Expense`s in the window, newest first (`spent_at`, then `id`).
- **`data/export_repository.dart`** — `ExportRepository({required this.local})`, each through `guard`:
  `getSales(month)` → `SalesExport`; `getProfits(month)` → `ProfitsExport` from both reads. It owns only the month
  reads: products and balances already have owners (D6), so the task's single data source reading every table
  narrows; flagged.
- **`export_di.dart`** — `initExport()`: the data source and repository as lazy singletons; `ExportCubit(repository:
  sl(), productsRepository: sl(), debtsRepository: sl())` as a factory.

## ViewModel

**`ExportState`** — one `final class`: `ExportStatus status` (`idle`, `inProgress`, `ready`, `failed`), `ExportKind?
kind`, `ExportData? data`, `Failure? failure`, all in `props`; `isBusy` is `inProgress` or `ready`.

**`ExportCubit({required this.repository, required this.productsRepository, required this.debtsRepository, this.now =
DateTime.now})`**, first state idle:

```dart
Future<void> export(ExportKind kind) async {
  if (state.isBusy) return;
  emit(ExportState(status: ExportStatus.inProgress, kind: kind));
  final result = await _load(kind);
  if (isClosed) return;
  emit(
    result.fold(
      (failure) => ExportState(status: ExportStatus.failed, kind: kind, failure: failure),
      (data) => ExportState(status: ExportStatus.ready, kind: kind, data: data),
    ),
  );
}

void done() => emit(const ExportState());
```

`_load` reads `now()` once: stock is `getAll()` without stopped products; shortages `runningLow(getAll())`; customers
`getStatements()`; sales and profits `repository.getSales/getProfits(DateTime(today.year, today.month))`. A repeated
failure passes through `inProgress`, so the listener hears it.

## The card (09)

`view/widgets/export_card.dart`, `ExportCard` (stateless; a feature-local widget, not a screen):

- A `BlocListener<ExportCubit, ExportState>`, `listenWhen` status changed: `ready` → `_share(context, state.data!)`;
  `failed` → `CustomSnackBar.showError(context, message: state.failure?.localized(l10n) ?? l10n.genericError)`.
- `SectionCard` around a `Column(crossAxisAlignment: stretch, spacing: AppSpacing.s12)`: `SectionHeader(title:
  exportTitle)`, then a `BlocBuilder` (`buildWhen`: `isBusy` or `kind` changed) of a `LayoutBuilder` whose
  `constraints.maxWidth` is `width`:

  ```dart
  final least = _leastButtonWidth(context);
  final columns = ((width + AppSpacing.s8) ~/ (least + AppSpacing.s8)).clamp(1, 3);
  final each = ((width - AppSpacing.s8 * (columns - 1)) / columns).floorToDouble();
  ```

  ```dart
  double _leastButtonWidth(BuildContext context) {
    final l10n = context.l10n;
    final painter = TextPainter(
      textDirection: Directionality.of(context),
      textScaler: MediaQuery.textScalerOf(context),
    );
    var widest = 0.0;
    for (final kind in ExportKind.values) {
      painter
        ..text = TextSpan(text: kind.label(l10n), style: TS.bold13)
        ..layout();
      widest = max(widest, painter.width);
    }
    painter.dispose();
    return (widest + CustomElevatedButton.iconSize + AppSpacing.s8 + AppSpacing.s16 * 2)
        .ceilToDouble();
  }
  ```

  `TS.bold13` is the compact label, `AppSpacing.s8` Flutter's icon gap (4 at 2× text, so the sum errs wide) and
  `AppSpacing.s16 * 2` the theme's button padding. Then a `Wrap(spacing: s8)` of one
  `CustomElevatedButton(width: each, …)` per `ExportKind`, with `isLoading: state.isBusy && state.kind == kind` and
  `onPressed: state.isBusy ? null : () => cubit.export(kind)`, labelled `kind.label(l10n)`. Equal widths keep the
  rows still while a spinner replaces a label; the measured minimum keeps every label on one line (a too-narrow
  button wraps its label inside the kit's `Flexible` and reports no overflow).
- `_share` reads the Cubit and `l10n` first; in a `try`, `exportFile(data, lookupAppLocalizations(const Locale('ar')))`
  and the D8 share; an untyped `catch` shows `genericError` when mounted; then `if (context.mounted) cubit.done()`.

## The files (`view/xlsx/`, `view/widgets/export_text.dart`)

- **`view/widgets/export_text.dart`** — `ExportKindText.label(l10n)`: stock → `exportStock`, shortages → `exportShortages`,
  customers → `homeCustomers`, sales → `navSales`, profits → `exportProfits`; one key serves the button, the stem and
  the single sheet's name.
- **`xlsx/xlsx_writer.dart`** — one writer driven by column specs (kit spec). `XlsxColumn(header, {width = 12, red =
  false, bold = false})`; `XlsxSheet(name, columns, rows: List<List<Object?>>, total?)`; `Uint8List
  buildXlsx(List<XlsxSheet> sheets)`, importing `package:excel_plus/excel_plus.dart` as `xl` (its `TextSpan` and
  `Border` collide with Flutter's). It renames `createExcel()`'s default sheet to the first name, opens the rest with
  `book[name]`, sets `isRTL`, column widths, the header row, the rows and the total row, and returns
  `Uint8List.fromList(book.encode()!)`. A cell's Dart type picks its value and format (D7): `String`, `Money`, `int`,
  `double`, `DateTime`, `null` (empty). Every style it builds is centred. Colours come from `AppColors` through
  `xl.ExcelColor.fromInt(color.toARGB32())`, never a hex literal (theming.md).
- **`xlsx/export_sheets.dart`** — `typedef ExportFile = ({String name, Uint8List bytes})`; `ExportFile
  exportFile(ExportData data, AppLocalizations ar)` switches on the variant, names it per D5 and lays out its sheets
  per D4 and D6 from the models' values (`ProfitsExport.days`, `salesProfit`, `expenseTotal`, `net`, `ExportSale`'s
  getters), with no sum of its own. Widths: 12 for dates, numbers and money, 28 for الصنف, the description and names,
  34 for the stock line.

## Strings

New keys, Arabic template with descriptions ("always Arabic in the file" where they are headers) and English (14):

| Key | Arabic | English |
|---|---|---|
| `exportTitle` | تصدير Excel | Export to Excel |
| `exportStock` | المخزون | Stock |
| `exportShortages` | النواقص | Shortages |
| `exportProfits` | الأرباح | Profits |
| `exportDaily` | ملخص يومي | Daily summary |
| `exportProfitByInvoice` | الأرباح بالفاتورة | Profit by invoice |
| `exportExpenses` | المصروفات | Expenses |
| `exportSalesProfit` | ربح المبيعات | Sales profit |
| `exportNet` | الصافي | Net |
| `exportTime` | الوقت | Time |
| `exportInvoice` | فاتورة | Invoice |
| `exportSaleType` | النوع | Type |
| `exportSealed` | المقفول | Sealed |
| `exportUnitPrice` | سعر الجركن/العبوة | Jerrycan/bottle price |

**Reused (identical Arabic):** `homeCustomers` and `navSales` (two labels and stems), `invoiceDate`,
`cost`, `invoicePrice`, `expenseTitle`, `amount`, `expenseUntitled`, `total` («الإجمالي», the column and the row),
`saleLineProduct`, `looseLitres`, `minSealed`, `literPrice`, `invoiceCustomer`, `invoicePaid`, `invoiceRemaining`,
`saleBadgeCash`, `saleBadgeDebt`, `newSaleCustomer`, `shopPhone`, `statementOwes`, `openInvoicesHeader`, `loading`
(the spinner), `genericError` and `databaseError` (through `Failure.localized`), `productAutoName` and the `stock*`
keys (through `sizedTitle` and `stockLine`). `expensesMetric` («مصروفات») is not «المصروفات»; `wholePrice` («سعر
الجركن») would mislabel bottles.

## Rules and docs

| File | Change |
|---|---|
| `CLAUDE.md` | Built: `lib/features/export/` (09's «تصدير Excel» card and the five files, 12); `excel_plus` and `share_plus`; the settings tab composes the card through its slot. Not built: backup next. The issue list gains this issue |
| `architecture.md` | Imports across features: export → products, sales, debts (models, repositories, text helpers), and nothing imports export; settings stays a leaf, and the router puts `ExportCard` in `SettingsView.extraCard`. `ExportCubit` takes three repositories |
| `state-management-patterns.md` | A Cubit whose result ends in a View side effect (a share) keeps `ready` busy until the View calls `done()`, so a double tap acts once |
| `localization.md` | The spreadsheets are always Arabic, like the invoice (`lookupAppLocalizations`): headers, sheet names, file names (`AppFormat.fileMonth`, `fileDate`); text cells keep `AppFormat.isolate`'s U+2068/2069, since a right-to-left cell scrambles a Latin-first title without them; dates are date cells formatted `dd/mm/yyyy` |
| `theming.md` | The colour exception names the xlsx writer too: it converts `AppColors` to `ExcelColor` |
| `widgets.md` | `CustomElevatedButton`: a tonal tone draws its icon in the tone's colour and its label in `onContainer`; `CustomElevatedButton.iconSize` |
| `docs/review/2026-10-03-row-7-widget-audit.md` | Line 43 built; `ExportButtonGrid` is `ExportCard`, feature-local |
| `docs/superpowers/specs/2026-09-26-design-system-and-app-patterns-design.md` | "Documents": `excel_plus` 2.27.1 and `share_plus` 13.3.1; feature table: `ExportCard` built, the backup card waits |

## Testing

Test paths mirror `lib/`. New `test/support/export.dart`: `sampleExportSale(...)`, `MockExportRepository`,
`FakeExportCubit` (records `export` and `done`, `push(state)`), `decodeXlsx(Uint8List)` (`xl.Excel.decodeBytes`,
pure Dart under `flutter test`, probed) and `mockShare(...)`: mocks `plugins.flutter.io/path_provider`
(`getTemporaryDirectory` → a fresh `Directory.systemTemp` dir) and `dev.fluttercommunity.plus/share` (method `share`,
args `paths` and `mimeTypes`), recording calls and optionally throwing a `PlatformException`. **A share inside
`testWidgets` must run in `tester.runAsync`**: share_plus writes the temp file with real I/O, and without it the call
never reaches the channel (probed: 0 calls).

| Test | Asserts |
|---|---|
| `test/features/export/data/export_local_data_source_test.dart` | Over `testDatabase()`: the month window (23:59:59 on 30 September in, 00:00 on 1 October out, 1 September's 00:00 in; 23:59:59 on 31 December in the December window, 00:00 on 1 January out); a litre line (3 L at `cost_snapshot` 205.00 per litre) costs 615.00; a container line `cost × qty`; Σ allocations as `paid`, 0 for كاش; customer names; newest first with equal times by id; expenses in the window, newest first, a null title kept null |
| `test/features/export/data/export_repository_test.dart` | Mocked data source: `Right` and `Left` for both; `getProfits` joins both reads |
| `test/features/debts/data/debts_local_data_source_test.dart` (extended) | `getStatements` lists a كاش-only customer with 0 and no open invoice, debtors first by debt, then names |
| `test/features/debts/data/debts_repository_test.dart` (extended) | `getStatements`: `Right`, `Left` |
| `test/features/products/model/product_test.dart` (extended) | `runningLow`: negatives first, then the rest in input order, healthy and stopped dropped |
| `test/features/export/model/export_data_test.dart` | `ProfitsExport`: a sale at 23:59:59 counts on its own day; a day with only expenses → a `DayProfit` with 0 sales profit and a negative `net`; an unpaid آجل sale and a كاش sale on one day both count fully (`paid` ignored); a sale priced below its cost → a negative `salesProfit` for its day; days newest first, the union of sale and expense days; `salesProfit`, `expenseTotal` and `net` over the month; an empty month → no days and 0 · 0 · 0. `ExportSale`: `remaining` and `collected` for كاش, part-paid آجل and paid-off آجل; `profit` = total − cost |
| `test/features/export/view_model/export_cubit_test.dart` | Each kind → `inProgress` then `ready` with the right data (stock drops stopped; shortages `runningLow`; the clock's day and month); `Left` → `failed`; a second `export` while busy calls nothing; `done()` → idle; closed mid-load emits nothing; a repeated failure emits `inProgress` again |
| `test/features/export/view/xlsx/xlsx_writer_test.dart` | Every sheet `isRTL`, order kept; header bold `green700` on `green050`; 1240 pounds → `IntCellValue(1240)` `#,##0`; 1090.50 → `DoubleCellValue(1090.5)` `#,##0.00`; −200 pounds; a date → `DateCellValue` `dd/mm/yyyy`; a count `IntCellValue`; litres `General`; U+2068/2069 kept; every cell centred; colours read back as the `AppColors` values (`green700`, `green050`, `red700`, `grey050`); red and bold columns; the total row bold on `grey050`; `null` leaves a cell empty |
| `test/features/export/view/xlsx/export_sheets_test.dart` | The five names: «الأرباح_سبتمبر_2026.xlsx», «المبيعات_سبتمبر_2026.xlsx», «المخزون_25-09-2026.xlsx», «النواقص_25-09-2026.xlsx», «العملاء_25-09-2026.xlsx». Profits, decoded from the bytes of one month holding a litre line, a sale at 23:59:59 and an expense-only day: sheets «ملخص يومي» · «الأرباح بالفاتورة» · «المصروفات» in order; «ملخص يومي»'s header row التاريخ · ربح المبيعات · المصروفات · الصافي, then one row per `DayProfit`, newest first (the litre line's profit in its day's ربح المبيعات, the 23:59:59 sale under its own date, a negative الصافي on the expense-only day), and «الإجمالي» in the التاريخ column over the month's three sums; an empty month → the header row and a 0 · 0 · 0 total; «الأرباح بالفاتورة»'s header التاريخ · فاتورة · التكلفة · السعر and its rows (number, cost, price = total), a below-cost sale with التكلفة above السعر; «مصروف» for a null title. Sales: its header row, كاش paid = total, part-paid آجل, كاش/آجل under النوع. Stock, shortages, customers: header rows, empty cells for an absent price or phone |
| `test/features/export/view/widgets/export_card_test.dart` | Cairo loaded (`loadAppFonts`), the card in `testApp` framed at each surface width (inside = width − 60), fake Cubit: «تصدير Excel» and the five labels in order with `AppIcons.spreadsheet`; a tap calls `export(kind)`; busy disables all five and spins the tapped one; a pushed `ready` (in `runAsync`) shares one file whose path ends «/الأرباح_سبتمبر_2026.xlsx» with the xlsx mime, the file decodes, and `done()` follows; a refused share → «حصلت مشكلة، حاول تاني» and `done()`; `failed` → the localized failure; per row in ar: three at 412 dp, two at 390 and 320, one at 360 dp with 2× text; in en: two at 412 and 390; equal widths; every label on one line (its paragraph one line tall) at 390 and 412 dp in ar and en; ar and en, `expectMeetsGuidelines` |
| `test/features/export/export_di_test.dart` | Repository and data source shared; `ExportCubit` a factory |
| `test/core/widgets/custom_elevated_button_test.dart` (extended) | Tonal success: icon `green700`, label `grey950`; tonal danger and untoned tonal unchanged; disabled keeps the theme's colours |
| `test/app/theme/app_tone_test.dart` (extended) | Per tone, `color` on `container` ≥ 3:1, the tonal icon's graphic pair (success 4.47, neutral 4.50) |
| `test/core/utils/app_format_test.dart` (extended) | `fileMonth` → «سبتمبر_2026»; `fileDate` → «05-09-2026» |
| `test/features/settings/view/settings_view_test.dart` (extended) | `extraCard` sits after the preferences card and before the gallery row; null adds nothing |
| `test/features/export/export_strings_test.dart` | The five labels (`ExportKindText.label`) and the sheet names in both languages |
| `test/app/routes/app_router_test.dart` (updated) | The settings tab shows `ExportCard`; «المخزون» over the database shares «المخزون_{today}.xlsx» (`runAsync`, both channels mocked). The card pushes the gallery row below the default 800 × 600 surface, so 'settings opens the gallery in debug builds' calls `tester.ensureVisible` before its tap, as the new case does before «المخزون» |

Before the PR: `flutter analyze`, `flutter test`, `flutter build apk --debug` (share_plus under AGP 9.0.1 and Kotlin
2.3.20), a whole-branch review with its report in `docs/review/`, and on an Android phone: export all five with a real
month, open each in Excel, Google Sheets and WPS (right to left, Arabic sheet names, centred cells, number and date
formats; in «المخزون» a Latin-first product reads «Mobil Super 5W-30 — 4 لتر» with no visible mark), send one
through WhatsApp and check the Arabic file name, and double-tap a button.

## Review focus

The five inputs most likely to bite a user:

1. **Month edges:** a sale at 23:59:59 on the month's last day counts on that day and month; one at 00:00:00 on the 1st
   belongs to the next file; an expense-only day shows a negative الصافي; an empty month exports zeros, not an error.
2. **Litre and discounted lines:** 3 L at a per-litre `cost_snapshot` costs 3 × it, not `cost`; a price cut below cost
   lowers the day's profit and can make it negative; piaster amounts keep two decimals.
3. **كاش versus آجل in «المبيعات»:** a كاش sale reads fully paid; a part-paid آجل shows today's collections; «النوع»
   follows `is_debt`.
4. **Taps during an export:** a double tap shares once; the other four stay disabled until the share sheet closes; a
   dismissed sheet says nothing; a refused share shows the error and re-enables the buttons.
5. **The file on the phone:** Excel, Google Sheets and WPS open it right to left with «ملخص يومي» first; numbers sort as
   numbers; the Arabic name survives the share target.

## Risks

- **`excel_plus` is young and fast-moving** (2.23 when the kit spec chose it, 2.27.1 now) with one maintainer. The lock
  pins it; if it breaks, a hand-written writer over `archive` (already locked) is the fallback.
- **No `applyNumberFormat="1"`:** the writer sets `numFmtId` on each `xf` without it. Excel applies the id anyway; the
  phone run checks Google Sheets and WPS.
- **Leftovers:** share_plus leaves one `<uuid>` folder per share in the cache directory, which Android clears under
  pressure; `win32` and `ffi_leak_tracker` (desktop only) and `csv_plus` (unused CSV bridge) enter the lock.
- **File names hang on reused keys:** a share target may rename an Arabic file (the phone run checks WhatsApp), and
  `navSales` and `homeCustomers` now also name two files, so renaming a tab or a tile renames a file.
- **Only the current month exports** (D5): on the 1st, «الأرباح» covers the new, empty month, and the closed month's
  profit, shown nowhere else, is out of reach until a period picker lands. A file shared at 18:00 on the last day
  also misses that evening.
- **The grid's thresholds are measured with Cairo in `flutter test`**; a device's hinting can move them by a dp or
  two, so the card measures at run time rather than trusting the 406 and 433 dp figures.
- **A failed settings stream hides the card** with the rest of 09 (D1); a card scrolled out of the `ListView`'s cache
  is disposed with its Cubit, and an export in flight is dropped quietly.
- **Flagged to the design owner:** the undrawn four files and their columns (D6), the invoice number and no profit
  column on «الأرباح بالفاتورة» (D4), the current month only and no period picker (D5), 2-2-1 buttons at 09's 390 dp
  with the kit's compact button (D9), `red700` where 12 draws `red600` (D9), text «الوقت», centred cells and no total
  rows outside «ملخص يومي», and the computed task's bytes-in-the-Cubit replaced by the invoice pattern (D3).

## Packages

Probed on 2026-10-09 in a scratch package holding the repo's `pubspec.yaml` (assets dropped) and `pubspec.lock`, on
Flutter 3.44.6 / Dart 3.12.2.

- **`excel` fails:** `flutter pub add excel --dry-run` → "Because excel >=2.0.1 depends on xml >=5.0.0 <7.0.0 and pdf
  >=3.13.0 depends on xml ^7.0.1, pdf >=3.13.0 is incompatible with excel. So, because oil depends on both pdf ^3.13.1
  and excel any, version solving failed." The lock has `xml` 7.0.1.
- **`excel_plus: ^2.27.1` and `share_plus: ^13.3.1` resolve together; no locked package changes.** The lock diff only
  adds eight: `excel_plus` 2.27.1, `csv_plus` 1.12.0 (excel_plus's deps: `archive ^4.0.9`, `xml ^7.0.1`, `web ^1.1.1`,
  `csv_plus ^1.2.0`; MIT); `share_plus` 13.3.1, `share_plus_platform_interface` 7.2.0, `cross_file` 0.3.5+5, `uuid`
  4.6.0, `win32` 6.4.0, `ffi_leak_tracker` 0.1.2. `archive` 4.3.0, `xml` 7.0.1, `mime` 2.1.0, `path_provider` 2.1.6
  stay.
- **RTL:** `Sheet.isRTL` (`sheet_base.dart:201–209`) writes `<sheetView rightToLeft="1">` (`excel_writer.dart:510`);
  a written and re-read workbook reported `rtl=true` on all three Arabic-named sheets, in order, with `rename` leaving
  no «Sheet1».
- **Styles:** `CellStyle(bold:, fontColorHex:, backgroundColorHex:, horizontalAlign:, numberFormat:)`; the fill is a
  solid `patternFill`. `NumFormat.standard_3` (`#,##0`), `standard_4` (`#,##0.00`), `standard_0` (`General`) and
  `NumFormat.custom(formatCode: 'dd/mm/yyyy')` (registered as id 164). `updateCell` swaps a format the value cannot
  take for its type's default (`sheet.dart:213–219`). Round trip: `IntCellValue:1240|#,##0`,
  `DoubleCellValue:1090.5|#,##0.00`, `DateCellValue 2026-09-25|dd/mm/yyyy`; every part parses as XML. A second probe
  built every colour with `ExcelColor.fromInt` (`models/color.dart:63`), which writes eight upper-case hex digits,
  and read back `FFC42020` (`red700`) and `FF15803D` (`green700`) fonts, `FFE8F5EC` (`green050`) and `FFF5F7FA`
  (`grey050`) fills, `HorizontalAlign.Center` on every cell, and a text cell's U+2068/2069 intact.
- **share_plus API:** `SharePlus.instance.share(ShareParams(files:, fileNameOverrides:))`; `XFile`, `ShareParams` and
  `ShareResult` are exported, `SharePlatform` is not, so tests mock the channel `dev.fluttercommunity.plus/share`.
  Probed under `flutter test`: `XFile.fromData` + `fileNameOverrides: ['المخزون_25-09-2026.xlsx']` called
  `getTemporaryDirectory` and sent `{paths: [<tmp>/<uuid>/المخزون_25-09-2026.xlsx], mimeTypes: [<the xlsx type>]}`;
  an `XFile(path, mimeType:)` sends the given mime as is.
- **Android:** share_plus's manifest declares `ShareFileProvider` (`${applicationId}.flutter.share_provider`,
  `cache-path share_plus/`) and a receiver; the plugin copies each file into `cacheDir/share_plus` and clears it on the
  next share. minSdk 21, `compileSdk = flutter.compileSdkVersion`, Java/JVM 17. The app opts out of AGP 9's built-in Kotlin
  (`android.builtInKotlin=false` in `gradle.properties`), and under that opt-out share_plus's `build.gradle.kts`
  applies `org.jetbrains.kotlin.android` itself; the root `settings.gradle.kts` declares it at 2.3.20, and the app is
  on AGP 9.0.1. No manifest or Gradle change in the app; the local debug build proves it.
