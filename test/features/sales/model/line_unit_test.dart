import 'package:flutter_test/flutter_test.dart';
import 'package:oil/core/utils/money.dart';
import 'package:oil/features/sales/model/line_unit.dart';

void main() {
  test('a container unit counts and prices by the container', () {
    expect(LineUnit.whole.count(3), 3);
    expect(LineUnit.whole.qty(3), 3);
    expect(LineUnit.whole.minCount, 1);
    expect(LineUnit.whole.times(const Money(1000), 3), const Money(3000));
  });

  test('a litre unit counts litres and prices millilitres by the litre', () {
    expect(LineUnit.liter.count(2500), 2);
    expect(LineUnit.liter.times(const Money(25000), 2500), const Money(62500));
  });

  test('below a litre the count steps down by quarters to a quarter', () {
    expect(LineUnit.liter.minCount, -2);
    expect(
      [for (var count = -2; count <= 2; count++) LineUnit.liter.qty(count)],
      [250, 500, 750, 1000, 2000],
    );
    expect(
      [
        for (final qty in [250, 500, 750, 1000, 2000])
          LineUnit.liter.count(qty),
      ],
      [-2, -1, 0, 1, 2],
    );
  });

  test('a quarter of a litre is priced by the litre', () {
    expect(LineUnit.liter.times(const Money(26000), 250), const Money(6500));
    expect(LineUnit.liter.times(const Money(26000), 750), const Money(19500));
  });

  test('a litre line charges whole pounds, so every debt can close', () {
    expect(
      LineUnit.liter.charge(const Money.pounds(205), 250),
      const Money.pounds(51),
    );
    expect(
      LineUnit.liter.charge(const Money.pounds(205), 750),
      const Money.pounds(154),
    );
    expect(
      LineUnit.liter.charge(const Money.pounds(206), 250),
      const Money.pounds(52),
    );
    expect(
      LineUnit.whole.charge(const Money.pounds(205), 3),
      const Money.pounds(615),
    );
  });
}
