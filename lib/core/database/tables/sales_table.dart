import 'package:drift/drift.dart';

import 'customers_table.dart';

@DataClassName('SaleRow')
class Sales extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get customerId => integer().references(Customers, #id)();
  DateTimeColumn get createdAt => dateTime()();
  IntColumn get total => integer()();
  BoolColumn get isDebt => boolean()();
  TextColumn get plate => text().nullable()();
  DateTimeColumn get voidedAt => dateTime().nullable()();

  @override
  List<String> get customConstraints => [
    'CHECK (is_debt = 0 OR plate IS NOT NULL)',
  ];
}
