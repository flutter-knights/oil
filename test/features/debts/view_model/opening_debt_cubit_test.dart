import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:oil/core/error/failures.dart';
import 'package:oil/core/error/field_error.dart';
import 'package:oil/core/utils/money.dart';
import 'package:oil/features/debts/view_model/opening_debt_cubit.dart';
import 'package:oil/features/debts/view_model/opening_debt_state.dart';
import 'package:oil/features/sales/model/opening_debt_draft.dart';

import '../../../support/sales.dart';

void main() {
  late MockSalesRepository repository;
  late OpeningDebtCubit cubit;

  setUpAll(
    () => registerFallbackValue(
      OpeningDebtDraft(
        customerName: '',
        amount: Money.zero,
        owedSince: DateTime(2026),
      ),
    ),
  );

  setUp(() {
    repository = MockSalesRepository();
    when(() => repository.getCustomers()).thenAnswer(
      (_) async => Right([sampleCustomer(id: 4, phone: '01012345678')]),
    );
    when(
      () => repository.addOpeningDebt(any()),
    ).thenAnswer((_) async => const Right(4));
    cubit = OpeningDebtCubit(
      repository: repository,
      now: () => DateTime(2026, 11, 14, 15, 40, 12),
    );
  });

  tearDown(() => cubit.close());

  OpeningDebtDraft saved() =>
      verify(() => repository.addOpeningDebt(captureAny())).captured.single
          as OpeningDebtDraft;

  test('starts on today with the customers loaded', () async {
    await cubit.start();

    expect(cubit.state.status, OpeningDebtStatus.editing);
    expect(cubit.state.owedSince, DateTime(2026, 11, 14));
    expect(cubit.state.customers, hasLength(1));
  });

  test('a failed read can be retried', () async {
    when(
      () => repository.getCustomers(),
    ).thenAnswer((_) async => const Left(DatabaseFailure('down')));

    await cubit.start();
    expect(cubit.state.status, OpeningDebtStatus.loadFailed);

    when(
      () => repository.getCustomers(),
    ).thenAnswer((_) async => Right([sampleCustomer(id: 4)]));
    await cubit.start();

    expect(cubit.state.status, OpeningDebtStatus.editing);
    expect(cubit.state.customers, hasLength(1));
  });

  test(
    'a debt left on a day that has since passed is saved as today',
    () async {
      var clock = DateTime(2026, 11, 14, 23, 59);
      final late = OpeningDebtCubit(repository: repository, now: () => clock);
      addTearDown(late.close);
      await late.start();
      late
        ..fieldChanged(OpeningDebtField.customerName, 'حسن علي')
        ..fieldChanged(OpeningDebtField.amount, '800');
      clock = DateTime(2026, 11, 13, 12);

      await late.submit();

      expect(saved().owedSince, DateTime(2026, 11, 13));
    },
  );

  test(
    'the name and the amount are required, and the amount above 0',
    () async {
      await cubit.start();

      await cubit.submit();
      expect(cubit.state.errors, {
        OpeningDebtField.customerName: FieldError.required,
        OpeningDebtField.amount: FieldError.required,
      });

      cubit
        ..fieldChanged(OpeningDebtField.customerName, 'حسن علي')
        ..fieldChanged(OpeningDebtField.amount, '0');
      await cubit.submit();
      expect(cubit.state.errors, {
        OpeningDebtField.amount: FieldError.invalidNumber,
      });
      verifyNever(() => repository.addOpeningDebt(any()));
    },
  );

  test('a saved customer is matched by name and brings their phone', () async {
    await cubit.start();
    cubit
      ..fieldChanged(OpeningDebtField.customerName, 'محمد فتحي')
      ..fieldChanged(OpeningDebtField.amount, '1,500');

    expect(cubit.state.text(OpeningDebtField.phone), '01012345678');
    await cubit.submit();

    final draft = saved();
    expect(draft.customerId, 4);
    expect(draft.amount, const Money.pounds(1500));
    expect(draft.plate, isNull);
    expect(cubit.state.status, OpeningDebtStatus.saved);
    expect(cubit.state.savedCustomerId, 4);
  });

  test('a new customer is saved by name, on the date picked', () async {
    await cubit.start();
    cubit
      ..fieldChanged(OpeningDebtField.customerName, 'حسن علي')
      ..fieldChanged(OpeningDebtField.plate, 'ن ص ق 7310')
      ..fieldChanged(OpeningDebtField.amount, '800')
      ..owedSinceChanged(DateTime(2026, 3, 2));

    await cubit.submit();

    final draft = saved();
    expect(draft.customerId, isNull);
    expect(draft.customerName, 'حسن علي');
    expect(draft.plate, 'ن ص ق 7310');
    expect(draft.owedSince, DateTime(2026, 3, 2));
  });

  test('a date after today is refused', () async {
    await cubit.start();

    cubit.owedSinceChanged(DateTime(2026, 11, 15));

    expect(cubit.state.owedSince, DateTime(2026, 11, 14));
  });

  test('a failed save reports the failure and keeps the form', () async {
    when(
      () => repository.addOpeningDebt(any()),
    ).thenAnswer((_) async => const Left(DatabaseFailure('down')));
    await cubit.start();
    cubit
      ..fieldChanged(OpeningDebtField.customerName, 'حسن علي')
      ..fieldChanged(OpeningDebtField.amount, '800');

    await cubit.submit();

    expect(cubit.state.status, OpeningDebtStatus.failed);
    expect(cubit.state.text(OpeningDebtField.amount), '800');
  });
}
