import 'package:flutter_test/flutter_test.dart';
import 'package:oil/core/utils/money.dart';

void main() {
  test('pounds convert to piasters', () {
    expect(const Money.pounds(12).piasters, 1200);
  });

  test('adds, subtracts and negates in piasters', () {
    expect(const Money(150) + const Money(50), const Money(200));
    expect(const Money(150) - const Money(200), const Money(-50));
    expect(-const Money(150), const Money(-150));
  });

  test('orders by amount', () {
    expect(const Money(100).compareTo(const Money(200)), lessThan(0));
    expect([const Money(300), const Money(100)]..sort(), [
      const Money(100),
      const Money(300),
    ]);
  });

  test('reports sign and zero', () {
    expect(const Money(-1).isNegative, isTrue);
    expect(const Money(1).isNegative, isFalse);
    expect(Money.zero.isZero, isTrue);
  });

  test('equal amounts are equal and hash alike', () {
    expect(const Money(250), const Money(250));
    expect(const Money(250).hashCode, const Money(250).hashCode);
  });
}
