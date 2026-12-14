import 'dart:io';

import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:oil/core/database/app_database.dart';

final _rejected = throwsA(isA<SqliteException>());

void main() {
  late AppDatabase db;

  setUp(() => db = AppDatabase(NativeDatabase.memory()));
  tearDown(() => db.close());

  Future<int> customer() => db
      .into(db.customers)
      .insert(CustomersCompanion.insert(name: 'محمد فتحي'));

  Future<int> product({String? barcode}) => db
      .into(db.products)
      .insert(
        ProductsCompanion.insert(
          brand: 'Mobil',
          grade: '5W-30',
          sizeMl: 4000,
          saleMode: 'both',
          cost: 82000,
          sealedQty: 12,
          looseMl: 2500,
          minSealed: 3,
          barcode: Value(barcode),
        ),
      );

  Future<int> sale(int customerId, {bool isDebt = false, String? plate}) => db
      .into(db.sales)
      .insert(
        SalesCompanion.insert(
          customerId: customerId,
          createdAt: DateTime(2026, 9, 25, 15, 40),
          total: 309000,
          isDebt: isDebt,
          plate: Value(plate),
        ),
      );

  Future<int> line(
    int saleId,
    int productId, {
    String unit = 'whole',
    int qty = 2,
    int unitPrice = 90000,
  }) => db
      .into(db.saleLines)
      .insert(
        SaleLinesCompanion.insert(
          saleId: saleId,
          productId: productId,
          unit: unit,
          qty: qty,
          listPrice: 95000,
          unitPrice: unitPrice,
          costSnapshot: 82000,
        ),
      );

  Future<int> payment(
    int customerId, {
    int amount = 100000,
    String source = 'sale',
  }) => db
      .into(db.payments)
      .insert(
        PaymentsCompanion.insert(
          customerId: customerId,
          amount: amount,
          createdAt: DateTime(2026, 9, 25, 15, 40),
          source: source,
        ),
      );

  Future<int> allocation(int paymentId, int saleId, {int amount = 100000}) => db
      .into(db.paymentAllocations)
      .insert(
        PaymentAllocationsCompanion.insert(
          paymentId: paymentId,
          saleId: saleId,
          amount: amount,
        ),
      );

  Future<int> expense({int amount = 5000}) => db
      .into(db.expenses)
      .insert(
        ExpensesCompanion.insert(
          spentAt: DateTime(2026, 9, 25, 11, 20),
          amount: amount,
        ),
      );

  test('opening indexes the lines and allocations by their sale and the '
      'reminders by what replaced them', () async {
    final rows = await db
        .customSelect(
          "SELECT name FROM sqlite_master WHERE type = 'index' "
          "AND name IN ('sale_lines_sale_id', 'payment_allocations_sale_id', "
          "'reminders_replaced_by')",
        )
        .get();

    expect(rows.map((row) => row.read<String>('name')).toSet(), {
      'sale_lines_sale_id',
      'payment_allocations_sale_id',
      'reminders_replaced_by',
    });
  });

  test('foreign keys are enforced', () async {
    final row = await db.customSelect('PRAGMA foreign_keys').getSingle();

    expect(row.read<int>('foreign_keys'), 1);
  });

  test('a sale mode outside whole, liter and both is rejected', () async {
    await expectLater(
      db
          .into(db.products)
          .insert(
            ProductsCompanion.insert(
              brand: 'Mobil',
              grade: '5W-30',
              sizeMl: 4000,
              saleMode: 'crate',
              cost: 82000,
              sealedQty: 10,
              looseMl: 0,
              minSealed: 3,
            ),
          ),
      _rejected,
    );
  });

  test(
    'a barcode belongs to one product, and many products have none',
    () async {
      await product();
      await product();
      await product(barcode: '6221234567890');

      await expectLater(product(barcode: '6221234567890'), _rejected);
      expect(await db.select(db.products).get(), hasLength(3));
    },
  );

  test('every new table takes a valid row', () async {
    final customerId = await customer();
    final productId = await product();
    final cashId = await sale(customerId);
    final debtId = await sale(customerId, isDebt: true, plate: 'ن ص ق 7310');
    await line(cashId, productId);
    await line(debtId, productId, unit: 'liter', qty: 6000, unitPrice: 21500);
    final paymentId = await payment(customerId);
    await payment(customerId, source: 'collection');
    await allocation(paymentId, debtId);
    await expense();

    expect([
      for (final row in await db.select(db.sales).get())
        (row.isDebt, row.plate),
    ], unorderedEquals([(false, null), (true, 'ن ص ق 7310')]));
    expect(await db.select(db.saleLines).get(), hasLength(2));
    expect(await db.select(db.payments).get(), hasLength(2));
    expect(await db.select(db.paymentAllocations).get(), hasLength(1));
    expect((await db.select(db.expenses).getSingle()).title, isNull);
  });

  test('a sale for an unknown customer is rejected', () async {
    await expectLater(sale(99), _rejected);
  });

  test('a line for an unknown product is rejected', () async {
    final saleId = await sale(await customer());

    await expectLater(line(saleId, 99), _rejected);
  });

  test('a debt sale without a plate is rejected', () async {
    await expectLater(sale(await customer(), isDebt: true), _rejected);
  });

  test('a line needs a known unit, a quantity and a unit price', () async {
    final productId = await product();
    final saleId = await sale(await customer());

    await expectLater(line(saleId, productId, unit: 'crate'), _rejected);
    await expectLater(line(saleId, productId, qty: 0), _rejected);
    await expectLater(line(saleId, productId, unitPrice: 0), _rejected);
  });

  test('payments, allocations and expenses need a positive amount', () async {
    final customerId = await customer();
    final saleId = await sale(customerId, isDebt: true, plate: 'ن ص ق 7310');
    final paymentId = await payment(customerId);

    await expectLater(payment(customerId, amount: 0), _rejected);
    await expectLater(allocation(paymentId, saleId, amount: 0), _rejected);
    await expectLater(expense(amount: 0), _rejected);
  });

  test('a payment source outside sale and collection is rejected', () async {
    await expectLater(payment(await customer(), source: 'gift'), _rejected);
  });

  test('a fresh database holds the shop settings row', () async {
    final row = await db.select(db.settings).getSingle();

    expect(row.id, 1);
    expect(row.shopName, 'محل الجنزوري للزيوت');
    expect(row.shopPhone, isNull);
    expect(row.shopAddress, isNull);
    expect(row.defaultMinSealed, 3);
  });

  test('a second settings row is rejected', () async {
    await expectLater(
      db
          .into(db.settings)
          .insert(
            SettingsCompanion.insert(
              id: const Value(2),
              shopName: 'زيوت التحرير',
            ),
          ),
      _rejected,
    );
  });

  test('a settings row with no id is rejected', () async {
    await expectLater(
      db
          .into(db.settings)
          .insert(SettingsCompanion.insert(shopName: 'زيوت التحرير')),
      _rejected,
    );
  });

  test('onCreate running again keeps the one settings row', () async {
    await db.close();
    final dir = await Directory.systemTemp.createTemp('oil_db');
    addTearDown(() => dir.delete(recursive: true));
    final file = File('${dir.path}/oil.sqlite');
    db = AppDatabase(NativeDatabase(file));
    await db.customStatement('PRAGMA user_version = 0');
    await db.close();

    db = AppDatabase(NativeDatabase(file));

    expect(await db.select(db.settings).get(), hasLength(1));
    expect(await db.select(db.products).get(), isEmpty);
  });

  test('a negative default threshold is rejected', () async {
    await expectLater(
      db
          .update(db.settings)
          .write(const SettingsCompanion(defaultMinSealed: Value(-1))),
      _rejected,
    );
  });
}
