import 'package:flutter_test/flutter_test.dart';
import 'package:oil/core/utils/money.dart';
import 'package:oil/features/debts/model/allocation.dart';

import '../../../support/debts.dart';

final _open = sampleStatement().open;

void main() {
  test('a payment below the oldest invoice stays on it', () {
    expect(allocate(const Money.pounds(100), _open), const [
      Allocation(saleId: 1042, amount: Money.pounds(100)),
    ]);
  });

  test('a payment equal to the oldest remaining closes it and stops', () {
    expect(allocate(const Money.pounds(300), _open), const [
      Allocation(saleId: 1042, amount: Money.pounds(300)),
    ]);
  });

  test('07b: 1,000 closes 1042 with 300 and puts 700 on 1057', () {
    expect(allocate(const Money.pounds(1000), _open), const [
      Allocation(saleId: 1042, amount: Money.pounds(300)),
      Allocation(saleId: 1057, amount: Money.pounds(700)),
    ]);
  });

  test('the whole remaining closes every open invoice', () {
    expect(allocate(const Money.pounds(1300), _open), const [
      Allocation(saleId: 1042, amount: Money.pounds(300)),
      Allocation(saleId: 1057, amount: Money.pounds(1000)),
    ]);
  });

  test('the result is a prefix of open: all but the last close', () {
    final open = [
      sampleDebtInvoice(
        id: 1,
        total: const Money.pounds(100),
        paid: Money.zero,
      ),
      sampleDebtInvoice(
        id: 2,
        total: const Money.pounds(200),
        paid: const Money.pounds(50),
      ),
      sampleDebtInvoice(
        id: 3,
        total: const Money.pounds(300),
        paid: Money.zero,
      ),
      sampleDebtInvoice(
        id: 4,
        total: const Money.pounds(400),
        paid: Money.zero,
      ),
    ];

    for (final pounds in [1, 100, 101, 250, 251, 549, 550, 950]) {
      final allocations = allocate(Money.pounds(pounds), open);

      expect(allocations.length, lessThanOrEqualTo(open.length));
      for (final (i, allocation) in allocations.indexed) {
        expect(allocation.saleId, open[i].id, reason: '$pounds');
        if (i < allocations.length - 1) {
          expect(allocation.amount, open[i].remaining, reason: '$pounds');
        }
      }
      expect(allocations.last.amount.piasters, greaterThan(0));
      expect(
        allocations.fold(Money.zero, (sum, next) => sum + next.amount),
        Money.pounds(pounds),
      );
    }
  });

  test('two invoices from the same second go in the order given', () {
    final saved = DateTime(2026, 9, 20, 10);
    final first = sampleDebtInvoice(id: 5, createdAt: saved, paid: Money.zero);
    final second = sampleDebtInvoice(id: 6, createdAt: saved, paid: Money.zero);

    expect(allocate(const Money.pounds(600), [first, second]), const [
      Allocation(saleId: 5, amount: Money.pounds(500)),
      Allocation(saleId: 6, amount: Money.pounds(100)),
    ]);
  });

  test('nothing, a negative or more than is owed throws', () {
    expect(() => allocate(Money.zero, _open), throwsArgumentError);
    expect(
      () => allocate(const Money.pounds(-100), _open),
      throwsArgumentError,
    );
    expect(() => allocate(const Money(130001), _open), throwsArgumentError);
    expect(
      () => allocate(const Money.pounds(100), const []),
      throwsArgumentError,
    );
  });

  group('allocateTo', () {
    test('puts the whole amount on the chosen invoice', () {
      expect(allocateTo(const Money.pounds(500), 1057, _open), const [
        Allocation(saleId: 1057, amount: Money.pounds(500)),
      ]);
      expect(allocateTo(const Money.pounds(300), 1042, _open), const [
        Allocation(saleId: 1042, amount: Money.pounds(300)),
      ]);
    });

    test('is null for a closed invoice, a zero amount or too much', () {
      expect(allocateTo(const Money.pounds(100), 9999, _open), isNull);
      expect(allocateTo(Money.zero, 1057, _open), isNull);
      expect(allocateTo(const Money.pounds(-1), 1057, _open), isNull);
      expect(allocateTo(const Money.pounds(301), 1042, _open), isNull);
    });
  });
}
