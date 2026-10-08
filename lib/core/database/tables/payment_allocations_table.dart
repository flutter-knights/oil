import 'package:drift/drift.dart';

import 'payments_table.dart';
import 'sales_table.dart';

@DataClassName('PaymentAllocationRow')
class PaymentAllocations extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get paymentId => integer().references(Payments, #id)();
  IntColumn get saleId => integer().references(Sales, #id)();
  IntColumn get amount =>
      integer().customConstraint('NOT NULL CHECK (amount > 0)')();
}
