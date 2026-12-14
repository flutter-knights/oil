import 'package:flutter_test/flutter_test.dart';
import 'package:oil/core/utils/allocation.dart';
import 'package:oil/core/utils/money.dart';

const _open = <Owed>[
  (id: 1, remaining: Money.pounds(300)),
  (id: 2, remaining: Money.pounds(1000)),
  (id: 3, remaining: Money.pounds(500)),
];

void main() {
  test('splits oldest first and stops when the amount runs out', () {
    expect(allocateOldestFirst(const Money.pounds(1000), _open), const [
      (id: 1, amount: Money.pounds(300)),
      (id: 2, amount: Money.pounds(700)),
    ]);
  });

  test('everything owed closes every entry', () {
    expect(allocateOldestFirst(const Money.pounds(1800), _open), const [
      (id: 1, amount: Money.pounds(300)),
      (id: 2, amount: Money.pounds(1000)),
      (id: 3, amount: Money.pounds(500)),
    ]);
  });

  test('takes the order given, not the ids', () {
    const open = <Owed>[
      (id: 9, remaining: Money.pounds(100)),
      (id: 2, remaining: Money.pounds(100)),
    ];

    expect(allocateOldestFirst(const Money.pounds(150), open), const [
      (id: 9, amount: Money.pounds(100)),
      (id: 2, amount: Money.pounds(50)),
    ]);
  });

  test('zero, a negative or more than is owed throws', () {
    for (final amount in [
      Money.zero,
      const Money(-1),
      const Money.pounds(1801),
    ]) {
      expect(() => allocateOldestFirst(amount, _open), throwsArgumentError);
    }
  });
}
