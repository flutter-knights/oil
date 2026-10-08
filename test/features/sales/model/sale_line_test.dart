import 'package:flutter_test/flutter_test.dart';
import 'package:oil/core/utils/money.dart';
import 'package:oil/features/sales/model/line_unit.dart';

import '../../../support/products.dart';
import '../../../support/sales.dart';

void main() {
  test('a container line counts containers at the container price', () {
    final line = sampleLine(qty: 2, unitPrice: const Money.pounds(900));

    expect(line.count, 2);
    expect(line.total, const Money.pounds(1800));
    expect(line.listTotal, const Money.pounds(1900));
    expect(line.discount, const Money.pounds(50));
    expect(line.unitCost, const Money.pounds(820));
  });

  test('a litre line keeps millilitres and prices by the litre', () {
    final line = sampleLine(
      unit: LineUnit.liter,
      qty: 6000,
      listPrice: const Money.pounds(215),
    );

    expect(line.count, 6);
    expect(line.total, const Money.pounds(1290));
    expect(line.listTotal, const Money.pounds(1290));
    expect(line.discount, Money.zero);
    expect(line.unitCost, const Money.pounds(205));
  });

  test('a litre costs the container over its litres, to the piaster', () {
    Money litreCost(int sizeMl) => sampleLine(
      product: sampleProduct(sizeMl: sizeMl),
      unit: LineUnit.liter,
      qty: 1000,
    ).unitCost;

    expect(litreCost(3000), const Money(27333));
    expect(litreCost(6000), const Money(13667));
  });
}
