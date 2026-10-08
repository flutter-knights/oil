import 'dart:async';

import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:oil/core/error/failures.dart';
import 'package:oil/core/error/field_error.dart';
import 'package:oil/core/utils/money.dart';
import 'package:oil/features/products/model/product_draft.dart';
import 'package:oil/features/products/model/sale_mode.dart';
import 'package:oil/features/products/view_model/new_product_cubit.dart';
import 'package:oil/features/products/view_model/new_product_state.dart';

import '../../../support/products.dart';

final _mobil = sampleDraft(sealedQty: 10);

void main() {
  late MockProductsRepository repository;
  late NewProductCubit cubit;
  late List<NewProductStatus> statuses;

  setUpAll(() => registerFallbackValue(_mobil));

  setUp(() {
    repository = MockProductsRepository();
    when(() => repository.getAll()).thenAnswer(
      (_) async => Right([
        sampleProduct(id: 7, stoppedAt: DateTime(2026, 9, 10)),
        sampleProduct(id: 8, brand: 'Castrol', grade: '20W-50'),
      ]),
    );
    cubit = NewProductCubit(repository: repository);
    statuses = [];
    cubit.stream.listen((state) => statuses.add(state.status));
  });

  tearDown(() => cubit.close());

  void fill(Map<ProductField, String> values) =>
      values.forEach(cubit.fieldChanged);

  void fillMobil() => fill({
    ProductField.brand: 'Mobil',
    ProductField.grade: '5W-30',
    ProductField.size: '4',
    ProductField.cost: '820',
    ProductField.wholePrice: '950',
    ProductField.literPrice: '260',
    ProductField.sealed: '10',
    ProductField.loose: '2.5',
  });

  test('an empty form flags every required field and saves nothing', () async {
    await cubit.submit();

    expect(cubit.state.errors, {
      ProductField.brand: FieldError.required,
      ProductField.grade: FieldError.required,
      ProductField.size: FieldError.required,
      ProductField.cost: FieldError.required,
      ProductField.wholePrice: FieldError.required,
      ProductField.literPrice: FieldError.required,
      ProductField.sealed: FieldError.required,
    });
    verifyNever(() => repository.add(any()));
  });

  test('a sealed-only product needs no litre price', () async {
    cubit.saleModeChanged(SaleMode.whole);
    await cubit.submit();

    expect(cubit.state.errors.keys, isNot(contains(ProductField.literPrice)));
  });

  test('a size of zero is not a number the form accepts', () async {
    cubit.fieldChanged(ProductField.size, '0');
    await cubit.submit();

    expect(cubit.state.errors[ProductField.size], FieldError.invalidNumber);
  });

  test('typing clears that field\'s error', () async {
    await cubit.submit();
    cubit.fieldChanged(ProductField.brand, 'M');

    expect(cubit.state.errors.keys, isNot(contains(ProductField.brand)));
  });

  test(
    'a valid form saves litres as millilitres and pounds as piasters',
    () async {
      when(() => repository.add(any())).thenAnswer((_) async => const Right(1));
      fillMobil();

      await cubit.submit();
      await Future<void>.delayed(Duration.zero);

      verify(() => repository.add(_mobil)).called(1);
      expect(
        statuses,
        containsAllInOrder([
          NewProductStatus.inProgress,
          NewProductStatus.saved,
        ]),
      );
    },
  );

  test('a second tap while saving, or after, saves once', () async {
    final saving = Completer<Either<Failure, int>>();
    when(() => repository.add(any())).thenAnswer((_) => saving.future);
    fillMobil();

    final first = cubit.submit();
    await cubit.submit();
    saving.complete(const Right(1));
    await first;
    await cubit.submit();

    verify(() => repository.add(any())).called(1);
  });

  test(
    'a failed save keeps the input, and a second failure fires again',
    () async {
      when(
        () => repository.add(any()),
      ).thenAnswer((_) async => const Left(DatabaseFailure('x')));
      fillMobil();

      await cubit.submit();
      await cubit.submit();
      await Future<void>.delayed(Duration.zero);

      expect(
        statuses.where((status) => status == NewProductStatus.failed),
        hasLength(2),
      );
      expect(cubit.state.input[ProductField.brand], 'Mobil');
      expect(cubit.state.failure, isA<DatabaseFailure>());
    },
  );

  test('brands come from every product, once each, sorted', () async {
    await cubit.start();

    expect(cubit.state.brands, ['Castrol', 'Mobil']);
  });

  test(
    'a stopped product with the same identity is offered, whatever the spelling',
    () async {
      await cubit.start();
      fill({
        ProductField.brand: 'mobil ',
        ProductField.grade: '5w30',
        ProductField.size: '4',
      });

      expect(cubit.state.match?.id, 7);

      cubit.fieldChanged(ProductField.size, '1');
      expect(cubit.state.match, isNull);
    },
  );

  test('dismissing hides that match for good', () async {
    await cubit.start();
    fill({
      ProductField.brand: 'Mobil',
      ProductField.grade: '5W-30',
      ProductField.size: '4',
    });

    cubit.dismissMatch();
    cubit.fieldChanged(ProductField.size, '1');
    cubit.fieldChanged(ProductField.size, '4');

    expect(cubit.state.match, isNull);
  });

  test('dismissing hides every stopped product with that identity', () async {
    when(() => repository.getAll()).thenAnswer(
      (_) async => Right([
        sampleProduct(id: 7, stoppedAt: DateTime(2026, 9, 10)),
        sampleProduct(id: 9, stoppedAt: DateTime(2026, 9, 12)),
      ]),
    );
    await cubit.start();
    fill({
      ProductField.brand: 'Mobil',
      ProductField.grade: '5W-30',
      ProductField.size: '4',
    });

    cubit.dismissMatch();
    cubit.fieldChanged(ProductField.size, '1');
    cubit.fieldChanged(ProductField.size, '4');

    expect(cubit.state.match, isNull);
  });

  test('reactivating the match brings it back', () async {
    when(
      () => repository.reactivate(7),
    ).thenAnswer((_) async => const Right(unit));
    await cubit.start();
    fill({
      ProductField.brand: 'Mobil',
      ProductField.grade: '5W-30',
      ProductField.size: '4',
    });

    await cubit.reactivateMatch();

    verify(() => repository.reactivate(7)).called(1);
    expect(cubit.state.status, NewProductStatus.reactivated);
  });

  test('grouped whole numbers save as their value', () async {
    when(() => repository.add(any())).thenAnswer((_) async => const Right(1));
    fillMobil();
    fill({
      ProductField.cost: '1,820',
      ProductField.wholePrice: '1,950',
      ProductField.sealed: '1,000',
    });

    await cubit.submit();
    await Future<void>.delayed(Duration.zero);

    expect(cubit.state.errors, isEmpty);
    verify(
      () => repository.add(
        const ProductDraft(
          brand: 'Mobil',
          grade: '5W-30',
          sizeMl: 4000,
          saleMode: SaleMode.both,
          cost: Money.pounds(1820),
          wholePrice: Money.pounds(1950),
          literPrice: Money.pounds(260),
          sealedQty: 1000,
          looseMl: 2500,
          minSealed: 3,
        ),
      ),
    ).called(1);
  });
}
