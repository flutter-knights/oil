import 'dart:async';

import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:oil/core/database/app_database.dart';
import 'package:oil/core/utils/money.dart';
import 'package:oil/features/products/data/products_local_data_source.dart';
import 'package:oil/features/products/model/product.dart';
import 'package:oil/features/products/model/sale_mode.dart';
import 'package:oil/features/sales/data/sales_local_data_source.dart';
import 'package:oil/features/sales/model/expense_draft.dart';
import 'package:oil/features/sales/model/line_unit.dart';
import 'package:oil/features/sales/model/sale_draft.dart';
import 'package:oil/features/sales/model/sale_line.dart';

import '../../../support/products.dart';
import '../../../support/sales.dart';

void main() {
  late AppDatabase db;
  late ProductsLocalDataSource products;
  late SalesLocalDataSource source;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    products = ProductsLocalDataSource(db: db);
    source = SalesLocalDataSource(db: db);
  });
  tearDown(() => db.close());

  Future<Product> addProduct({
    String? name,
    String brand = 'Mobil',
    String grade = '5W-30',
    SaleMode saleMode = SaleMode.both,
    int sealedQty = 12,
    int looseMl = 2500,
  }) async {
    final id = await products.add(
      sampleDraft(
        name: name,
        brand: brand,
        grade: grade,
        saleMode: saleMode,
        sealedQty: sealedQty,
        looseMl: looseMl,
      ),
    );
    return (await products.getAll()).singleWhere((product) => product.id == id);
  }

  Future<StockLevel> stockOf(Product product) async => (await products.getAll())
      .singleWhere((row) => row.id == product.id)
      .stock;

  SaleDraft cash(List<SaleLine> lines, {int? customerId, String? phone}) {
    return SaleDraft(
      customerId: customerId,
      customerName: 'محمود حسن',
      phone: phone,
      isDebt: false,
      paidNow: Money.zero,
      lines: lines,
    );
  }

  SaleDraft debt(
    List<SaleLine> lines, {
    int? customerId,
    String? phone,
    Money paidNow = Money.zero,
  }) {
    return SaleDraft(
      customerId: customerId,
      customerName: 'محمود حسن',
      phone: phone,
      isDebt: true,
      plate: 'ق ط ر 1234',
      paidNow: paidNow,
      lines: lines,
    );
  }

  Future<int> addCustomer(String name, {String? phone}) {
    return db
        .into(db.customers)
        .insert(CustomersCompanion.insert(name: name, phone: Value(phone)));
  }

  Future<int> addSaleAt(
    DateTime createdAt,
    int customerId, {
    Money total = const Money.pounds(950),
    bool isDebt = false,
  }) {
    return db
        .into(db.sales)
        .insert(
          SalesCompanion.insert(
            customerId: customerId,
            createdAt: createdAt,
            total: total.piasters,
            isDebt: isDebt,
            plate: Value(isDebt ? 'ق ط ر 1234' : null),
          ),
        );
  }

  Future<void> addLineTo(int saleId, Product product) {
    return db
        .into(db.saleLines)
        .insert(
          SaleLinesCompanion.insert(
            saleId: saleId,
            productId: product.id,
            unit: 'whole',
            qty: 1,
            listPrice: 95000,
            unitPrice: 95000,
            costSnapshot: 82000,
          ),
        );
  }

  Future<void> allocate(int customerId, int saleId, Money amount) async {
    final paymentId = await db
        .into(db.payments)
        .insert(
          PaymentsCompanion.insert(
            customerId: customerId,
            amount: amount.piasters,
            createdAt: DateTime(2026, 10, 9),
            source: 'collection',
          ),
        );
    await db
        .into(db.paymentAllocations)
        .insert(
          PaymentAllocationsCompanion.insert(
            paymentId: paymentId,
            saleId: saleId,
            amount: amount.piasters,
          ),
        );
  }

  ExpenseDraft spending(DateTime spentAt, {String? title, int pounds = 50}) {
    return ExpenseDraft(
      spentAt: spentAt,
      amount: Money.pounds(pounds),
      title: title,
    );
  }

  test(
    'a part-paid debt sale writes every table and takes the stock',
    () async {
      final mobil = await addProduct();
      final shell = await addProduct(
        brand: 'Shell',
        saleMode: SaleMode.liter,
        sealedQty: 6,
        looseMl: 1000,
      );

      final id = await source.add(
        debt(
          [
            sampleLine(product: mobil, unitPrice: const Money.pounds(900)),
            sampleLine(
              product: shell,
              unit: LineUnit.liter,
              qty: 3000,
              unitPrice: const Money.pounds(215),
            ),
          ],
          phone: '01012345678',
          paidNow: const Money.pounds(1000),
        ),
      );

      final customer = await db.select(db.customers).getSingle();
      expect((customer.name, customer.phone), ('محمود حسن', '01012345678'));

      final sale = await db.select(db.sales).getSingle();
      expect(
        (sale.id, sale.customerId, sale.total, sale.isDebt, sale.plate),
        (id, customer.id, 244500, true, 'ق ط ر 1234'),
      );
      expect(
        DateTime.now().difference(sale.createdAt),
        lessThan(const Duration(minutes: 1)),
      );

      final lines = await db.select(db.saleLines).get();
      expect(
        [
          for (final line in lines)
            (
              line.saleId,
              line.productId,
              line.unit,
              line.qty,
              line.listPrice,
              line.unitPrice,
              line.costSnapshot,
            ),
        ],
        [
          (id, mobil.id, 'whole', 2, 95000, 90000, 82000),
          (id, shell.id, 'liter', 3000, 26000, 21500, 20500),
        ],
      );

      expect(await stockOf(mobil), (sealedQty: 10, looseMl: 2500));
      expect(await stockOf(shell), (sealedQty: 5, looseMl: 2000));

      final payment = await db.select(db.payments).getSingle();
      expect(
        (payment.customerId, payment.amount, payment.source, payment.createdAt),
        (customer.id, 100000, 'sale', sale.createdAt),
      );
      final allocation = await db.select(db.paymentAllocations).getSingle();
      expect(
        (allocation.paymentId, allocation.saleId, allocation.amount),
        (payment.id, id, 100000),
      );
    },
  );

  test(
    'selling 3 L from 12 jerrycans and 2.5 L loose opens one jerrycan',
    () async {
      final mobil = await addProduct();

      await source.add(
        cash([sampleLine(product: mobil, unit: LineUnit.liter, qty: 3000)]),
      );

      expect(await stockOf(mobil), (sealedQty: 11, looseMl: 3500));
    },
  );

  test('lines of one product take the stock in order', () async {
    final mobil = await addProduct();

    await source.add(
      cash([
        sampleLine(product: mobil),
        sampleLine(product: mobil, unit: LineUnit.liter, qty: 3000),
      ]),
    );

    expect(await stockOf(mobil), (sealedQty: 9, looseMl: 3500));
  });

  test('a sale without a customer id adds the customer', () async {
    final mobil = await addProduct();

    await source.add(cash([sampleLine(product: mobil)]));

    final customer = await db.select(db.customers).getSingle();
    expect((customer.name, customer.phone), ('محمود حسن', null));
    expect((await db.select(db.sales).getSingle()).customerId, customer.id);
  });

  test('a debt sale reuses its customer and saves the phone', () async {
    final mobil = await addProduct();
    final known = await addCustomer('محمود حسن');

    await source.add(
      debt(
        [sampleLine(product: mobil)],
        customerId: known,
        phone: '01012345678',
      ),
    );

    final customer = await db.select(db.customers).getSingle();
    expect((customer.id, customer.phone), (known, '01012345678'));
    expect((await db.select(db.sales).getSingle()).customerId, known);
  });

  test('a cash sale or an empty phone keeps the saved phone', () async {
    final mobil = await addProduct();
    final known = await addCustomer('محمود حسن', phone: '01012345678');

    await source.add(
      cash(
        [sampleLine(product: mobil)],
        customerId: known,
        phone: '01198765432',
      ),
    );
    await source.add(
      debt(
        [sampleLine(product: mobil)],
        customerId: known,
        phone: '',
      ),
    );

    expect((await db.select(db.customers).getSingle()).phone, '01012345678');
  });

  test('only a part-paid debt sale writes payment rows', () async {
    final mobil = await addProduct();

    await source.add(cash([sampleLine(product: mobil)]));
    await source.add(debt([sampleLine(product: mobil)]));

    expect(await db.select(db.payments).get(), isEmpty);
    expect(await db.select(db.paymentAllocations).get(), isEmpty);
  });

  test('a failed save leaves nothing behind and the stock as it was', () async {
    final mobil = await addProduct();
    final draft = debt([
      sampleLine(product: mobil),
      sampleLine(product: sampleProduct(id: 999)),
    ], paidNow: const Money.pounds(500));

    await expectLater(source.add(draft), throwsA(isA<SqliteException>()));

    expect(await db.select(db.customers).get(), isEmpty);
    expect(await db.select(db.sales).get(), isEmpty);
    expect(await db.select(db.saleLines).get(), isEmpty);
    expect(await db.select(db.payments).get(), isEmpty);
    expect(await db.select(db.paymentAllocations).get(), isEmpty);
    expect(await stockOf(mobil), (sealedQty: 12, looseMl: 2500));
  });

  test('a day runs from its midnight to the second before the next', () async {
    final customer = await addCustomer('محمود حسن');
    final eve = await addSaleAt(DateTime(2026, 10, 7, 23, 59, 59), customer);
    final first = await addSaleAt(DateTime(2026, 10, 8), customer);
    final last = await addSaleAt(DateTime(2026, 10, 8, 23, 59, 59), customer);
    final next = await addSaleAt(DateTime(2026, 10, 9), customer);

    Future<List<int>> idsOn(DateTime day) async => [
      for (final sale in await source.watchDay(day).first) sale.id,
    ];

    expect(await idsOn(DateTime(2026, 10, 7, 12)), [eve]);
    expect(await idsOn(DateTime(2026, 10, 8, 12)), [last, first]);
    expect(await idsOn(DateTime(2026, 10, 9)), [next]);
  });

  test(
    'a day lists the newest sale first with its customer, paid and line count',
    () async {
      final mobil = await addProduct();
      final mahmoud = await addCustomer('محمود حسن');
      final karim = await addCustomer('كريم');
      final morning = await addSaleAt(DateTime(2026, 10, 8, 9), karim);
      final partial = await addSaleAt(
        DateTime(2026, 10, 8, 15, 40),
        mahmoud,
        total: const Money.pounds(3090),
        isDebt: true,
      );
      final sameSecond = await addSaleAt(DateTime(2026, 10, 8, 15, 40), karim);
      await addLineTo(morning, mobil);
      await addLineTo(partial, mobil);
      await addLineTo(partial, mobil);
      await addLineTo(sameSecond, mobil);
      await allocate(mahmoud, partial, const Money.pounds(600));
      await allocate(mahmoud, partial, const Money.pounds(400));

      final sales = await source.watchDay(DateTime(2026, 10, 8)).first;

      expect(
        [
          for (final sale in sales)
            (
              sale.id,
              sale.customerName,
              sale.paid,
              sale.remaining,
              sale.lineCount,
            ),
        ],
        [
          (sameSecond, 'كريم', Money.zero, Money.zero, 1),
          (
            partial,
            'محمود حسن',
            const Money.pounds(1000),
            const Money.pounds(2090),
            2,
          ),
          (morning, 'كريم', Money.zero, Money.zero, 1),
        ],
      );
      final debtSale = sales[1];
      expect(
        (debtSale.createdAt, debtSale.total, debtSale.isDebt, debtSale.plate),
        (
          DateTime(2026, 10, 8, 15, 40),
          const Money.pounds(3090),
          true,
          'ق ط ر 1234',
        ),
      );
    },
  );

  test('the day follows new sales and later payments', () async {
    final mobil = await addProduct();
    final sales = StreamIterator(source.watchDay(DateTime.now()));
    addTearDown(sales.cancel);

    expect(await sales.moveNext(), isTrue);
    expect(sales.current, isEmpty);

    final id = await source.add(
      debt([
        sampleLine(product: mobil),
        sampleLine(product: mobil, unit: LineUnit.liter, qty: 1000),
      ], paidNow: const Money.pounds(500)),
    );

    expect(await sales.moveNext(), isTrue);
    final sale = sales.current.single;
    expect(
      (sale.id, sale.paid, sale.remaining, sale.lineCount),
      (id, const Money.pounds(500), const Money.pounds(1660), 2),
    );

    final customer = await db.select(db.customers).getSingle();
    await allocate(customer.id, id, const Money.pounds(160));

    expect(await sales.moveNext(), isTrue);
    expect(sales.current.single.remaining, const Money.pounds(1500));
  });

  test('a month counts each customer who bought in it once', () async {
    final month = DateTime(2026, 9, 25);

    expect(await source.watchMonthCustomers(month).first, 0);

    final mahmoud = await addCustomer('محمود حسن');
    final karim = await addCustomer('كريم');
    await addCustomer('أحمد سعيد');
    await addSaleAt(DateTime(2026, 9, 3, 10), mahmoud);
    await addSaleAt(DateTime(2026, 9, 20, 18), mahmoud);

    expect(await source.watchMonthCustomers(month).first, 1);

    await addSaleAt(DateTime(2026, 9, 21, 12), karim, isDebt: true);

    expect(await source.watchMonthCustomers(month).first, 2);
  });

  test(
    'a month runs from its first midnight to the second before the next',
    () async {
      final eve = await addCustomer('محمود حسن');
      final first = await addCustomer('كريم');
      final last = await addCustomer('أحمد سعيد');
      final next = await addCustomer('محمد فتحي');
      await addSaleAt(DateTime(2026, 8, 31, 23, 59, 59), eve);
      await addSaleAt(DateTime(2026, 9), first);
      await addSaleAt(DateTime(2026, 9, 30, 23, 59, 59), last);
      await addSaleAt(DateTime(2026, 10), next);

      Future<int> countIn(DateTime month) =>
          source.watchMonthCustomers(month).first;

      expect(await countIn(DateTime(2026, 8, 31)), 1);
      expect(await countIn(DateTime(2026, 9, 25)), 2);
      expect(await countIn(DateTime(2026, 10, 1)), 1);
    },
  );

  test('December runs to the first of January', () async {
    final december = await addCustomer('محمود حسن');
    final january = await addCustomer('كريم');
    await addSaleAt(DateTime(2026, 12, 31, 23, 59, 59), december);
    await addSaleAt(DateTime(2027), january);

    expect(await source.watchMonthCustomers(DateTime(2026, 12, 15)).first, 1);
    expect(await source.watchMonthCustomers(DateTime(2027, 1, 2)).first, 1);
  });

  test('the month follows new sales and counts a customer once', () async {
    final mobil = await addProduct();
    final customers = StreamIterator(
      source.watchMonthCustomers(DateTime.now()),
    );
    addTearDown(customers.cancel);

    expect(await customers.moveNext(), isTrue);
    expect(customers.current, 0);

    await source.add(cash([sampleLine(product: mobil)]));

    expect(await customers.moveNext(), isTrue);
    expect(customers.current, 1);

    final known = await db.select(db.customers).getSingle();
    await source.add(debt([sampleLine(product: mobil)], customerId: known.id));

    expect(await customers.moveNext(), isTrue);
    expect(customers.current, 1);
  });

  test('expenses list oldest first and keep to their day', () async {
    await source.addExpense(
      spending(DateTime(2026, 10, 7, 23, 59, 59), title: 'شاي'),
    );
    final power = await source.addExpense(
      spending(DateTime(2026, 10, 8, 15), title: 'كهربا', pounds: 200),
    );
    final tea = await source.addExpense(
      spending(DateTime(2026, 10, 8), title: 'شاي'),
    );
    final untitled = await source.addExpense(spending(DateTime(2026, 10, 8)));
    await source.addExpense(spending(DateTime(2026, 10, 9), title: 'غدا'));

    final expenses = await source
        .watchExpenses(DateTime(2026, 10, 8, 12))
        .first;

    expect(
      [
        for (final expense in expenses)
          (expense.id, expense.spentAt, expense.amount, expense.title),
      ],
      [
        (tea, DateTime(2026, 10, 8), const Money.pounds(50), 'شاي'),
        (untitled, DateTime(2026, 10, 8), const Money.pounds(50), null),
        (power, DateTime(2026, 10, 8, 15), const Money.pounds(200), 'كهربا'),
      ],
    );
  });

  test('an expense is updated and deleted', () async {
    final day = DateTime(2026, 10, 8);
    final id = await source.addExpense(
      spending(DateTime(2026, 10, 8, 9, 30), title: 'شاي'),
    );

    await source.updateExpense(
      id,
      spending(DateTime(2026, 10, 8, 9, 30), pounds: 75),
    );
    final expense = (await source.watchExpenses(day).first).single;
    expect(
      (expense.id, expense.spentAt, expense.amount, expense.title),
      (id, DateTime(2026, 10, 8, 9, 30), const Money.pounds(75), null),
    );

    await source.deleteExpense(id);
    expect(await source.watchExpenses(day).first, isEmpty);
  });

  test('recent titles are the four latest distinct non-empty ones', () async {
    final written = [
      (DateTime(2026, 10, 5), 'شاي'),
      (DateTime(2026, 10, 2), 'كهربا'),
      (DateTime(2026, 10, 9), ''),
      (DateTime(2026, 10, 9), null),
      (DateTime(2026, 10, 1), 'شاي'),
      (DateTime(2026, 10, 6), 'غدا'),
      (DateTime(2026, 10, 7), 'مية'),
      (DateTime(2026, 10, 3), 'إيجار'),
    ];
    for (final (spentAt, title) in written) {
      await source.addExpense(spending(spentAt, title: title));
    }

    expect(await source.recentExpenseTitles(), ['مية', 'غدا', 'شاي', 'إيجار']);
  });

  test('customers are listed by name', () async {
    await addCustomer('محمود حسن', phone: '01012345678');
    await addCustomer('أحمد');
    await addCustomer('كريم');

    final customers = await source.getCustomers();

    expect(
      [for (final customer in customers) customer.name],
      ['أحمد', 'كريم', 'محمود حسن'],
    );
    expect(customers.last.phone, '01012345678');
  });

  test(
    'an invoice reads a part-paid debt sale with its lines in sale order',
    () async {
      final castrol = await addProduct(brand: 'Castrol', grade: 'GTX 20W-50');
      final mobil = await addProduct(name: 'Mobil Super 5W-30');
      final id = await source.add(
        debt([
          sampleLine(product: mobil, unitPrice: const Money.pounds(900)),
          sampleLine(
            product: castrol,
            unit: LineUnit.liter,
            qty: 6000,
            unitPrice: const Money.pounds(215),
          ),
        ], paidNow: const Money.pounds(1000)),
      );
      final sale = await db.select(db.sales).getSingle();

      final invoice = await source.getInvoice(id);

      expect(
        invoice,
        sampleInvoice(
          id: id,
          createdAt: sale.createdAt,
          customerName: 'محمود حسن',
          plate: 'ق ط ر 1234',
        ),
      );
      expect(invoice.remaining, const Money.pounds(2090));
    },
  );

  test(
    'a cash invoice has no plate, owes nothing and keeps to its own lines',
    () async {
      final castrol = await addProduct(brand: 'Castrol', grade: 'GTX 20W-50');
      final mobil = await addProduct(name: 'Mobil Super 5W-30');
      await source.add(
        debt([sampleLine(product: castrol)], paidNow: const Money.pounds(500)),
      );
      final id = await source.add(cash([sampleLine(product: mobil, qty: 1)]));

      final invoice = await source.getInvoice(id);

      expect(
        (invoice.id, invoice.customerName, invoice.plate, invoice.isDebt),
        (id, 'محمود حسن', null, false),
      );
      expect(
        (invoice.total, invoice.paid, invoice.remaining),
        (const Money.pounds(950), Money.zero, Money.zero),
      );
      expect(invoice.lines, [
        sampleInvoiceLine(qty: 1, unitPrice: const Money.pounds(950)),
      ]);
    },
  );

  test('an unpaid debt invoice owes its total until payments land', () async {
    final mobil = await addProduct();
    final id = await source.add(debt([sampleLine(product: mobil)]));

    final unpaid = await source.getInvoice(id);

    expect(
      (
        unpaid.isDebt,
        unpaid.plate,
        unpaid.total,
        unpaid.paid,
        unpaid.remaining,
      ),
      (
        true,
        'ق ط ر 1234',
        const Money.pounds(1900),
        Money.zero,
        const Money.pounds(1900),
      ),
    );

    final customer = await db.select(db.customers).getSingle();
    await allocate(customer.id, id, const Money.pounds(600));
    await allocate(customer.id, id, const Money.pounds(400));
    final paid = await source.getInvoice(id);

    expect(
      (paid.paid, paid.remaining),
      (const Money.pounds(1000), const Money.pounds(900)),
    );
  });

  test('an invoice reads its customer’s phone, and null without one', () async {
    final mobil = await addProduct();
    final withPhone = await source.add(
      debt([sampleLine(product: mobil)], phone: '01012345678'),
    );
    final without = await source.add(debt([sampleLine(product: mobil)]));

    expect((await source.getInvoice(withPhone)).customerPhone, '01012345678');
    expect((await source.getInvoice(without)).customerPhone, isNull);
  });

  test(
    'a cash sale to a returning customer carries their saved phone, and old invoices read a new one',
    () async {
      final mobil = await addProduct();
      final first = await source.add(
        debt([sampleLine(product: mobil)], phone: '01012345678'),
      );
      final customer = await db.select(db.customers).getSingle();
      final cashSale = await source.add(
        cash(
          [sampleLine(product: mobil, qty: 1)],
          customerId: customer.id,
          phone: '01299999999',
        ),
      );

      expect((await source.getInvoice(cashSale)).customerPhone, '01012345678');

      await source.add(
        debt(
          [sampleLine(product: mobil, qty: 1)],
          customerId: customer.id,
          phone: '01198765432',
        ),
      );

      expect((await source.getInvoice(first)).customerPhone, '01198765432');
      expect((await source.getInvoice(cashSale)).customerPhone, '01198765432');
    },
  );

  test('an unknown invoice id throws', () async {
    final mobil = await addProduct();
    final id = await source.add(cash([sampleLine(product: mobil)]));

    await expectLater(source.getInvoice(id + 1), throwsStateError);
  });
}
