import 'package:drift/drift.dart';

import 'customers_table.dart';

@DataClassName('PaymentRow')
class Payments extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get customerId => integer().references(Customers, #id)();
  IntColumn get amount =>
      integer().customConstraint('NOT NULL CHECK (amount > 0)')();
  DateTimeColumn get createdAt => dateTime()();
  TextColumn get source => text().customConstraint(
    "NOT NULL CHECK (source IN ('sale', 'collection'))",
  )();
  DateTimeColumn get voidedAt => dateTime().nullable()();
}
