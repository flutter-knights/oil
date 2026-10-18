import 'package:flutter_test/flutter_test.dart';
import 'package:oil/features/export/model/export_data.dart';
import 'package:oil/features/export/model/export_kind.dart';
import 'package:oil/features/sales/model/profit.dart';

final _september = DateTime(2026, 9);

void main() {
  test('each export names its kind, in 09\'s order', () {
    final day = DateTime(2026, 9, 25);

    expect([
      StockExport(day: day, products: const []).kind,
      ShortagesExport(day: day, products: const []).kind,
      CustomersExport(day: day, customers: const []).kind,
      SalesExport(month: _september, sales: const []).kind,
      ProfitsExport(
        month: _september,
        profit: const Profit(sales: [], expenses: []),
      ).kind,
    ], ExportKind.values);
  });
}
