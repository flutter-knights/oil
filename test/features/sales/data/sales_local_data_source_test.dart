import 'dart:async';

import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:oil/core/database/app_database.dart';
import 'package:oil/core/utils/money.dart';
import 'package:oil/features/products/data/products_local_data_source.dart';
import 'package:oil/features/products/model/product.dart';
import 'package:oil/features/products/model/product_draft.dart';
import 'package:oil/features/products/model/sale_mode.dart';
import 'package:oil/features/sales/data/sales_local_data_source.dart';
import 'package:oil/features/sales/model/costed_sale.dart';
import 'package:oil/features/sales/model/expense.dart';
import 'package:oil/features/sales/model/expense_draft.dart';
import 'package:oil/features/sales/model/line_unit.dart';
import 'package:oil/features/sales/model/opening_debt_draft.dart';
import 'package:oil/features/sales/model/profit.dart';
import 'package:oil/features/sales/model/sale_draft.dart';
import 'package:oil/features/sales/model/sale_line.dart';
import 'package:oil/features/sales/model/void_preview.dart';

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

  SaleDraft cash(List<SaleLine> lines, {int? customerId}) {
    return SaleDraft(
      customerId: customerId,
      customerName: 'محمود حسن',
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

  Future<void> addLineTo(
    int saleId,
    Product product, {
    LineUnit unit = LineUnit.whole,
    int qty = 1,
    Money cost = const Money.pounds(820),
  }) {
    return db
        .into(db.saleLines)
        .insert(
          SaleLinesCompanion.insert(
            saleId: saleId,
            productId: product.id,
            unit: unit.name,
            qty: qty,
            listPrice: 95000,
            unitPrice: 95000,
            costSnapshot: cost.piasters,
          ),
        );
  }

  Future<int> addSaleAt(
    DateTime createdAt,
    int customerId, {
    Money total = const Money.pounds(950),
    bool isDebt = false,
    bool itemized = true,
  }) async {
    final id = await db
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
    if (itemized) await addLineTo(id, await addProduct(), cost: Money.zero);
    return id;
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

  test(
    'used oil keeps no stock and costs nothing beside a line that takes its stock',
    () async {
      final mobil = await addProduct();
      final id = await products.add(usedOilDraft());
      final usedOil = (await products.getAll()).singleWhere(
        (product) => product.id == id,
      );

      await source.add(
        cash([
          sampleLine(product: usedOil, unitPrice: const Money.pounds(350)),
          sampleLine(product: mobil),
        ]),
      );

      expect(await stockOf(usedOil), (sealedQty: 0, looseMl: 0));
      expect(await stockOf(mobil), (sealedQty: 10, looseMl: 2500));
      expect(
        [
          for (final line in await db.select(db.saleLines).get())
            (line.productId, line.qty, line.unitPrice, line.costSnapshot),
        ],
        [(usedOil.id, 2, 35000, 0), (mobil.id, 2, 95000, 82000)],
      );
    },
  );

  test(
    'a piece sale takes its pieces and snapshots the average cost',
    () async {
      final id = await products.add(pieceDraft());
      final piece = (await products.getAll()).singleWhere(
        (product) => product.id == id,
      );

      await source.add(cash([sampleLine(product: piece)]));

      expect(await stockOf(piece), (sealedQty: 10, looseMl: 0));
      expect(
        [
          for (final line in await db.select(db.saleLines).get())
            (line.unit, line.qty, line.unitPrice, line.costSnapshot),
        ],
        [('whole', 2, 15000, 10000)],
      );
    },
  );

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

  test(
    'a draft without a phone or with an empty one keeps the saved phone',
    () async {
      final mobil = await addProduct();
      final known = await addCustomer('محمود حسن', phone: '01012345678');

      await source.add(cash([sampleLine(product: mobil)], customerId: known));
      await source.add(
        debt(
          [sampleLine(product: mobil)],
          customerId: known,
          phone: '',
        ),
      );

      expect((await db.select(db.customers).getSingle()).phone, '01012345678');
    },
  );

  test('only a part-paid debt sale writes payment rows', () async {
    final mobil = await addProduct();

    await source.add(cash([sampleLine(product: mobil)]));
    await source.add(debt([sampleLine(product: mobil)]));

    expect(await db.select(db.payments).get(), isEmpty);
    expect(await db.select(db.paymentAllocations).get(), isEmpty);
  });

  test('a dated sale and its down-payment land on that day', () async {
    final mobil = await addProduct();
    final day = DateTime(2026, 11, 12, 15, 40, 12);
    final draft = debt([
      sampleLine(product: mobil),
    ], paidNow: const Money.pounds(100));

    await source.add(
      SaleDraft(
        customerName: draft.customerName,
        isDebt: true,
        plate: draft.plate,
        paidNow: draft.paidNow,
        lines: draft.lines,
        soldAt: day,
      ),
    );

    expect((await db.select(db.sales).getSingle()).createdAt, day);
    expect((await db.select(db.payments).getSingle()).createdAt, day);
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
      final morning = await addSaleAt(
        DateTime(2026, 10, 8, 9),
        karim,
        itemized: false,
      );
      final partial = await addSaleAt(
        DateTime(2026, 10, 8, 15, 40),
        mahmoud,
        total: const Money.pounds(3090),
        isDebt: true,
        itemized: false,
      );
      final sameSecond = await addSaleAt(
        DateTime(2026, 10, 8, 15, 40),
        karim,
        itemized: false,
      );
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
    'a customer carries each live plate once, the latest used first',
    () async {
      final ahmed = await addCustomer('أحمد');
      final karim = await addCustomer('كريم');
      Future<void> sale(int customerId, String? plate, {bool voided = false}) =>
          db
              .into(db.sales)
              .insert(
                SalesCompanion.insert(
                  customerId: customerId,
                  createdAt: DateTime(2026, 10, 8),
                  total: 100,
                  isDebt: plate != null,
                  plate: Value(plate),
                  voidedAt: Value(voided ? DateTime(2026, 10, 9) : null),
                ),
              );
      await sale(ahmed, 'ق ط ر 1234');
      await sale(ahmed, 'ن ص ق 7310');
      await sale(ahmed, 'ق ط ر 1234');
      await sale(ahmed, null);
      await sale(ahmed, 'ق ط ر 1243', voided: true);

      final customers = await source.getCustomers();

      expect(customers.first.plates, ['ق ط ر 1234', 'ن ص ق 7310']);
      expect(customers.last.plates, isEmpty);
      expect(customers.last.id, karim);
    },
  );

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
          owed: const Money.pounds(2090),
          lines: [
            sampleInvoiceLine(
              productId: mobil.id,
              unitPrice: const Money.pounds(900),
            ),
            sampleInvoiceLine(
              productId: castrol.id,
              name: null,
              brand: 'Castrol',
              grade: 'GTX 20W-50',
              unit: LineUnit.liter,
              qty: 6000,
              unitPrice: const Money.pounds(215),
            ),
          ],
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
        sampleInvoiceLine(
          productId: mobil.id,
          qty: 1,
          unitPrice: const Money.pounds(950),
        ),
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
        cash([sampleLine(product: mobil, qty: 1)], customerId: customer.id),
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

  group('period reads', () {
    Future<List<int>> salesIn(DateTime start, DateTime end) async => [
      for (final sale in await source.getPeriodSales(start, end)) sale.id,
    ];

    Future<List<int>> expensesIn(DateTime start, DateTime end) async => [
      for (final expense in await source.getPeriodExpenses(start, end))
        expense.id,
    ];

    test(
      'a period runs from its first midnight to the second before its end',
      () async {
        final customer = await addCustomer('محمود حسن');
        final eve = await addSaleAt(
          DateTime(2026, 8, 31, 23, 59, 59),
          customer,
        );
        final first = await addSaleAt(DateTime(2026, 9), customer);
        final last = await addSaleAt(
          DateTime(2026, 9, 30, 23, 59, 59),
          customer,
        );
        final next = await addSaleAt(DateTime(2026, 10), customer);
        final spentEve = await source.addExpense(
          spending(DateTime(2026, 8, 31, 23, 59, 59)),
        );
        final spentFirst = await source.addExpense(spending(DateTime(2026, 9)));
        final spentLast = await source.addExpense(
          spending(DateTime(2026, 9, 30, 23, 59, 59)),
        );
        final spentNext = await source.addExpense(spending(DateTime(2026, 10)));

        expect(await salesIn(DateTime(2026, 8), DateTime(2026, 9)), [eve]);
        expect(await salesIn(DateTime(2026, 9), DateTime(2026, 10)), [
          last,
          first,
        ]);
        expect(await salesIn(DateTime(2026, 10), DateTime(2026, 11)), [next]);
        expect(await expensesIn(DateTime(2026, 8), DateTime(2026, 9)), [
          spentEve,
        ]);
        expect(await expensesIn(DateTime(2026, 9), DateTime(2026, 10)), [
          spentLast,
          spentFirst,
        ]);
        expect(await expensesIn(DateTime(2026, 10), DateTime(2026, 11)), [
          spentNext,
        ]);
      },
    );

    test(
      'a period ending on the first of January holds the 31st of December',
      () async {
        final customer = await addCustomer('محمود حسن');
        final december = await addSaleAt(
          DateTime(2026, 12, 31, 23, 59, 59),
          customer,
        );
        final january = await addSaleAt(DateTime(2027), customer);
        final spentDecember = await source.addExpense(
          spending(DateTime(2026, 12, 31, 23, 59, 59)),
        );
        final spentJanuary = await source.addExpense(spending(DateTime(2027)));

        expect(await salesIn(DateTime(2026, 12), DateTime(2027)), [december]);
        expect(await salesIn(DateTime(2027), DateTime(2027, 2)), [january]);
        expect(await expensesIn(DateTime(2026, 12), DateTime(2027)), [
          spentDecember,
        ]);
        expect(await expensesIn(DateTime(2027), DateTime(2027, 2)), [
          spentJanuary,
        ]);
      },
    );

    test(
      'a litre line costs its litres, a container line its containers',
      () async {
        final mobil = await addProduct();
        final customer = await addCustomer('محمود حسن');
        final litres = await addSaleAt(
          DateTime(2026, 9, 25, 10),
          customer,
          itemized: false,
        );
        await addLineTo(
          litres,
          mobil,
          unit: LineUnit.liter,
          qty: 3000,
          cost: const Money.pounds(205),
        );
        final jerrycans = await addSaleAt(
          DateTime(2026, 9, 25, 9),
          customer,
          itemized: false,
        );
        await addLineTo(jerrycans, mobil, qty: 2, cost: const Money(82050));

        final costs = {
          for (final sale in await source.getPeriodSales(
            DateTime(2026, 9),
            DateTime(2026, 10),
          ))
            sale.id: sale.cost,
        };

        expect(costs, {
          litres: const Money.pounds(615),
          jerrycans: const Money.pounds(1641),
        });
      },
    );

    test(
      'period sales list newest first, equal times by id, with customer, paid and cost',
      () async {
        final mobil = await addProduct();
        final mahmoud = await addCustomer('محمود حسن');
        final karim = await addCustomer('كريم');
        final morning = await addSaleAt(
          DateTime(2026, 9, 8, 9),
          karim,
          itemized: false,
        );
        await addLineTo(morning, mobil);
        final partial = await addSaleAt(
          DateTime(2026, 9, 8, 15, 40),
          mahmoud,
          total: const Money.pounds(3090),
          isDebt: true,
          itemized: false,
        );
        await addLineTo(partial, mobil, qty: 2);
        await addLineTo(
          partial,
          mobil,
          unit: LineUnit.liter,
          qty: 3000,
          cost: const Money.pounds(205),
        );
        final sameSecond = await addSaleAt(DateTime(2026, 9, 8, 15, 40), karim);
        final unpaid = await addSaleAt(
          DateTime(2026, 9, 2, 12),
          mahmoud,
          total: const Money.pounds(500),
          isDebt: true,
        );
        await allocate(mahmoud, partial, const Money.pounds(600));
        await allocate(mahmoud, partial, const Money.pounds(400));

        expect(
          await source.getPeriodSales(DateTime(2026, 9), DateTime(2026, 10)),
          [
            CostedSale(
              id: sameSecond,
              createdAt: DateTime(2026, 9, 8, 15, 40),
              customerName: 'كريم',
              isDebt: false,
              total: const Money.pounds(950),
              paid: Money.zero,
              cost: Money.zero,
            ),
            CostedSale(
              id: partial,
              createdAt: DateTime(2026, 9, 8, 15, 40),
              customerName: 'محمود حسن',
              isDebt: true,
              total: const Money.pounds(3090),
              paid: const Money.pounds(1000),
              cost: const Money.pounds(2255),
            ),
            CostedSale(
              id: morning,
              createdAt: DateTime(2026, 9, 8, 9),
              customerName: 'كريم',
              isDebt: false,
              total: const Money.pounds(950),
              paid: Money.zero,
              cost: const Money.pounds(820),
            ),
            CostedSale(
              id: unpaid,
              createdAt: DateTime(2026, 9, 2, 12),
              customerName: 'محمود حسن',
              isDebt: true,
              total: const Money.pounds(500),
              paid: Money.zero,
              cost: Money.zero,
            ),
          ],
        );
      },
    );

    test(
      'period expenses list newest first, equal times by id, a missing title kept null',
      () async {
        final tea = await source.addExpense(
          spending(DateTime(2026, 9), title: 'شاي'),
        );
        final power = await source.addExpense(
          ExpenseDraft(
            spentAt: DateTime(2026, 9, 25, 11, 20),
            amount: const Money(20050),
            title: 'كهربا',
          ),
        );
        final untitled = await source.addExpense(
          spending(DateTime(2026, 9, 25, 11, 20)),
        );

        expect(
          await source.getPeriodExpenses(DateTime(2026, 9), DateTime(2026, 10)),
          [
            Expense(
              id: untitled,
              spentAt: DateTime(2026, 9, 25, 11, 20),
              amount: const Money.pounds(50),
            ),
            Expense(
              id: power,
              spentAt: DateTime(2026, 9, 25, 11, 20),
              amount: const Money(20050),
              title: 'كهربا',
            ),
            Expense(
              id: tea,
              spentAt: DateTime(2026, 9),
              amount: const Money.pounds(50),
              title: 'شاي',
            ),
          ],
        );
      },
    );

    test('an empty period reads no sales and no expenses', () async {
      expect(
        await source.getPeriodSales(DateTime(2026, 9), DateTime(2026, 10)),
        isEmpty,
      );
      expect(
        await source.getPeriodExpenses(DateTime(2026, 9), DateTime(2026, 10)),
        isEmpty,
      );
    });

    test('a used-oil line sold at an agreed price is all profit', () async {
      final id = await products.add(usedOilDraft());
      final usedOil = (await products.getAll()).singleWhere(
        (product) => product.id == id,
      );
      await source.add(
        sampleSaleDraft(
          lines: [
            sampleLine(product: usedOil, unitPrice: const Money.pounds(350)),
          ],
        ),
      );
      final createdAt = (await db.select(db.sales).getSingle()).createdAt;

      final sale = (await source.getPeriodSales(
        DateTime(createdAt.year, createdAt.month),
        DateTime(createdAt.year, createdAt.month + 1),
      )).single;
      final profit = Profit(sales: [sale], expenses: const []);

      expect(
        (sale.cost, sale.total, sale.profit),
        (Money.zero, const Money.pounds(700), const Money.pounds(700)),
      );
      expect(profit.salesProfit, const Money.pounds(700));
      expect(profit.days.single.salesProfit, const Money.pounds(700));
    });

    test('a one-day range holds only that day', () async {
      final customer = await addCustomer('محمود حسن');
      await addSaleAt(DateTime(2026, 9, 24, 23, 59, 59), customer);
      final first = await addSaleAt(DateTime(2026, 9, 25), customer);
      final last = await addSaleAt(DateTime(2026, 9, 25, 23, 59, 59), customer);
      await addSaleAt(DateTime(2026, 9, 26), customer);

      expect(await salesIn(DateTime(2026, 9, 25), DateTime(2026, 9, 26)), [
        last,
        first,
      ]);
    });

    test(
      'the period sales follow a new sale, costed as a read costs it, and a later payment',
      () async {
        final mobil = await addProduct();
        final now = DateTime.now();
        final start = DateTime(now.year, now.month, now.day);
        final end = DateTime(now.year, now.month, now.day + 2);
        final sales = StreamIterator(source.watchPeriodSales(start, end));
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
          (sale.id, sale.total, sale.cost, sale.paid),
          (
            id,
            const Money.pounds(2160),
            const Money.pounds(1845),
            const Money.pounds(500),
          ),
        );
        expect(sales.current, await source.getPeriodSales(start, end));

        final customer = await db.select(db.customers).getSingle();
        await allocate(customer.id, id, const Money.pounds(160));

        expect(await sales.moveNext(), isTrue);
        expect(sales.current.single.paid, const Money.pounds(660));
      },
    );

    test('the period expenses follow a new expense', () async {
      final expenses = StreamIterator(
        source.watchPeriodExpenses(
          DateTime(2026, 10, 8),
          DateTime(2026, 10, 9),
        ),
      );
      addTearDown(expenses.cancel);

      expect(await expenses.moveNext(), isTrue);
      expect(expenses.current, isEmpty);

      final id = await source.addExpense(
        spending(DateTime(2026, 10, 8, 9), title: 'شاي'),
      );

      expect(await expenses.moveNext(), isTrue);
      expect(expenses.current, [
        Expense(
          id: id,
          spentAt: DateTime(2026, 10, 8, 9),
          amount: const Money.pounds(50),
          title: 'شاي',
        ),
      ]);
    });
  });

  group('voided sales and payments', () {
    test(
      'the day keeps a voided sale, flagged, and out of the metrics',
      () async {
        final customer = await addCustomer('كريم');
        final live = await addSaleAt(
          DateTime(2026, 10, 8, 9),
          customer,
          total: const Money.pounds(300),
        );
        final voided = await addSaleAt(
          DateTime(2026, 10, 8, 10),
          customer,
          total: const Money.pounds(500),
        );
        await markSaleVoided(db, voided);

        final sales = await source.watchDay(DateTime(2026, 10, 8)).first;
        expect(sales.map((sale) => sale.id), [voided, live]);
        expect(sales.singleWhere((sale) => sale.id == voided).isVoided, isTrue);
        expect(sales.singleWhere((sale) => sale.id == live).isVoided, isFalse);
      },
    );

    test('a voided sale drops out of the period total', () async {
      final customer = await addCustomer('كريم');
      final live = await addSaleAt(DateTime(2026, 9, 10), customer);
      final voided = await addSaleAt(DateTime(2026, 9, 11), customer);
      await markSaleVoided(db, voided);

      final period = await source.getPeriodSales(
        DateTime(2026, 9),
        DateTime(2026, 10),
      );
      expect(period.map((sale) => sale.id), [live]);
    });

    test('a voided sale is not counted among the month customers', () async {
      final karim = await addCustomer('كريم');
      final mona = await addCustomer('منى');
      await addSaleAt(DateTime(2026, 9, 3), karim);
      final voided = await addSaleAt(DateTime(2026, 9, 4), mona);
      await markSaleVoided(db, voided);

      expect(await source.watchMonthCustomers(DateTime(2026, 9, 15)).first, 1);
    });

    test('a voided payment stops counting toward an invoice’s paid', () async {
      final customer = await addCustomer('كريم');
      final id = await addSaleAt(
        DateTime(2026, 10, 8),
        customer,
        total: const Money.pounds(1000),
        isDebt: true,
      );
      await allocate(customer, id, const Money.pounds(400));
      expect((await source.getInvoice(id)).paid, const Money.pounds(400));

      final payment = await db.select(db.payments).getSingle();
      await markPaymentVoided(db, payment.id);

      final invoice = await source.getInvoice(id);
      expect(invoice.paid, Money.zero);
      expect(invoice.remaining, const Money.pounds(1000));
      expect(invoice.isVoided, isFalse);
    });

    test(
      'a voided sale’s invoice is readable, flagged, and owes nothing',
      () async {
        final customer = await addCustomer('كريم');
        final id = await addSaleAt(
          DateTime(2026, 10, 8),
          customer,
          total: const Money.pounds(1000),
          isDebt: true,
        );
        await markSaleVoided(db, id);

        final invoice = await source.getInvoice(id);
        expect(invoice.isVoided, isTrue);
        expect(invoice.remaining, Money.zero);
      },
    );

    test('the day and the period follow a payment being voided', () async {
      final customer = await addCustomer('كريم');
      final id = await addSaleAt(
        DateTime(2026, 10, 8, 9),
        customer,
        total: const Money.pounds(1000),
        isDebt: true,
      );
      await allocate(customer, id, const Money.pounds(400));
      final payment = await db.select(db.payments).getSingle();
      final day = StreamIterator(source.watchDay(DateTime(2026, 10, 8)));
      final period = StreamIterator(
        source.watchPeriodSales(DateTime(2026, 10, 8), DateTime(2026, 10, 9)),
      );
      addTearDown(day.cancel);
      addTearDown(period.cancel);
      expect(await day.moveNext(), isTrue);
      expect(await period.moveNext(), isTrue);
      expect(day.current.single.paid, const Money.pounds(400));
      expect(period.current.single.paid, const Money.pounds(400));

      await markPaymentVoided(db, payment.id);

      expect(await day.moveNext(), isTrue);
      expect(await period.moveNext(), isTrue);
      expect(day.current.single.paid, Money.zero);
      expect(period.current.single.paid, Money.zero);
    });

    test('voidSale returns stock: whole to sealed, litres to loose', () async {
      final mobil = await addProduct();
      final shell = await addProduct(
        brand: 'Shell',
        saleMode: SaleMode.liter,
        sealedQty: 6,
        looseMl: 1000,
      );
      final id = await source.add(
        cash([
          sampleLine(product: mobil),
          sampleLine(product: shell, unit: LineUnit.liter, qty: 3000),
        ]),
      );
      final soldMobil = await stockOf(mobil);
      final soldShell = await stockOf(shell);

      await source.voidSale(id);

      expect(await stockOf(mobil), (
        sealedQty: soldMobil.sealedQty + 2,
        looseMl: soldMobil.looseMl,
      ));
      expect(await stockOf(shell), (
        sealedQty: soldShell.sealedQty,
        looseMl: soldShell.looseMl + 3000,
      ));
    });

    test('voidSale returns a piece sale\'s pieces', () async {
      final id = await products.add(pieceDraft());
      final piece = (await products.getAll()).singleWhere(
        (product) => product.id == id,
      );
      final sale = await source.add(cash([sampleLine(product: piece)]));

      await source.voidSale(sale);

      expect(await stockOf(piece), (sealedQty: 12, looseMl: 0));
    });

    test(
      'voidSale flags the sale and voids its down-payment and a collection',
      () async {
        final mobil = await addProduct();
        final id = await source.add(
          debt([sampleLine(product: mobil)], paidNow: const Money.pounds(1000)),
        );
        final customer = await db.select(db.customers).getSingle();
        await allocate(customer.id, id, const Money.pounds(500));

        await source.voidSale(id);

        final sale = await (db.select(
          db.sales,
        )..where((row) => row.id.equals(id))).getSingle();
        expect(sale.voidedAt, isNotNull);
        final payments = await db.select(db.payments).get();
        expect(payments.length, 2);
        expect(payments.every((payment) => payment.voidedAt != null), isTrue);
      },
    );

    test('voiding a used-oil line restores nothing', () async {
      final mobil = await addProduct();
      final id = await products.add(usedOilDraft());
      final usedOil = (await products.getAll()).singleWhere(
        (product) => product.id == id,
      );
      final sale = await source.add(
        cash([
          sampleLine(product: usedOil, unitPrice: const Money.pounds(350)),
          sampleLine(product: mobil),
        ]),
      );

      await source.voidSale(sale);

      expect(await stockOf(usedOil), (sealedQty: 0, looseMl: 0));
      expect(await stockOf(mobil), (sealedQty: 12, looseMl: 2500));
    });

    test(
      'a used piece takes no stock when sold, nor back when voided',
      () async {
        final id = await products.add(
          const ProductDraft(
            name: 'فلاتر مستعملة',
            brand: '',
            grade: '',
            sizeMl: pieceSizeMl,
            saleMode: SaleMode.whole,
            cost: Money.zero,
            wholePrice: Money.pounds(15),
            sealedQty: 0,
            looseMl: 0,
            minSealed: 0,
            usedOil: true,
          ),
        );
        final usedPiece = (await products.getAll()).singleWhere(
          (product) => product.id == id,
        );
        final sale = await source.add(
          cash([
            sampleLine(product: usedPiece, unitPrice: const Money.pounds(15)),
          ]),
        );
        expect(await stockOf(usedPiece), (sealedQty: 0, looseMl: 0));

        await source.voidSale(sale);

        expect(await stockOf(usedPiece), (sealedQty: 0, looseMl: 0));
      },
    );

    test(
      'voidSale voids every collection on the sale, whole, and no other',
      () async {
        final customer = await addCustomer('كريم');
        final a = await addSaleAt(
          DateTime(2026, 10, 1),
          customer,
          total: const Money.pounds(500),
          isDebt: true,
        );
        final b = await addSaleAt(
          DateTime(2026, 10, 2),
          customer,
          total: const Money.pounds(500),
          isDebt: true,
        );
        final split = await insertPayment(db, customer, DateTime(2026, 10, 5), {
          a: 300,
          b: 200,
        });
        final bystander = await insertPayment(
          db,
          customer,
          DateTime(2026, 10, 6),
          {b: 100},
        );

        await source.voidSale(a);

        final payments = {
          for (final row in await db.select(db.payments).get())
            row.id: row.voidedAt,
        };
        expect(payments[split], isNotNull);
        expect(payments[bystander], isNull);
        expect((await source.getInvoice(b)).paid, const Money.pounds(100));
      },
    );

    test('voidPreview ignores a collection already voided', () async {
      final customer = await addCustomer('كريم');
      final a = await addSaleAt(DateTime(2026, 10, 1), customer, isDebt: true);
      final b = await addSaleAt(DateTime(2026, 10, 2), customer, isDebt: true);
      final collection = await insertPayment(
        db,
        customer,
        DateTime(2026, 10, 5),
        {a: 300, b: 200},
      );
      await markPaymentVoided(db, collection);

      final preview = await source.voidPreview(a);
      expect(preview.hasCollections, isFalse);
      expect(preview.reopens, isEmpty);
    });

    test('voidPreview says a used-oil-only sale moves no stock', () async {
      final id = await products.add(usedOilDraft());
      final usedOil = (await products.getAll()).singleWhere(
        (product) => product.id == id,
      );
      final mobil = await addProduct();
      final usedOnly = await source.add(cash([sampleLine(product: usedOil)]));
      final mixed = await source.add(
        cash([sampleLine(product: usedOil), sampleLine(product: mobil)]),
      );

      expect((await source.voidPreview(usedOnly)).takesStock, isFalse);
      expect((await source.voidPreview(mixed)).takesStock, isTrue);
    });

    test('voiding an already-voided sale restores stock only once', () async {
      final mobil = await addProduct();
      final id = await source.add(cash([sampleLine(product: mobil)]));

      await source.voidSale(id);
      final once = await stockOf(mobil);
      await source.voidSale(id);

      expect(await stockOf(mobil), once);
    });

    test('voiding an unknown sale throws', () async {
      await expectLater(source.voidSale(9999), throwsStateError);
    });

    test(
      'voidPreview reads the down-payment and whether a collection is attached',
      () async {
        final mobil = await addProduct();
        final id = await source.add(
          debt([sampleLine(product: mobil)], paidNow: const Money.pounds(1000)),
        );

        expect(
          await source.voidPreview(id),
          const VoidPreview(hasDownPayment: true),
        );

        final customer = await db.select(db.customers).getSingle();
        await allocate(customer.id, id, const Money.pounds(500));

        expect(
          await source.voidPreview(id),
          const VoidPreview(hasDownPayment: true, hasCollections: true),
        );
      },
    );

    test(
      'voidPreview names the other live invoices its collections also paid',
      () async {
        final customer = await addCustomer('كريم');
        final target = await addSaleAt(
          DateTime(2026, 10, 1),
          customer,
          isDebt: true,
        );
        final other = await addSaleAt(
          DateTime(2026, 10, 2),
          customer,
          isDebt: true,
        );
        final voidedOther = await addSaleAt(
          DateTime(2026, 10, 3),
          customer,
          isDebt: true,
        );
        await insertPayment(db, customer, DateTime(2026, 10, 9), {
          target: 300,
          other: 300,
          voidedOther: 300,
        });
        await markSaleVoided(db, voidedOther);

        expect((await source.voidPreview(target)).reopens, [other]);
      },
    );
  });

  group('old debts', () {
    OpeningDebtDraft draft({int? customerId, String? plate}) =>
        OpeningDebtDraft(
          customerId: customerId,
          customerName: 'حسن علي',
          phone: '01098765432',
          plate: plate,
          amount: const Money.pounds(1500),
          owedSince: DateTime(2026, 9, 20, 11),
        );

    test('an old debt adds its customer and one debt with no lines', () async {
      final customerId = await source.addOpeningDebt(draft());

      final customer = await db.select(db.customers).getSingle();
      expect(customer.id, customerId);
      expect(customer.phone, '01098765432');
      final sale = await db.select(db.sales).getSingle();
      expect(sale.createdAt, DateTime(2026, 9, 20, 11));
      expect(sale.total, 150000);
      expect(sale.isDebt, isTrue);
      expect(sale.plate, '');
      expect(await db.select(db.saleLines).get(), isEmpty);
    });

    test('an old debt goes on a customer already saved', () async {
      final hassan = await addCustomer('حسن علي');

      expect(await source.addOpeningDebt(draft(customerId: hassan)), hassan);
      expect(await db.select(db.customers).get(), hasLength(1));
    });

    test(
      'an old debt is no sale: not on the day, the period or the month',
      () async {
        final customerId = await source.addOpeningDebt(
          draft(plate: 'ن ص ق 7310'),
        );
        await addSaleAt(DateTime(2026, 9, 20, 9), customerId);
        await source.addOpeningDebt(
          OpeningDebtDraft(
            customerName: 'كريم',
            amount: const Money.pounds(400),
            owedSince: DateTime(2026, 9, 20),
          ),
        );

        expect(
          await source.watchDay(DateTime(2026, 9, 20)).first,
          hasLength(1),
        );
        expect(
          await source.getPeriodSales(DateTime(2026, 9), DateTime(2026, 10)),
          hasLength(1),
        );
        expect(await source.watchMonthCustomers(DateTime(2026, 9)).first, 1);
      },
    );

    test(
      'an old debt typed wrong voids like an invoice, touching no stock',
      () async {
        await source.addOpeningDebt(draft());
        final saleId = (await db.select(db.sales).getSingle()).id;

        final preview = await source.voidPreview(saleId);
        expect(preview.isOpening, isTrue);
        expect(preview.takesStock, isFalse);
        expect(preview.hasCollections, isFalse);

        await source.voidSale(saleId);

        expect((await source.getInvoice(saleId)).isVoided, isTrue);
        expect((await source.getInvoice(saleId)).remaining, Money.zero);
      },
    );

    test(
      'an old debt reads as one on its invoice, with no blank plate',
      () async {
        await source.addOpeningDebt(draft());
        final saleId = (await db.select(db.sales).getSingle()).id;

        final invoice = await source.getInvoice(saleId);

        expect(invoice.isOpening, isTrue);
        expect(invoice.plate, isNull);
        expect(invoice.remaining, const Money.pounds(1500));
        expect((await source.getCustomers()).single.plates, isEmpty);
      },
    );
  });

  group('the customer’s balance', () {
    test(
      'owed sums what the customer still owes on every open invoice',
      () async {
        final karim = await addCustomer('كريم');
        final first = await addSaleAt(
          DateTime(2026, 10, 1),
          karim,
          total: const Money.pounds(1000),
          isDebt: true,
        );
        final second = await addSaleAt(
          DateTime(2026, 10, 5),
          karim,
          total: const Money.pounds(600),
          isDebt: true,
        );
        await allocate(karim, first, const Money.pounds(400));

        expect((await source.getInvoice(first)).owed, const Money.pounds(1200));
        final invoice = await source.getInvoice(second);
        expect(invoice.owed, const Money.pounds(1200));
        expect(invoice.owesOnOthers, isTrue);
      },
    );

    test(
      'a cash sale of a customer who owes reads the whole balance',
      () async {
        final karim = await addCustomer('كريم');
        await addSaleAt(
          DateTime(2026, 10, 1),
          karim,
          total: const Money.pounds(1000),
          isDebt: true,
        );
        final cash = await addSaleAt(
          DateTime(2026, 10, 6),
          karim,
          total: const Money.pounds(300),
        );

        final invoice = await source.getInvoice(cash);
        expect(invoice.remaining, Money.zero);
        expect(invoice.owed, const Money.pounds(1000));
        expect(invoice.owesOnOthers, isTrue);
      },
    );

    test('a voided sale and a voided collection leave owed', () async {
      final karim = await addCustomer('كريم');
      final first = await addSaleAt(
        DateTime(2026, 10, 1),
        karim,
        total: const Money.pounds(1000),
        isDebt: true,
      );
      await allocate(karim, first, const Money.pounds(400));
      final voided = await addSaleAt(
        DateTime(2026, 10, 5),
        karim,
        total: const Money.pounds(700),
        isDebt: true,
      );
      await markSaleVoided(db, voided);

      expect((await source.getInvoice(first)).owed, const Money.pounds(600));

      await markPaymentVoided(
        db,
        (await db.select(db.payments).getSingle()).id,
      );

      expect((await source.getInvoice(first)).owed, const Money.pounds(1000));
    });

    test('an old debt counts in owed', () async {
      final karim = await addCustomer('كريم');
      await addSaleAt(
        DateTime(2026, 9, 1),
        karim,
        total: const Money.pounds(500),
        isDebt: true,
        itemized: false,
      );
      final sale = await addSaleAt(
        DateTime(2026, 10, 5),
        karim,
        total: const Money.pounds(600),
        isDebt: true,
      );

      expect((await source.getInvoice(sale)).owed, const Money.pounds(1100));
    });

    test('owed reads this customer only', () async {
      final karim = await addCustomer('كريم');
      final hassan = await addCustomer('حسن علي');
      await addSaleAt(
        DateTime(2026, 10, 1),
        hassan,
        total: const Money.pounds(900),
        isDebt: true,
      );
      final sale = await addSaleAt(
        DateTime(2026, 10, 5),
        karim,
        total: const Money.pounds(600),
        isDebt: true,
      );

      final invoice = await source.getInvoice(sale);
      expect(invoice.owed, const Money.pounds(600));
      expect(invoice.owesOnOthers, isFalse);
    });
  });
}
