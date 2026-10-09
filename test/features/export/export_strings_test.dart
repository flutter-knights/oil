import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:oil/features/export/model/export_kind.dart';
import 'package:oil/features/export/view/widgets/export_text.dart';
import 'package:oil/l10n/gen/app_localizations.dart';

void main() {
  final ar = lookupAppLocalizations(const Locale('ar'));
  final en = lookupAppLocalizations(const Locale('en'));

  test('the five buttons are labelled in 09\'s order', () {
    expect(
      [for (final kind in ExportKind.values) kind.label(ar)],
      ['المخزون', 'النواقص', 'العملاء', 'المبيعات', 'الأرباح'],
    );
    expect(
      [for (final kind in ExportKind.values) kind.label(en)],
      ['Stock', 'Shortages', 'Customers', 'Sales', 'Profits'],
    );
  });

  test('the card, the files and their sheets read as 09 and 12 draw them', () {
    expect(ar.exportTitle, 'تصدير Excel');
    expect(ar.exportStock, 'المخزون');
    expect(ar.exportShortages, 'النواقص');
    expect(ar.exportProfits, 'الأرباح');
    expect(ar.exportDaily, 'ملخص يومي');
    expect(ar.exportProfitByInvoice, 'الأرباح بالفاتورة');
    expect(ar.exportExpenses, 'المصروفات');
  });

  test('the columns read as 12 draws them', () {
    expect(ar.exportSalesProfit, 'ربح المبيعات');
    expect(ar.exportNet, 'الصافي');
    expect(ar.exportTime, 'الوقت');
    expect(ar.exportInvoice, 'فاتورة');
    expect(ar.exportSaleType, 'النوع');
    expect(ar.exportSealed, 'المقفول');
    expect(ar.exportUnitPrice, 'سعر الجركن/العبوة');
  });

  test('every export string has English', () {
    expect(en.exportTitle, 'Export to Excel');
    expect(en.exportStock, 'Stock');
    expect(en.exportShortages, 'Shortages');
    expect(en.exportProfits, 'Profits');
    expect(en.exportDaily, 'Daily summary');
    expect(en.exportProfitByInvoice, 'Profit by invoice');
    expect(en.exportExpenses, 'Expenses');
    expect(en.exportSalesProfit, 'Sales profit');
    expect(en.exportNet, 'Net');
    expect(en.exportTime, 'Time');
    expect(en.exportInvoice, 'Invoice');
    expect(en.exportSaleType, 'Type');
    expect(en.exportSealed, 'Sealed');
    expect(en.exportUnitPrice, 'Jerrycan/bottle price');
  });
}
