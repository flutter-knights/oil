import 'package:drift/drift.dart';

import 'suppliers_table.dart';

@DataClassName('SupplierPaymentRow')
class SupplierPayments extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get supplierId => integer().references(Suppliers, #id)();
  IntColumn get amount =>
      integer().customConstraint('NOT NULL CHECK (amount > 0)')();
  DateTimeColumn get createdAt => dateTime()();
  TextColumn get source => text().customConstraint(
    "NOT NULL CHECK (source IN ('invoice', 'payment'))",
  )();
  DateTimeColumn get voidedAt => dateTime().nullable()();
}
