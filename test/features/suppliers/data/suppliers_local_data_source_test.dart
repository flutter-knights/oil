import 'package:flutter_test/flutter_test.dart';
import 'package:oil/core/database/app_database.dart';
import 'package:oil/core/utils/money.dart';
import 'package:oil/features/suppliers/data/suppliers_local_data_source.dart';
import 'package:oil/features/suppliers/model/supplier_account.dart';
import 'package:oil/features/suppliers/model/supplier_drafts.dart';
import 'package:oil/features/suppliers/model/supplier_payment.dart';

import '../../../support/dependencies.dart';

void main() {
  late AppDatabase db;
  late SuppliersLocalDataSource source;

  setUp(() {
    db = testDatabase();
    source = SuppliersLocalDataSource(db: db);
  });
  tearDown(() => db.close());

  Future<int> addSupplier({
    String name = 'شركة النيل',
    Money? opening,
    DateTime? owedSince,
  }) => source.addSupplier(
    SupplierDraft(
      name: name,
      opening: opening,
      owedSince: owedSince ?? DateTime(2026, 9, 1),
    ),
  );

  Future<int> addInvoice(
    int supplierId,
    DateTime createdAt,
    int pounds, {
    int paidNow = 0,
  }) => source.addInvoice(
    SupplierInvoiceDraft(
      supplierId: supplierId,
      createdAt: createdAt,
      total: Money.pounds(pounds),
      paidNow: Money.pounds(paidNow),
    ),
  );

  Future<SupplierAccount> account(int supplierId) =>
      source.watchAccount(supplierId).first;

  Future<int> count(String table) async =>
      (await db.customSelect('SELECT count(*) AS c FROM $table').getSingle())
          .read<int>('c');

  test('a new supplier with no opening balance owes nothing', () async {
    final id = await addSupplier();

    final owed = await account(id);

    expect(owed.open, isEmpty);
    expect(owed.paidOff, isEmpty);
    expect(owed.payments, isEmpty);
    expect(owed.remaining, Money.zero);
  });

  test(
    'an opening balance is an opening invoice at its day\'s midnight',
    () async {
      final id = await addSupplier(
        opening: const Money.pounds(25000),
        owedSince: DateTime(2026, 9, 1, 15, 30),
      );

      final opening = (await account(id)).open.single;

      expect(opening.createdAt, DateTime(2026, 9, 1));
      expect(opening.isOpening, isTrue);
      expect(opening.total, const Money.pounds(25000));
    },
  );

  test(
    'paid-now is one invoice payment allocated whole to its invoice',
    () async {
      final supplierId = await addSupplier();
      final createdAt = DateTime(2026, 9, 10, 10);
      final id = await addInvoice(supplierId, createdAt, 32000, paidNow: 12000);

      final owed = await account(supplierId);

      expect(owed.open.single.paid, const Money.pounds(12000));
      expect(owed.payments.single.withInvoice, isTrue);
      expect(owed.payments.single.shares, [
        SupplierShare(
          invoiceId: id,
          invoiceAt: createdAt,
          amount: const Money.pounds(12000),
        ),
      ]);
    },
  );

  test('paid-now left at zero writes no payment', () async {
    final supplierId = await addSupplier();
    await addInvoice(supplierId, DateTime(2026, 9, 10, 10), 32000);

    expect((await account(supplierId)).payments, isEmpty);
    expect(await count('supplier_payments'), 0);
  });

  test('paid-now equal to the total lands the invoice in paid-off', () async {
    final supplierId = await addSupplier();
    await addInvoice(
      supplierId,
      DateTime(2026, 9, 10, 10),
      32000,
      paidNow: 32000,
    );

    final owed = await account(supplierId);

    expect(owed.open, isEmpty);
    expect(owed.paidOff.single.remaining, Money.zero);
  });

  test('paid-now above the total throws and writes nothing', () async {
    final supplierId = await addSupplier();

    await expectLater(
      addInvoice(supplierId, DateTime(2026, 9, 10, 10), 100, paidNow: 101),
      throwsArgumentError,
    );
    expect(await count('supplier_invoices'), 0);
  });

  test('a payment splits oldest first and is stored', () async {
    final supplierId = await addSupplier(
      opening: const Money.pounds(25000),
      owedSince: DateTime(2026, 9, 1),
    );
    final invoiceAt = DateTime(2026, 9, 10, 10);
    final invoiceId = await addInvoice(supplierId, invoiceAt, 32000);
    final openingId = (await account(supplierId)).open.first.id;

    await source.addPayment(supplierId, const Money.pounds(31000));
    final owed = await account(supplierId);

    expect(owed.paidOff.single.id, openingId);
    expect(owed.open.single.paid, const Money.pounds(6000));
    expect(owed.payments.single.shares, [
      SupplierShare(
        invoiceId: openingId,
        invoiceAt: DateTime(2026, 9, 1),
        isOpening: true,
        amount: const Money.pounds(25000),
      ),
      SupplierShare(
        invoiceId: invoiceId,
        invoiceAt: invoiceAt,
        amount: const Money.pounds(6000),
      ),
    ]);
  });

  test(
    'a same-day invoice is paid after the opening balance, an earlier one before it',
    () async {
      final supplierId = await addSupplier(
        opening: const Money.pounds(1000),
        owedSince: DateTime(2026, 9, 1, 18),
      );
      final openingId = (await account(supplierId)).open.single.id;
      await addInvoice(supplierId, DateTime(2026, 9, 1, 9), 1000);
      final earlier = await addInvoice(
        supplierId,
        DateTime(2026, 8, 30, 9),
        1000,
      );

      await source.addPayment(supplierId, const Money.pounds(1500));
      final shares = (await account(supplierId)).payments.single.shares;

      expect(shares, [
        SupplierShare(
          invoiceId: earlier,
          invoiceAt: DateTime(2026, 8, 30, 9),
          amount: const Money.pounds(1000),
        ),
        SupplierShare(
          invoiceId: openingId,
          invoiceAt: DateTime(2026, 9, 1),
          isOpening: true,
          amount: const Money.pounds(500),
        ),
      ]);
    },
  );

  test('a payment above what is owed throws and writes nothing', () async {
    final supplierId = await addSupplier(opening: const Money.pounds(1000));

    await expectLater(
      source.addPayment(supplierId, const Money.pounds(1001)),
      throwsArgumentError,
    );
    expect(await count('supplier_payments'), 0);
    expect(await count('supplier_allocations'), 0);
  });

  group('voiding', () {
    late int supplierId;
    late int openingId;
    late int invoiceB;
    late DateTime invoiceAt;

    setUp(() async {
      supplierId = await addSupplier(
        opening: const Money.pounds(25000),
        owedSince: DateTime(2026, 9, 1),
      );
      openingId = (await account(supplierId)).open.single.id;
      invoiceAt = DateTime(2026, 11, 8, 10);
      invoiceB = await addInvoice(supplierId, invoiceAt, 32000, paidNow: 12000);
      await source.addPayment(supplierId, const Money.pounds(31000));
    });

    SupplierPayment paidNowOf(SupplierAccount owed) =>
        owed.payments.singleWhere((payment) => payment.withInvoice);
    SupplierPayment paymentOf(SupplierAccount owed) =>
        owed.payments.singleWhere((payment) => !payment.withInvoice);

    test(
      'voiding an invoice voids its paid-now and every payment on it, and reopens what they also paid',
      () async {
        final first = await account(supplierId);
        final before = first
            .voidOf(first.open.singleWhere((invoice) => invoice.id == invoiceB))
            .after;

        await source.voidInvoice(invoiceB);
        final owed = await account(supplierId);

        expect(before, const Money.pounds(25000));
        expect(owed.remaining, before);
        expect(owed.open.single.id, openingId);
        expect(owed.open.single.remaining, const Money.pounds(25000));
        expect(paidNowOf(owed).isVoided, isTrue);
        expect(paymentOf(owed).isVoided, isTrue);
      },
    );

    test(
      'a voided invoice leaves the lists, and its payments keep its day in the history',
      () async {
        await source.voidInvoice(invoiceB);
        final owed = await account(supplierId);

        expect(
          [...owed.open, ...owed.paidOff].map((invoice) => invoice.id),
          isNot(contains(invoiceB)),
        );
        expect(owed.payments, hasLength(2));
        expect(paidNowOf(owed).shares.single.invoiceAt, invoiceAt);
      },
    );

    test('voiding an invoice twice changes nothing', () async {
      Future<List<Object?>> voidedAt() async => [
        for (final row
            in await db
                .customSelect(
                  'SELECT voided_at FROM supplier_invoices UNION ALL '
                  'SELECT voided_at FROM supplier_payments',
                )
                .get())
          row.data['voided_at'],
      ];

      await source.voidInvoice(invoiceB);
      final once = await voidedAt();
      await source.voidInvoice(invoiceB);

      expect(await voidedAt(), once);
    });

    test('voidPayment reopens what it paid', () async {
      await source.voidPayment(paymentOf(await account(supplierId)).id);
      final owed = await account(supplierId);

      final opening = owed.open.singleWhere(
        (invoice) => invoice.id == openingId,
      );
      expect(opening.remaining, const Money.pounds(25000));
    });

    test('voidPayment never voids a paid-now', () async {
      await source.voidPayment(paidNowOf(await account(supplierId)).id);

      expect(paidNowOf(await account(supplierId)).isVoided, isFalse);
    });
  });

  test('watchAccounts sorts by owed, then name, settled last', () async {
    await addSupplier(name: 'ب', opening: const Money.pounds(100));
    await addSupplier(name: 'أ', opening: const Money.pounds(100));
    await addSupplier(name: 'ج');

    final accounts = await source.watchAccounts().first;

    expect(accounts.map((owed) => owed.supplier.name), ['أ', 'ب', 'ج']);
  });

  test('watchAccount follows a write', () async {
    final supplierId = await addSupplier();
    final seen = <SupplierAccount>[];
    final subscription = source.watchAccount(supplierId).listen(seen.add);
    await pumpEventQueue();

    final id = await addInvoice(supplierId, DateTime(2026, 9, 10, 10), 500);
    await pumpEventQueue();
    await subscription.cancel();

    expect(seen.first.open, isEmpty);
    expect(seen.last.open.single.id, id);
  });
}
