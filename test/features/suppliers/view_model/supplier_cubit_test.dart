import 'dart:async';

import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:oil/core/error/failures.dart';
import 'package:oil/features/suppliers/model/supplier_account.dart';
import 'package:oil/features/suppliers/view_model/supplier_cubit.dart';
import 'package:oil/features/suppliers/view_model/supplier_state.dart';

import '../../../support/suppliers.dart';

void main() {
  late MockSuppliersRepository repository;
  late List<StreamController<Either<Failure, SupplierAccount>>> opened;
  late DateTime clock;
  late SupplierCubit cubit;
  late List<SupplierState> states;

  setUp(() {
    repository = MockSuppliersRepository();
    opened = [];
    clock = DateTime(2026, 12, 13, 15);
    when(() => repository.watchAccount(3)).thenAnswer((_) {
      final controller = StreamController<Either<Failure, SupplierAccount>>();
      opened.add(controller);
      return controller.stream;
    });
    cubit = SupplierCubit(repository: repository, now: () => clock);
    states = [];
    cubit.stream.listen(states.add);
  });

  tearDown(() async {
    await cubit.close();
    for (final controller in opened) {
      await controller.close();
    }
  });

  Future<void> deliver(Either<Failure, SupplierAccount> result) async {
    opened.last.add(result);
    await Future<void>.delayed(Duration.zero);
  }

  test('the page emits the account with today at midnight', () async {
    expect(cubit.state, const SupplierLoading());

    cubit.watch(3);
    await deliver(Right(sampleSupplierAccount()));

    expect(states, [
      SupplierLoaded(
        account: sampleSupplierAccount(),
        today: DateTime(2026, 12, 13),
      ),
    ]);
  });

  test('each emission reads the clock, so a later one moves today', () async {
    cubit.watch(3);
    await deliver(Right(sampleSupplierAccount()));

    clock = DateTime(2026, 12, 14, 0, 5);
    await deliver(Right(paidOffOpening));

    expect(
      cubit.state,
      SupplierLoaded(account: paidOffOpening, today: DateTime(2026, 12, 14)),
    );
  });

  test('a failure emits error, and watching again recovers', () async {
    cubit.watch(3);
    await deliver(const Left(DatabaseFailure('x')));
    final failed = opened.single;

    expect(cubit.state, const SupplierError(failure: DatabaseFailure('x')));

    cubit.watch(3);

    expect(failed.hasListener, isFalse);
    await deliver(Right(sampleSupplierAccount()));
    expect(
      cubit.state,
      SupplierLoaded(
        account: sampleSupplierAccount(),
        today: DateTime(2026, 12, 13),
      ),
    );
  });

  test('close cancels the subscription', () async {
    cubit.watch(3);
    await cubit.close();

    expect(opened.single.hasListener, isFalse);
  });
}
