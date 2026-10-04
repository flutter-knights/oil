import 'dart:async';

import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:oil/core/error/failures.dart';
import 'package:oil/core/utils/money.dart';
import 'package:oil/features/products/data/products_local_data_source.dart';
import 'package:oil/features/products/data/products_repository.dart';
import 'package:oil/features/products/model/product.dart';
import 'package:oil/features/products/model/product_draft.dart';
import 'package:oil/features/products/model/sale_mode.dart';
import 'package:sqlite3/common.dart' show SqliteException;

import '../../../support/products.dart';

class _MockSource extends Mock implements ProductsLocalDataSource {}

const _draft = ProductDraft(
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

final _sqlite = SqliteException(extendedResultCode: 1, message: 'boom');

void main() {
  late _MockSource source;
  late ProductsRepository repository;

  setUpAll(() => registerFallbackValue(_draft));

  setUp(() {
    source = _MockSource();
    repository = ProductsRepository(local: source);
  });

  test('watchAll passes lists and turns errors into Lefts', () {
    final lists = StreamController<List<Product>>();
    when(() => source.watchAll()).thenAnswer((_) => lists.stream);
    final guarded = repository.watchAll();
    lists
      ..add([sampleProduct()])
      ..addError(_sqlite)
      ..close();

    expect(
      guarded,
      emitsInOrder([
        isA<Right<Failure, List<Product>>>(),
        isA<Left<Failure, List<Product>>>(),
        emitsDone,
      ]),
    );
  });

  test('add returns the new id', () async {
    when(() => source.add(any())).thenAnswer((_) async => 7);

    expect(await repository.add(_draft), const Right<Failure, int>(7));
  });

  test('a failed add is a DatabaseFailure', () async {
    when(() => source.add(any())).thenThrow(_sqlite);

    final result = await repository.add(_draft);

    expect(
      result.fold((failure) => failure, (_) => null),
      isA<DatabaseFailure>(),
    );
  });

  test('stop and reactivate return unit', () async {
    when(() => source.stop(3)).thenAnswer((_) async {});
    when(() => source.reactivate(3)).thenAnswer((_) async {});

    expect(await repository.stop(3), const Right<Failure, Unit>(unit));
    expect(await repository.reactivate(3), const Right<Failure, Unit>(unit));
  });
}
