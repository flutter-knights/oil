import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:oil/core/error/failures.dart';
import 'package:oil/core/error/field_error.dart';
import 'package:oil/features/products/model/product.dart';
import 'package:oil/core/utils/money.dart';
import 'package:oil/features/products/model/product_draft.dart';
import 'package:oil/features/products/model/sale_mode.dart';
import 'package:oil/features/products/view_model/edit_product_cubit.dart';
import 'package:oil/features/products/view_model/edit_product_state.dart';
import 'package:oil/features/products/view_model/new_product_state.dart'
    show ProductField;

import '../../../support/products.dart';

final _seven = sampleProduct(id: 7, name: 'Mobil Super 5W-30');
final _eight = sampleProduct(
  id: 8,
  brand: 'Castrol',
  grade: '20W-50',
  barcode: '6220000000024',
);

void main() {
  late MockProductsRepository repository;
  late EditProductCubit cubit;
  late List<EditProductStatus> statuses;

  setUpAll(() => registerFallbackValue(sampleDraft()));

  void onGetAll(List<Product> products) {
    when(() => repository.getAll()).thenAnswer((_) async => Right(products));
  }

  setUp(() {
    repository = MockProductsRepository();
    when(
      () => repository.update(any(), any()),
    ).thenAnswer((_) async => const Right(unit));
    when(
      () => repository.reactivate(any()),
    ).thenAnswer((_) async => const Right(unit));
    cubit = EditProductCubit(repository: repository);
    statuses = [];
    cubit.stream.listen((state) => statuses.add(state.status));
  });

  tearDown(() => cubit.close());

  test('load seeds the form from the product', () async {
    onGetAll([_seven]);

    await cubit.load(7);

    expect(cubit.state.status, EditProductStatus.editing);
    expect(cubit.state.text(ProductField.name), 'Mobil Super 5W-30');
    expect(cubit.state.text(ProductField.brand), 'Mobil');
    expect(cubit.state.text(ProductField.wholePrice), '950');
    expect(cubit.state.text(ProductField.minSealed), '3');
    expect(cubit.state.isDirty, isFalse);
  });

  test('load groups a four-digit price as the field types it', () async {
    onGetAll([
      sampleProduct(
        id: 9,
        saleMode: SaleMode.whole,
        wholePrice: const Money.pounds(1200),
        minSealed: 1500,
      ),
    ]);

    await cubit.load(9);

    expect(cubit.state.text(ProductField.wholePrice), '1,200');
    expect(cubit.state.text(ProductField.minSealed), '1,500');
    cubit.fieldChanged(ProductField.wholePrice, '1,200');
    expect(cubit.state.isDirty, isFalse);
  });

  test('a product sold both ways can become sealed only', () async {
    onGetAll([_seven]);
    await cubit.load(7);

    cubit.saleModeChanged(SaleMode.whole);
    expect(cubit.state.isDirty, isTrue);
    expect(cubit.state.shows(ProductField.literPrice), isFalse);
    await cubit.submit();

    final draft =
        verify(() => repository.update(7, captureAny())).captured.single
            as ProductDraft;
    expect(draft.saleMode, SaleMode.whole);
    expect(draft.literPrice, isNull);
    expect(draft.wholePrice, const Money.pounds(950));
  });

  test('a sealed-only product sold loose too needs a litre price', () async {
    onGetAll([sampleProduct(id: 7, saleMode: SaleMode.whole)]);
    await cubit.load(7);

    cubit.saleModeChanged(SaleMode.both);
    await cubit.submit();

    expect(cubit.state.errors[ProductField.literPrice], FieldError.required);
    verifyNever(() => repository.update(any(), any()));

    cubit.fieldChanged(ProductField.literPrice, '260');
    await cubit.submit();

    final draft =
        verify(() => repository.update(7, captureAny())).captured.single
            as ProductDraft;
    expect(draft.saleMode, SaleMode.both);
    expect(draft.literPrice, const Money.pounds(260));
  });

  test('switching back to the stored sale mode clears isDirty', () async {
    onGetAll([_seven]);
    await cubit.load(7);

    cubit.saleModeChanged(SaleMode.liter);
    cubit.saleModeChanged(SaleMode.both);

    expect(cubit.state.isDirty, isFalse);
  });

  test('isDirty flips once a field changes', () async {
    onGetAll([_seven]);
    await cubit.load(7);

    cubit.fieldChanged(ProductField.grade, '0W-40');

    expect(cubit.state.isDirty, isTrue);
  });

  test('reverting a changed field clears isDirty', () async {
    onGetAll([_seven]);
    await cubit.load(7);

    cubit.fieldChanged(ProductField.grade, '0W-40');
    cubit.fieldChanged(ProductField.grade, '5W-30');

    expect(cubit.state.isDirty, isFalse);
  });

  test(
    'editing to another product\'s identity raises duplicateProduct',
    () async {
      onGetAll([_seven, _eight]);
      await cubit.load(8);
      cubit.fieldChanged(ProductField.brand, 'Mobil');
      cubit.fieldChanged(ProductField.grade, '5W-30');

      await cubit.submit();

      expect(
        cubit.state.errors[ProductField.grade],
        FieldError.duplicateProduct,
      );
      verifyNever(() => repository.update(any(), any()));
    },
  );

  test('changing the brand clears duplicateProduct under the grade', () async {
    onGetAll([_seven, _eight]);
    await cubit.load(8);
    cubit.fieldChanged(ProductField.brand, 'Mobil');
    cubit.fieldChanged(ProductField.grade, '5W-30');
    await cubit.submit();

    cubit.fieldChanged(ProductField.brand, 'Castrol');

    expect(cubit.state.errors, isEmpty);
  });

  test('changing the brand keeps an error on a price', () async {
    onGetAll([_seven, _eight]);
    await cubit.load(8);
    cubit.fieldChanged(ProductField.brand, 'Mobil');
    cubit.fieldChanged(ProductField.grade, '5W-30');
    cubit.fieldChanged(ProductField.wholePrice, '0');
    await cubit.submit();

    cubit.fieldChanged(ProductField.brand, 'Castrol');

    expect(cubit.state.errors, {
      ProductField.wholePrice: FieldError.invalidNumber,
    });
  });

  test('an active product may take a stopped product\'s identity', () async {
    onGetAll([sampleProduct(id: 7, stoppedAt: DateTime(2026, 9, 1)), _eight]);
    await cubit.load(8);
    cubit.fieldChanged(ProductField.brand, 'Mobil');
    cubit.fieldChanged(ProductField.grade, '5W-30');

    await cubit.submit();

    expect(cubit.state.errors, isEmpty);
    verify(() => repository.update(8, any())).called(1);
  });

  for (final (id, role) in [(7, 'stopped'), (9, 'active')]) {
    test('the $role twin keeps saving a price change', () async {
      onGetAll([
        sampleProduct(id: 7, stoppedAt: DateTime(2026, 9, 1)),
        sampleProduct(id: 9),
      ]);
      await cubit.load(id);
      cubit.fieldChanged(ProductField.wholePrice, '990');

      await cubit.submit();

      expect(cubit.state.errors, isEmpty);
      verify(() => repository.update(id, any())).called(1);
    });
  }

  test('submit saves the edited draft and emits saved', () async {
    onGetAll([_seven]);
    await cubit.load(7);
    cubit.fieldChanged(ProductField.grade, '0W-40');
    statuses.clear();

    await cubit.submit();
    await Future<void>.delayed(Duration.zero);

    final draft =
        verify(() => repository.update(7, captureAny())).captured.single
            as ProductDraft;
    expect(draft.grade, '0W-40');
    expect(
      statuses,
      containsAllInOrder([
        EditProductStatus.inProgress,
        EditProductStatus.saved,
      ]),
    );
  });

  test(
    're-saving the product\'s own barcode does not raise barcodeTaken',
    () async {
      final seven = sampleProduct(id: 7, barcode: '6220000000017');
      onGetAll([seven, _eight]);
      await cubit.load(7);

      await cubit.submit();

      expect(cubit.state.errors, isEmpty);
      verify(() => repository.update(7, any())).called(1);
    },
  );

  test('another product\'s barcode raises barcodeTaken', () async {
    onGetAll([_seven, _eight]);
    await cubit.load(7);
    cubit.fieldChanged(ProductField.barcode, '6220000000024');

    await cubit.submit();

    expect(cubit.state.errors[ProductField.barcode], FieldError.barcodeTaken);
    verifyNever(() => repository.update(any(), any()));
  });

  test('a used product exposes only its name and price', () async {
    onGetAll([sampleUsedOil(id: 9)]);
    await cubit.load(9);

    expect(
      [
        for (final field in ProductField.values)
          if (cubit.state.shows(field)) field,
      ],
      [ProductField.name, ProductField.wholePrice],
    );
  });

  test('a used product keeps its stored size and saves a new price', () async {
    onGetAll([sampleUsedOil(id: 9)]);
    await cubit.load(9);

    cubit.fieldChanged(ProductField.wholePrice, '350');
    await cubit.submit();

    final draft =
        verify(() => repository.update(9, captureAny())).captured.single
            as ProductDraft;
    expect(
      (draft.sizeMl, draft.wholePrice, draft.usedOil),
      (20000, const Money.pounds(350), true),
    );
  });

  test(
    'a used product refuses another product\'s name but keeps its own',
    () async {
      onGetAll([
        sampleUsedOil(id: 9),
        sampleUsedOil(id: 10, name: 'فلاتر مستعملة', sizeMl: pieceSizeMl),
      ]);
      await cubit.load(9);

      cubit.fieldChanged(ProductField.name, 'فلاتر مستعملة');
      await cubit.submit();
      expect(cubit.state.errors, {ProductField.name: FieldError.duplicateName});

      cubit.fieldChanged(ProductField.name, 'زيت مستعمل');
      await cubit.submit();
      expect(cubit.state.errors, isEmpty);
      verify(() => repository.update(9, any())).called(1);
    },
  );

  test('a name already shared before stays editable while unchanged', () async {
    onGetAll([sampleUsedOil(id: 9, name: 'فلتر زيت'), samplePiece()]);
    await cubit.load(9);

    cubit.fieldChanged(ProductField.wholePrice, '350');
    await cubit.submit();

    expect(cubit.state.errors, isEmpty);
    verify(() => repository.update(9, any())).called(1);
  });

  group('a piece', () {
    test('seeds and shows only its name, price and threshold', () async {
      onGetAll([samplePiece()]);
      await cubit.load(11);

      expect(cubit.state.input, {
        ProductField.name: 'فلتر زيت',
        ProductField.wholePrice: '150',
        ProductField.minSealed: '3',
      });
      expect(
        [
          for (final field in ProductField.values)
            if (cubit.state.shows(field)) field,
        ],
        [ProductField.name, ProductField.wholePrice, ProductField.minSealed],
      );
    });

    test('saves by the piece, keeping its cost and stock', () async {
      onGetAll([samplePiece(), samplePiece(id: 12, name: 'فلتر هوا')]);
      await cubit.load(11);
      cubit
        ..fieldChanged(ProductField.name, 'فلتر زيت 2')
        ..fieldChanged(ProductField.wholePrice, '160');

      await cubit.submit();

      expect(cubit.state.errors, isEmpty);
      expect(
        verify(() => repository.update(11, captureAny())).captured.single,
        const ProductDraft(
          name: 'فلتر زيت 2',
          brand: '',
          grade: '',
          sizeMl: pieceSizeMl,
          saleMode: SaleMode.whole,
          cost: Money.pounds(100),
          wholePrice: Money.pounds(160),
          sealedQty: 12,
          looseMl: 0,
          minSealed: 3,
        ),
      );
    });

    test('refuses another piece\'s name but keeps its own', () async {
      onGetAll([samplePiece(), samplePiece(id: 12, name: 'فلتر هوا')]);
      await cubit.load(11);

      cubit.fieldChanged(ProductField.name, 'فلتر هوا');
      await cubit.submit();
      expect(cubit.state.errors, {ProductField.name: FieldError.duplicateName});

      cubit.fieldChanged(ProductField.name, 'فلتر زيت');
      await cubit.submit();
      expect(cubit.state.errors, isEmpty);
      verify(() => repository.update(11, any())).called(1);
    });

    test('needs a name', () async {
      onGetAll([samplePiece()]);
      await cubit.load(11);
      cubit.fieldChanged(ProductField.name, '');

      await cubit.submit();

      expect(cubit.state.errors, {ProductField.name: FieldError.required});
      verifyNever(() => repository.update(any(), any()));
    });

    test('is left out of the brands', () async {
      onGetAll([_seven, samplePiece()]);
      await cubit.load(7);

      expect(cubit.state.brands, ['Mobil']);
    });
  });

  group('a price below the cost', () {
    for (final (field, price, below) in [
      (ProductField.wholePrice, '820', '819'),
      (ProductField.literPrice, '205', '204'),
    ]) {
      test('is refused on $field, and an equal one saves', () async {
        onGetAll([_seven]);
        await cubit.load(7);

        cubit.fieldChanged(field, below);
        await cubit.submit();
        expect(cubit.state.errors, {field: FieldError.costAbovePrice});
        verifyNever(() => repository.update(any(), any()));

        cubit.fieldChanged(field, price);
        expect(cubit.state.errors, isEmpty);
        await cubit.submit();
        verify(() => repository.update(7, any())).called(1);
      });
    }

    test(
      'puts each error on its own price, and fixing one keeps the other',
      () async {
        onGetAll([_seven]);
        await cubit.load(7);
        cubit
          ..fieldChanged(ProductField.wholePrice, '800')
          ..fieldChanged(ProductField.literPrice, '200');

        await cubit.submit();

        expect(cubit.state.errors, {
          ProductField.wholePrice: FieldError.costAbovePrice,
          ProductField.literPrice: FieldError.costAbovePrice,
        });

        cubit.fieldChanged(ProductField.wholePrice, '900');

        expect(cubit.state.errors, {
          ProductField.literPrice: FieldError.costAbovePrice,
        });
      },
    );

    test('lets an untouched price below the cost save', () async {
      onGetAll([
        sampleProduct(
          id: 7,
          wholePrice: const Money.pounds(800),
          literPrice: const Money.pounds(200),
        ),
      ]);
      await cubit.load(7);
      cubit.fieldChanged(ProductField.minSealed, '5');

      await cubit.submit();

      expect(cubit.state.errors, isEmpty);
      verify(() => repository.update(7, any())).called(1);
    });

    test('holds a sealed-only product to its jerrycan price', () async {
      onGetAll([sampleProduct(id: 7, saleMode: SaleMode.whole)]);
      await cubit.load(7);
      cubit.fieldChanged(ProductField.wholePrice, '819');

      await cubit.submit();

      expect(cubit.state.errors, {
        ProductField.wholePrice: FieldError.costAbovePrice,
      });
    });

    test('holds a piece to its average cost', () async {
      onGetAll([samplePiece()]);
      await cubit.load(11);
      cubit.fieldChanged(ProductField.wholePrice, '99');

      await cubit.submit();

      expect(cubit.state.errors, {
        ProductField.wholePrice: FieldError.costAbovePrice,
      });
      verifyNever(() => repository.update(any(), any()));
    });
  });

  for (final (label, product, price) in [
    ('a jerrycan', _seven, ProductField.wholePrice),
    ('a litre', _seven, ProductField.literPrice),
    ('a piece', samplePiece(), ProductField.wholePrice),
    ('used oil', sampleUsedOil(), ProductField.wholePrice),
  ]) {
    test('$label sold at 0 is not a price the form accepts', () async {
      onGetAll([product]);
      await cubit.load(product.id);
      cubit.fieldChanged(price, '0');

      await cubit.submit();

      expect(cubit.state.errors, {price: FieldError.invalidNumber});
      verifyNever(() => repository.update(any(), any()));
    });
  }

  test('reactivate calls the repository and emits reactivated', () async {
    onGetAll([sampleProduct(id: 7, stoppedAt: DateTime(2026, 9, 1))]);
    await cubit.load(7);
    statuses.clear();

    await cubit.reactivate();
    await Future<void>.delayed(Duration.zero);

    verify(() => repository.reactivate(7)).called(1);
    expect(
      statuses,
      containsAllInOrder([
        EditProductStatus.inProgress,
        EditProductStatus.reactivated,
      ]),
    );
  });

  test('a failed update emits failed', () async {
    onGetAll([_seven]);
    when(
      () => repository.update(any(), any()),
    ).thenAnswer((_) async => Left(const DatabaseFailure('x')));
    await cubit.load(7);
    cubit.fieldChanged(ProductField.grade, '0W-40');
    statuses.clear();

    await cubit.submit();
    await Future<void>.delayed(Duration.zero);

    expect(
      statuses,
      containsAllInOrder([
        EditProductStatus.inProgress,
        EditProductStatus.failed,
      ]),
    );
    expect(cubit.state.failure, isA<DatabaseFailure>());
  });
}
