import 'package:drift/drift.dart';

import '../../../core/database/app_database.dart';
import '../../../core/utils/money.dart';
import '../model/customer.dart';
import '../model/expense.dart';
import '../model/expense_draft.dart';
import '../model/sale_draft.dart';
import '../model/sale_line.dart';
import '../model/sale_summary.dart';
import '../model/stock.dart';

class SalesLocalDataSource {
  final AppDatabase db;

  const SalesLocalDataSource({required this.db});

  Stream<List<SaleSummary>> watchDay(DateTime day) {
    final sales = db.sales;
    final customers = db.customers;
    final lines = db.saleLines;
    final allocations = db.paymentAllocations;
    final paid = subqueryExpression<int>(
      db.selectOnly(allocations)
        ..addColumns([allocations.amount.sum()])
        ..where(allocations.saleId.equalsExp(sales.id)),
    );
    final lineCount = subqueryExpression<int>(
      db.selectOnly(lines)
        ..addColumns([countAll()])
        ..where(lines.saleId.equalsExp(sales.id)),
    );
    final query =
        db.select(sales).join([
            innerJoin(customers, customers.id.equalsExp(sales.customerId)),
          ])
          ..addColumns([paid, lineCount])
          ..where(_onDay(sales.createdAt, day))
          ..orderBy([
            OrderingTerm.desc(sales.createdAt),
            OrderingTerm.desc(sales.id),
          ]);
    return query.map((row) {
      final sale = row.readTable(sales);
      return SaleSummary(
        id: sale.id,
        customerName: row.readTable(customers).name,
        createdAt: sale.createdAt,
        total: Money(sale.total),
        isDebt: sale.isDebt,
        plate: sale.plate,
        paid: Money(row.read(paid) ?? 0),
        lineCount: row.read(lineCount) ?? 0,
      );
    }).watch();
  }

  Stream<List<Expense>> watchExpenses(DateTime day) {
    final query = db.select(db.expenses)
      ..where((row) => _onDay(row.spentAt, day))
      ..orderBy([
        (row) => OrderingTerm.asc(row.spentAt),
        (row) => OrderingTerm.asc(row.id),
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
        .watch();
  }

  Future<List<Customer>> getCustomers() {
    final query = db.select(db.customers)
      ..orderBy([(row) => OrderingTerm.asc(row.name)]);
    return query
        .map((row) => Customer(id: row.id, name: row.name, phone: row.phone))
        .get();
  }

  Future<List<String>> recentExpenseTitles() {
    final expenses = db.expenses;
    final title = expenses.title;
    final query = db.selectOnly(expenses)
      ..addColumns([title])
      ..where(title.isNotNull() & title.isNotValue(''))
      ..groupBy([title])
      ..orderBy([
        OrderingTerm.desc(expenses.spentAt.max()),
        OrderingTerm.desc(expenses.id.max()),
      ])
      ..limit(4);
    return query.map((row) => row.read(title)!).get();
  }

  Future<int> add(SaleDraft draft) {
    return db.transaction(() async {
      final now = DateTime.now();
      final customerId = await _customerId(draft);
      final saleId = await db
          .into(db.sales)
          .insert(
            SalesCompanion.insert(
              customerId: customerId,
              createdAt: now,
              total: draft.total.piasters,
              isDebt: draft.isDebt,
              plate: Value(draft.plate),
            ),
          );
      for (final line in draft.lines) {
        await db
            .into(db.saleLines)
            .insert(
              SaleLinesCompanion.insert(
                saleId: saleId,
                productId: line.product.id,
                unit: line.unit.name,
                qty: line.qty,
                listPrice: line.listPrice.piasters,
                unitPrice: line.unitPrice.piasters,
                costSnapshot: line.unitCost.piasters,
              ),
            );
        await _takeStock(line);
      }
      final paid = draft.paidNow.piasters;
      if (draft.isDebt && paid > 0) {
        final paymentId = await db
            .into(db.payments)
            .insert(
              PaymentsCompanion.insert(
                customerId: customerId,
                amount: paid,
                createdAt: now,
                source: 'sale',
              ),
            );
        await db
            .into(db.paymentAllocations)
            .insert(
              PaymentAllocationsCompanion.insert(
                paymentId: paymentId,
                saleId: saleId,
                amount: paid,
              ),
            );
      }
      return saleId;
    });
  }

  Future<int> addExpense(ExpenseDraft draft) {
    return db
        .into(db.expenses)
        .insert(
          ExpensesCompanion.insert(
            spentAt: draft.spentAt,
            amount: draft.amount.piasters,
            title: Value(draft.title),
          ),
        );
  }

  Future<void> updateExpense(int id, ExpenseDraft draft) {
    return (db.update(db.expenses)..where((row) => row.id.equals(id))).write(
      ExpensesCompanion(
        spentAt: Value(draft.spentAt),
        amount: Value(draft.amount.piasters),
        title: Value(draft.title),
      ),
    );
  }

  Future<void> deleteExpense(int id) {
    return (db.delete(db.expenses)..where((row) => row.id.equals(id))).go();
  }

  Future<int> _customerId(SaleDraft draft) async {
    final phone = draft.phone;
    final savedPhone = draft.isDebt && phone != null && phone.isNotEmpty
        ? phone
        : null;
    final id = draft.customerId;
    if (id == null) {
      return db
          .into(db.customers)
          .insert(
            CustomersCompanion.insert(
              name: draft.customerName,
              phone: Value(savedPhone),
            ),
          );
    }
    if (savedPhone != null) {
      await (db.update(db.customers)..where((row) => row.id.equals(id))).write(
        CustomersCompanion(phone: Value(savedPhone)),
      );
    }
    return id;
  }

  Future<void> _takeStock(SaleLine line) async {
    final id = line.product.id;
    final product = await (db.select(
      db.products,
    )..where((row) => row.id.equals(id))).getSingle();
    final stock = stockAfter(
      (sealedQty: product.sealedQty, looseMl: product.looseMl),
      sizeMl: product.sizeMl,
      unit: line.unit,
      qty: line.qty,
    );
    await (db.update(db.products)..where((row) => row.id.equals(id))).write(
      ProductsCompanion(
        sealedQty: Value(stock.sealedQty),
        looseMl: Value(stock.looseMl),
      ),
    );
  }

  Expression<bool> _onDay(Expression<DateTime> column, DateTime day) {
    final start = DateTime(day.year, day.month, day.day);
    final end = DateTime(day.year, day.month, day.day + 1);
    return column.isBiggerOrEqualValue(start) & column.isSmallerThanValue(end);
  }
}
