import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:oil/core/error/failures.dart';
import 'package:oil/core/error/field_error.dart';
import 'package:oil/features/products/model/product.dart';
import 'package:oil/features/products/model/sale_mode.dart';
import 'package:oil/features/products/view_model/recount_cubit.dart';
import 'package:oil/features/products/view_model/recount_state.dart';

import '../../../support/products.dart';

void main() {
  late MockProductsRepository repository;
  late RecountCubit cubit;
  late List<RecountStatus> statuses;

  setUpAll(() => registerFallbackValue((sealedQty: 0, looseMl: 0)));

  void onGetById(int id, Product? product) {
    when(() => repository.getById(id)).thenAnswer((_) async => Right(product));
  }

  setUp(() {
    repository = MockProductsRepository();
    when(
      () => repository.setStock(any(), any()),
    ).thenAnswer((_) async => const Right(unit));
    cubit = RecountCubit(repository: repository);
    statuses = [];
    cubit.stream.listen((state) => statuses.add(state.status));
  });

  tearDown(() => cubit.close());

  test('load seeds the current counts', () async {
    onGetById(7, sampleProduct(id: 7, sealedQty: 12, looseMl: 2500));

    await cubit.load(7);

    expect(cubit.state.status, RecountStatus.editing);
    expect(cubit.state.text(RecountField.sealed), '12');
    expect(cubit.state.text(RecountField.loose), '2.5');
    expect(cubit.state.hasChange, isFalse);
  });

  test('load emits notFound for used oil', () async {
    onGetById(9, sampleUsedOil(id: 9));

    await cubit.load(9);

    expect(cubit.state.status, RecountStatus.notFound);
  });

  test('an unchanged count does not save', () async {
    onGetById(7, sampleProduct(id: 7, sealedQty: 12, looseMl: 2500));
    await cubit.load(7);

    await cubit.submit();

    verifyNever(() => repository.setStock(any(), any()));
  });

  test('a small change saves the counted stock', () async {
    onGetById(7, sampleProduct(id: 7, sealedQty: 12, looseMl: 2500));
    await cubit.load(7);
    cubit.fieldChanged(RecountField.sealed, '13');
    statuses.clear();

    await cubit.submit();
    await Future<void>.delayed(Duration.zero);

    verify(
      () => repository.setStock(7, (sealedQty: 13, looseMl: 2500)),
    ).called(1);
    expect(
      statuses,
      containsAllInOrder([RecountStatus.inProgress, RecountStatus.saved]),
    );
  });

  test('a large drop asks for confirmation first, then saves', () async {
    onGetById(
      7,
      sampleProduct(id: 7, sealedQty: 12, looseMl: 2500, minSealed: 3),
    );
    await cubit.load(7);
    cubit.fieldChanged(RecountField.sealed, '2');

    await cubit.submit();
    expect(cubit.state.status, RecountStatus.confirmLargeDelta);
    verifyNever(() => repository.setStock(any(), any()));

    await cubit.submit(confirmed: true);
    await Future<void>.delayed(Duration.zero);

    verify(
      () => repository.setStock(7, (sealedQty: 2, looseMl: 2500)),
    ).called(1);
  });

  test('a count down to zero counts as a large delta', () async {
    onGetById(
      7,
      sampleProduct(id: 7, sealedQty: 4, looseMl: 0, saleMode: SaleMode.whole),
    );
    await cubit.load(7);
    cubit.fieldChanged(RecountField.sealed, '0');

    await cubit.submit();

    expect(cubit.state.status, RecountStatus.confirmLargeDelta);
  });

  test(
    'a negative product seeds a clearable count and saves non-negative',
    () async {
      onGetById(
        7,
        sampleProduct(
          id: 7,
          sealedQty: -2,
          looseMl: 0,
          saleMode: SaleMode.whole,
        ),
      );
      await cubit.load(7);

      expect(cubit.state.text(RecountField.sealed), '0');
      expect(cubit.state.hasChange, isTrue);

      await cubit.submit();
      await Future<void>.delayed(Duration.zero);

      verify(
        () => repository.setStock(7, (sealedQty: 0, looseMl: 0)),
      ).called(1);
    },
  );

  test('empty count raises required', () async {
    onGetById(7, sampleProduct(id: 7, saleMode: SaleMode.whole));
    await cubit.load(7);
    cubit.fieldChanged(RecountField.sealed, '');

    await cubit.submit();

    expect(cubit.state.errors[RecountField.sealed], FieldError.required);
  });

  for (final (field, text) in [
    (RecountField.sealed, '1,000,000,000'),
    (RecountField.loose, '1000000000'),
  ]) {
    test('${field.name} past nine digits is invalid, not unchanged', () async {
      onGetById(7, sampleProduct(id: 7, sealedQty: 12, looseMl: 2500));
      await cubit.load(7);
      cubit.fieldChanged(field, text);

      expect(cubit.state.isInvalid, isTrue);

      await cubit.submit();

      expect(cubit.state.errors, {field: FieldError.invalidNumber});
      verifyNever(() => repository.setStock(any(), any()));
    });
  }

  test('a blank count is not invalid, only required on save', () async {
    onGetById(7, sampleProduct(id: 7, saleMode: SaleMode.whole));
    await cubit.load(7);
    cubit.fieldChanged(RecountField.sealed, '');

    expect(cubit.state.isInvalid, isFalse);
  });

  test('a failed setStock emits failed', () async {
    onGetById(7, sampleProduct(id: 7, saleMode: SaleMode.whole));
    when(
      () => repository.setStock(any(), any()),
    ).thenAnswer((_) async => Left(const DatabaseFailure('x')));
    await cubit.load(7);
    cubit.fieldChanged(RecountField.sealed, '13');
    statuses.clear();

    await cubit.submit();
    await Future<void>.delayed(Duration.zero);

    expect(
      statuses,
      containsAllInOrder([RecountStatus.inProgress, RecountStatus.failed]),
    );
  });
}
