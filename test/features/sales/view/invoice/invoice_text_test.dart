import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:oil/core/utils/money.dart';
import 'package:oil/features/sales/model/invoice.dart';
import 'package:oil/features/sales/model/line_unit.dart';
import 'package:oil/features/sales/view/invoice/invoice_text.dart';
import 'package:oil/l10n/gen/app_localizations.dart';

InvoiceLine _line({
  String? name,
  String brand = 'Mobil',
  String grade = 'Super 5W-30',
  int sizeMl = 4000,
  LineUnit unit = LineUnit.whole,
  int qty = 2,
}) => InvoiceLine(
  productId: 1,
  name: name,
  brand: brand,
  grade: grade,
  sizeMl: sizeMl,
  unit: unit,
  qty: qty,
  unitPrice: const Money.pounds(900),
);

void main() {
  final ar = lookupAppLocalizations(const Locale('ar'));

  test('a container line reads its size and its jerrycans', () {
    final line = _line();

    expect(invoiceLineName(line), 'Mobil Super 5W-30');
    expect(invoiceLineSize(ar, line), '4 لتر');
    expect(invoiceLineQuantity(ar, line), '2 جركن');
    expect(invoiceLineQuantity(ar, _line(qty: 1)), '1 جركن');
    expect(invoiceLineQuantity(ar, _line(qty: 3)), '3 جراكن');
  });

  test('a piece line has no size and counts pieces', () {
    final line = _line(name: 'فلتر زيت', brand: '', grade: '', sizeMl: 0);

    expect(invoiceLineName(line), 'فلتر زيت');
    expect(invoiceLineSize(ar, line), '');
    expect(invoiceLineQuantity(ar, line), '2 قطعة');
    expect(invoiceLineQuantity(ar, _line(sizeMl: 0, qty: 3)), '3 قطع');
  });

  test('a litre line reads «سايب» and its litres', () {
    final line = _line(
      brand: 'Castrol',
      grade: 'GTX 20W-50',
      unit: LineUnit.liter,
      qty: 6000,
    );

    expect(invoiceLineName(line), 'Castrol GTX 20W-50');
    expect(invoiceLineSize(ar, line), 'سايب');
    expect(invoiceLineQuantity(ar, line), '6 لتر');
  });

  test('a fraction of a litre reads as a decimal', () {
    final line = _line(unit: LineUnit.liter, qty: 250);

    expect(invoiceLineQuantity(ar, line), '0.25 لتر');
    expect(
      invoiceLineQuantity(ar, _line(unit: LineUnit.liter, qty: 500)),
      '0.5 لتر',
    );
  });

  test('a product of 1 L or less counts bottles', () {
    expect(invoiceLineSize(ar, _line(sizeMl: 1000)), '1 لتر');
    expect(invoiceLineQuantity(ar, _line(sizeMl: 1000)), '2 عبوة');
    expect(invoiceLineSize(ar, _line(sizeMl: 500, qty: 3)), '0.5 لتر');
    expect(invoiceLineQuantity(ar, _line(sizeMl: 500, qty: 3)), '3 عبوات');
  });

  test('a named product shows its name, ready for the PDF', () {
    expect(invoiceLineName(_line(name: 'زيت فرامل')), 'زيت فرامل');
    expect(invoiceLineName(_line(name: 'زيت عادي')), 'زيت عاد\u0649');
  });

  test('the invoice title carries its number bare', () {
    expect(ar.invoiceTitle(1065), 'فاتورة 1065');
    expect(
      lookupAppLocalizations(const Locale('en')).invoiceTitle(1065),
      'Invoice 1065',
    );
  });

  test('an amount is bare, with its grouping and piasters', () {
    expect(invoiceAmount(const Money.pounds(3090)), '3,090');
    expect(invoiceAmount(Money.zero), '0');
    expect(invoiceAmount(const Money(21550)), '215.50');
  });
}
