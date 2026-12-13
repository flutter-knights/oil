import 'package:drift/drift.dart';

import 'suppliers_table.dart';

@DataClassName('SupplierInvoiceRow')
class SupplierInvoices extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get supplierId => integer().references(Suppliers, #id)();
  DateTimeColumn get createdAt => dateTime()();
  IntColumn get total =>
      integer().customConstraint('NOT NULL CHECK (total > 0)')();
  BoolColumn get isOpening => boolean().withDefault(const Constant(false))();
  DateTimeColumn get voidedAt => dateTime().nullable()();
}
