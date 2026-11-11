import 'package:flutter_test/flutter_test.dart';
import 'package:oil/core/utils/money.dart';
import 'package:oil/features/debts/model/allocation.dart';

import '../../../support/debts.dart';

void main() {
  test('an invoice owes its total less what was paid', () {
    expect(sampleDebtInvoice().remaining, const Money.pounds(300));
    expect(
      sampleDebtInvoice(paid: const Money.pounds(500)).remaining,
      Money.zero,
    );
  });

  test('a statement owes what its open invoices still owe', () {
    final paidOff = sampleDebtInvoice(id: 1001, paid: const Money.pounds(500));

    expect(sampleStatement().remaining, const Money.pounds(1300));
    expect(
      sampleStatement(paidOff: [paidOff]).remaining,
      const Money.pounds(1300),
    );
    expect(
      sampleStatement(open: const [], paidOff: [paidOff]).remaining,
      Money.zero,
    );
  });

  test('open invoices group by plate, in the order they are owed', () {
    final statement = sampleStatement(
      open: [
        sampleDebtInvoice(id: 1, plate: 'أ'),
        sampleDebtInvoice(id: 2, plate: 'ب', paid: Money.zero),
        sampleDebtInvoice(id: 3, plate: 'أ'),
      ],
    );

    expect(statement.openPlates, ['أ', 'ب']);
    expect([for (final invoice in statement.openOn('أ')) invoice.id], [1, 3]);
    expect(statement.remainingOn('أ'), const Money.pounds(600));
    expect(statement.remainingOn('ب'), const Money.pounds(500));
  });

  test('paymentsOldestFirst reverses the newest-first payments', () {
    final newer = samplePayment(id: 2, createdAt: DateTime(2026, 9, 20));
    final older = samplePayment(id: 1, createdAt: DateTime(2026, 9, 5));

    expect(
      sampleStatement(
        payments: [newer, older],
      ).paymentsOldestFirst.map((payment) => payment.id),
      [1, 2],
    );
  });

  test('the last payment is the first in the list, newest first', () {
    final collection = samplePayment(
      id: 9,
      createdAt: DateTime(2026, 9, 25, 9),
      amount: const Money.pounds(1000),
      allocations: const [
        Allocation(saleId: 1042, amount: Money.pounds(300)),
        Allocation(saleId: 1057, amount: Money.pounds(700)),
      ],
    );

    expect(sampleStatement(payments: const []).lastPaymentAt, isNull);
    expect(sampleStatement().lastPaymentAt, DateTime(2026, 9, 15, 11));
    expect(
      sampleStatement(payments: [collection, samplePayment()]).lastPaymentAt,
      DateTime(2026, 9, 25, 9),
    );
  });

  test('a voided payment is neither the last payment nor printed', () {
    final voided = samplePayment(
      id: 9,
      createdAt: DateTime(2026, 9, 25, 9),
      isVoided: true,
    );
    final statement = sampleStatement(payments: [voided, samplePayment()]);

    expect(statement.lastPaymentAt, DateTime(2026, 9, 15, 11));
    expect(statement.paymentsOldestFirst.map((payment) => payment.id), [7]);
    expect(sampleStatement(payments: [voided]).paymentsOldestFirst, isEmpty);
    expect(sampleStatement(payments: [voided]).lastPaymentAt, isNull);
  });

  test('voiding a collection says which invoices re-open or grow', () {
    final paidOff = sampleDebtInvoice(id: 1001, paid: const Money.pounds(500));
    final statement = sampleStatement(paidOff: [paidOff]);
    final payment = samplePayment(
      amount: const Money.pounds(700),
      allocations: const [
        Allocation(saleId: 1001, amount: Money.pounds(500)),
        Allocation(saleId: 1042, amount: Money.pounds(200)),
      ],
    );

    expect(statement.reopenedBy(payment), [
      (saleId: 1001, owed: const Money.pounds(500), reopens: true),
      (saleId: 1042, owed: const Money.pounds(500), reopens: false),
    ]);
    expect(statement.remainingWithout(payment), const Money.pounds(2000));
  });

  test('allInvoices merges open and paid-off, oldest first and by id '
      'within a second', () {
    final a = sampleDebtInvoice(id: 1, createdAt: DateTime(2026, 10, 1));
    final b = sampleDebtInvoice(id: 2, createdAt: DateTime(2026, 10, 1));
    final c = sampleDebtInvoice(id: 3, createdAt: DateTime(2026, 10, 2));
    expect(
      sampleStatement(open: [c], paidOff: [b, a]).allInvoices.map((i) => i.id),
      [1, 2, 3],
    );
  });

  test('every model compares by value', () {
    expect(sampleStatement(), sampleStatement());
    expect(sampleDebtInvoice(), isNot(sampleStatement().open.first));
    expect(
      samplePayment(),
      isNot(
        samplePayment(
          allocations: const [
            Allocation(saleId: 1057, amount: Money.pounds(200)),
          ],
        ),
      ),
    );
    expect(sampleStatement(payments: const []), isNot(sampleStatement()));
  });
}
