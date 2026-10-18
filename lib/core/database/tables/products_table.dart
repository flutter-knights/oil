import 'package:drift/drift.dart';

@DataClassName('ProductRow')
class Products extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get name => text().nullable()();
  TextColumn get brand => text()();
  TextColumn get grade => text()();
  IntColumn get sizeMl => integer()();
  TextColumn get saleMode => text().customConstraint(
    "NOT NULL CHECK (sale_mode IN ('whole', 'liter', 'both'))",
  )();
  IntColumn get cost => integer()();
  IntColumn get wholePrice => integer().nullable()();
  IntColumn get literPrice => integer().nullable()();
  IntColumn get sealedQty => integer()();
  IntColumn get looseMl => integer()();
  IntColumn get minSealed => integer()();
  DateTimeColumn get stoppedAt => dateTime().nullable()();
  BoolColumn get usedOil => boolean().withDefault(const Constant(false))();
  TextColumn get barcode => text().nullable().unique()();
}
