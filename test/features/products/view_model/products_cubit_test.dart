import 'dart:async';

import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:oil/core/error/failures.dart';
import 'package:oil/features/products/data/products_repository.dart';
import 'package:oil/features/products/model/product.dart';
import 'package:oil/features/products/view_model/products_cubit.dart';
import 'package:oil/features/products/view_model/products_state.dart';

import '../../../support/products.dart';

class _MockRepository extends Mock implements ProductsRepository {}

void main() {
  late _MockRepository repository;
  late StreamController<Either<Failure, List<Product>>> products;
  late ProductsCubit cubit;
  late List<ProductsState> states;

  final mobil = sampleProduct();
  final valvoline = sampleProduct(
    id: 2,
    brand: 'Valvoline',
    grade: '15W-40',
    stoppedAt: DateTime(2026, 8, 2),
  );

  setUp(() {
    repository = _MockRepository();
    products = StreamController();
    when(() => repository.watchAll()).thenAnswer((_) => products.stream);
    cubit = ProductsCubit(repository: repository);
    states = [];
    cubit.stream.listen(states.add);
  });

  tearDown(() async {
    await cubit.close();
    await products.close();
  });

  Future<void> settle() => Future<void>.delayed(Duration.zero);

  Future<void> load(List<Product> list) async {
    cubit.watch();
    products.add(Right(list));
    await settle();
  }

  Iterable<ProductWrite> writes() =>
      states.whereType<ProductsLoaded>().map((state) => state.write);

  test('starts loading, then splits active and stopped', () async {
    expect(cubit.state, const ProductsLoading());

    await load([mobil, valvoline]);

    expect(states.last, ProductsLoaded(active: [mobil], stopped: [valvoline]));
  });

  test('a failing stream shows the error', () async {
    cubit.watch();
    products.add(const Left(DatabaseFailure('x')));
    await settle();

    expect(states.last, isA<ProductsError>());
  });

  test('search ignores case, spaces and dashes', () async {
    await load([
      mobil,
      sampleProduct(id: 3, brand: 'Castrol', grade: '20W-50'),
    ]);

    cubit.search(' 5w30 ');
    await settle();

    expect((states.last as ProductsLoaded).active, [mobil]);
  });

  test('a stop passes through inProgress to stopped', () async {
    when(() => repository.stop(1)).thenAnswer((_) async => const Right(unit));
    await load([mobil]);

    await cubit.stop(1);
    await settle();

    expect(writes().skip(1), [ProductWrite.inProgress, ProductWrite.stopped]);
  });

  test('two identical failures each reach the listener', () async {
    when(
      () => repository.stop(1),
    ).thenAnswer((_) async => const Left(DatabaseFailure('x')));
    await load([mobil]);

    await cubit.stop(1);
    await cubit.stop(1);
    await settle();

    expect(
      writes().where((write) => write == ProductWrite.failed),
      hasLength(2),
    );
    expect(
      (states.last as ProductsLoaded).writeFailure,
      isA<DatabaseFailure>(),
    );
  });

  test('reactivate passes through inProgress to reactivated', () async {
    when(
      () => repository.reactivate(2),
    ).thenAnswer((_) async => const Right(unit));
    await load([mobil, valvoline]);

    await cubit.reactivate(2);
    await settle();

    expect(writes().last, ProductWrite.reactivated);
  });

  test('close cancels the subscription', () async {
    cubit.watch();
    await cubit.close();

    expect(products.hasListener, isFalse);
  });
}
