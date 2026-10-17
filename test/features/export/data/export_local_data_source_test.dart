import 'package:drift/drift.dart' show Value;
import 'package:flutter_test/flutter_test.dart';
import 'package:oil/core/database/app_database.dart';
import 'package:oil/core/utils/money.dart';
import 'package:oil/features/export/data/export_local_data_source.dart';
import 'package:oil/features/export/model/export_data.dart';
import 'package:oil/features/export/model/export_sale.dart';
import 'package:oil/features/products/data/products_local_data_source.dart';
import 'package:oil/features/sales/data/sales_local_data_source.dart';
import 'package:oil/features/sales/model/expense.dart';
import 'package:oil/features/sales/model/line_unit.dart';

import '../../../support/dependencies.dart';
import '../../../support/products.dart';
import '../../../support/sales.dart';

final _september = DateTime(2026, 9);

void main() {
  late AppDatabase db;
  late ExportLocalDataSource source;
  late int productId;

  setUp(() async {
    db = testDatabase();
    source = ExportLocalDataSource(db: db);
    productId = await ProductsLocalDataSource(db: db).add(sampleDraft());
  });
  tearDown(() => db.close());

  Future<int> addCustomer(String name) {
    return db.into(db.customers).insert(CustomersCompanion.insert(name: name));
  }

  Future<int> addSale(
    int customerId,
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

  Future<void> allocate(int customerId, int saleId, Money amount) async {
    final paymentId = await db
        .into(db.payments)
        .insert(
          PaymentsCompanion.insert(
            customerId: customerId,
            amount: amount.piasters,
            createdAt: DateTime(2026, 10, 9),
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

  Future<int> spend(
    DateTime spentAt, {
    Money amount = const Money.pounds(50),
    String? title,
  }) {
    return db
        .into(db.expenses)
        .insert(
          ExpensesCompanion.insert(
            spentAt: spentAt,
            amount: amount.piasters,
            title: Value(title),
          ),
        );
  }

  Future<List<int>> salesIn(DateTime month) async => [
    for (final sale in await source.getSales(month)) sale.id,
  ];

  Future<List<int>> expensesIn(DateTime month) async => [
    for (final expense in await source.getExpenses(month)) expense.id,
  ];

  test(
    'a month runs from its first midnight to the second before the next',
    () async {
      final customer = await addCustomer('محمود حسن');
      final eve = await addSale(customer, DateTime(2026, 8, 31, 23, 59, 59));
      final first = await addSale(customer, DateTime(2026, 9));
      final last = await addSale(customer, DateTime(2026, 9, 30, 23, 59, 59));
      final next = await addSale(customer, DateTime(2026, 10));
      final spentEve = await spend(DateTime(2026, 8, 31, 23, 59, 59));
      final spentFirst = await spend(DateTime(2026, 9));
      final spentLast = await spend(DateTime(2026, 9, 30, 23, 59, 59));
      final spentNext = await spend(DateTime(2026, 10));

      expect(await salesIn(DateTime(2026, 8)), [eve]);
      expect(await salesIn(_september), [last, first]);
      expect(await salesIn(DateTime(2026, 10)), [next]);
      expect(await expensesIn(DateTime(2026, 8)), [spentEve]);
      expect(await expensesIn(_september), [spentLast, spentFirst]);
      expect(await expensesIn(DateTime(2026, 10)), [spentNext]);
    },
  );

  test('December runs to the first of January', () async {
    final customer = await addCustomer('محمود حسن');
    final december = await addSale(
      customer,
      DateTime(2026, 12, 31, 23, 59, 59),
    );
    final january = await addSale(customer, DateTime(2027));
    final spentDecember = await spend(DateTime(2026, 12, 31, 23, 59, 59));
    final spentJanuary = await spend(DateTime(2027));

    expect(await salesIn(DateTime(2026, 12)), [december]);
    expect(await salesIn(DateTime(2027)), [january]);
    expect(await expensesIn(DateTime(2026, 12)), [spentDecember]);
    expect(await expensesIn(DateTime(2027)), [spentJanuary]);
  });

  test(
    'a litre line costs its litres, a container line its containers',
    () async {
      final customer = await addCustomer('محمود حسن');
      final litres = await addSale(customer, DateTime(2026, 9, 25, 10));
      await addLine(
        litres,
        unit: LineUnit.liter,
        qty: 3000,
        cost: const Money.pounds(205),
      );
      final jerrycans = await addSale(customer, DateTime(2026, 9, 25, 9));
      await addLine(jerrycans, qty: 2, cost: const Money(82050));

      final costs = {
        for (final sale in await source.getSales(_september))
          sale.id: sale.cost,
      };

      expect(costs, {
        litres: const Money.pounds(615),
        jerrycans: const Money.pounds(1641),
      });
    },
  );

  test(
    'sales list newest first, equal times by id, with customer, paid and cost',
    () async {
      final mahmoud = await addCustomer('محمود حسن');
      final karim = await addCustomer('كريم');
      final morning = await addSale(karim, DateTime(2026, 9, 8, 9));
      await addLine(morning);
      final partial = await addSale(
        mahmoud,
        DateTime(2026, 9, 8, 15, 40),
        total: const Money.pounds(3090),
        isDebt: true,
      );
      await addLine(partial, qty: 2);
      await addLine(
        partial,
        unit: LineUnit.liter,
        qty: 3000,
        cost: const Money.pounds(205),
      );
      final sameSecond = await addSale(karim, DateTime(2026, 9, 8, 15, 40));
      final unpaid = await addSale(
        mahmoud,
        DateTime(2026, 9, 2, 12),
        total: const Money.pounds(500),
        isDebt: true,
      );
      await allocate(mahmoud, partial, const Money.pounds(600));
      await allocate(mahmoud, partial, const Money.pounds(400));

      expect(await source.getSales(_september), [
        ExportSale(
          id: sameSecond,
          createdAt: DateTime(2026, 9, 8, 15, 40),
          customerName: 'كريم',
          isDebt: false,
          total: const Money.pounds(950),
          paid: Money.zero,
          cost: Money.zero,
        ),
        ExportSale(
          id: partial,
          createdAt: DateTime(2026, 9, 8, 15, 40),
          customerName: 'محمود حسن',
          isDebt: true,
          total: const Money.pounds(3090),
          paid: const Money.pounds(1000),
          cost: const Money.pounds(2255),
        ),
        ExportSale(
          id: morning,
          createdAt: DateTime(2026, 9, 8, 9),
          customerName: 'كريم',
          isDebt: false,
          total: const Money.pounds(950),
          paid: Money.zero,
          cost: const Money.pounds(820),
        ),
        ExportSale(
          id: unpaid,
          createdAt: DateTime(2026, 9, 2, 12),
          customerName: 'محمود حسن',
          isDebt: true,
          total: const Money.pounds(500),
          paid: Money.zero,
          cost: Money.zero,
        ),
      ]);
    },
  );

  test(
    'expenses list newest first, equal times by id, a missing title kept null',
    () async {
      final tea = await spend(DateTime(2026, 9), title: 'شاي');
      final power = await spend(
        DateTime(2026, 9, 25, 11, 20),
        amount: const Money(20050),
        title: 'كهربا',
      );
      final untitled = await spend(DateTime(2026, 9, 25, 11, 20));

      expect(await source.getExpenses(_september), [
        Expense(
          id: untitled,
          spentAt: DateTime(2026, 9, 25, 11, 20),
          amount: const Money.pounds(50),
        ),
        Expense(
          id: power,
          spentAt: DateTime(2026, 9, 25, 11, 20),
          amount: const Money(20050),
          title: 'كهربا',
        ),
        Expense(
          id: tea,
          spentAt: DateTime(2026, 9),
          amount: const Money.pounds(50),
          title: 'شاي',
        ),
      ]);
    },
  );

  test('an empty month reads no sales and no expenses', () async {
    expect(await source.getSales(_september), isEmpty);
    expect(await source.getExpenses(_september), isEmpty);
  });

  test('a used-oil line sold at an agreed price is all profit', () async {
    final products = ProductsLocalDataSource(db: db);
    final id = await products.add(usedOilDraft());
    final usedOil = (await products.getAll()).singleWhere(
      (product) => product.id == id,
    );
    await SalesLocalDataSource(db: db).add(
      sampleSaleDraft(
        lines: [
          sampleLine(product: usedOil, unitPrice: const Money.pounds(350)),
        ],
      ),
    );
    final createdAt = (await db.select(db.sales).getSingle()).createdAt;
    final month = DateTime(createdAt.year, createdAt.month);

    final sale = (await source.getSales(month)).single;
    final profits = ProfitsExport(
      month: month,
      sales: [sale],
      expenses: const [],
    );

    expect(
      (sale.cost, sale.total, sale.profit),
      (Money.zero, const Money.pounds(700), const Money.pounds(700)),
    );
    expect(profits.salesProfit, const Money.pounds(700));
    expect(profits.days.single.salesProfit, const Money.pounds(700));
  });
}
