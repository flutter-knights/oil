import 'package:flutter_test/flutter_test.dart';
import 'package:oil/core/utils/money.dart';
import 'package:oil/features/sales/model/line_unit.dart';

import '../../../support/sales.dart';

void main() {
  test('a container line counts containers at the agreed price', () {
    final line = sampleInvoiceLine();

    expect(line.count, 2);
    expect(line.total, const Money.pounds(1800));
  });

  test('a litre line keeps millilitres and prices by the litre', () {
    final line = sampleInvoiceLine(
      name: null,
      brand: 'Castrol',
      grade: 'GTX 20W-50',
      unit: LineUnit.liter,
      qty: 6000,
      unitPrice: const Money.pounds(215),
    );

    expect(line.count, 6);
    expect(line.total, const Money.pounds(1290));
  });

  test('the sample is frame 08: its lines add up to its total', () {
    final invoice = sampleInvoice();

    expect(
      invoice.lines.fold(Money.zero, (sum, line) => sum + line.total),
      invoice.total,
    );
    expect(sampleInvoice(), sampleInvoice());
    expect(sampleInvoice(paid: Money.zero), isNot(sampleInvoice()));
  });

  test('a debt invoice owes the rest of its total, a cash one nothing', () {
    expect(sampleInvoice().remaining, const Money.pounds(2090));
    expect(sampleInvoice(paid: Money.zero).remaining, const Money.pounds(3090));
    expect(sampleInvoice(isDebt: false, plate: null).remaining, Money.zero);
  });

  test('the customer’s phone is part of an invoice’s value', () {
    expect(sampleInvoice(customerPhone: '01012345678'), isNot(sampleInvoice()));
  });
}
