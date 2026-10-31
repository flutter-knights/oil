import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:oil/core/error/failures.dart';
import 'package:oil/core/error/field_error.dart';
import 'package:oil/core/utils/money.dart';
import 'package:oil/features/products/model/product.dart';
import 'package:oil/features/products/model/sale_mode.dart';
import 'package:oil/features/products/view_model/restock_cubit.dart';
import 'package:oil/features/products/view_model/restock_state.dart';

import '../../../support/products.dart';

void main() {
  late MockProductsRepository repository;
  late RestockCubit cubit;
  late List<RestockStatus> statuses;

  setUpAll(() => registerFallbackValue(Money.zero));

  void onGetById(int id, Product? product) {
    when(() => repository.getById(id)).thenAnswer((_) async => Right(product));
  }

  setUp(() {
    repository = MockProductsRepository();
    when(
      () => repository.restock(
        any(),
        addedSealed: any(named: 'addedSealed'),
        addedLooseMl: any(named: 'addedLooseMl'),
        cost: any(named: 'cost'),
      ),
    ).thenAnswer((_) async => const Right(unit));
    cubit = RestockCubit(repository: repository);
    statuses = [];
    cubit.stream.listen((state) => statuses.add(state.status));
  });

  tearDown(() => cubit.close());

  test('load emits editing with the product and the prefilled cost', () async {
    onGetById(7, sampleProduct(id: 7));

    await cubit.load(7);

    expect(cubit.state.status, RestockStatus.editing);
    expect(cubit.state.product?.id, 7);
    expect(cubit.state.text(RestockField.cost), '820');
  });

  test('load emits notFound for a missing id', () async {
    onGetById(7, null);

    await cubit.load(7);

    expect(cubit.state.status, RestockStatus.notFound);
  });

  test('load emits notFound for used oil', () async {
    onGetById(9, sampleUsedOil(id: 9));

    await cubit.load(9);

    expect(cubit.state.status, RestockStatus.notFound);
  });

  test('load emits failed on a repository failure', () async {
    when(
      () => repository.getById(7),
    ).thenAnswer((_) async => Left(const DatabaseFailure('boom')));

    await cubit.load(7);

    expect(cubit.state.status, RestockStatus.failed);
  });

  test('submit with nothing added emits addedRequired', () async {
    onGetById(7, sampleProduct(id: 7, saleMode: SaleMode.whole));
    await cubit.load(7);

    await cubit.submit();

    expect(cubit.state.status, RestockStatus.editing);
    expect(cubit.state.quantityError, FieldError.addedRequired);
    verifyNever(
      () => repository.restock(
        any(),
        addedSealed: any(named: 'addedSealed'),
        addedLooseMl: any(named: 'addedLooseMl'),
        cost: any(named: 'cost'),
      ),
    );
  });

  test('submit with a cleared cost emits required', () async {
    onGetById(7, sampleProduct(id: 7, saleMode: SaleMode.whole));
    await cubit.load(7);
    cubit.fieldChanged(RestockField.addedSealed, '5');
    cubit.fieldChanged(RestockField.cost, '');

    await cubit.submit();

    expect(cubit.state.errors[RestockField.cost], FieldError.required);
  });

  test(
    'a valid restock parses the grouped cost, calls restock and saves',
    () async {
      onGetById(
        7,
        sampleProduct(
          id: 7,
          saleMode: SaleMode.whole,
          wholePrice: const Money.pounds(1500),
        ),
      );
      await cubit.load(7);
      cubit.fieldChanged(RestockField.addedSealed, '6');
      cubit.fieldChanged(RestockField.cost, '1,200');

      await cubit.submit();
      await Future<void>.delayed(Duration.zero);

      verify(
        () => repository.restock(
          7,
          addedSealed: 6,
          addedLooseMl: 0,
          cost: const Money.pounds(1200),
        ),
      ).called(1);
      expect(
        statuses,
        containsAllInOrder([RestockStatus.inProgress, RestockStatus.saved]),
      );
    },
  );

  test('a failed restock emits failed', () async {
    onGetById(7, sampleProduct(id: 7, saleMode: SaleMode.whole));
    when(
      () => repository.restock(
        any(),
        addedSealed: any(named: 'addedSealed'),
        addedLooseMl: any(named: 'addedLooseMl'),
        cost: any(named: 'cost'),
      ),
    ).thenAnswer((_) async => Left(const DatabaseFailure('boom')));
    await cubit.load(7);
    cubit.fieldChanged(RestockField.addedSealed, '6');

    await cubit.submit();
    await Future<void>.delayed(Duration.zero);

    expect(
      statuses,
      containsAllInOrder([RestockStatus.inProgress, RestockStatus.failed]),
    );
    expect(cubit.state.failure, isA<DatabaseFailure>());
  });

  test('typing a loose quantity clears a stale addedRequired error', () async {
    onGetById(7, sampleProduct(id: 7, saleMode: SaleMode.both));
    await cubit.load(7);
    await cubit.submit();
    expect(cubit.state.quantityError, FieldError.addedRequired);

    cubit.fieldChanged(RestockField.loose, '1.5');

    expect(cubit.state.quantityError, isNull);
  });

  for (final (mode, product, price) in [
    ('by the jerrycan', sampleProduct(id: 7, saleMode: SaleMode.whole), 950),
    ('by the litre', sampleProduct(id: 7, saleMode: SaleMode.liter), 1040),
    ('by the piece', samplePiece(id: 7), 150),
  ]) {
    test(
      '$mode, a cost above the price is refused and an equal one saves',
      () async {
        onGetById(7, product);
        await cubit.load(7);
        cubit.fieldChanged(RestockField.addedSealed, '6');

        cubit.fieldChanged(RestockField.cost, '${price + 1}');
        await cubit.submit();
        expect(cubit.state.errors, {
          RestockField.cost: FieldError.costAbovePrice,
        });
        verifyNever(
          () => repository.restock(
            any(),
            addedSealed: any(named: 'addedSealed'),
            addedLooseMl: any(named: 'addedLooseMl'),
            cost: any(named: 'cost'),
          ),
        );

        cubit.fieldChanged(RestockField.cost, '$price');
        expect(cubit.state.errors, isEmpty);
        await cubit.submit();
        verify(
          () => repository.restock(
            7,
            addedSealed: 6,
            addedLooseMl: 0,
            cost: Money.pounds(price),
          ),
        ).called(1);
      },
    );
  }

  test('the stored cost restocks even above the price', () async {
    onGetById(
      7,
      sampleProduct(
        id: 7,
        saleMode: SaleMode.whole,
        wholePrice: const Money.pounds(800),
      ),
    );
    await cubit.load(7);
    cubit.fieldChanged(RestockField.addedSealed, '6');

    await cubit.submit();

    expect(cubit.state.errors, isEmpty);
    verify(
      () => repository.restock(
        7,
        addedSealed: 6,
        addedLooseMl: 0,
        cost: const Money.pounds(820),
      ),
    ).called(1);
  });

  test('loose litres count toward the added total when shown', () async {
    onGetById(7, sampleProduct(id: 7, saleMode: SaleMode.both));
    await cubit.load(7);
    cubit.fieldChanged(RestockField.addedSealed, '0');
    cubit.fieldChanged(RestockField.loose, '1.5');

    await cubit.submit();

    verify(
      () => repository.restock(
        7,
        addedSealed: 0,
        addedLooseMl: 1500,
        cost: const Money.pounds(820),
      ),
    ).called(1);
    expect(cubit.state.errors, isEmpty);
  });
}
