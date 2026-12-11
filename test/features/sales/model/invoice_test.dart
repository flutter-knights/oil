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

  group('nextOilChange', () {
    final today = DateTime(2026, 9, 25, 16);
    final oneCan = [sampleInvoiceLine(qty: 1)];

    test('a 4 L can of 5W-30 is due six months after the invoice', () {
      expect(
        sampleInvoice(lines: oneCan).nextOilChange(today),
        DateTime(2027, 3, 25, 15, 40),
      );
    });

    test('the grade of the main line picks the months', () {
      expect(
        sampleInvoice(
          lines: [sampleInvoiceLine(grade: '15W-40', qty: 1)],
        ).nextOilChange(today),
        DateTime(2026, 12, 25, 15, 40),
      );
    });

    test('a top-up under 3 L, a lone filter and a gear oil have none', () {
      expect(
        sampleInvoice(
          lines: [sampleInvoiceLine(sizeMl: 1000, qty: 1)],
        ).nextOilChange(today),
        isNull,
      );
      expect(
        sampleInvoice(
          lines: [
            sampleInvoiceLine(
              name: 'فلتر زيت',
              brand: '',
              grade: '',
              sizeMl: 0,
              qty: 1,
            ),
          ],
        ).nextOilChange(today),
        isNull,
      );
      expect(
        sampleInvoice(
          lines: [sampleInvoiceLine(grade: '80W-90', qty: 1)],
        ).nextOilChange(today),
        isNull,
      );
    });

    test('a voided invoice and an old debt have none', () {
      expect(
        sampleInvoice(lines: oneCan, isVoided: true).nextOilChange(today),
        isNull,
      );
      expect(sampleInvoice(lines: const []).nextOilChange(today), isNull);
    });

    test(
      'an invoice dated far enough back that the day has passed has none',
      () {
        expect(
          sampleInvoice(
            lines: oneCan,
            createdAt: DateTime(2026, 1, 10),
          ).nextOilChange(today),
          isNull,
        );
      },
    );

    test('the due day itself still has one', () {
      expect(
        sampleInvoice(
          lines: oneCan,
          createdAt: DateTime(2026, 3, 25, 9),
        ).nextOilChange(today),
        DateTime(2026, 9, 25, 9),
      );
    });
  });
}
