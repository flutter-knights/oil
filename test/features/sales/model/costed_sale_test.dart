import 'package:flutter_test/flutter_test.dart';
import 'package:oil/core/utils/money.dart';

import '../../../support/sales.dart';

void main() {
  test('a cash sale writes no payment and reads fully collected', () {
    final sale = sampleCostedSale();

    expect(
      (sale.paid, sale.remaining, sale.collected),
      (Money.zero, Money.zero, const Money.pounds(400)),
    );
  });

  test('a part-paid debt sale owes the rest of its total', () {
    final sale = sampleCostedSale(
      isDebt: true,
      total: const Money.pounds(1000),
      paid: const Money.pounds(400),
    );

    expect(
      (sale.remaining, sale.collected),
      (const Money.pounds(600), const Money.pounds(400)),
    );
  });

  test('a paid-off debt sale owes nothing', () {
    final sale = sampleCostedSale(
      isDebt: true,
      total: const Money.pounds(1000),
      paid: const Money.pounds(1000),
    );

    expect(
      (sale.remaining, sale.collected),
      (Money.zero, const Money.pounds(1000)),
    );
  });

  test('profit is the total less the cost, negative below cost', () {
    expect(sampleCostedSale().profit, const Money.pounds(100));
    expect(
      sampleCostedSale(
        total: const Money.pounds(700),
        cost: const Money.pounds(820),
      ).profit,
      const Money.pounds(-120),
    );
  });
}
