import 'package:drift/drift.dart';

import 'supplier_invoices_table.dart';
import 'supplier_payments_table.dart';

@DataClassName('SupplierAllocationRow')
class SupplierAllocations extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get paymentId => integer().references(SupplierPayments, #id)();
  IntColumn get invoiceId => integer().references(SupplierInvoices, #id)();
  IntColumn get amount =>
      integer().customConstraint('NOT NULL CHECK (amount > 0)')();
}
