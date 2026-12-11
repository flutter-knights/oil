import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:oil/core/database/app_database.dart';
import 'package:oil/features/products/data/products_local_data_source.dart';
import 'package:oil/features/products/model/product_draft.dart';
import 'package:oil/features/sales/data/sales_local_data_source.dart';
import 'package:oil/features/sales/model/line_unit.dart';
import 'package:oil/features/sales/model/oil_sale.dart';

import '../../../support/products.dart';
import '../../../support/sales.dart';

void main() {
  late AppDatabase db;
  late ProductsLocalDataSource products;
  late SalesLocalDataSource source;
  final from = DateTime(2026, 1);

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    products = ProductsLocalDataSource(db: db);
    source = SalesLocalDataSource(db: db);
  });
  tearDown(() => db.close());

  Future<int> addCustomer({String name = 'خالد منصور', String? phone}) => db
      .into(db.customers)
      .insert(CustomersCompanion.insert(name: name, phone: Value(phone)));

  Future<int> addProduct([ProductDraft? draft]) =>
      products.add(draft ?? sampleDraft());

  Future<int> addSale({
    required int customerId,
    required DateTime at,
    String? plate,
    bool isDebt = false,
    List<(int product, LineUnit unit, int qty)> lines = const [],
  }) async {
    final id = await db
        .into(db.sales)
        .insert(
          SalesCompanion.insert(
            customerId: customerId,
            createdAt: at,
            total: 95000,
            isDebt: isDebt,
            plate: Value(isDebt ? plate ?? 'ج ر 3306' : plate),
          ),
        );
    for (final (product, unit, qty) in lines) {
      await db
          .into(db.saleLines)
          .insert(
            SaleLinesCompanion.insert(
              saleId: id,
              productId: product,
              unit: unit.name,
              qty: qty,
              listPrice: 95000,
              unitPrice: 95000,
              costSnapshot: 0,
            ),
          );
    }
    return id;
  }

  test(
    'a sale with a 4 L can of oil is read with who, where and when',
    () async {
      final customer = await addCustomer(phone: '01012345678');
      final oil = await addProduct();
      await addSale(
        customerId: customer,
        at: DateTime(2026, 6, 12, 15),
        plate: 'ج ر 3306',
        lines: [(oil, LineUnit.whole, 1)],
      );

      expect(await source.getOilSales(from), [
        OilSale(
          customerId: customer,
          customerName: 'خالد منصور',
          phone: '01012345678',
          plate: 'ج ر 3306',
          at: DateTime(2026, 6, 12, 15),
          grade: '5W-30',
        ),
      ]);
    },
  );

  test('a cash sale has no plate', () async {
    final customer = await addCustomer();
    final oil = await addProduct();
    await addSale(
      customerId: customer,
      at: DateTime(2026, 6, 12),
      lines: [(oil, LineUnit.whole, 1)],
    );

    final sale = (await source.getOilSales(from)).single;

    expect(sale.plate, isNull);
    expect(sale.phone, isNull);
  });

  test('lines of one sale add up to one visit', () async {
    final customer = await addCustomer();
    final oil = await addProduct(sampleDraft(sizeMl: 1000));
    final loose = await addProduct(sampleDraft(grade: '10W-40', sizeMl: 20000));
    await addSale(
      customerId: customer,
      at: DateTime(2026, 6, 12),
      lines: [(oil, LineUnit.whole, 1), (loose, LineUnit.liter, 3000)],
    );

    final sales = await source.getOilSales(from);

    expect(sales, hasLength(1));
    expect(sales.single.grade, '10W-40');
  });

  test('a top-up, used oil, a filter and an old debt are not visits', () async {
    final customer = await addCustomer();
    final topUp = await addProduct(sampleDraft(sizeMl: 1000));
    final used = await addProduct(usedOilDraft());
    final gear = await addProduct(sampleDraft(grade: '80W-90', brand: 'Shell'));
    await addSale(
      customerId: customer,
      at: DateTime(2026, 6, 1),
      lines: [(topUp, LineUnit.whole, 1)],
    );
    await addSale(
      customerId: customer,
      at: DateTime(2026, 6, 2),
      lines: [(used, LineUnit.whole, 1)],
    );
    await addSale(
      customerId: customer,
      at: DateTime(2026, 6, 3),
      lines: [(gear, LineUnit.whole, 1)],
    );
    await addSale(customerId: customer, at: DateTime(2026, 6, 4), isDebt: true);

    expect(await source.getOilSales(from), isEmpty);
  });

  test('a voided sale and a sale before the start are left out', () async {
    final customer = await addCustomer();
    final oil = await addProduct();
    final voided = await addSale(
      customerId: customer,
      at: DateTime(2026, 6, 12),
      lines: [(oil, LineUnit.whole, 1)],
    );
    await markSaleVoided(db, voided);
    await addSale(
      customerId: customer,
      at: DateTime(2025, 12, 31),
      lines: [(oil, LineUnit.whole, 1)],
    );
    final kept = await addSale(
      customerId: customer,
      at: DateTime(2026, 1),
      lines: [(oil, LineUnit.whole, 1)],
    );

    final sales = await source.getOilSales(from);

    expect(sales.map((sale) => sale.at), [DateTime(2026, 1)]);
    expect(kept, isNot(voided));
  });

  test('the oldest visit comes first', () async {
    final customer = await addCustomer();
    final oil = await addProduct();
    for (final day in [
      DateTime(2026, 8),
      DateTime(2026, 3),
      DateTime(2026, 5),
    ]) {
      await addSale(
        customerId: customer,
        at: day,
        lines: [(oil, LineUnit.whole, 1)],
      );
    }

    expect((await source.getOilSales(from)).map((sale) => sale.at.month), [
      3,
      5,
      8,
    ]);
  });

  test('watching reads again when a sale is added', () async {
    final customer = await addCustomer();
    final oil = await addProduct();
    final emitted = <int>[];
    final sub = source.watchOilSales(from).listen((s) => emitted.add(s.length));
    addTearDown(sub.cancel);
    await Future<void>.delayed(Duration.zero);

    await addSale(
      customerId: customer,
      at: DateTime(2026, 6, 12),
      lines: [(oil, LineUnit.whole, 1)],
    );
    await Future<void>.delayed(const Duration(milliseconds: 50));

    expect(emitted.first, 0);
    expect(emitted.last, 1);
  });
}
