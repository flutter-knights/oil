import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:oil/core/error/failures.dart';
import 'package:oil/core/error/field_error.dart';
import 'package:oil/core/utils/money.dart';
import 'package:oil/features/suppliers/model/supplier_drafts.dart';
import 'package:oil/features/suppliers/view_model/new_supplier_cubit.dart';
import 'package:oil/features/suppliers/view_model/new_supplier_state.dart';

import '../../../support/suppliers.dart';

void main() {
  late MockSuppliersRepository repository;
  late NewSupplierCubit cubit;

  setUpAll(
    () => registerFallbackValue(
      SupplierDraft(name: '', owedSince: DateTime(2026)),
    ),
  );

  setUp(() {
    repository = MockSuppliersRepository();
    when(
      () => repository.addSupplier(any()),
    ).thenAnswer((_) async => const Right(9));
    cubit = NewSupplierCubit(
      repository: repository,
      now: () => DateTime(2026, 12, 13, 15, 20),
    );
    cubit.start(['شركة النيل']);
  });

  tearDown(() => cubit.close());

  test('a blank name is required', () async {
    cubit.fieldChanged(NewSupplierField.name, '   ');

    await cubit.submit();

    expect(cubit.state.errors[NewSupplierField.name], FieldError.required);
    expect(cubit.state.status, NewSupplierStatus.editing);
    verifyNever(() => repository.addSupplier(any()));

    cubit.fieldChanged(NewSupplierField.name, 'ش');

    expect(cubit.state.errors, isEmpty);
  });

  test('a name that folds to an existing one is a duplicate', () async {
    cubit.fieldChanged(NewSupplierField.name, ' شركه  النيل ');

    await cubit.submit();

    expect(
      cubit.state.errors[NewSupplierField.name],
      FieldError.duplicateSupplier,
    );
    verifyNever(() => repository.addSupplier(any()));
  });

  test('saves the trimmed name, a null phone and no opening', () async {
    cubit.fieldChanged(NewSupplierField.name, '  شركة الأمل ');
    cubit.fieldChanged(NewSupplierField.phone, '  ');

    await cubit.submit();

    verify(
      () => repository.addSupplier(
        SupplierDraft(name: 'شركة الأمل', owedSince: DateTime(2026, 12, 13)),
      ),
    ).called(1);
    expect(cubit.state.status, NewSupplierStatus.saved);
    expect(cubit.state.savedId, 9);
    expect(cubit.state.isBusy, isTrue);
  });

  test('an opening amount saves with its day', () async {
    cubit.fieldChanged(NewSupplierField.name, 'شركة الأمل');
    cubit.fieldChanged(NewSupplierField.phone, ' 01001234567 ');
    cubit.fieldChanged(NewSupplierField.opening, '25,000');
    cubit.owedSinceChanged(DateTime(2026, 9, 1, 14));

    await cubit.submit();

    verify(
      () => repository.addSupplier(
        SupplierDraft(
          name: 'شركة الأمل',
          phone: '01001234567',
          opening: const Money.pounds(25000),
          owedSince: DateTime(2026, 9, 1),
        ),
      ),
    ).called(1);
  });

  test('an opening of 0 is invalid', () async {
    cubit.fieldChanged(NewSupplierField.name, 'شركة الأمل');
    cubit.fieldChanged(NewSupplierField.opening, '0');

    await cubit.submit();

    expect(
      cubit.state.errors[NewSupplierField.opening],
      FieldError.invalidNumber,
    );
    verifyNever(() => repository.addSupplier(any()));
  });

  test('a day after today is ignored', () {
    expect(cubit.today, DateTime(2026, 12, 13));
    expect(cubit.state.owedSince, DateTime(2026, 12, 13));

    cubit.owedSinceChanged(DateTime(2026, 12, 14));

    expect(cubit.state.owedSince, DateTime(2026, 12, 13));
  });

  test('a failed save keeps the form and the failure', () async {
    when(
      () => repository.addSupplier(any()),
    ).thenAnswer((_) async => const Left(DatabaseFailure('x')));
    cubit.fieldChanged(NewSupplierField.name, 'شركة الأمل');

    await cubit.submit();

    expect(cubit.state.status, NewSupplierStatus.failed);
    expect(cubit.state.failure, const DatabaseFailure('x'));
    expect(cubit.state.text(NewSupplierField.name), 'شركة الأمل');
    expect(cubit.state.isBusy, isFalse);
  });
}
