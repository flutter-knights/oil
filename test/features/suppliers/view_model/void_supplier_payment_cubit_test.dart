import 'dart:async';

import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:oil/core/error/failures.dart';
import 'package:oil/features/suppliers/view_model/void_supplier_payment_cubit.dart';
import 'package:oil/features/suppliers/view_model/void_supplier_state.dart';

import '../../../support/suppliers.dart';

void main() {
  late MockSuppliersRepository repository;
  late VoidSupplierPaymentCubit cubit;
  late List<VoidSupplierStatus> statuses;

  setUp(() {
    repository = MockSuppliersRepository();
    cubit = VoidSupplierPaymentCubit(repository: repository);
    statuses = [];
    cubit.stream.listen((state) => statuses.add(state.status));
  });

  tearDown(() => cubit.close());

  test('confirm voids once and ends voided', () async {
    when(
      () => repository.voidPayment(7),
    ).thenAnswer((_) async => const Right(unit));

    await cubit.confirm(7);
    await Future<void>.delayed(Duration.zero);

    expect(statuses, [
      VoidSupplierStatus.inProgress,
      VoidSupplierStatus.voided,
    ]);
    expect(cubit.state.isBusy, isTrue);
    verify(() => repository.voidPayment(7)).called(1);
  });

  test('a second confirm while busy is ignored', () async {
    final voiding = Completer<Either<Failure, Unit>>();
    when(() => repository.voidPayment(7)).thenAnswer((_) => voiding.future);

    final first = cubit.confirm(7);
    await cubit.confirm(7);
    voiding.complete(const Right(unit));
    await first;

    verify(() => repository.voidPayment(7)).called(1);
  });

  test('a failure ends failed with it', () async {
    when(
      () => repository.voidPayment(7),
    ).thenAnswer((_) async => const Left(DatabaseFailure('x')));

    await cubit.confirm(7);

    expect(cubit.state.status, VoidSupplierStatus.failed);
    expect(cubit.state.failure, const DatabaseFailure('x'));
    expect(cubit.state.isBusy, isFalse);
  });
}
