import 'package:drift/drift.dart' show Value;
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:oil/core/database/app_database.dart';
import 'package:oil/core/utils/money.dart';
import 'package:oil/features/export/model/export_kind.dart';
import 'package:oil/features/export/view/xlsx/export_sheets.dart';
import 'package:oil/features/export/view_model/export_cubit.dart';
import 'package:oil/features/products/data/products_local_data_source.dart';
import 'package:oil/features/profits/model/profit_period.dart';
import 'package:oil/features/profits/view_model/profits_cubit.dart';
import 'package:oil/features/profits/view_model/profits_state.dart';
import 'package:oil/features/sales/data/sales_local_data_source.dart';
import 'package:oil/features/sales/data/sales_repository.dart';
import 'package:oil/features/sales/model/expense_draft.dart';
import 'package:oil/features/sales/model/line_unit.dart';
import 'package:oil/l10n/gen/app_localizations.dart';

import '../../support/debts.dart';
import '../../support/dependencies.dart';
import '../../support/export.dart';
import '../../support/products.dart';

final _ar = lookupAppLocalizations(const Locale('ar'));

void main() {
  late AppDatabase db;
  late SalesLocalDataSource source;
  late int productId;
  late int customerId;

  setUpAll(initializeDateFormatting);

  setUp(() async {
    db = testDatabase();
    source = SalesLocalDataSource(db: db);
    productId = await ProductsLocalDataSource(db: db).add(sampleDraft());
    customerId = await db
        .into(db.customers)
        .insert(CustomersCompanion.insert(name: 'محمود حسن'));
  });
  tearDown(() => db.close());

  Future<int> addSale(
    DateTime createdAt, {
    Money total = const Money.pounds(950),
    bool isDebt = false,
  }) {
    return db
        .into(db.sales)
        .insert(
          SalesCompanion.insert(
            customerId: customerId,
            createdAt: createdAt,
            total: total.piasters,
            isDebt: isDebt,
            plate: Value(isDebt ? 'ق ط ر 1234' : null),
          ),
        );
  }

  Future<void> addLine(
    int saleId, {
    LineUnit unit = LineUnit.whole,
    int qty = 1,
    Money cost = const Money.pounds(820),
  }) {
    return db
        .into(db.saleLines)
        .insert(
          SaleLinesCompanion.insert(
            saleId: saleId,
            productId: productId,
            unit: unit.name,
            qty: qty,
            listPrice: 95000,
            unitPrice: 95000,
            costSnapshot: cost.piasters,
          ),
        );
  }

  Future<void> allocate(int saleId, Money amount) async {
    final paymentId = await db
        .into(db.payments)
        .insert(
          PaymentsCompanion.insert(
            customerId: customerId,
            amount: amount.piasters,
            createdAt: DateTime(2026, 9, 27),
            source: 'collection',
          ),
        );
    await db
        .into(db.paymentAllocations)
        .insert(
          PaymentAllocationsCompanion.insert(
            paymentId: paymentId,
            saleId: saleId,
            amount: amount.piasters,
          ),
        );
  }

  Future<void> spend(DateTime spentAt, Money amount) =>
      source.addExpense(ExpenseDraft(spentAt: spentAt, amount: amount));

  test(
    'the screen\'s month equals the profit file\'s «الإجمالي», day by day',
    () async {
      final cash = await addSale(DateTime(2026, 9, 25, 10));
      await addLine(cash);
      final deferred = await addSale(
        DateTime(2026, 9, 25, 15, 40),
        total: const Money.pounds(780),
        isDebt: true,
      );
      await addLine(
        deferred,
        unit: LineUnit.liter,
        qty: 3000,
        cost: const Money.pounds(205),
      );
      await allocate(deferred, const Money.pounds(300));
      await spend(DateTime(2026, 9, 25, 11, 20), const Money.pounds(50));
      await spend(DateTime(2026, 9, 28, 18), const Money.pounds(150));
      final belowCost = await addSale(
        DateTime(2026, 9, 10, 12),
        total: const Money.pounds(700),
      );
      await addLine(belowCost);
      final lastSecond = await addSale(DateTime(2026, 9, 30, 23, 59, 59));
      await addLine(lastSecond);
      final october = await addSale(DateTime(2026, 10));
      await addLine(october);
      await spend(DateTime(2026, 8, 31, 23, 59, 59), const Money.pounds(200));

      final clock = DateTime(2026, 9, 25, 15, 40);
      final repository = SalesRepository(local: source);
      final profits = ProfitsCubit(repository: repository, now: () => clock);
      addTearDown(profits.close);
      final loaded = profits.stream.firstWhere(
        (state) => state is ProfitsLoaded && state.period == ProfitPeriod.month,
      );
      profits.select(ProfitPeriod.month);
      final profit = ((await loaded) as ProfitsLoaded).profit;

      final export = ExportCubit(
        salesRepository: repository,
        productsRepository: MockProductsRepository(),
        debtsRepository: MockDebtsRepository(),
        now: () => clock,
      );
      addTearDown(export.close);
      await export.export(ExportKind.profits);
      final rows = sheetRows(
        exportFile(export.state.data!, _ar),
        _ar.exportDaily,
      );

      num pounds(Money money) => money.piasters / 100;
      expect(
        (profit.salesProfit, profit.expenseTotal, profit.net),
        (
          const Money.pounds(305),
          const Money.pounds(200),
          const Money.pounds(105),
        ),
      );
      expect(rows.last, [
        _ar.total,
        pounds(profit.salesProfit),
        pounds(profit.expenseTotal),
        pounds(profit.net),
      ]);
      expect(rows.sublist(1, rows.length - 1), [
        for (final day in profit.days)
          [
            day.day,
            pounds(day.salesProfit),
            pounds(day.expenses),
            pounds(day.net),
          ],
      ]);
      expect(
        [for (final day in profit.days) day.day],
        [
          DateTime(2026, 9, 30),
          DateTime(2026, 9, 28),
          DateTime(2026, 9, 25),
          DateTime(2026, 9, 10),
        ],
      );
    },
  );
}
