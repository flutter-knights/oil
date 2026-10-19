import 'dart:async';

import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:oil/core/error/failures.dart';
import 'package:oil/core/utils/money.dart';
import 'package:oil/features/products/data/products_local_data_source.dart';
import 'package:oil/features/products/data/products_repository.dart';
import 'package:oil/features/products/model/product.dart';
import 'package:sqlite3/common.dart' show SqliteException;

import '../../../support/products.dart';

class _MockSource extends Mock implements ProductsLocalDataSource {}

final _draft = sampleDraft();

final _sqlite = SqliteException(extendedResultCode: 1, message: 'boom');

void main() {
  late _MockSource source;
  late ProductsRepository repository;

  setUpAll(() {
    registerFallbackValue(_draft);
    registerFallbackValue(Money.zero);
    registerFallbackValue((sealedQty: 0, looseMl: 0));
  });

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

  test('getById returns the product, or null', () async {
    final product = sampleProduct(id: 5);
    when(() => source.getById(5)).thenAnswer((_) async => product);
    when(() => source.getById(9)).thenAnswer((_) async => null);

    expect(await repository.getById(5), Right<Failure, Product?>(product));
    expect(await repository.getById(9), const Right<Failure, Product?>(null));
  });

  test('a failed getById is a DatabaseFailure', () async {
    when(() => source.getById(any())).thenThrow(_sqlite);

    expect(
      (await repository.getById(5)).fold((failure) => failure, (_) => null),
      isA<DatabaseFailure>(),
    );
  });

  test('restock forwards its arguments and returns unit', () async {
    when(
      () => source.restock(
        3,
        addedSealed: 6,
        addedLooseMl: 2000,
        cost: const Money.pounds(500),
      ),
    ).thenAnswer((_) async {});

    expect(
      await repository.restock(
        3,
        addedSealed: 6,
        addedLooseMl: 2000,
        cost: const Money.pounds(500),
      ),
      const Right<Failure, Unit>(unit),
    );
  });

  test('a failed restock is a DatabaseFailure', () async {
    when(
      () => source.restock(
        any(),
        addedSealed: any(named: 'addedSealed'),
        addedLooseMl: any(named: 'addedLooseMl'),
        cost: any(named: 'cost'),
      ),
    ).thenThrow(_sqlite);

    final result = await repository.restock(
      3,
      addedSealed: 1,
      addedLooseMl: 0,
      cost: const Money.pounds(500),
    );

    expect(
      result.fold((failure) => failure, (_) => null),
      isA<DatabaseFailure>(),
    );
  });

  test('update forwards the draft and returns unit', () async {
    when(() => source.update(5, _draft)).thenAnswer((_) async {});

    expect(
      await repository.update(5, _draft),
      const Right<Failure, Unit>(unit),
    );
  });

  test('a failed update is a DatabaseFailure', () async {
    when(() => source.update(any(), any())).thenThrow(_sqlite);

    final result = await repository.update(5, _draft);

    expect(
      result.fold((failure) => failure, (_) => null),
      isA<DatabaseFailure>(),
    );
  });

  test('setStock forwards the level and returns unit', () async {
    when(
      () => source.setStock(5, (sealedQty: 7, looseMl: 0)),
    ).thenAnswer((_) async {});

    expect(
      await repository.setStock(5, (sealedQty: 7, looseMl: 0)),
      const Right<Failure, Unit>(unit),
    );
  });

  test('a failed setStock is a DatabaseFailure', () async {
    when(() => source.setStock(any(), any())).thenThrow(_sqlite);

    final result = await repository.setStock(5, (sealedQty: 7, looseMl: 0));

    expect(
      result.fold((failure) => failure, (_) => null),
      isA<DatabaseFailure>(),
    );
  });
}
