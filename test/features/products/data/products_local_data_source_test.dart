import 'dart:async';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:oil/core/database/app_database.dart';
import 'package:oil/core/utils/money.dart';
import 'package:oil/features/products/data/products_local_data_source.dart';
import 'package:oil/features/products/model/product_draft.dart';
import 'package:oil/features/products/model/sale_mode.dart';

const _mobilSuper = ProductDraft(
  name: 'Mobil Super 5W-30',
  brand: 'Mobil',
  grade: '5W-30',
  sizeMl: 4000,
  saleMode: SaleMode.both,
  cost: Money.pounds(820),
  wholePrice: Money.pounds(950),
  literPrice: Money.pounds(260),
  sealedQty: 12,
  looseMl: 2500,
  minSealed: 3,
);

const _castrol = ProductDraft(
  brand: 'Castrol',
  grade: '20W-50',
  sizeMl: 4000,
  saleMode: SaleMode.both,
  cost: Money.pounds(700),
  wholePrice: Money.pounds(780),
  literPrice: Money.pounds(215),
  sealedQty: 0,
  looseMl: -2000,
  minSealed: 3,
);

const _total = ProductDraft(
  brand: 'Total',
  grade: '10W-40',
  sizeMl: 1000,
  saleMode: SaleMode.whole,
  cost: Money.pounds(200),
  wholePrice: Money.pounds(240),
  sealedQty: 18,
  looseMl: 0,
  minSealed: 3,
);

void main() {
  late AppDatabase db;
  late ProductsLocalDataSource source;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    source = ProductsLocalDataSource(db: db);
  });
  tearDown(() => db.close());

  test('a product reads back as it was added', () async {
    final id = await source.add(_mobilSuper);
    final product = (await source.getAll()).single;

    expect(product.id, id);
    expect(product.name, 'Mobil Super 5W-30');
    expect(product.saleMode, SaleMode.both);
    expect(product.cost, const Money.pounds(820));
    expect(product.literPrice, const Money.pounds(260));
    expect(product.looseMl, 2500);
    expect(product.isStopped, isFalse);
  });

  test('a sealed-only product keeps no litre price and no name', () async {
    await source.add(_total);
    final product = (await source.getAll()).single;

    expect(product.literPrice, isNull);
    expect(product.name, isNull);
  });

  test('negative stock is kept as it is', () async {
    await source.add(_castrol);

    expect((await source.getAll()).single.isNegative, isTrue);
  });

  test('products are listed by brand, grade and size', () async {
    await source.add(_total);
    await source.add(_mobilSuper);
    await source.add(_castrol);

    expect(
      [for (final product in await source.getAll()) product.brand],
      ['Castrol', 'Mobil', 'Total'],
    );
  });

  test('the live list follows every write', () async {
    final lists = StreamIterator(source.watchAll());
    addTearDown(lists.cancel);

    expect(await lists.moveNext(), isTrue);
    expect(lists.current, isEmpty);

    await source.add(_castrol);

    expect(await lists.moveNext(), isTrue);
    expect(lists.current, hasLength(1));
  });

  test('stopping dates a product and reactivating clears it', () async {
    final id = await source.add(_castrol);

    await source.stop(id);
    expect((await source.getAll()).single.stoppedAt, isNotNull);

    await source.reactivate(id);
    expect((await source.getAll()).single.isStopped, isFalse);
  });
}
