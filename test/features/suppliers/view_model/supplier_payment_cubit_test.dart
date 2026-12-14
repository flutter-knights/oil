import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:oil/core/error/field_error.dart';
import 'package:oil/core/utils/money.dart';
import 'package:oil/features/suppliers/model/supplier_payment.dart';
import 'package:oil/features/suppliers/view_model/supplier_payment_cubit.dart';
import 'package:oil/features/suppliers/view_model/supplier_payment_state.dart';

import '../../../support/suppliers.dart';

void main() {
  late MockSuppliersRepository repository;
  late SupplierPaymentCubit cubit;

  setUpAll(() => registerFallbackValue(Money.zero));

  setUp(() {
    repository = MockSuppliersRepository();
    when(
      () => repository.addPayment(any(), any()),
    ).thenAnswer((_) async => const Right(unit));
    cubit = SupplierPaymentCubit(repository: repository);
    cubit.start(sampleSupplierAccount());
  });

  tearDown(() => cubit.close());

  test('the preview splits oldest first', () {
    cubit.amountChanged('10,000');

    expect(cubit.state.shares, [
      SupplierShare(
        invoiceId: 1,
        invoiceAt: DateTime(2026, 9, 1),
        isOpening: true,
        amount: const Money.pounds(7000),
      ),
      SupplierShare(
        invoiceId: 2,
        invoiceAt: DateTime(2026, 9, 10, 10),
        amount: const Money.pounds(3000),
      ),
    ]);
    expect(cubit.state.after, const Money.pounds(22000));
  });

  test('above what is owed is aboveOwed and saves nothing', () async {
    cubit.amountChanged('32,001');

    expect(cubit.state.shares, isEmpty);

    await cubit.submit();

    expect(cubit.state.error, FieldError.aboveOwed);
    expect(cubit.state.status, SupplierPaymentStatus.editing);
    verifyNever(() => repository.addPayment(any(), any()));
  });

  test('a blank or zero amount is refused', () async {
    await cubit.submit();

    expect(cubit.state.error, FieldError.required);

    cubit.amountChanged('0');
    await cubit.submit();

    expect(cubit.state.error, FieldError.invalidNumber);
    verifyNever(() => repository.addPayment(any(), any()));
  });

  test('a valid amount saves through addPayment', () async {
    cubit.amountChanged('32,000');

    await cubit.submit();

    verify(() => repository.addPayment(3, const Money.pounds(32000))).called(1);
    expect(cubit.state.status, SupplierPaymentStatus.saved);
    expect(cubit.state.isBusy, isTrue);
  });
}
