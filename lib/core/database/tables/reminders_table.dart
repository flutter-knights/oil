import 'package:drift/drift.dart';

import 'sales_table.dart';

@DataClassName('ReminderRow')
class Reminders extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get saleId => integer().unique().references(Sales, #id)();
  DateTimeColumn get remindOn => dateTime()();
  DateTimeColumn get sentAt => dateTime().nullable()();
  @ReferenceName('clearedReminders')
  IntColumn get clearedBy => integer().nullable().references(Sales, #id)();
}
