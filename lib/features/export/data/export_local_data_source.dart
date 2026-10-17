import 'package:drift/drift.dart';

import '../../../core/database/app_database.dart';
import '../../../core/utils/money.dart';
import '../../sales/model/costed_sale.dart';
import '../../sales/model/expense.dart';
import '../../sales/model/line_unit.dart';

class ExportLocalDataSource {
  final AppDatabase db;

  const ExportLocalDataSource({required this.db});

  Future<List<CostedSale>> getSales(DateTime month) {
    return db.transaction(() async {
      final sales = db.sales;
      final customers = db.customers;
      final lines = db.saleLines;
      final paid = _paid();
      final saleQuery =
          db.select(sales).join([
              innerJoin(customers, customers.id.equalsExp(sales.customerId)),
            ])
            ..addColumns([paid])
            ..where(_inMonth(sales.createdAt, month))
            ..orderBy([
              OrderingTerm.desc(sales.createdAt),
              OrderingTerm.desc(sales.id),
            ]);
      final lineQuery = db.select(lines).join([
        innerJoin(sales, sales.id.equalsExp(lines.saleId), useColumns: false),
      ])..where(_inMonth(sales.createdAt, month));
      final saleRows = await saleQuery.get();
      final costs = <int, Money>{};
      for (final row in await lineQuery.get()) {
        final line = row.readTable(lines);
        final cost = LineUnit.values
            .byName(line.unit)
            .times(Money(line.costSnapshot), line.qty);
        costs.update(line.saleId, (sum) => sum + cost, ifAbsent: () => cost);
      }
      return saleRows.map((row) {
        final sale = row.readTable(sales);
        return CostedSale(
          id: sale.id,
          createdAt: sale.createdAt,
          customerName: row.readTable(customers).name,
          isDebt: sale.isDebt,
          total: Money(sale.total),
          paid: Money(row.read(paid) ?? 0),
          cost: costs[sale.id] ?? Money.zero,
        );
      }).toList();
    });
  }

  Future<List<Expense>> getExpenses(DateTime month) {
    final query = db.select(db.expenses)
      ..where((row) => _inMonth(row.spentAt, month))
      ..orderBy([
        (row) => OrderingTerm.desc(row.spentAt),
        (row) => OrderingTerm.desc(row.id),
      ]);
    return query
        .map(
          (row) => Expense(
            id: row.id,
            spentAt: row.spentAt,
            amount: Money(row.amount),
            title: row.title,
          ),
        )
        .get();
  }

  Expression<int> _paid() {
    final allocations = db.paymentAllocations;
    return subqueryExpression<int>(
      db.selectOnly(allocations)
        ..addColumns([allocations.amount.sum()])
        ..where(allocations.saleId.equalsExp(db.sales.id)),
    );
  }

  Expression<bool> _inMonth(Expression<DateTime> column, DateTime month) {
    final start = DateTime(month.year, month.month);
    final end = DateTime(month.year, month.month + 1);
    return column.isBiggerOrEqualValue(start) & column.isSmallerThanValue(end);
  }
}
