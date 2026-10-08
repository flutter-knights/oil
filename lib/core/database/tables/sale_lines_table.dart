import 'package:drift/drift.dart';

import 'products_table.dart';
import 'sales_table.dart';

@DataClassName('SaleLineRow')
class SaleLines extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get saleId => integer().references(Sales, #id)();
  IntColumn get productId => integer().references(Products, #id)();
  TextColumn get unit =>
      text().customConstraint("NOT NULL CHECK (unit IN ('whole', 'liter'))")();
  IntColumn get qty => integer().customConstraint('NOT NULL CHECK (qty > 0)')();
  IntColumn get listPrice => integer()();
  IntColumn get unitPrice =>
      integer().customConstraint('NOT NULL CHECK (unit_price > 0)')();
  IntColumn get costSnapshot => integer()();
}
