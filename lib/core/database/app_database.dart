import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';

import 'tables/customers_table.dart';
import 'tables/expenses_table.dart';
import 'tables/payment_allocations_table.dart';
import 'tables/payments_table.dart';
import 'tables/products_table.dart';
import 'tables/reminders_table.dart';
import 'tables/sale_lines_table.dart';
import 'tables/sales_table.dart';
import 'tables/settings_table.dart';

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
  ],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase([QueryExecutor? executor])
    : super(executor ?? driftDatabase(name: 'oil'));

  @override
  int get schemaVersion => 2;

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
    },
  );
}

extension SaleLinesCheck on AppDatabase {
  Expression<bool> hasLines() => existsQuery(
    select(saleLines)..where((line) => line.saleId.equalsExp(sales.id)),
  );
}
