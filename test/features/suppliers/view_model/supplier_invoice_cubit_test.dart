import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:oil/core/error/field_error.dart';
import 'package:oil/core/utils/money.dart';
import 'package:oil/features/suppliers/model/supplier_drafts.dart';
import 'package:oil/features/suppliers/view_model/supplier_invoice_cubit.dart';
import 'package:oil/features/suppliers/view_model/supplier_invoice_state.dart';

import '../../../support/suppliers.dart';

void main() {
  late MockSuppliersRepository repository;
  late SupplierInvoiceCubit cubit;

  setUpAll(
    () => registerFallbackValue(
      SupplierInvoiceDraft(
        supplierId: 0,
        createdAt: DateTime(2026),
        total: Money.zero,
      ),
    ),
  );

  setUp(() {
    repository = MockSuppliersRepository();
    when(
      () => repository.addInvoice(any()),
    ).thenAnswer((_) async => const Right(4));
    cubit = SupplierInvoiceCubit(
      repository: repository,
      now: () => DateTime(2026, 12, 13, 15, 20, 5),
    );
    cubit.start(sampleSupplierAccount().supplier);
  });

  tearDown(() => cubit.close());

  SupplierInvoiceDraft saved() =>
      verify(() => repository.addInvoice(captureAny())).captured.single
          as SupplierInvoiceDraft;

  test('the total is required and must be above 0', () async {
    await cubit.submit();

    expect(cubit.state.errors[SupplierInvoiceField.total], FieldError.required);

    cubit.fieldChanged(SupplierInvoiceField.total, '0');
    await cubit.submit();

    expect(
      cubit.state.errors[SupplierInvoiceField.total],
      FieldError.invalidNumber,
    );
    expect(cubit.state.total, isNull);
    verifyNever(() => repository.addInvoice(any()));
  });

  test('paid-now above the total is aboveTotal on paid-now', () async {
    cubit.fieldChanged(SupplierInvoiceField.total, '32,000');
    cubit.fieldChanged(SupplierInvoiceField.paidNow, '32,001');

    await cubit.submit();

    expect(cubit.state.errors, {
      SupplierInvoiceField.paidNow: FieldError.aboveTotal,
    });
    expect(cubit.state.left, isNull);
    verifyNever(() => repository.addInvoice(any()));
  });

  test('blank paid-now saves as zero', () async {
    cubit.fieldChanged(SupplierInvoiceField.total, '32,000');

    await cubit.submit();

    expect(
      saved(),
      SupplierInvoiceDraft(
        supplierId: 3,
        createdAt: DateTime(2026, 12, 13, 15, 20, 5),
        total: const Money.pounds(32000),
      ),
    );
    expect(cubit.state.status, SupplierInvoiceStatus.saved);
    expect(cubit.state.isBusy, isTrue);
  });

  test('left is the total minus paid-now', () async {
    cubit.fieldChanged(SupplierInvoiceField.total, '32,000');
    cubit.fieldChanged(SupplierInvoiceField.paidNow, '12,000');

    expect(cubit.state.left, const Money.pounds(20000));

    await cubit.submit();

    expect(saved().paidNow, const Money.pounds(12000));
  });

  test('a back-dated day saves at that day\'s clock', () async {
    expect(cubit.state.day, DateTime(2026, 12, 13));

    cubit.dayChanged(DateTime(2026, 12, 10, 9));
    cubit.fieldChanged(SupplierInvoiceField.total, '5000');
    await cubit.submit();

    expect(saved().createdAt, DateTime(2026, 12, 10, 15, 20, 5));
  });

  test('a day after today is ignored', () {
    expect(cubit.today, DateTime(2026, 12, 13));

    cubit.dayChanged(DateTime(2026, 12, 14));

    expect(cubit.state.day, DateTime(2026, 12, 13));
  });
}
