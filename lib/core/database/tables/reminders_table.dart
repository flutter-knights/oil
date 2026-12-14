import 'package:drift/drift.dart';

import 'customers_table.dart';
import 'sales_table.dart';

@DataClassName('ReminderRow')
class Reminders extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get saleId => integer().nullable().references(Sales, #id)();
  IntColumn get customerId => integer().references(Customers, #id)();
  TextColumn get plate => text().nullable()();
  TextColumn get kind => text()
      .withDefault(const Constant('engine'))
      .check(
        const CustomExpression<String>(
          'kind',
        ).isIn(const ['engine', 'gearbox']),
      )();
  DateTimeColumn get changedOn => dateTime()();
  DateTimeColumn get remindOn => dateTime()();
  DateTimeColumn get sentAt => dateTime().nullable()();
  @ReferenceName('clearedReminders')
  IntColumn get clearedBy => integer().nullable().references(Sales, #id)();
  @ReferenceName('replacedReminders')
  IntColumn get replacedBy => integer().nullable().references(Reminders, #id)();

  @override
  List<Set<Column>> get uniqueKeys => [
    {saleId, kind},
  ];
}
