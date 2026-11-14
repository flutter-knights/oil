import 'dart:async';

import 'package:dartz/dartz.dart' show Right;
import 'package:drift/drift.dart' show Value;
import 'package:flutter_test/flutter_test.dart';
import 'package:oil/core/database/app_database.dart';
import 'package:oil/core/error/failures.dart';
import 'package:oil/core/utils/money.dart';
import 'package:oil/features/debts/data/debts_local_data_source.dart';
import 'package:oil/features/debts/data/debts_repository.dart';
import 'package:oil/features/debts/model/allocation.dart';
import 'package:sqlite3/common.dart' show SqliteException;

import '../../../support/debts.dart';
import '../../../support/dependencies.dart';
import '../../../support/sales.dart';

void main() {
  late AppDatabase db;
  late DebtsLocalDataSource source;
  int? productId;

  setUp(() {
    productId = null;
    db = testDatabase();
    source = DebtsLocalDataSource(db: db);
  });
  tearDown(() => db.close());

  Future<int> addCustomer(String name, {int? id, String? phone}) {
    return db
        .into(db.customers)
        .insert(
          CustomersCompanion.insert(
            id: Value.absentIfNull(id),
            name: name,
            phone: Value(phone),
          ),
        );
  }

  Future<int> addSale(
    int customerId,
    DateTime createdAt, {
    int? id,
    int pounds = 500,
    bool isDebt = true,
    String plate = 'س ب ع 2190',
    bool opening = false,
  }) async {
    final saleId = await db
        .into(db.sales)
        .insert(
          SalesCompanion.insert(
            id: Value.absentIfNull(id),
            customerId: customerId,
            createdAt: createdAt,
            total: pounds * 100,
            isDebt: isDebt,
            plate: Value(isDebt ? plate : null),
          ),
        );
    if (opening) return saleId;
    productId ??= await db
        .into(db.products)
        .insert(
          ProductsCompanion.insert(
            brand: 'Mobil',
            grade: '5W-30',
            sizeMl: 4000,
            saleMode: 'whole',
            cost: 0,
            sealedQty: 0,
            looseMl: 0,
            minSealed: 0,
          ),
        );
    await db
        .into(db.saleLines)
        .insert(
          SaleLinesCompanion.insert(
            saleId: saleId,
            productId: productId!,
            unit: 'whole',
            qty: 1,
            listPrice: pounds * 100,
            unitPrice: pounds * 100,
            costSnapshot: 0,
          ),
        );
    return saleId;
  }

  Future<int> pay(
    int customerId,
    DateTime createdAt,
    Map<int, int> poundsBySale, {
    int? id,
    bool atSale = false,
  }) => insertPayment(
    db,
    customerId,
    createdAt,
    poundsBySale,
    id: id,
    atSale: atSale,
  );

  Future<void> addAhmed() async {
    await addCustomer('أحمد سعيد', id: 12, phone: '01012345678');
    await addSale(12, DateTime(2026, 9, 12, 10), id: 1042);
    await addSale(
      12,
      DateTime(2026, 9, 20, 10),
      id: 1057,
      pounds: 1000,
      plate: 'ط م ر 441',
    );
    await pay(12, DateTime(2026, 9, 15, 11), {1042: 200}, id: 7);
  }

  test(
    'a statement folds frame 07: two open invoices and one payment',
    () async {
      await addAhmed();

      expect(await source.watchStatement(12).first, sampleStatement());
    },
  );

  test(
    'debtors leave out cash-only and paid-off customers and sort by debt, then name',
    () async {
      await addAhmed();
      final mahmoud = await addCustomer('محمود');
      final mohamed = await addCustomer('محمد فتحي');
      final karim = await addCustomer('كريم');
      final sami = await addCustomer('سامي');
      final cleared = await addSale(mohamed, DateTime(2026, 9, 1, 9));
      await pay(mohamed, DateTime(2026, 9, 2, 9), {cleared: 500});
      await addSale(
        mohamed,
        DateTime(2026, 9, 14, 9),
        pounds: 300,
        plate: 'ن ص ق 7310',
      );
      await addSale(
        mahmoud,
        DateTime(2026, 8, 31, 9),
        pounds: 300,
        plate: 'م ص ر 55',
      );
      await addSale(karim, DateTime(2026, 9, 17, 9), isDebt: false);
      final paidOff = await addSale(sami, DateTime(2026, 9, 18, 9));
      await pay(sami, DateTime(2026, 9, 18, 9), {paidOff: 500}, atSale: true);

      final debtors = await source.watchDebtors().first;

      expect(
        [
          for (final debtor in debtors)
            [
              debtor.customer.name,
              debtor.remaining,
              for (final invoice in debtor.open) invoice.plate,
            ],
        ],
        [
          ['أحمد سعيد', const Money.pounds(1300), 'س ب ع 2190', 'ط م ر 441'],
          ['محمد فتحي', const Money.pounds(300), 'ن ص ق 7310'],
          ['محمود', const Money.pounds(300), 'م ص ر 55'],
        ],
      );
      expect(debtors.first, sampleStatement());
    },
  );

  test(
    'statements list every customer, debtors first by debt, then by name',
    () async {
      await addAhmed();
      final mahmoud = await addCustomer('محمود');
      final mohamed = await addCustomer('محمد فتحي');
      final karim = await addCustomer('كريم');
      final sami = await addCustomer('سامي');
      await addSale(
        mohamed,
        DateTime(2026, 9, 14, 9),
        pounds: 300,
        plate: 'ن ص ق 7310',
      );
      await addSale(
        mahmoud,
        DateTime(2026, 8, 31, 9),
        pounds: 300,
        plate: 'م ص ر 55',
      );
      await addSale(karim, DateTime(2026, 9, 17, 9), isDebt: false);
      final paidOff = await addSale(sami, DateTime(2026, 9, 18, 9));
      await pay(sami, DateTime(2026, 9, 18, 9), {paidOff: 500}, atSale: true);

      final statements = await source.getStatements();

      expect(
        [
          for (final statement in statements)
            (
              statement.customer.name,
              statement.remaining,
              statement.open.length,
            ),
        ],
        [
          ('أحمد سعيد', const Money.pounds(1300), 2),
          ('محمد فتحي', const Money.pounds(300), 1),
          ('محمود', const Money.pounds(300), 1),
          ('سامي', Money.zero, 0),
          ('كريم', Money.zero, 0),
        ],
      );
      expect(statements.first, sampleStatement());
      expect(
        statements.last,
        sampleStatement(
          customer: sampleCustomer(id: karim, name: 'كريم'),
          open: const [],
          payments: const [],
        ),
      );
    },
  );

  test('debtors who owe the same under the same name list by id', () async {
    final second = await addCustomer('محمد فتحي', id: 31);
    final first = await addCustomer('محمد فتحي', id: 30);
    await addSale(second, DateTime(2026, 9, 1, 9), pounds: 300);
    await addSale(first, DateTime(2026, 9, 2, 9), pounds: 300);

    final debtors = await source.watchDebtors().first;

    expect([for (final debtor in debtors) debtor.customer.id], [first, second]);
  });

  test(
    'a statement splits open invoices, oldest first, from paid-off ones, newest first',
    () async {
      final id = await addCustomer('محمود حسن');
      final first = await addSale(id, DateTime(2026, 9, 1, 9), pounds: 400);
      final second = await addSale(
        id,
        DateTime(2026, 9, 3, 10),
        pounds: 200,
        plate: 'ن ص ق 7310',
      );
      final third = await addSale(
        id,
        DateTime(2026, 9, 8, 10),
        pounds: 600,
        plate: 'م ص ر 55',
      );
      final fourth = await addSale(id, DateTime(2026, 9, 9, 10), pounds: 300);
      final atSale = await pay(id, DateTime(2026, 9, 1, 9), {
        first: 100,
      }, atSale: true);
      final collection = await pay(id, DateTime(2026, 9, 5, 12), {
        first: 300,
        second: 200,
      });
      final atThird = await pay(id, DateTime(2026, 9, 8, 10), {
        third: 100,
      }, atSale: true);

      final statement = await source.watchStatement(id).first;

      expect(
        statement,
        sampleStatement(
          customer: sampleCustomer(id: id, name: 'محمود حسن'),
          open: [
            sampleDebtInvoice(
              id: third,
              createdAt: DateTime(2026, 9, 8, 10),
              plate: 'م ص ر 55',
              total: const Money.pounds(600),
              paid: const Money.pounds(100),
              latest: (
                amount: const Money.pounds(100),
                paidAt: DateTime(2026, 9, 8, 10),
              ),
            ),
            sampleDebtInvoice(
              id: fourth,
              createdAt: DateTime(2026, 9, 9, 10),
              total: const Money.pounds(300),
              paid: Money.zero,
            ),
          ],
          paidOff: [
            sampleDebtInvoice(
              id: second,
              createdAt: DateTime(2026, 9, 3, 10),
              plate: 'ن ص ق 7310',
              total: const Money.pounds(200),
              paid: const Money.pounds(200),
              latest: (
                amount: const Money.pounds(200),
                paidAt: DateTime(2026, 9, 5, 12),
              ),
            ),
            sampleDebtInvoice(
              id: first,
              createdAt: DateTime(2026, 9, 1, 9),
              total: const Money.pounds(400),
              paid: const Money.pounds(400),
              latest: (
                amount: const Money.pounds(300),
                paidAt: DateTime(2026, 9, 5, 12),
              ),
            ),
          ],
          payments: [
            samplePayment(
              id: atThird,
              createdAt: DateTime(2026, 9, 8, 10),
              amount: const Money.pounds(100),
              allocations: [
                Allocation(saleId: third, amount: const Money.pounds(100)),
              ],
              isCollection: false,
            ),
            samplePayment(
              id: collection,
              createdAt: DateTime(2026, 9, 5, 12),
              amount: const Money.pounds(500),
              allocations: [
                Allocation(saleId: first, amount: const Money.pounds(300)),
                Allocation(saleId: second, amount: const Money.pounds(200)),
              ],
            ),
            samplePayment(
              id: atSale,
              createdAt: DateTime(2026, 9, 1, 9),
              amount: const Money.pounds(100),
              allocations: [
                Allocation(saleId: first, amount: const Money.pounds(100)),
              ],
              isCollection: false,
            ),
          ],
        ),
      );
    },
  );

  test(
    'latest and history follow the payment time, then its id, not the insert order',
    () async {
      final id = await addCustomer('محمود حسن');
      final sale = await addSale(id, DateTime(2026, 9, 1, 9), pounds: 900);
      final later = await pay(id, DateTime(2026, 9, 20, 9), {sale: 100});
      final earlier = await pay(id, DateTime(2026, 9, 10, 9), {sale: 50});

      final before = await source.watchStatement(id).first;

      expect(before.open.single.latest, (
        amount: const Money.pounds(100),
        paidAt: DateTime(2026, 9, 20, 9),
      ));
      expect(
        [for (final payment in before.payments) payment.id],
        [later, earlier],
      );

      final sameSecond = await pay(id, DateTime(2026, 9, 20, 9), {sale: 30});

      final after = await source.watchStatement(id).first;

      expect(after.open.single.paid, const Money.pounds(180));
      expect(after.open.single.latest, (
        amount: const Money.pounds(30),
        paidAt: DateTime(2026, 9, 20, 9),
      ));
      expect(
        [for (final payment in after.payments) payment.id],
        [sameSecond, later, earlier],
      );
    },
  );

  test(
    'a collection over two invoices is one history entry and adds to each paid',
    () async {
      await addAhmed();
      final collection = await pay(12, DateTime(2026, 9, 25, 12), {
        1042: 300,
        1057: 700,
      });

      final statement = await source.watchStatement(12).first;

      expect(
        statement,
        sampleStatement(
          open: [
            sampleDebtInvoice(
              id: 1057,
              createdAt: DateTime(2026, 9, 20, 10),
              plate: 'ط م ر 441',
              total: const Money.pounds(1000),
              paid: const Money.pounds(700),
              latest: (
                amount: const Money.pounds(700),
                paidAt: DateTime(2026, 9, 25, 12),
              ),
            ),
          ],
          paidOff: [
            sampleDebtInvoice(
              paid: const Money.pounds(500),
              latest: (
                amount: const Money.pounds(300),
                paidAt: DateTime(2026, 9, 25, 12),
              ),
            ),
          ],
          payments: [
            samplePayment(
              id: collection,
              createdAt: DateTime(2026, 9, 25, 12),
              amount: const Money.pounds(1000),
              allocations: const [
                Allocation(saleId: 1042, amount: Money.pounds(300)),
                Allocation(saleId: 1057, amount: Money.pounds(700)),
              ],
            ),
            samplePayment(),
          ],
        ),
      );
      expect(statement.remaining, const Money.pounds(300));
    },
  );

  test(
    'two sales part-paid at sale time and one collection over both fold three payments',
    () async {
      final id = await addCustomer('محمود حسن');
      final first = await addSale(id, DateTime(2026, 9, 1, 9), pounds: 600);
      final atFirst = await pay(id, DateTime(2026, 9, 1, 9), {
        first: 100,
      }, atSale: true);
      final second = await addSale(
        id,
        DateTime(2026, 9, 3, 10),
        pounds: 400,
        plate: 'ن ص ق 7310',
      );
      final atSecond = await pay(id, DateTime(2026, 9, 3, 10), {
        second: 150,
      }, atSale: true);

      expect(await source.addCollection(id, const Money.pounds(600)), [first]);
      final collection = (await db.select(db.payments).get()).last;
      final statement = await source.watchStatement(id).first;

      expect(
        statement,
        sampleStatement(
          customer: sampleCustomer(id: id, name: 'محمود حسن'),
          open: [
            sampleDebtInvoice(
              id: second,
              createdAt: DateTime(2026, 9, 3, 10),
              plate: 'ن ص ق 7310',
              total: const Money.pounds(400),
              paid: const Money.pounds(250),
              latest: (
                amount: const Money.pounds(100),
                paidAt: collection.createdAt,
              ),
            ),
          ],
          paidOff: [
            sampleDebtInvoice(
              id: first,
              createdAt: DateTime(2026, 9, 1, 9),
              total: const Money.pounds(600),
              paid: const Money.pounds(600),
              latest: (
                amount: const Money.pounds(500),
                paidAt: collection.createdAt,
              ),
            ),
          ],
          payments: [
            samplePayment(
              id: collection.id,
              createdAt: collection.createdAt,
              amount: const Money.pounds(600),
              allocations: [
                Allocation(saleId: first, amount: const Money.pounds(500)),
                Allocation(saleId: second, amount: const Money.pounds(100)),
              ],
            ),
            samplePayment(
              id: atSecond,
              createdAt: DateTime(2026, 9, 3, 10),
              amount: const Money.pounds(150),
              allocations: [
                Allocation(saleId: second, amount: const Money.pounds(150)),
              ],
              isCollection: false,
            ),
            samplePayment(
              id: atFirst,
              createdAt: DateTime(2026, 9, 1, 9),
              amount: const Money.pounds(100),
              allocations: [
                Allocation(saleId: first, amount: const Money.pounds(100)),
              ],
              isCollection: false,
            ),
          ],
        ),
      );
      expect(statement.remaining, const Money.pounds(150));
    },
  );

  test(
    'debtors whose sales interleave in time stay one statement each',
    () async {
      final ahmed = await addCustomer('أحمد سعيد');
      final mohamed = await addCustomer('محمد فتحي');
      final a1 = await addSale(ahmed, DateTime(2026, 9, 1, 9), pounds: 100);
      final m1 = await addSale(mohamed, DateTime(2026, 9, 2, 9), pounds: 200);
      final a2 = await addSale(ahmed, DateTime(2026, 9, 3, 9), pounds: 300);
      final m2 = await addSale(mohamed, DateTime(2026, 9, 4, 9), pounds: 400);
      await pay(ahmed, DateTime(2026, 9, 5, 9), {a1: 50, a2: 50});
      await pay(mohamed, DateTime(2026, 9, 5, 10), {m1: 20, m2: 20});

      final debtors = await source.watchDebtors().first;

      expect(
        [
          for (final debtor in debtors)
            [
              debtor.customer.name,
              debtor.remaining,
              for (final invoice in debtor.open) invoice.id,
              for (final payment in debtor.payments) payment.amount,
            ],
        ],
        [
          [
            'محمد فتحي',
            const Money.pounds(560),
            m1,
            m2,
            const Money.pounds(40),
          ],
          [
            'أحمد سعيد',
            const Money.pounds(300),
            a1,
            a2,
            const Money.pounds(100),
          ],
        ],
      );
    },
  );

  test('two debt sales saved in the same second list by id', () async {
    final id = await addCustomer('محمود حسن');
    final at = DateTime(2026, 9, 1, 9);
    await addSale(id, at, id: 2001);
    await addSale(id, at, id: 2000);
    await addSale(id, at, id: 2003);
    await addSale(id, at, id: 2002);
    await pay(id, at, {2003: 500, 2002: 500});

    final statement = await source.watchStatement(id).first;

    expect([for (final invoice in statement.open) invoice.id], [2000, 2001]);
    expect([for (final invoice in statement.paidOff) invoice.id], [2003, 2002]);
  });

  test(
    'a cash-only customer has an empty statement; an unknown id is an error',
    () async {
      final karim = await addCustomer('كريم');
      await addSale(karim, DateTime(2026, 9, 1, 9), isDebt: false);

      expect(
        await source.watchStatement(karim).first,
        sampleStatement(
          customer: sampleCustomer(id: karim, name: 'كريم'),
          open: const [],
          payments: const [],
        ),
      );
      expect(source.watchStatement(karim + 1), emitsError(isA<StateError>()));
    },
  );

  test(
    'a statement watched before its customer exists comes alive with their first آجل sale',
    () async {
      final statements = StreamIterator(
        DebtsRepository(local: source).watchStatement(30),
      );
      addTearDown(statements.cancel);

      expect(await statements.moveNext(), isTrue);
      expect(
        statements.current.fold((failure) => failure, (_) => null),
        isA<UnknownFailure>(),
      );

      await db.transaction(() async {
        await addCustomer('كريم', id: 30);
        await addSale(30, DateTime(2026, 9, 1, 9));
      });

      expect(await statements.moveNext(), isTrue);
      expect(
        statements.current.map((statement) => statement.remaining),
        const Right<Failure, Money>(Money.pounds(500)),
      );
    },
  );

  test('both streams follow new sales and payments', () async {
    await addAhmed();
    final debtors = StreamIterator(source.watchDebtors());
    final statement = StreamIterator(source.watchStatement(12));
    addTearDown(debtors.cancel);
    addTearDown(statement.cancel);

    expect(await debtors.moveNext(), isTrue);
    expect(await statement.moveNext(), isTrue);
    expect(statement.current.remaining, const Money.pounds(1300));

    final sale = await addSale(12, DateTime(2026, 9, 25, 9), pounds: 200);

    expect(await debtors.moveNext(), isTrue);
    expect(await statement.moveNext(), isTrue);
    expect(debtors.current.single.remaining, const Money.pounds(1500));
    expect(statement.current.open.last.id, sale);

    await pay(12, DateTime(2026, 9, 25, 10), {1042: 300});

    expect(await debtors.moveNext(), isTrue);
    expect(await statement.moveNext(), isTrue);
    expect(debtors.current.single.remaining, const Money.pounds(1200));
    expect(statement.current.paidOff.single.id, 1042);
  });

  test(
    'a collection writes one payment, spreads it oldest first and returns the invoices it closed',
    () async {
      await addAhmed();

      final closed = await source.addCollection(12, const Money.pounds(1000));

      expect(closed, [1042]);
      final payment = (await db.select(db.payments).get()).last;
      expect(
        (payment.customerId, payment.amount, payment.source),
        (12, 100000, 'collection'),
      );
      expect(
        DateTime.now().difference(payment.createdAt),
        lessThan(const Duration(minutes: 1)),
      );
      expect(
        [
          for (final row in await db.select(db.paymentAllocations).get())
            (row.paymentId, row.saleId, row.amount),
        ],
        [
          (7, 1042, 20000),
          (payment.id, 1042, 30000),
          (payment.id, 1057, 70000),
        ],
      );
    },
  );

  test('two sales saved in the same second are paid by id', () async {
    final id = await addCustomer('محمود حسن');
    final at = DateTime(2026, 9, 1, 9);
    await addSale(id, at, id: 2001);
    await addSale(id, at, id: 2000);

    expect(await source.addCollection(id, const Money.pounds(600)), [2000]);
    expect(
      [
        for (final row in await db.select(db.paymentAllocations).get())
          (row.saleId, row.amount),
      ],
      [(2000, 50000), (2001, 10000)],
    );
  });

  test(
    'paying the whole remaining closes every invoice and drops the debtor live',
    () async {
      await addAhmed();
      final debtors = StreamIterator(source.watchDebtors());
      final statement = StreamIterator(source.watchStatement(12));
      addTearDown(debtors.cancel);
      addTearDown(statement.cancel);
      expect(await debtors.moveNext(), isTrue);
      expect(debtors.current.single.customer.id, 12);
      expect(await statement.moveNext(), isTrue);

      final closed = await source.addCollection(12, const Money.pounds(1300));

      expect(closed, [1042, 1057]);
      expect(await debtors.moveNext(), isTrue);
      expect(debtors.current, isEmpty);
      expect(await statement.moveNext(), isTrue);
      expect(statement.current.remaining, Money.zero);
      expect(statement.current.open, isEmpty);
      expect(
        [for (final invoice in statement.current.paidOff) invoice.id],
        [1057, 1042],
      );
      expect(statement.current.payments.first.allocations, const [
        Allocation(saleId: 1042, amount: Money.pounds(300)),
        Allocation(saleId: 1057, amount: Money.pounds(1000)),
      ]);
    },
  );

  test('more than the remaining throws and writes nothing', () async {
    await addAhmed();

    await expectLater(
      source.addCollection(12, const Money.pounds(1301)),
      throwsArgumentError,
    );

    expect((await db.select(db.payments).getSingle()).id, 7);
    expect((await db.select(db.paymentAllocations).getSingle()).paymentId, 7);
  });

  test(
    'a collection for an unknown customer throws and writes nothing',
    () async {
      await expectLater(
        source.addCollection(30, const Money.pounds(100)),
        throwsStateError,
      );

      expect(await db.select(db.payments).get(), isEmpty);
      expect(await db.select(db.paymentAllocations).get(), isEmpty);
    },
  );

  test('a collection with nothing open throws and writes nothing', () async {
    final id = await addCustomer('سامي');
    final sale = await addSale(id, DateTime(2026, 9, 18, 9));
    final atSale = await pay(id, DateTime(2026, 9, 18, 9), {
      sale: 500,
    }, atSale: true);

    await expectLater(
      source.addCollection(id, const Money.pounds(100)),
      throwsArgumentError,
    );

    expect((await db.select(db.payments).getSingle()).id, atSale);
    expect(
      (await db.select(db.paymentAllocations).getSingle()).paymentId,
      atSale,
    );
  });

  test('a failed allocation rolls the payment back', () async {
    final id = await addCustomer('محمود حسن');
    await addSale(id, DateTime(2026, 9, 1, 9));
    await addSale(id, DateTime(2026, 9, 2, 9));
    await db.customStatement(
      'CREATE TEMP TRIGGER fail_allocation BEFORE INSERT ON payment_allocations '
      "BEGIN SELECT RAISE(ABORT, 'forced'); END",
    );

    await expectLater(
      source.addCollection(id, const Money.pounds(700)),
      throwsA(isA<SqliteException>()),
    );

    expect(await db.select(db.payments).get(), isEmpty);
    expect(await db.select(db.paymentAllocations).get(), isEmpty);
  });

  group('voided sales and payments', () {
    test(
      'a voided debt sale is no debtor and its only-sale customer is empty',
      () async {
        final customer = await addCustomer('كريم');
        final saleId = await addSale(customer, DateTime(2026, 9, 10));
        await markSaleVoided(db, saleId);

        expect(await source.watchDebtors().first, isEmpty);

        final statement = await source.watchStatement(customer).first;
        expect(statement.open, isEmpty);
        expect(statement.paidOff, isEmpty);
        expect(statement.remaining, Money.zero);
      },
    );

    test(
      'a voided collection re-opens its invoice but stays in history, flagged',
      () async {
        final customer = await addCustomer('كريم');
        final saleId = await addSale(
          customer,
          DateTime(2026, 9, 10),
          pounds: 500,
        );
        final paymentId = await pay(customer, DateTime(2026, 9, 15), {
          saleId: 500,
        });

        final before = await source.watchStatement(customer).first;
        expect(before.open, isEmpty);
        expect(before.paidOff.single.remaining, Money.zero);

        await markPaymentVoided(db, paymentId);

        expect(
          (await source.watchDebtors().first).single.customer.id,
          customer,
        );
        final after = await source.watchStatement(customer).first;
        expect(after.open.single.id, saleId);
        expect(after.open.single.remaining, const Money.pounds(500));
        final payment = after.payments.single;
        expect(payment.isVoided, isTrue);
        expect(payment.allocations, [
          Allocation(saleId: saleId, amount: const Money.pounds(500)),
        ]);
      },
    );

    test(
      'a collection voided with its only sale stays in history, flagged',
      () async {
        final customer = await addCustomer('كريم');
        final sale = await addSale(
          customer,
          DateTime(2026, 9, 10),
          pounds: 1000,
        );
        final paymentId = await pay(customer, DateTime(2026, 9, 15), {
          sale: 500,
        });
        await markSaleVoided(db, sale);
        await markPaymentVoided(db, paymentId);

        final statement = await source.watchStatement(customer).first;
        expect(statement.open, isEmpty);
        expect(statement.paidOff, isEmpty);
        expect(statement.payments.single.id, paymentId);
        expect(statement.payments.single.isVoided, isTrue);
        expect(statement.payments.single.allocations, [
          Allocation(saleId: sale, amount: const Money.pounds(500)),
        ]);
        expect(statement.lastPaymentAt, isNull);
        expect(await source.watchDebtors().first, isEmpty);
      },
    );

    test('voidCollection re-opens every invoice it had paid', () async {
      final customer = await addCustomer('كريم');
      final a = await addSale(customer, DateTime(2026, 9, 10), pounds: 300);
      final b = await addSale(customer, DateTime(2026, 9, 11), pounds: 200);
      final paymentId = await pay(customer, DateTime(2026, 9, 15), {
        a: 300,
        b: 200,
      });
      expect((await source.watchStatement(customer).first).open, isEmpty);

      await source.voidCollection(paymentId);

      final after = await source.watchStatement(customer).first;
      expect(after.open.map((invoice) => invoice.id).toSet(), {a, b});
    });

    test('voidCollection leaves a down-payment alone', () async {
      final customer = await addCustomer('كريم');
      final sale = await addSale(customer, DateTime(2026, 9, 10), pounds: 500);
      final downPayment = await pay(customer, DateTime(2026, 9, 10), {
        sale: 200,
      }, atSale: true);

      await source.voidCollection(downPayment);

      final payment = await (db.select(
        db.payments,
      )..where((row) => row.id.equals(downPayment))).getSingle();
      expect(payment.voidedAt, isNull);
    });

    test('a directed collection lands wholly on the chosen invoice', () async {
      final customer = await addCustomer('كريم');
      final a = await addSale(customer, DateTime(2026, 9, 10), pounds: 300);
      final b = await addSale(customer, DateTime(2026, 9, 11), pounds: 500);

      await source.addCollection(customer, const Money.pounds(200), saleId: b);

      final open = (await source.watchStatement(customer).first).open;
      expect(open.firstWhere((invoice) => invoice.id == a).paid, Money.zero);
      expect(
        open.firstWhere((invoice) => invoice.id == b).paid,
        const Money.pounds(200),
      );
    });

    test(
      'a directed collection over the invoice remaining is rejected',
      () async {
        final customer = await addCustomer('كريم');
        final a = await addSale(customer, DateTime(2026, 9, 10), pounds: 300);

        await expectLater(
          source.addCollection(customer, const Money.pounds(400), saleId: a),
          throwsA(isA<InvoiceClosedFailure>()),
        );
      },
    );

    test('a directed collection to a closed invoice is rejected', () async {
      final customer = await addCustomer('كريم');
      final a = await addSale(customer, DateTime(2026, 9, 10), pounds: 300);
      await source.addCollection(customer, const Money.pounds(300), saleId: a);

      await expectLater(
        source.addCollection(customer, const Money.pounds(100), saleId: a),
        throwsA(isA<InvoiceClosedFailure>()),
      );
    });
  });

  test('an old debt is an open invoice of its own, paid first', () async {
    await addCustomer('حسن علي', id: 20);
    final old = await addSale(
      20,
      DateTime(2026, 9, 1, 10),
      pounds: 300,
      plate: '',
      opening: true,
    );
    final sale = await addSale(20, DateTime(2026, 9, 10, 10));

    await source.addCollection(20, const Money.pounds(300));
    final statement = await source.watchStatement(20).first;

    expect(statement.open.single.id, sale);
    expect(statement.open.single.isOpening, isFalse);
    expect(statement.paidOff.single.id, old);
    expect(statement.paidOff.single.isOpening, isTrue);
    expect(statement.openPlates, ['س ب ع 2190']);
  });

  test('an old debt with no plate adds no car to filter by', () async {
    await addCustomer('حسن علي', id: 20);
    await addSale(20, DateTime(2026, 9, 1), plate: '', opening: true);

    expect((await source.watchStatement(20).first).openPlates, isEmpty);
  });
}
