import 'package:mocktail/mocktail.dart';
import 'package:oil/core/utils/money.dart';
import 'package:oil/features/products/model/product.dart';
import 'package:oil/features/sales/data/sales_repository.dart';
import 'package:oil/features/sales/model/customer.dart';
import 'package:oil/features/sales/model/expense.dart';
import 'package:oil/features/sales/model/line_unit.dart';
import 'package:oil/features/sales/model/sale_draft.dart';
import 'package:oil/features/sales/model/sale_line.dart';
import 'package:oil/features/sales/model/sale_summary.dart';

import 'products.dart';

Customer sampleCustomer({
  int id = 1,
  String name = 'محمد فتحي',
  String? phone,
}) => Customer(id: id, name: name, phone: phone);

SaleLine sampleLine({
  Product? product,
  LineUnit unit = LineUnit.whole,
  int qty = 2,
  Money? listPrice,
  Money? unitPrice,
}) {
  final item = product ?? sampleProduct();
  final price = unit == LineUnit.whole ? item.wholePrice : item.literPrice;
  final list = listPrice ?? price!;
  return SaleLine(
    product: item,
    unit: unit,
    qty: qty,
    listPrice: list,
    unitPrice: unitPrice ?? list,
  );
}

SaleDraft sampleSaleDraft({
  int? customerId,
  String customerName = 'محمد فتحي',
  String? phone,
  bool isDebt = false,
  String? plate,
  Money paidNow = Money.zero,
  List<SaleLine>? lines,
}) => SaleDraft(
  customerId: customerId,
  customerName: customerName,
  phone: phone,
  isDebt: isDebt,
  plate: plate,
  paidNow: paidNow,
  lines: lines ?? [sampleLine()],
);

SaleSummary sampleSummary({
  int id = 1065,
  String customerName = 'محمد فتحي',
  DateTime? createdAt,
  Money total = const Money.pounds(3090),
  bool isDebt = false,
  String? plate,
  Money paid = Money.zero,
  int lineCount = 2,
}) => SaleSummary(
  id: id,
  customerName: customerName,
  createdAt: createdAt ?? DateTime(2026, 9, 25, 15, 40),
  total: total,
  isDebt: isDebt,
  plate: plate,
  paid: paid,
  lineCount: lineCount,
);

Expense sampleExpense({
  int id = 1,
  DateTime? spentAt,
  Money amount = const Money.pounds(50),
  String? title = 'شاي وقهوة',
}) => Expense(
  id: id,
  spentAt: spentAt ?? DateTime(2026, 9, 25, 11, 20),
  amount: amount,
  title: title,
);

class MockSalesRepository extends Mock implements SalesRepository {}
