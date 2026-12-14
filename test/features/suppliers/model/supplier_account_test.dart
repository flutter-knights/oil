import 'package:flutter_test/flutter_test.dart';
import 'package:oil/core/utils/money.dart';
import 'package:oil/features/suppliers/model/supplier_payment.dart';

import '../../../support/suppliers.dart';

void main() {
  test('remaining sums the open invoices', () {
    expect(sampleSupplierAccount().remaining, const Money.pounds(32000));
  });

  test(
    'split pays the opening balance first and carries each invoice\'s day',
    () {
      expect(sampleSupplierAccount().split(const Money.pounds(10000)), [
        SupplierShare(
          invoiceId: 1,
          invoiceAt: DateTime(2026, 9, 1),
          isOpening: true,
          amount: const Money.pounds(7000),
        ),
        SupplierShare(
          invoiceId: 2,
          invoiceAt: DateTime(2026, 9, 10, 10),
          amount: const Money.pounds(3000),
        ),
      ]);
    },
  );

  test('split refuses more than is owed', () {
    expect(
      () => sampleSupplierAccount().split(const Money(3200001)),
      throwsArgumentError,
    );
  });

  test('reopenedBy reopens a paid-off invoice and adds to an open one', () {
    final payment = paidOffOpening.payments.single;

    expect(paidOffOpening.reopenedBy(payment), [
      (
        share: payment.shares[0],
        owed: const Money.pounds(18000),
        reopens: true,
      ),
      (
        share: payment.shares[1],
        owed: const Money.pounds(32000),
        reopens: false,
      ),
    ]);
  });

  test('reopenedBy adds the share to an invoice that is still open', () {
    final account = sampleSupplierAccount();
    final payment = account.payments.single;

    expect(account.reopenedBy(payment).map((entry) => entry.reopens), [
      false,
      false,
    ]);
    expect(account.reopenedBy(payment).first.owed, const Money.pounds(25000));
  });

  test('remainingWithout adds the payment back', () {
    final account = sampleSupplierAccount();

    expect(
      account.remainingWithout(account.payments.single),
      const Money.pounds(32000 + 25000),
    );
  });

  group('voidOf', () {
    final opening = sampleSupplierInvoice(
      id: 1,
      createdAt: DateTime(2026, 9, 1),
      isOpening: true,
      total: const Money.pounds(25000),
      paid: const Money.pounds(25000),
    );
    final invoice = sampleSupplierInvoice(
      createdAt: DateTime(2026, 11, 8, 10),
      paid: const Money.pounds(18000),
    );
    final paidNow = sampleSupplierPayment(
      id: 6,
      createdAt: DateTime(2026, 11, 8, 10),
      amount: const Money.pounds(12000),
      withInvoice: true,
      shares: [
        SupplierShare(
          invoiceId: 2,
          invoiceAt: DateTime(2026, 11, 8, 10),
          amount: const Money.pounds(12000),
        ),
      ],
    );
    SupplierPayment payment({bool isVoided = false}) => sampleSupplierPayment(
      id: 7,
      createdAt: DateTime(2026, 11, 15),
      amount: const Money.pounds(31000),
      isVoided: isVoided,
      shares: [
        SupplierShare(
          invoiceId: 1,
          invoiceAt: DateTime(2026, 9, 1),
          isOpening: true,
          amount: const Money.pounds(25000),
        ),
        SupplierShare(
          invoiceId: 2,
          invoiceAt: DateTime(2026, 11, 8, 10),
          amount: const Money.pounds(6000),
        ),
      ],
    );

    test(
      'voids the paid-now and each payment on the invoice, and reopens what they also paid',
      () {
        final account = sampleSupplierAccount(
          open: [invoice],
          paidOff: [opening],
          payments: [payment(), paidNow],
        );

        final undone = account.voidOf(invoice);

        expect(undone.paidNow, const Money.pounds(12000));
        expect(undone.payments, [payment()]);
        expect(undone.reopened, [
          SupplierShare(
            invoiceId: 1,
            invoiceAt: DateTime(2026, 9, 1),
            isOpening: true,
            amount: const Money.pounds(25000),
          ),
        ]);
        expect(undone.after, const Money.pounds(25000));
      },
    );

    test('skips voided payments', () {
      final account = sampleSupplierAccount(
        open: [invoice],
        paidOff: [opening],
        payments: [payment(isVoided: true), paidNow],
      );

      final undone = account.voidOf(invoice);

      expect(undone.paidNow, const Money.pounds(12000));
      expect(undone.payments, isEmpty);
      expect(undone.reopened, isEmpty);
    });

    test('sums what two payments paid on the same other invoice', () {
      final account = sampleSupplierAccount(
        open: [invoice],
        paidOff: [opening],
        payments: [
          payment(),
          sampleSupplierPayment(
            id: 8,
            createdAt: DateTime(2026, 11, 12),
            amount: const Money.pounds(2000),
            shares: [
              SupplierShare(
                invoiceId: 2,
                invoiceAt: DateTime(2026, 11, 8, 10),
                amount: const Money.pounds(1000),
              ),
              SupplierShare(
                invoiceId: 1,
                invoiceAt: DateTime(2026, 9, 1),
                isOpening: true,
                amount: const Money.pounds(1000),
              ),
            ],
          ),
        ],
      );

      final undone = account.voidOf(invoice);

      expect(undone.reopened, [
        SupplierShare(
          invoiceId: 1,
          invoiceAt: DateTime(2026, 9, 1),
          isOpening: true,
          amount: const Money.pounds(26000),
        ),
      ]);
    });

    test('orders what reopens by its day, then its id', () {
      final account = sampleSupplierAccount(
        open: [invoice],
        paidOff: [
          sampleSupplierInvoice(
            id: 4,
            createdAt: DateTime(2026, 10, 1),
            total: const Money.pounds(1000),
            paid: const Money.pounds(1000),
          ),
          sampleSupplierInvoice(
            id: 3,
            createdAt: DateTime(2026, 10, 1),
            total: const Money.pounds(1000),
            paid: const Money.pounds(1000),
          ),
        ],
        payments: [
          sampleSupplierPayment(
            id: 9,
            amount: const Money.pounds(3000),
            shares: [
              SupplierShare(
                invoiceId: 4,
                invoiceAt: DateTime(2026, 10, 1),
                amount: const Money.pounds(1000),
              ),
              SupplierShare(
                invoiceId: 3,
                invoiceAt: DateTime(2026, 10, 1),
                amount: const Money.pounds(1000),
              ),
              SupplierShare(
                invoiceId: 2,
                invoiceAt: DateTime(2026, 11, 8, 10),
                amount: const Money.pounds(1000),
              ),
            ],
          ),
        ],
      );

      expect(
        [for (final share in account.voidOf(invoice).reopened) share.invoiceId],
        [3, 4],
      );
    });
  });

  test('voidOf an invoice with no payments drops only its remaining', () {
    final account = sampleSupplierAccount();
    final unpaid = sampleSupplierInvoice(
      id: 9,
      createdAt: DateTime(2026, 10, 1),
      total: const Money.pounds(5000),
      paid: Money.zero,
    );
    final withUnpaid = sampleSupplierAccount(open: [...account.open, unpaid]);

    final undone = withUnpaid.voidOf(unpaid);

    expect(withUnpaid.remaining, const Money.pounds(37000));
    expect(undone.paidNow, Money.zero);
    expect(undone.payments, isEmpty);
    expect(undone.reopened, isEmpty);
    expect(undone.after, const Money.pounds(32000));
  });
}
