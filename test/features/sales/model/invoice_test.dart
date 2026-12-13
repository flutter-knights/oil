import 'package:flutter_test/flutter_test.dart';
import 'package:oil/core/utils/money.dart';
import 'package:oil/features/sales/model/invoice.dart';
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

  group('printedLines', () {
    InvoiceLine oil({
      int productId = 1,
      LineUnit unit = LineUnit.liter,
      int qty = 1000,
      Money unitPrice = const Money.pounds(150),
    }) => sampleInvoiceLine(
      productId: productId,
      unit: unit,
      qty: qty,
      unitPrice: unitPrice,
    );

    test('7 L and a later 0.5 L of one oil print as 7.5 L', () {
      final printed = printedLines([oil(qty: 7000), oil(qty: 500)]);

      expect(printed.length, 1);
      expect(printed.single.line.qty, 7500);
      expect(printed.single.total, const Money.pounds(1125));
    });

    test('two filters print as 2 pieces', () {
      final filter = sampleInvoiceLine(
        productId: 3,
        name: 'فلتر زيت',
        brand: '',
        grade: '',
        sizeMl: 0,
        qty: 1,
        unitPrice: const Money.pounds(120),
      );

      final printed = printedLines([filter, filter]);

      expect(printed.length, 1);
      expect(printed.single.line.qty, 2);
      expect(printed.single.total, const Money.pounds(240));
    });

    test('a quarter litre twice keeps the sum of its rounded totals', () {
      final quarter = oil(qty: 250, unitPrice: const Money.pounds(145));

      final printed = printedLines([quarter, quarter]);

      expect(printed.single.total, const Money.pounds(72));
    });

    test('another price, unit or product stays its own row', () {
      final lines = [
        oil(),
        oil(unitPrice: const Money.pounds(140)),
        oil(unit: LineUnit.whole),
        oil(productId: 2),
      ];

      final printed = printedLines(lines);

      expect([for (final row in printed) row.line], lines);
      expect(
        [for (final row in printed) row.total],
        [for (final line in lines) line.total],
      );
    });

    test('the merged row sits where its first line was', () {
      final a = oil();
      final b = oil(productId: 2);

      final printed = printedLines([a, b, oil(qty: 2000)]);

      expect(printed.map((row) => row.line.productId), [1, 2]);
      expect(printed.first.line.qty, 3000);
    });

    test('printed totals add up to the invoice total', () {
      final lines = [
        oil(qty: 250, unitPrice: const Money.pounds(145)),
        oil(productId: 2, unit: LineUnit.whole, qty: 3),
        oil(qty: 250, unitPrice: const Money.pounds(145)),
        oil(qty: 7000),
        oil(productId: 2, unit: LineUnit.whole, qty: 1),
      ];

      expect(
        printedLines(lines).fold(Money.zero, (sum, row) => sum + row.total),
        lines.fold(Money.zero, (sum, line) => sum + line.total),
      );
    });
  });
}
