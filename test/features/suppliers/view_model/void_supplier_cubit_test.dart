import 'dart:async';

import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:oil/core/error/failures.dart';
import 'package:oil/features/suppliers/data/suppliers_repository.dart';
import 'package:oil/features/suppliers/view_model/void_supplier_cubit.dart';
import 'package:oil/features/suppliers/view_model/void_supplier_state.dart';

import '../../../support/suppliers.dart';

void main() {
  late MockSuppliersRepository repository;
  late VoidSupplierCubit cubit;
  late List<VoidSupplierStatus> statuses;

  setUp(() {
    repository = MockSuppliersRepository();
    cubit = VoidSupplierCubit(repository: repository);
    statuses = [];
    cubit.stream.listen((state) => statuses.add(state.status));
  });

  tearDown(() => cubit.close());

  final cases =
      <
        String,
        (
          Future<Either<Failure, Unit>> Function(
            SuppliersRepository repository,
          ),
          Future<void> Function(VoidSupplierCubit cubit),
        )
      >{
        'invoice': (
          (repository) => repository.voidInvoice(7),
          (cubit) => cubit.voidInvoice(7),
        ),
        'payment': (
          (repository) => repository.voidPayment(7),
          (cubit) => cubit.voidPayment(7),
        ),
      };

  for (final MapEntry(key: name, value: (call, confirm)) in cases.entries) {
    group(name, () {
      test('voids once and ends voided', () async {
        when(() => call(repository)).thenAnswer((_) async => const Right(unit));

        await confirm(cubit);
        await Future<void>.delayed(Duration.zero);

        expect(statuses, [
          VoidSupplierStatus.inProgress,
          VoidSupplierStatus.voided,
        ]);
        expect(cubit.state.isBusy, isTrue);
        verify(() => call(repository)).called(1);
      });

      test('a second confirm while busy is ignored', () async {
        final voiding = Completer<Either<Failure, Unit>>();
        when(() => call(repository)).thenAnswer((_) => voiding.future);

        final first = confirm(cubit);
        await confirm(cubit);
        voiding.complete(const Right(unit));
        await first;

        verify(() => call(repository)).called(1);
      });

      test('a failure ends failed with it', () async {
        when(
          () => call(repository),
        ).thenAnswer((_) async => const Left(DatabaseFailure('x')));

        await confirm(cubit);

        expect(cubit.state.status, VoidSupplierStatus.failed);
        expect(cubit.state.failure, const DatabaseFailure('x'));
        expect(cubit.state.isBusy, isFalse);
      });
    });
  }
}
