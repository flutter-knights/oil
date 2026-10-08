import 'package:flutter_test/flutter_test.dart';
import 'package:oil/core/utils/money.dart';
import 'package:oil/features/sales/model/line_unit.dart';

void main() {
  test('a container unit counts and prices by the container', () {
    expect(LineUnit.whole.count(3), 3);
    expect(LineUnit.whole.times(const Money(1000), 3), const Money(3000));
  });

  test('a litre unit counts litres and prices millilitres by the litre', () {
    expect(LineUnit.liter.count(2500), 2);
    expect(LineUnit.liter.times(const Money(25000), 2500), const Money(62500));
  });
}
