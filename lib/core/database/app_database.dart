import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';

import '../../features/products/model/oil_change.dart';
import '../utils/day_clock.dart';
import 'tables/customers_table.dart';
import 'tables/expenses_table.dart';
import 'tables/payment_allocations_table.dart';
import 'tables/payments_table.dart';
import 'tables/products_table.dart';
import 'tables/reminders_table.dart';
import 'tables/sale_lines_table.dart';
import 'tables/sales_table.dart';
import 'tables/settings_table.dart';
import 'tables/supplier_allocations_table.dart';
import 'tables/supplier_invoices_table.dart';
import 'tables/supplier_payments_table.dart';
import 'tables/suppliers_table.dart';

part 'app_database.g.dart';

@DriftDatabase(
  tables: [
    Products,
    Customers,
    Sales,
    SaleLines,
    Payments,
    PaymentAllocations,
    Expenses,
    Settings,
    Reminders,
    Suppliers,
    SupplierInvoices,
    SupplierPayments,
    SupplierAllocations,
  ],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase([QueryExecutor? executor])
    : super(executor ?? driftDatabase(name: 'oil'));

  @override
  int get schemaVersion => 3;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (m) async {
      await m.createAll();
      await into(settings).insert(
        SettingsCompanion.insert(
          id: const Value(1),
          shopName: 'محل الجنزوري للزيوت',
        ),
        mode: InsertMode.insertOrIgnore,
      );
    },
    onUpgrade: (m, from, to) async {
      if (from < 2) await m.createTable(reminders);
      if (from < 3) {
        if (from == 2) {
          await m.alterTable(
            TableMigration(
              reminders,
              columnTransformer: {
                reminders.customerId: const CustomExpression<int>(
                  '(SELECT customer_id FROM sales WHERE sales.id = reminders.sale_id)',
                ),
                reminders.plate: const CustomExpression<String>(
                  '(SELECT plate FROM sales WHERE sales.id = reminders.sale_id)',
                ),
                reminders.changedOn: const CustomExpression<DateTime>(
                  '(SELECT created_at FROM sales WHERE sales.id = reminders.sale_id)',
                ),
              },
              newColumns: [reminders.kind, reminders.replacedBy],
            ),
          );
          await dateReminderChanges();
          await kindReminders();
        }
        await m.createTable(suppliers);
        await m.createTable(supplierInvoices);
        await m.createTable(supplierPayments);
        await m.createTable(supplierAllocations);
      }
    },
    beforeOpen: (_) async {
      await customStatement('PRAGMA foreign_keys = ON');
      await customStatement(
        'CREATE INDEX IF NOT EXISTS sale_lines_sale_id ON sale_lines (sale_id)',
      );
      await customStatement(
        'CREATE INDEX IF NOT EXISTS payment_allocations_sale_id '
        'ON payment_allocations (sale_id)',
      );
      await customStatement(
        'CREATE INDEX IF NOT EXISTS supplier_allocations_invoice_id '
        'ON supplier_allocations (invoice_id)',
      );
      await customStatement(
        'CREATE INDEX IF NOT EXISTS reminders_replaced_by '
        'ON reminders (replaced_by)',
      );
    },
  );

  Future<void> dateReminderChanges() async {
    final rows = await (selectOnly(
      reminders,
    )..addColumns([reminders.id, reminders.changedOn])).get();
    for (final row in rows) {
      final changedOn = row.read(reminders.changedOn)!;
      final day = dateOnly(changedOn);
      if (day == changedOn) continue;
      await (update(reminders)
            ..where((reminder) => reminder.id.equals(row.read(reminders.id)!)))
          .write(RemindersCompanion(changedOn: Value(day)));
    }
  }

  Future<void> kindReminders() async {
    final rows = await (select(reminders).join([
      innerJoin(saleLines, saleLines.saleId.equalsExp(reminders.saleId)),
      innerJoin(products, products.id.equalsExp(saleLines.productId)),
    ])).get();
    final lines = <int, List<OilLine>>{};
    for (final row in rows) {
      final line = row.readTable(saleLines);
      final product = row.readTable(products);
      lines.putIfAbsent(row.readTable(reminders).id, () => []).add((
        brand: product.brand,
        grade: product.grade,
        name: product.name,
        sizeMl: product.sizeMl,
        byLiter: line.unit == 'liter',
        qty: line.qty,
        usedOil: product.usedOil,
      ));
    }
    for (final MapEntry(key: id, value: oil) in lines.entries) {
      final visits = visitsOf(oil);
      if (visits.containsKey(OilKind.engine) ||
          !visits.containsKey(OilKind.gearbox)) {
        continue;
      }
      await (update(reminders)..where((reminder) => reminder.id.equals(id)))
          .write(const RemindersCompanion(kind: Value('gearbox')));
    }
  }
}

extension SaleLinesCheck on AppDatabase {
  Expression<bool> hasLines() => existsQuery(
    select(saleLines)..where((line) => line.saleId.equalsExp(sales.id)),
  );
}
