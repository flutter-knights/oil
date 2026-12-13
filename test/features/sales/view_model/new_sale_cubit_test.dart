import 'dart:async';

import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:oil/core/error/failures.dart';
import 'package:oil/core/error/field_error.dart';
import 'package:oil/core/utils/money.dart';
import 'package:oil/features/products/model/sale_mode.dart';
import 'package:oil/features/products/model/oil_change.dart';
import 'package:oil/features/sales/model/line_unit.dart';
import 'package:oil/features/sales/model/reminder.dart';
import 'package:oil/features/sales/model/sale_draft.dart';
import 'package:oil/features/sales/model/sale_line.dart';
import 'package:oil/features/sales/model/stock.dart';
import 'package:oil/features/sales/view_model/new_sale_cubit.dart';
import 'package:oil/features/sales/view_model/new_sale_state.dart';

import '../../../support/products.dart';
import '../../../support/sales.dart';

void main() {
  final mobil = sampleProduct(name: 'Mobil Super 5W-30');
  final castrol = sampleProduct(
    id: 2,
    name: 'Castrol GTX 20W-50',
    brand: 'Castrol',
    grade: '20W-50',
    saleMode: SaleMode.liter,
    sealedQty: 0,
    looseMl: 4000,
  );
  final stopped = sampleProduct(
    id: 3,
    brand: 'Valvoline',
    grade: '15W-40',
    stoppedAt: DateTime(2026, 8, 2),
  );
  final mohamed = sampleCustomer(phone: '01012345678');
  final hassan = sampleCustomer(id: 2, name: 'حسن علي', phone: '01198765432');
  final mahmoud = sampleCustomer(id: 3, name: 'محمود عبد الله');
  final short = sampleLine(product: castrol, unit: LineUnit.liter, qty: 6000);
  final clock = DateTime(2026, 11, 14, 15, 40, 12);

  late MockSalesRepository repository;
  late MockProductsRepository productsRepository;
  late NewSaleCubit cubit;
  late List<NewSaleStatus> statuses;

  setUpAll(() => registerFallbackValue(sampleSaleDraft()));

  setUp(() {
    repository = MockSalesRepository();
    productsRepository = MockProductsRepository();
    when(
      () => repository.getCustomers(),
    ).thenAnswer((_) async => Right([mohamed, hassan, mahmoud]));
    when(
      () => productsRepository.getAll(),
    ).thenAnswer((_) async => Right([mobil, castrol, stopped]));
    cubit = NewSaleCubit(
      repository: repository,
      productsRepository: productsRepository,
      now: () => clock,
    );
    statuses = [];
    cubit.stream.listen((state) => statuses.add(state.status));
  });

  tearDown(() => cubit.close());

  void typeName(String text) =>
      cubit.fieldChanged(SaleField.customerName, text);

  Future<void> settle() => Future<void>.delayed(Duration.zero);

  String phone() => cubit.state.text(SaleField.phone);

  test('start loads the customers and only the active products', () async {
    await cubit.start();

    expect(cubit.state.status, NewSaleStatus.editing);
    expect(cubit.state.customers, [mohamed, hassan, mahmoud]);
    expect(cubit.state.products, [mobil, castrol]);
  });

  test('a failed read stops the load, and a retry loads again', () async {
    when(
      () => repository.getCustomers(),
    ).thenAnswer((_) async => const Left(DatabaseFailure('x')));
    await cubit.start();

    expect(cubit.state.status, NewSaleStatus.loadFailed);
    expect(cubit.state.failure, isA<DatabaseFailure>());

    when(
      () => repository.getCustomers(),
    ).thenAnswer((_) async => Right([mohamed]));
    await cubit.start();
    await settle();

    expect(
      statuses,
      containsAllInOrder([
        NewSaleStatus.loadFailed,
        NewSaleStatus.loading,
        NewSaleStatus.editing,
      ]),
    );
    expect(cubit.state.failure, isNull);
  });

  test('a failed product read stops the load too', () async {
    when(
      () => productsRepository.getAll(),
    ).thenAnswer((_) async => const Left(DatabaseFailure('x')));

    await cubit.start();

    expect(cubit.state.status, NewSaleStatus.loadFailed);
    expect(cubit.state.failure, isA<DatabaseFailure>());
  });

  test(
    'a typed name matches a customer whatever the spacing or spelling',
    () async {
      await cubit.start();

      typeName(' محمد  فتحى ');
      expect(cubit.state.match, mohamed);

      typeName('محمد');
      expect(cubit.state.match, isNull);
    },
  );

  group('the phone a customer brings', () {
    setUp(() => cubit.start());

    test('typing their name fills an empty phone', () {
      typeName('محمد فتحي');

      expect((phone(), cubit.state.phoneFromMatch), ('01012345678', true));
    });

    test('a name that stops matching clears the phone it filled', () {
      typeName('محمد فتحي');
      typeName('محمد فتحي السيد');

      expect((phone(), cubit.state.phoneFromMatch), ('', false));
    });

    test('another customer brings their own phone, or none', () {
      typeName('محمد فتحي');
      typeName('حسن علي');

      expect((phone(), cubit.state.phoneFromMatch), ('01198765432', true));

      typeName('محمود عبد الله');

      expect((phone(), cubit.state.phoneFromMatch), ('', false));
    });

    test('the view writing the filled phone back keeps it from the match', () {
      typeName('محمد فتحي');
      cubit.fieldChanged(SaleField.phone, '01012345678');

      expect((phone(), cubit.state.phoneFromMatch), ('01012345678', true));

      typeName('حسن علي');

      expect((phone(), cubit.state.phoneFromMatch), ('01198765432', true));

      cubit.fieldChanged(SaleField.phone, '01198765432');
      typeName('كريم مصطفى');

      expect((phone(), cubit.state.phoneFromMatch), ('', false));
    });

    test('a phone the user typed is never replaced or cleared', () {
      cubit.fieldChanged(SaleField.phone, '01000000000');
      typeName('محمد فتحي');

      expect((phone(), cubit.state.phoneFromMatch), ('01000000000', false));

      cubit.fieldChanged(SaleField.phone, '');
      typeName('محمد');
      typeName('محمد فتحي');
      cubit.fieldChanged(SaleField.phone, '01011111111');
      typeName('كريم مصطفى');

      expect((phone(), cubit.state.phoneFromMatch), ('01011111111', false));
    });

    test(
      'a phone picked over the one a match filled survives the next name',
      () {
        typeName('محمد فتحي');
        cubit.fieldChanged(SaleField.phone, '01099999999');

        expect((phone(), cubit.state.phoneFromMatch), ('01099999999', false));

        typeName('حسن علي');

        expect((phone(), cubit.state.phoneFromMatch), ('01099999999', false));
      },
    );
  });

  test(
    'an empty sale asks for the name and a line, and saves nothing',
    () async {
      await cubit.start();

      await cubit.submit();

      expect(cubit.state.errors, {
        SaleField.customerName: FieldError.required,
        SaleField.lines: FieldError.required,
      });
      verifyNever(() => repository.add(any()));
    },
  );

  test('typing the name or adding a line clears its error', () async {
    await cubit.start();
    await cubit.submit();

    typeName('م');
    cubit.addLine(sampleLine(product: mobil));

    expect(cubit.state.errors, isEmpty);
  });

  test(
    'a deferred sale needs a plate and pays less than the total now',
    () async {
      await cubit.start();
      typeName('محمد فتحي');
      cubit
        ..addLine(sampleLine(product: mobil))
        ..paymentChanged(true);

      await cubit.submit();
      expect(cubit.state.errors, {SaleField.plate: FieldError.required});

      cubit
        ..fieldChanged(SaleField.plate, 'ن ص ق 7310')
        ..fieldChanged(SaleField.paidNow, '1,900');
      await cubit.submit();
      expect(cubit.state.errors, {SaleField.paidNow: FieldError.tooLarge});

      cubit.fieldChanged(SaleField.paidNow, '-5');
      await cubit.submit();
      expect(cubit.state.errors, {SaleField.paidNow: FieldError.invalidNumber});

      verifyNever(() => repository.add(any()));
    },
  );

  test(
    'a cash sale sends no phone, plate or payment, whatever was typed',
    () async {
      when(() => repository.add(any())).thenAnswer((_) async => const Right(1));
      await cubit.start();
      final line = sampleLine(product: mobil);
      typeName('  كريم مصطفى ');
      cubit
        ..addLine(line)
        ..paymentChanged(true)
        ..fieldChanged(SaleField.phone, '01000000000')
        ..fieldChanged(SaleField.plate, 'ن ص ق 7310')
        ..fieldChanged(SaleField.paidNow, '5000');
      await cubit.submit();
      expect(cubit.state.errors, {SaleField.paidNow: FieldError.tooLarge});

      cubit.paymentChanged(false);
      expect(cubit.state.errors, isEmpty);

      await cubit.submit();
      await settle();

      verify(
        () => repository.add(
          SaleDraft(
            customerName: 'كريم مصطفى',
            isDebt: false,
            paidNow: Money.zero,
            lines: [line],
            soldAt: clock,
          ),
        ),
      ).called(1);
      expect(
        statuses,
        containsAllInOrder([NewSaleStatus.inProgress, NewSaleStatus.saved]),
      );
    },
  );

  test(
    'a deferred sale sends the customer, the phone, the plate and the payment',
    () async {
      when(
        () => repository.add(any()),
      ).thenAnswer((_) async => const Right(1065));
      await cubit.start();
      final line = sampleLine(product: mobil);
      typeName('محمد فتحي');
      cubit
        ..addLine(line)
        ..paymentChanged(true)
        ..fieldChanged(SaleField.plate, ' ن ص ق 7310 ')
        ..fieldChanged(SaleField.paidNow, '1,000');

      await cubit.submit();

      verify(
        () => repository.add(
          SaleDraft(
            customerId: 1,
            customerName: 'محمد فتحي',
            phone: '01012345678',
            isDebt: true,
            plate: 'ن ص ق 7310',
            paidNow: const Money.pounds(1000),
            lines: [line],
            soldAt: clock,
          ),
        ),
      ).called(1);
      expect(cubit.state.status, NewSaleStatus.saved);
      expect(cubit.state.savedId, 1065);
    },
  );

  test(
    'a deferred sale with nothing paid and no phone sends zero and no phone',
    () async {
      when(() => repository.add(any())).thenAnswer((_) async => const Right(1));
      await cubit.start();
      final line = sampleLine(product: mobil);
      typeName('كريم مصطفى');
      cubit
        ..addLine(line)
        ..paymentChanged(true)
        ..fieldChanged(SaleField.plate, 'ن ص ق 7310');

      await cubit.submit();

      verify(
        () => repository.add(
          SaleDraft(
            customerName: 'كريم مصطفى',
            isDebt: true,
            plate: 'ن ص ق 7310',
            paidNow: Money.zero,
            lines: [line],
            soldAt: clock,
          ),
        ),
      ).called(1);
    },
  );

  test(
    'frame 03 adds up: 3,090, 3,190 at list prices, 100 saved, 2,090 left',
    () async {
      await cubit.start();
      cubit
        ..addLine(
          sampleLine(product: mobil, unitPrice: const Money.pounds(900)),
        )
        ..addLine(
          sampleLine(
            product: castrol,
            unit: LineUnit.liter,
            qty: 6000,
            listPrice: const Money.pounds(215),
          ),
        )
        ..confirmShortage()
        ..paymentChanged(true)
        ..fieldChanged(SaleField.paidNow, '1,000');

      final state = cubit.state;
      expect(
        (
          state.total,
          state.listTotal,
          state.saving,
          state.paidNow,
          state.remaining,
        ),
        (
          const Money.pounds(3090),
          const Money.pounds(3190),
          const Money.pounds(100),
          const Money.pounds(1000),
          const Money.pounds(2090),
        ),
      );
      expect(state.shortageAt(0), isNull);
      expect(
        state.shortageAt(1),
        isA<Shortage>().having(
          (shortage) =>
              (shortage.requested, shortage.available, shortage.after),
          'requested, available, after',
          (6000, 4000, -2000),
        ),
      );
    },
  );

  test(
    '3 L from 12 jerrycans and 2.5 L loose opens one and is no shortage',
    () async {
      await cubit.start();
      final line = sampleLine(product: mobil, unit: LineUnit.liter, qty: 3000);

      cubit.addLine(line);

      expect(cubit.state.lines, [line]);
      expect(cubit.state.status, NewSaleStatus.editing);
      expect(cubit.state.pending, isNull);
      expect(cubit.state.shortageAt(0), isNull);
    },
  );

  test('a line beyond the stock waits, and a confirmation adds it', () async {
    await cubit.start();

    cubit.addLine(short);

    expect(cubit.state.status, NewSaleStatus.confirmShortage);
    expect(cubit.state.pending, short);
    expect(cubit.state.pendingIndex, isNull);
    expect(cubit.state.pendingShortage?.after, -2000);
    expect(cubit.state.lines, isEmpty);

    cubit.confirmShortage();

    expect(cubit.state.lines, [short]);
    expect(cubit.state.status, NewSaleStatus.editing);
    expect(cubit.state.pending, isNull);
    expect(cubit.state.shortageAt(0), isNotNull);
  });

  test(
    'a used-oil line goes straight to the lines, whatever the quantity',
    () async {
      await cubit.start();
      final line = sampleLine(product: sampleUsedOil(), qty: 5);

      cubit.addLine(line);

      expect(cubit.state.lines, [line]);
      expect(cubit.state.status, NewSaleStatus.editing);
      expect(cubit.state.shortageAt(0), isNull);
    },
  );

  test('a cancelled shortage fires again for the same line', () async {
    await cubit.start();

    cubit
      ..addLine(short)
      ..cancelShortage();

    expect(cubit.state.status, NewSaleStatus.editing);
    expect(cubit.state.pending, isNull);
    expect(cubit.state.lines, isEmpty);

    cubit.addLine(short);
    await Future<void>.delayed(Duration.zero);

    expect(
      statuses.where((status) => status == NewSaleStatus.confirmShortage),
      hasLength(2),
    );
  });

  test('an edit is checked against the lines before it only', () async {
    await cubit.start();
    cubit
      ..addLine(sampleLine(product: mobil, qty: 10))
      ..addLine(sampleLine(product: mobil))
      ..updateLine(0, sampleLine(product: mobil, qty: 11));

    expect(cubit.state.status, NewSaleStatus.editing);
    expect(cubit.state.lines.first, sampleLine(product: mobil, qty: 11));
    expect(cubit.state.shortageAt(1), isNotNull);

    final more = sampleLine(product: mobil, qty: 3);
    cubit.updateLine(1, more);

    expect(cubit.state.status, NewSaleStatus.confirmShortage);
    expect((cubit.state.pending, cubit.state.pendingIndex), (more, 1));
    expect(cubit.state.lines[1], sampleLine(product: mobil));

    cubit.confirmShortage();

    expect(cubit.state.lines, [sampleLine(product: mobil, qty: 11), more]);
    expect(cubit.state.pendingIndex, isNull);
  });

  test('removing a line drops just that one', () async {
    await cubit.start();
    final litres = sampleLine(product: mobil, unit: LineUnit.liter, qty: 1000);

    cubit
      ..addLine(sampleLine(product: mobil))
      ..addLine(litres)
      ..removeLine(0);

    expect(cubit.state.lines, [litres]);
  });

  test('a second tap while saving, or after, saves one sale', () async {
    final saving = Completer<Either<Failure, int>>();
    when(() => repository.add(any())).thenAnswer((_) => saving.future);
    await cubit.start();
    typeName('محمد فتحي');
    cubit.addLine(sampleLine(product: mobil));

    final first = cubit.submit();
    await cubit.submit();
    saving.complete(const Right(1));
    await first;
    await cubit.submit();
    await settle();

    verify(() => repository.add(any())).called(1);
    expect(
      statuses,
      containsAllInOrder([NewSaleStatus.inProgress, NewSaleStatus.saved]),
    );
  });

  test(
    'a sale opened for another day is dated that day at the clock',
    () async {
      when(() => repository.add(any())).thenAnswer((_) async => const Right(1));
      final dated = NewSaleCubit(
        repository: repository,
        productsRepository: productsRepository,
        now: () => DateTime(2026, 11, 14, 15, 40, 12),
      );
      addTearDown(dated.close);
      await dated.start(day: DateTime(2026, 11, 12));
      dated
        ..fieldChanged(SaleField.customerName, 'محمد فتحي')
        ..addLine(sampleLine(product: mobil));

      await dated.submit();

      final draft =
          verify(() => repository.add(captureAny())).captured.single
              as SaleDraft;
      expect(draft.soldAt, DateTime(2026, 11, 12, 15, 40, 12));
    },
  );

  test('a sale opened for today is dated at the clock', () async {
    when(() => repository.add(any())).thenAnswer((_) async => const Right(1));
    await cubit.start();
    typeName('محمد فتحي');
    cubit.addLine(sampleLine(product: mobil));

    await cubit.submit();

    final draft =
        verify(() => repository.add(captureAny())).captured.single as SaleDraft;
    expect(draft.soldAt, clock);
  });

  test('saved arrives together with the id the database gave', () async {
    when(
      () => repository.add(any()),
    ).thenAnswer((_) async => const Right(1065));
    final savedIds = <int?>[];
    cubit.stream
        .where((state) => state.status == NewSaleStatus.saved)
        .listen((state) => savedIds.add(state.savedId));
    await cubit.start();
    typeName('محمد فتحي');
    cubit.addLine(sampleLine(product: mobil));
    expect(cubit.state.savedId, isNull);

    await cubit.submit();
    await settle();

    expect(savedIds, [1065]);
  });

  test(
    'a failed save keeps the input, and a second failure fires again',
    () async {
      when(
        () => repository.add(any()),
      ).thenAnswer((_) async => const Left(DatabaseFailure('x')));
      await cubit.start();
      final line = sampleLine(product: mobil);
      typeName('محمد فتحي');
      cubit.addLine(line);

      await cubit.submit();
      await cubit.submit();
      await settle();

      expect(
        statuses.where((status) => status == NewSaleStatus.failed),
        hasLength(2),
      );
      expect(cubit.state.failure, isA<DatabaseFailure>());
      expect(cubit.state.text(SaleField.customerName), 'محمد فتحي');
      expect(cubit.state.lines, [line]);
      expect(cubit.state.savedId, isNull);
    },
  );

  group('reminder', () {
    final shell = sampleProduct(
      id: 5,
      brand: 'Shell',
      grade: '10W-40',
      name: 'Shell Helix 10W-40',
    );
    late NewSaleCubit dated;

    final gear = sampleProduct(
      id: 7,
      brand: 'Valvoline',
      grade: '80W-90',
      name: 'Valvoline Gear 80W-90',
      sizeMl: 1000,
    );

    SaleLine litres(int ml) =>
        sampleLine(product: castrol, unit: LineUnit.liter, qty: ml);

    setUp(() async {
      when(() => repository.add(any())).thenAnswer((_) async => const Right(1));
      dated = NewSaleCubit(
        repository: repository,
        productsRepository: productsRepository,
        now: () => clock,
      );
      addTearDown(dated.close);
      await dated.start();
      dated.fieldChanged(SaleField.customerName, 'محمد فتحي');
    });

    Future<SaleDraft> submitted() async {
      await dated.submit();
      return verify(() => repository.add(captureAny())).captured.last
          as SaleDraft;
    }

    test('is off by default, with no reminder in the draft', () async {
      dated.addLine(sampleLine(product: mobil));

      expect(dated.state.pick(OilKind.engine).on, isFalse);
      expect(dated.state.remindOn(OilKind.engine), isNull);
      final draft = await submitted();
      expect(draft.visits.keys, [OilKind.engine]);
      expect(draft.remindOn, isEmpty);
    });

    test('on, it starts at the grade: 5W six months, 10W four, 20W three', () {
      dated
        ..reminderToggled(OilKind.engine, true)
        ..addLine(sampleLine(product: mobil));
      expect(dated.state.remindOn(OilKind.engine), DateTime(2027, 5, 14));

      dated.updateLine(0, sampleLine(product: shell));
      expect(dated.state.remindOn(OilKind.engine), DateTime(2027, 3, 14));

      dated.updateLine(0, litres(4000));
      expect(dated.state.remindOn(OilKind.engine), DateTime(2027, 2, 14));
    });

    test('a picked span stays when the lines change grade', () {
      dated
        ..reminderToggled(OilKind.engine, true)
        ..addLine(sampleLine(product: mobil))
        ..reminderSpanPicked(OilKind.engine, ReminderSpan.twoMonths)
        ..updateLine(0, sampleLine(product: shell));

      expect(dated.state.remindOn(OilKind.engine), DateTime(2027, 1, 14));
      expect(dated.state.activeSpan(OilKind.engine), ReminderSpan.twoMonths);
    });

    test('the switch, a span and a day move the pick', () {
      dated
        ..reminderToggled(OilKind.engine, true)
        ..addLine(sampleLine(product: mobil))
        ..reminderSpanPicked(OilKind.engine, ReminderSpan.twoWeeks)
        ..reminderDayPicked(OilKind.engine, DateTime(2027, 3, 20, 9, 30));

      expect(
        dated.state.pick(OilKind.engine),
        ReminderPick(
          on: true,
          span: ReminderSpan.twoWeeks,
          day: DateTime(2027, 3, 20),
        ),
      );
      expect(dated.state.remindOn(OilKind.engine), DateTime(2027, 3, 20));
    });

    test('losing the oil change drops the reminder from the draft', () async {
      dated
        ..reminderToggled(OilKind.engine, true)
        ..addLine(sampleLine(product: mobil))
        ..addLine(
          sampleLine(
            product: sampleProduct(id: 6, grade: '', brand: 'فلتر'),
          ),
        )
        ..removeLine(0);

      expect(dated.state.visits, isEmpty);
      expect(dated.state.remindOn(OilKind.engine), isNull);
      final draft = await submitted();
      expect(draft.visits, isEmpty);
      expect(draft.remindOn, isEmpty);
    });

    test('a back-dated sale counts from its own day', () async {
      final back = NewSaleCubit(
        repository: repository,
        productsRepository: productsRepository,
        now: () => DateTime(2026, 11, 14, 15, 40, 12),
      );
      addTearDown(back.close);
      await back.start(day: DateTime(2026, 11, 12, 18));
      back
        ..reminderToggled(OilKind.engine, true)
        ..addLine(sampleLine(product: shell));

      expect(back.state.saleDay, DateTime(2026, 11, 12));
      expect(back.state.remindOn(OilKind.engine), DateTime(2027, 3, 12));

      back.reminderSpanPicked(OilKind.engine, ReminderSpan.twoWeeks);

      expect(back.state.remindOn(OilKind.engine), DateTime(2026, 11, 26));
    });

    test('a 03 opened before midnight and saved after counts from the save '
        'day', () async {
      var clock = DateTime(2026, 11, 14, 23, 58);
      final overnight = NewSaleCubit(
        repository: repository,
        productsRepository: productsRepository,
        now: () => clock,
      );
      addTearDown(overnight.close);
      await overnight.start();
      overnight
        ..fieldChanged(SaleField.customerName, 'محمد فتحي')
        ..reminderToggled(OilKind.engine, true)
        ..addLine(sampleLine(product: mobil))
        ..reminderSpanPicked(OilKind.engine, ReminderSpan.twoWeeks);
      expect(overnight.state.remindOn(OilKind.engine), DateTime(2026, 11, 28));

      clock = DateTime(2026, 11, 15, 0, 2);
      await overnight.submit();

      final draft =
          verify(() => repository.add(captureAny())).captured.last as SaleDraft;
      expect(draft.remindOn, {OilKind.engine: DateTime(2026, 11, 29)});
      expect(overnight.state.saleDay, DateTime(2026, 11, 15));
    });

    test('a picked day the save reaches past midnight moves to the day after '
        'the sale', () async {
      var clock = DateTime(2026, 11, 14, 23, 58);
      final overnight = NewSaleCubit(
        repository: repository,
        productsRepository: productsRepository,
        now: () => clock,
      );
      addTearDown(overnight.close);
      await overnight.start();
      overnight
        ..fieldChanged(SaleField.customerName, 'محمد فتحي')
        ..reminderToggled(OilKind.engine, true)
        ..addLine(sampleLine(product: mobil))
        ..reminderDayPicked(OilKind.engine, DateTime(2026, 11, 15));

      clock = DateTime(2026, 11, 15, 0, 2);
      await overnight.submit();

      final draft =
          verify(() => repository.add(captureAny())).captured.last as SaleDraft;
      expect(draft.remindOn, {OilKind.engine: DateTime(2026, 11, 16)});
    });

    test('there is no date before the cubit has started', () {
      final fresh = NewSaleCubit(
        repository: repository,
        productsRepository: productsRepository,
      );
      addTearDown(fresh.close);
      fresh
        ..reminderToggled(OilKind.engine, true)
        ..addLine(sampleLine(product: mobil));

      expect(fresh.state.saleDay, isNull);
      expect(fresh.state.remindOn(OilKind.engine), isNull);
    });

    test(
      'the draft carries the typed phone on a cash sale with one set',
      () async {
        dated
          ..fieldChanged(SaleField.customerName, 'محمود عبد الله')
          ..fieldChanged(SaleField.phone, '01234567890')
          ..addLine(sampleLine(product: mobil))
          ..reminderToggled(OilKind.engine, true);

        final draft = await submitted();

        expect(draft.phone, '01234567890');
        expect(draft.remindOn, {OilKind.engine: DateTime(2027, 5, 14)});
      },
    );

    test(
      'a customer with a phone on file keeps it, whatever was typed before',
      () async {
        dated
          ..fieldChanged(SaleField.customerName, 'كريم مصطفى')
          ..fieldChanged(SaleField.phone, '01234567890')
          ..addLine(sampleLine(product: mobil))
          ..reminderToggled(OilKind.engine, true)
          ..fieldChanged(SaleField.customerName, 'محمد فتحي');

        expect(dated.state.match, mohamed);
        expect(dated.state.asksReminderPhone, isFalse);
        final draft = await submitted();

        expect(draft.customerId, mohamed.id);
        expect(draft.phone, isNull);
        expect(draft.remindOn, {OilKind.engine: DateTime(2027, 5, 14)});
      },
    );

    test('a customer with a phone on file is asked for none', () {
      dated
        ..addLine(sampleLine(product: mobil))
        ..reminderToggled(OilKind.engine, true);

      expect(dated.state.asksReminderPhone, isFalse);

      dated.fieldChanged(SaleField.customerName, 'محمود عبد الله');

      expect(dated.state.asksReminderPhone, isTrue);

      dated.paymentChanged(true);

      expect(dated.state.asksReminderPhone, isFalse);
    });

    test('a cash sale with the reminder off sends no phone', () async {
      dated
        ..fieldChanged(SaleField.customerName, 'محمود عبد الله')
        ..fieldChanged(SaleField.phone, '01234567890')
        ..addLine(sampleLine(product: mobil));

      expect((await submitted()).phone, isNull);
    });

    test('cash, آجل and cash again keeps the typed phone', () async {
      dated
        ..fieldChanged(SaleField.customerName, 'محمود عبد الله')
        ..addLine(sampleLine(product: mobil))
        ..reminderToggled(OilKind.engine, true)
        ..fieldChanged(SaleField.phone, '01234567890')
        ..paymentChanged(true)
        ..paymentChanged(false);

      expect(dated.state.text(SaleField.phone), '01234567890');
      expect((await submitted()).phone, '01234567890');
    });

    test('gear lines alone offer only a gearbox reminder, a year ahead once '
        'on', () {
      dated.addLine(sampleLine(product: gear));

      expect(dated.state.visits.keys, [OilKind.gearbox]);
      expect(dated.state.pick(OilKind.gearbox).on, isFalse);
      expect(dated.state.remindFrom(dated.state.saleDay), isEmpty);

      dated.reminderToggled(OilKind.gearbox, true);

      expect(dated.state.remindOn(OilKind.gearbox), DateTime(2027, 11, 14));
      expect(dated.state.activeSpan(OilKind.gearbox), ReminderSpan.year);
      expect(dated.state.remindOn(OilKind.engine), isNull);
      expect(dated.state.activeSpan(OilKind.engine), isNull);
    });

    test('engine and gear lines offer both, each off', () async {
      dated
        ..addLine(sampleLine(product: mobil))
        ..addLine(sampleLine(product: gear));

      expect(dated.state.visits.keys, [OilKind.engine, OilKind.gearbox]);
      expect(dated.state.pick(OilKind.engine).on, isFalse);
      expect(dated.state.pick(OilKind.gearbox).on, isFalse);
      expect(dated.state.remindFrom(dated.state.saleDay), isEmpty);
      final draft = await submitted();
      expect(draft.visits.keys, [OilKind.engine, OilKind.gearbox]);
      expect(draft.remindOn, isEmpty);
    });

    test('turning on one kind sends only that kind\'s date', () async {
      dated
        ..addLine(sampleLine(product: mobil))
        ..addLine(sampleLine(product: gear))
        ..reminderToggled(OilKind.gearbox, true);

      final draft = await submitted();

      expect(draft.remindOn, {OilKind.gearbox: DateTime(2027, 11, 14)});
    });

    test('both on sends both dates, each from its own default', () async {
      dated
        ..addLine(sampleLine(product: shell))
        ..addLine(sampleLine(product: gear))
        ..reminderToggled(OilKind.engine, true)
        ..reminderToggled(OilKind.gearbox, true);

      final draft = await submitted();

      expect(draft.remindOn, {
        OilKind.engine: DateTime(2027, 3, 14),
        OilKind.gearbox: DateTime(2027, 11, 14),
      });
    });

    test('a span or a day picked for one kind leaves the other alone', () {
      dated
        ..addLine(sampleLine(product: shell))
        ..addLine(sampleLine(product: gear))
        ..reminderToggled(OilKind.engine, true)
        ..reminderToggled(OilKind.gearbox, true)
        ..reminderSpanPicked(OilKind.engine, ReminderSpan.twoWeeks)
        ..reminderDayPicked(OilKind.gearbox, DateTime(2027, 6, 1, 10));

      expect(dated.state.remindOn(OilKind.engine), DateTime(2026, 11, 28));
      expect(dated.state.remindOn(OilKind.gearbox), DateTime(2027, 6, 1));
      expect(dated.state.activeSpan(OilKind.gearbox), isNull);
    });

    test('a kind whose lines go away leaves the draft', () async {
      dated
        ..addLine(sampleLine(product: shell))
        ..addLine(sampleLine(product: gear))
        ..reminderToggled(OilKind.engine, true)
        ..reminderToggled(OilKind.gearbox, true)
        ..removeLine(1);

      expect(dated.state.visits.keys, [OilKind.engine]);
      expect(dated.state.remindOn(OilKind.gearbox), isNull);
      final draft = await submitted();
      expect(draft.remindOn, {OilKind.engine: DateTime(2027, 3, 14)});
    });

    test('the phone is asked when either kind is on', () {
      dated
        ..fieldChanged(SaleField.customerName, 'محمود عبد الله')
        ..addLine(sampleLine(product: mobil))
        ..addLine(sampleLine(product: gear));

      expect(dated.state.asksReminderPhone, isFalse);

      dated.reminderToggled(OilKind.gearbox, true);

      expect(dated.state.asksReminderPhone, isTrue);

      dated
        ..reminderToggled(OilKind.gearbox, false)
        ..reminderToggled(OilKind.engine, true);

      expect(dated.state.asksReminderPhone, isTrue);

      dated.reminderToggled(OilKind.engine, false);

      expect(dated.state.asksReminderPhone, isFalse);
    });
  });
}
