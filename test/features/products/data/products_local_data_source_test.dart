import 'dart:async';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:oil/core/database/app_database.dart';
import 'package:oil/core/utils/money.dart';
import 'package:oil/features/products/data/products_local_data_source.dart';
import 'package:oil/features/products/model/product.dart';
import 'package:oil/features/products/model/sale_mode.dart';

import '../../../support/products.dart';

final _mobilSuper = sampleDraft(name: 'Mobil Super 5W-30');

final _castrol = sampleDraft(
  brand: 'Castrol',
  grade: '20W-50',
  sealedQty: 0,
  looseMl: -2000,
);

final _total = sampleDraft(
  brand: 'Total',
  grade: '10W-40',
  sizeMl: 1000,
  saleMode: SaleMode.whole,
  sealedQty: 18,
  looseMl: 0,
);

void main() {
  late AppDatabase db;
  late ProductsLocalDataSource source;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    source = ProductsLocalDataSource(db: db);
  });
  tearDown(() => db.close());

  test('a piece reads back sold by the piece at its averages', () async {
    await source.add(pieceDraft());
    final piece = (await source.getAll()).single;

    expect(piece.byPiece, isTrue);
    expect(piece.saleMode, SaleMode.whole);
    expect(
      (piece.name, piece.cost, piece.wholePrice, piece.sealedQty),
      ('فلتر زيت', const Money.pounds(100), const Money.pounds(150), 12),
    );
  });

  test('pieces, which share brand, grade and size, sort by name', () async {
    await source.add(pieceDraft(name: 'فلتر هوا'));
    await source.add(pieceDraft(name: 'فلتر بنزين'));

    expect(
      [for (final p in await source.getAll()) p.name],
      ['فلتر بنزين', 'فلتر هوا'],
    );
  });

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

  test('used oil reads back with no cost, stock or threshold', () async {
    final id = await source.add(usedOilDraft());

    expect(
      (await source.getAll()).single,
      sampleUsedOil(id: id, sizeMl: pieceSizeMl),
    );
  });

  test('an ordinary product is not used oil', () async {
    await source.add(_mobilSuper);

    expect((await source.getAll()).single.usedOil, isFalse);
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

  test(
    'a barcode reads back from both reads, and none reads back null',
    () async {
      await source.add(sampleDraft(barcode: '6221234567890'));
      await source.add(_castrol);

      final products = await source.getAll();
      expect(
        [for (final product in products) product.barcode],
        [null, '6221234567890'],
      );
      expect(await source.watchAll().first, products);
    },
  );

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

  test('getById returns the stored product', () async {
    final id = await source.add(_mobilSuper);

    expect(await source.getById(id), (await source.getAll()).single);
  });

  test('getById returns null for a missing id', () async {
    expect(await source.getById(999), isNull);
  });

  test('restock adds sealed quantity and replaces the cost', () async {
    final id = await source.add(_total);

    await source.restock(
      id,
      addedSealed: 6,
      addedLooseMl: 0,
      cost: const Money.pounds(500),
    );

    final product = (await source.getById(id))!;
    expect(product.sealedQty, 24);
    expect(product.cost, const Money.pounds(500));
    expect(product.looseMl, 0);
  });

  test('restock increments from the stored row, not a snapshot', () async {
    final id = await source.add(_total);

    await source.restock(
      id,
      addedSealed: 5,
      addedLooseMl: 0,
      cost: const Money.pounds(500),
    );
    await source.restock(
      id,
      addedSealed: 5,
      addedLooseMl: 0,
      cost: const Money.pounds(500),
    );

    expect((await source.getById(id))!.sealedQty, 28);
  });

  test('restock adds loose millilitres', () async {
    final id = await source.add(_mobilSuper);

    await source.restock(
      id,
      addedSealed: 0,
      addedLooseMl: 2000,
      cost: const Money.pounds(820),
    );

    expect((await source.getById(id))!.looseMl, 4500);
  });

  test('a restock is visible to watchAll', () async {
    final lists = StreamIterator(source.watchAll());
    addTearDown(lists.cancel);
    await lists.moveNext();
    final id = await source.add(_total);
    await lists.moveNext();

    await source.restock(
      id,
      addedSealed: 2,
      addedLooseMl: 0,
      cost: const Money.pounds(500),
    );

    expect(await lists.moveNext(), isTrue);
    expect(lists.current.single.sealedQty, 20);
  });

  test(
    'update changes identity/prices/threshold but keeps stock and cost',
    () async {
      final id = await source.add(_mobilSuper);

      await source.update(
        id,
        sampleDraft(
          name: 'Castrol Edge 5W-30',
          brand: 'Castrol',
          grade: '0W-40',
          sealedQty: 999,
          barcode: '6221111111111',
        ),
      );

      final product = (await source.getById(id))!;
      expect(product.name, 'Castrol Edge 5W-30');
      expect(product.brand, 'Castrol');
      expect(product.grade, '0W-40');
      expect(product.barcode, '6221111111111');
      expect(product.sealedQty, _mobilSuper.sealedQty);
      expect(product.looseMl, _mobilSuper.looseMl);
      expect(product.cost, _mobilSuper.cost);
    },
  );

  test('update clears a barcode to null', () async {
    final id = await source.add(sampleDraft(barcode: '6221234567890'));

    await source.update(id, sampleDraft());

    expect((await source.getById(id))!.barcode, isNull);
  });

  test('setStock writes the counted stock and keeps the cost', () async {
    final id = await source.add(_mobilSuper);

    await source.setStock(id, (sealedQty: 7, looseMl: 500));

    final product = (await source.getById(id))!;
    expect(product.sealedQty, 7);
    expect(product.looseMl, 500);
    expect(product.cost, _mobilSuper.cost);
  });

  test('setStock can clear a negative count', () async {
    final id = await source.add(_castrol);

    await source.setStock(id, (sealedQty: 0, looseMl: 0));

    expect((await source.getById(id))!.isNegative, isFalse);
  });
}
