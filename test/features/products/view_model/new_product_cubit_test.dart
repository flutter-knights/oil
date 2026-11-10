import 'dart:async';

import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:oil/core/error/failures.dart';
import 'package:oil/core/error/field_error.dart';
import 'package:oil/core/utils/money.dart';
import 'package:oil/features/products/model/product.dart';
import 'package:oil/features/products/model/product_draft.dart';
import 'package:oil/features/products/model/sale_mode.dart';
import 'package:oil/features/products/view_model/new_product_cubit.dart';
import 'package:oil/features/products/view_model/new_product_state.dart';
import 'package:oil/features/settings/model/shop_settings.dart';

import '../../../support/products.dart';
import '../../../support/settings.dart';

final _mobil = sampleDraft(sealedQty: 10);
const _mobilFields = {
  ProductField.brand: 'Mobil',
  ProductField.grade: '5W-30',
  ProductField.size: '4',
  ProductField.cost: '820',
  ProductField.wholePrice: '950',
  ProductField.literPrice: '260',
  ProductField.sealed: '10',
  ProductField.loose: '2.5',
};

void main() {
  late MockProductsRepository repository;
  late MockSettingsRepository settingsRepository;
  late NewProductCubit cubit;
  late List<NewProductStatus> statuses;

  setUpAll(() => registerFallbackValue(_mobil));

  setUp(() {
    repository = MockProductsRepository();
    when(() => repository.getAll()).thenAnswer(
      (_) async => Right([
        sampleProduct(
          id: 7,
          stoppedAt: DateTime(2026, 9, 10),
          barcode: '6220000000017',
        ),
        sampleProduct(
          id: 8,
          brand: 'Castrol',
          grade: '20W-50',
          barcode: '6220000000024',
        ),
      ]),
    );
    settingsRepository = MockSettingsRepository();
    when(
      () => settingsRepository.get(),
    ).thenAnswer((_) async => Right(sampleSettings(defaultMinSealed: 5)));
    cubit = NewProductCubit(
      repository: repository,
      settingsRepository: settingsRepository,
    );
    statuses = [];
    cubit.stream.listen((state) => statuses.add(state.status));
  });

  tearDown(() => cubit.close());

  void fill(Map<ProductField, String> values) =>
      values.forEach(cubit.fieldChanged);

  void fillMobil() => fill({..._mobilFields, ProductField.minSealed: '3'});

  Future<ProductDraft> saved() async {
    await cubit.submit();
    return verify(() => repository.add(captureAny())).captured.single
        as ProductDraft;
  }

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

  for (final (label, kind, fields, price) in [
    (
      'a jerrycan',
      ProductKind.oil,
      {..._mobilFields, ProductField.cost: '0', ProductField.wholePrice: '0'},
      ProductField.wholePrice,
    ),
    (
      'a litre',
      ProductKind.oil,
      {..._mobilFields, ProductField.cost: '0', ProductField.literPrice: '0'},
      ProductField.literPrice,
    ),
    (
      'a piece',
      ProductKind.piece,
      {
        ProductField.name: 'فلتر زيت',
        ProductField.cost: '0',
        ProductField.wholePrice: '0',
        ProductField.sealed: '12',
      },
      ProductField.wholePrice,
    ),
    (
      'used oil',
      ProductKind.usedOil,
      {
        ProductField.name: 'زيت مستعمل',
        ProductField.size: '20',
        ProductField.wholePrice: '0',
      },
      ProductField.wholePrice,
    ),
  ]) {
    test('$label sold at 0 is not a price the form accepts', () async {
      cubit.kindChanged(kind);
      fill(fields);

      await cubit.submit();

      expect(cubit.state.errors, {price: FieldError.invalidNumber});
      verifyNever(() => repository.add(any()));
    });
  }

  test('a cost of 0 still saves', () async {
    when(() => repository.add(any())).thenAnswer((_) async => const Right(1));
    fill({..._mobilFields, ProductField.cost: '0'});

    expect((await saved()).cost, Money.zero);
  });

  test(
    'a price too long to hold is not a number, and the cost is left alone',
    () async {
      fill({
        ..._mobilFields,
        ProductField.wholePrice: '99,999,999,999,999,999',
      });

      await cubit.submit();

      expect(cubit.state.errors, {
        ProductField.wholePrice: FieldError.invalidNumber,
      });
      verifyNever(() => repository.add(any()));
    },
  );

  test('a size too long to hold is not a number', () async {
    fill({..._mobilFields, ProductField.size: '99999999999999999'});

    await cubit.submit();

    expect(cubit.state.errors, {ProductField.size: FieldError.invalidNumber});
    verifyNever(() => repository.add(any()));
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

  test('start seeds the default threshold, and a save keeps it', () async {
    when(() => repository.add(any())).thenAnswer((_) async => const Right(1));
    await cubit.start();
    fill(_mobilFields);

    expect(cubit.state.input[ProductField.minSealed], '5');
    expect((await saved()).minSealed, 5);
  });

  test('a four-digit default threshold is seeded grouped', () async {
    when(
      () => settingsRepository.get(),
    ).thenAnswer((_) async => Right(sampleSettings(defaultMinSealed: 1500)));

    await cubit.start();

    expect(cubit.state.input[ProductField.minSealed], '1,500');
  });

  test('a threshold typed before the default lands is kept', () async {
    final reading = Completer<Either<Failure, ShopSettings>>();
    when(() => settingsRepository.get()).thenAnswer((_) => reading.future);

    final starting = cubit.start();
    cubit.fieldChanged(ProductField.minSealed, '8');
    reading.complete(Right(sampleSettings(defaultMinSealed: 5)));
    await starting;

    expect(cubit.state.input[ProductField.minSealed], '8');
  });

  test('a cleared threshold saves 0', () async {
    when(() => repository.add(any())).thenAnswer((_) async => const Right(1));
    await cubit.start();
    fill({..._mobilFields, ProductField.minSealed: ''});

    expect((await saved()).minSealed, 0);
  });

  test(
    'a failed settings read leaves the threshold empty and loads the brands',
    () async {
      when(
        () => settingsRepository.get(),
      ).thenAnswer((_) async => const Left(DatabaseFailure('x')));

      await cubit.start();

      expect(cubit.state.input, isEmpty);
      expect(cubit.state.brands, ['Castrol', 'Mobil']);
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

  test(
    'an active product with the same identity is refused, whatever the spelling',
    () async {
      await cubit.start();
      fill({
        ..._mobilFields,
        ProductField.brand: 'castrol ',
        ProductField.grade: '20w50',
      });

      await cubit.submit();

      expect(cubit.state.errors, {
        ProductField.grade: FieldError.duplicateProduct,
      });
      verifyNever(() => repository.add(any()));
    },
  );

  test('changing the brand or the size clears the duplicate error', () async {
    await cubit.start();
    for (final (field, text) in [
      (ProductField.brand, 'Shell'),
      (ProductField.size, '5'),
    ]) {
      fill({
        ..._mobilFields,
        ProductField.brand: 'Castrol',
        ProductField.grade: '20W-50',
        ProductField.size: '4',
      });
      await cubit.submit();
      expect(cubit.state.errors, {
        ProductField.grade: FieldError.duplicateProduct,
      });

      cubit.fieldChanged(field, text);

      expect(cubit.state.errors, isEmpty);
    }
  });

  test('a stopped twin of an active product is not offered', () async {
    when(() => repository.getAll()).thenAnswer(
      (_) async => Right([
        sampleProduct(id: 7, stoppedAt: DateTime(2026, 9, 10)),
        sampleProduct(id: 9),
      ]),
    );
    await cubit.start();
    fillMobil();

    expect(cubit.state.match, isNull);
    await cubit.submit();
    expect(cubit.state.errors, {
      ProductField.grade: FieldError.duplicateProduct,
    });
    verifyNever(() => repository.add(any()));
  });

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
      ProductField.literPrice: '500',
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
          literPrice: Money.pounds(500),
          sealedQty: 1000,
          looseMl: 2500,
          minSealed: 3,
        ),
      ),
    ).called(1);
  });

  group('used oil', () {
    Future<void> startWith(List<Product> products) async {
      when(() => repository.getAll()).thenAnswer((_) async => Right(products));
      await cubit.start();
    }

    test('a second used product saves beside the first', () async {
      when(() => repository.add(any())).thenAnswer((_) async => const Right(2));
      await startWith([sampleUsedOil()]);
      cubit.kindChanged(ProductKind.usedOil);
      fill({
        ProductField.name: 'زيت فرامل مستعمل',
        ProductField.size: '20',
        ProductField.wholePrice: '300',
      });

      expect((await saved()).name, 'زيت فرامل مستعمل');
    });

    test('a used name is refused only at a size it already has', () async {
      when(() => repository.add(any())).thenAnswer((_) async => const Right(2));
      await startWith([sampleUsedOil(stoppedAt: DateTime(2026, 9, 10))]);
      cubit.kindChanged(ProductKind.usedOil);
      fill({
        ProductField.name: 'زيت مُستعمل',
        ProductField.size: '20',
        ProductField.wholePrice: '300',
      });

      await cubit.submit();
      expect(cubit.state.errors, {ProductField.name: FieldError.duplicateName});
      verifyNever(() => repository.add(any()));

      cubit.fieldChanged(ProductField.size, '10');
      expect((await saved()).sizeMl, 10000);
    });

    test(
      'an empty used-piece submit flags only the name and the price',
      () async {
        cubit.kindChanged(ProductKind.usedPiece);
        await cubit.submit();

        expect(cubit.state.errors, {
          ProductField.name: FieldError.required,
          ProductField.wholePrice: FieldError.required,
        });
        expect(cubit.state.shows(ProductField.size), isFalse);
        verifyNever(() => repository.add(any()));
      },
    );

    test(
      'a used piece saves by the piece, with no cost, stock or threshold',
      () async {
        when(
          () => repository.add(any()),
        ).thenAnswer((_) async => const Right(1));
        await cubit.start();
        cubit.kindChanged(ProductKind.usedPiece);
        fill({
          ProductField.name: 'فلاتر مستعملة',
          ProductField.size: '20',
          ProductField.wholePrice: '15',
        });

        expect(
          await saved(),
          const ProductDraft(
            name: 'فلاتر مستعملة',
            brand: '',
            grade: '',
            sizeMl: pieceSizeMl,
            saleMode: SaleMode.whole,
            cost: Money.zero,
            wholePrice: Money.pounds(15),
            sealedQty: 0,
            looseMl: 0,
            minSealed: 0,
            usedOil: true,
          ),
        );
      },
    );

    test('a used piece cannot take a piece\'s name', () async {
      await startWith([samplePiece()]);
      cubit.kindChanged(ProductKind.usedPiece);
      fill({ProductField.name: 'فلتر زيت', ProductField.wholePrice: '15'});

      await cubit.submit();

      expect(cubit.state.errors, {ProductField.name: FieldError.duplicateName});
    });

    test('brands leave out used oil', () async {
      await startWith([sampleUsedOil(), sampleProduct(brand: 'Castrol')]);

      expect(cubit.state.brands, ['Castrol']);
    });

    test(
      'an empty used-oil submit flags only the name, the size and the price',
      () async {
        cubit.kindChanged(ProductKind.usedOil);
        await cubit.submit();

        expect(cubit.state.errors, {
          ProductField.name: FieldError.required,
          ProductField.size: FieldError.required,
          ProductField.wholePrice: FieldError.required,
        });
        verifyNever(() => repository.add(any()));
      },
    );

    test(
      'used oil saves by the container, with no cost, stock or threshold',
      () async {
        when(
          () => repository.add(any()),
        ).thenAnswer((_) async => const Right(1));
        await cubit.start();
        cubit.saleModeChanged(SaleMode.liter);
        fill({
          ProductField.brand: 'Mobil',
          ProductField.cost: '820',
          ProductField.sealed: '10',
        });
        cubit.kindChanged(ProductKind.usedOil);
        fill({
          ProductField.name: 'زيت مستعمل',
          ProductField.size: '20',
          ProductField.wholePrice: '300',
        });

        expect(cubit.state.input[ProductField.minSealed], '5');
        expect(await saved(), usedOilDraft());
      },
    );

    test(
      'used oil hides the barcode, never checks it and saves none',
      () async {
        when(
          () => repository.add(any()),
        ).thenAnswer((_) async => const Right(1));
        await cubit.start();
        cubit.fieldChanged(ProductField.barcode, '6220000000024');
        cubit.kindChanged(ProductKind.usedOil);
        fill({
          ProductField.name: 'زيت مستعمل',
          ProductField.size: '20',
          ProductField.wholePrice: '300',
        });

        expect(cubit.state.shows(ProductField.barcode), isFalse);
        expect(await saved(), usedOilDraft());
      },
    );

    test('the match waits while the switch is on', () async {
      await cubit.start();
      fill({
        ProductField.brand: 'Mobil',
        ProductField.grade: '5W-30',
        ProductField.size: '4',
      });
      expect(cubit.state.match?.id, 7);

      cubit.kindChanged(ProductKind.usedOil);
      expect(cubit.state.match, isNull);

      cubit.kindChanged(ProductKind.oil);
      expect(cubit.state.match?.id, 7);
    });

    test('a stopped used oil is never the match', () async {
      await startWith([sampleUsedOil(stoppedAt: DateTime(2026, 9, 10))]);
      fill({
        ProductField.brand: '-',
        ProductField.grade: 'ـ',
        ProductField.size: '20',
      });

      expect(cubit.state.match, isNull);
    });

    test('a used oil of no size is refused', () async {
      cubit.kindChanged(ProductKind.usedOil);
      cubit.fieldChanged(ProductField.size, '0');
      await cubit.submit();

      expect(cubit.state.errors[ProductField.size], FieldError.invalidNumber);
      verifyNever(() => repository.add(any()));
    });

    test(
      'switching clears every error, so the optional name is clean again',
      () async {
        cubit.kindChanged(ProductKind.usedOil);
        await cubit.submit();
        cubit.kindChanged(ProductKind.oil);
        expect(cubit.state.errors, isEmpty);

        await cubit.submit();
        cubit.kindChanged(ProductKind.usedOil);
        expect(cubit.state.errors, isEmpty);
      },
    );
  });
  group('by the piece', () {
    test(
      'an empty piece submit flags the name, cost, price and count',
      () async {
        cubit.kindChanged(ProductKind.piece);
        await cubit.submit();

        expect(cubit.state.errors, {
          ProductField.name: FieldError.required,
          ProductField.cost: FieldError.required,
          ProductField.wholePrice: FieldError.required,
          ProductField.sealed: FieldError.required,
        });
        verifyNever(() => repository.add(any()));
      },
    );

    test(
      'a piece saves with no size, by the piece, ignoring oil fields',
      () async {
        when(
          () => repository.add(any()),
        ).thenAnswer((_) async => const Right(1));
        await cubit.start();
        cubit.saleModeChanged(SaleMode.liter);
        fill({
          ProductField.brand: 'Mobil',
          ProductField.grade: '5W-30',
          ProductField.size: '4',
          ProductField.loose: '2.5',
          ProductField.barcode: '6220000000099',
        });
        cubit.kindChanged(ProductKind.piece);
        fill({
          ProductField.name: 'فلتر زيت',
          ProductField.cost: '100',
          ProductField.wholePrice: '150',
          ProductField.sealed: '12',
          ProductField.minSealed: '3',
        });

        expect(cubit.state.shows(ProductField.barcode), isFalse);
        expect(await saved(), pieceDraft());
      },
    );

    test('a piece takes the seeded threshold when it is left alone', () async {
      when(() => repository.add(any())).thenAnswer((_) async => const Right(1));
      await cubit.start();
      cubit.kindChanged(ProductKind.piece);
      fill({
        ProductField.name: 'فلتر زيت',
        ProductField.cost: '100',
        ProductField.wholePrice: '150',
        ProductField.sealed: '12',
      });

      expect((await saved()).minSealed, 5);
    });

    test('switching to a piece clears the errors and the match', () async {
      await cubit.start();
      fill({
        ProductField.brand: 'Mobil',
        ProductField.grade: '5W-30',
        ProductField.size: '4',
      });
      await cubit.submit();
      expect(cubit.state.match?.id, 7);

      cubit.kindChanged(ProductKind.piece);
      expect(cubit.state.match, isNull);
      expect(cubit.state.errors, isEmpty);

      cubit.kindChanged(ProductKind.oil);
      expect(cubit.state.match?.id, 7);
    });

    test(
      'a piece named like another, even a stopped one, is refused',
      () async {
        when(() => repository.getAll()).thenAnswer(
          (_) async => Right([samplePiece(stoppedAt: DateTime(2026, 9, 10))]),
        );
        await cubit.start();
        cubit.kindChanged(ProductKind.piece);
        fill({
          ProductField.name: ' فلتر  زيت ',
          ProductField.cost: '100',
          ProductField.wholePrice: '150',
          ProductField.sealed: '12',
        });

        await cubit.submit();

        expect(cubit.state.errors, {
          ProductField.name: FieldError.duplicateName,
        });
        verifyNever(() => repository.add(any()));
      },
    );

    test('brands leave out pieces', () async {
      when(() => repository.getAll()).thenAnswer(
        (_) async => Right([
          samplePiece(),
          samplePiece(id: 12, stoppedAt: DateTime(2026, 9, 10)),
          sampleProduct(brand: 'Castrol'),
        ]),
      );
      await cubit.start();

      expect(cubit.state.brands, ['Castrol']);
    });
  });

  test('a padded barcode saves trimmed', () async {
    when(() => repository.add(any())).thenAnswer((_) async => const Right(1));
    await cubit.start();
    fillMobil();
    cubit.fieldChanged(ProductField.barcode, ' 6221234567890 ');

    expect((await saved()).barcode, '6221234567890');
  });

  test('a blank barcode saves none, never an empty one', () async {
    when(() => repository.add(any())).thenAnswer((_) async => const Right(1));
    await cubit.start();
    fillMobil();
    cubit.fieldChanged(ProductField.barcode, '   ');

    expect((await saved()).barcode, isNull);
  });

  for (final (owner, barcode) in [
    ('an active', '6220000000024'),
    ('a stopped', '6220000000017'),
  ]) {
    test(
      '$owner product\'s barcode is refused, with the other errors',
      () async {
        await cubit.start();
        fill({ProductField.brand: 'Shell', ProductField.barcode: barcode});
        await cubit.submit();

        expect(
          cubit.state.errors[ProductField.barcode],
          FieldError.barcodeTaken,
        );
        expect(cubit.state.errors[ProductField.grade], FieldError.required);
        verifyNever(() => repository.add(any()));
      },
    );
  }

  for (final (owner, barcode) in [
    ('a stopped', '6220000000017'),
    ('a padded active', ' 6220000000024 '),
  ]) {
    test('$owner product\'s barcode alone keeps a full form unsaved', () async {
      await cubit.start();
      fillMobil();
      cubit.fieldChanged(ProductField.barcode, barcode);
      await cubit.submit();

      expect(cubit.state.errors, {
        ProductField.barcode: FieldError.barcodeTaken,
      });
      verifyNever(() => repository.add(any()));
    });
  }

  test('editing a taken barcode clears its error', () async {
    await cubit.start();
    fillMobil();
    cubit.fieldChanged(ProductField.barcode, '6220000000024');
    await cubit.submit();
    expect(cubit.state.errors, {ProductField.barcode: FieldError.barcodeTaken});

    cubit.fieldChanged(ProductField.barcode, '6220000000025');

    expect(cubit.state.errors, isEmpty);
  });

  test(
    'with the products unread, the save goes on and the database decides',
    () async {
      when(
        () => repository.getAll(),
      ).thenAnswer((_) async => const Left(DatabaseFailure('x')));
      when(
        () => repository.add(any()),
      ).thenAnswer((_) async => const Left(DatabaseFailure('x')));
      await cubit.start();
      fillMobil();
      cubit.fieldChanged(ProductField.barcode, '6220000000024');

      expect((await saved()).barcode, '6220000000024');
      expect(cubit.state.status, NewProductStatus.failed);
    },
  );

  group('the cost against the price', () {
    setUp(
      () => when(
        () => repository.add(any()),
      ).thenAnswer((_) async => const Right(1)),
    );

    Future<void> refused() async {
      await cubit.submit();
      expect(cubit.state.errors, {
        ProductField.cost: FieldError.costAbovePrice,
      });
      verifyNever(() => repository.add(any()));
    }

    test('by the jerrycan, a cost above its price is refused on the cost, '
        'and an equal one saves', () async {
      cubit.saleModeChanged(SaleMode.whole);
      fill({..._mobilFields, ProductField.cost: '951'});
      await refused();

      cubit.fieldChanged(ProductField.cost, '950');
      expect((await saved()).cost, const Money.pounds(950));
    });

    test('by the litre, a 4 L container at 100 takes 400, not 401', () async {
      cubit.saleModeChanged(SaleMode.liter);
      fill({
        ..._mobilFields,
        ProductField.literPrice: '100',
        ProductField.cost: '401',
      });
      await refused();

      cubit.fieldChanged(ProductField.cost, '400');
      expect((await saved()).cost, const Money.pounds(400));
    });

    for (final (price, fields) in [
      ('jerrycan', {ProductField.cost: '960'}),
      (
        'litre',
        {
          ProductField.cost: '1,000',
          ProductField.wholePrice: '1,100',
          ProductField.literPrice: '240',
        },
      ),
    ]) {
      test('sold both ways, the $price price alone refuses it', () async {
        fill({..._mobilFields, ...fields});
        await refused();
      });
    }

    test('a piece is held to its average price', () async {
      cubit.kindChanged(ProductKind.piece);
      fill({
        ProductField.name: 'فلتر زيت',
        ProductField.cost: '151',
        ProductField.wholePrice: '150',
        ProductField.sealed: '12',
      });
      await refused();

      cubit.fieldChanged(ProductField.cost, '150');
      expect((await saved()).cost, const Money.pounds(150));
    });

    test('used oil is never held to a cost typed before the switch', () async {
      fill({ProductField.cost: '900'});
      cubit.kindChanged(ProductKind.usedOil);
      fill({
        ProductField.name: 'زيت مستعمل',
        ProductField.size: '20',
        ProductField.wholePrice: '300',
      });

      expect(await saved(), usedOilDraft());
    });

    test('a price with its own error leaves the cost alone', () async {
      fill({
        ..._mobilFields,
        ProductField.cost: '960',
        ProductField.wholePrice: '',
      });
      await cubit.submit();

      expect(cubit.state.errors, {
        ProductField.wholePrice: FieldError.required,
      });
    });

    test('a size with its own error still holds the jerrycan price', () async {
      fill({..._mobilFields, ProductField.cost: '960', ProductField.size: '0'});
      await cubit.submit();

      expect(cubit.state.errors, {
        ProductField.size: FieldError.invalidNumber,
        ProductField.cost: FieldError.costAbovePrice,
      });
    });

    test('raising the price after a refused save clears the cost', () async {
      fill({..._mobilFields, ProductField.cost: '960'});
      await refused();

      cubit.fieldChanged(ProductField.wholePrice, '960');
      expect(cubit.state.errors, isEmpty);
      expect((await saved()).cost, const Money.pounds(960));
    });

    test('a price edit clears only the cost check, not other errors', () async {
      fill({
        ..._mobilFields,
        ProductField.cost: '960',
        ProductField.sealed: '',
      });
      await cubit.submit();

      cubit.fieldChanged(ProductField.literPrice, '270');

      expect(cubit.state.errors, {ProductField.sealed: FieldError.required});
    });

    for (final (change, act) in [
      ('the sale mode', () => cubit.saleModeChanged(SaleMode.liter)),
      ('the size', () => cubit.fieldChanged(ProductField.size, '5')),
    ]) {
      test('changing $change clears it too', () async {
        fill({..._mobilFields, ProductField.cost: '960'});
        await refused();

        act();

        expect(cubit.state.errors, isEmpty);
      });
    }

    test('a field outside the comparison leaves it', () async {
      fill({..._mobilFields, ProductField.cost: '960'});
      await refused();

      cubit.fieldChanged(ProductField.sealed, '11');

      expect(cubit.state.errors, {
        ProductField.cost: FieldError.costAbovePrice,
      });
    });
  });
}
