import 'dart:async';

import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:oil/core/error/failures.dart';
import 'package:oil/core/utils/money.dart';
import 'package:oil/features/suppliers/model/supplier_account.dart';
import 'package:oil/features/suppliers/view_model/suppliers_cubit.dart';
import 'package:oil/features/suppliers/view_model/suppliers_state.dart';

import '../../../support/suppliers.dart';

final _owing = sampleSupplierAccount();
final _settled = sampleSupplierAccount(
  supplier: sampleSupplier(id: 4, name: 'مصنع الدلتا', phone: null),
  open: const [],
  paidOff: [
    sampleSupplierInvoice(
      id: 9,
      total: const Money.pounds(500),
      paid: const Money.pounds(500),
    ),
  ],
  payments: const [],
);

void main() {
  late MockSuppliersRepository repository;
  late List<StreamController<Either<Failure, List<SupplierAccount>>>> opened;
  late SuppliersCubit cubit;
  late List<SuppliersState> states;

  setUp(() {
    repository = MockSuppliersRepository();
    opened = [];
    when(() => repository.watchAccounts()).thenAnswer((_) {
      final controller =
          StreamController<Either<Failure, List<SupplierAccount>>>();
      opened.add(controller);
      return controller.stream;
    });
    cubit = SuppliersCubit(repository: repository);
    states = [];
    cubit.stream.listen(states.add);
  });

  tearDown(() async {
    await cubit.close();
    for (final controller in opened) {
      await controller.close();
    }
  });

  Future<void> deliver(Either<Failure, List<SupplierAccount>> result) async {
    opened.last.add(result);
    await Future<void>.delayed(Duration.zero);
  }

  test('emits loaded with the total and the count still owed', () async {
    expect(cubit.state, const SuppliersLoading());

    cubit.watch();
    await deliver(Right([_owing, _settled]));

    expect(states, [
      SuppliersLoaded(accounts: [_owing, _settled]),
    ]);
    final loaded = cubit.state as SuppliersLoaded;
    expect(loaded.total, const Money.pounds(32000));
    expect(loaded.owing, 1);
    expect(loaded.names, ['شركة النيل لتوزيع الزيوت', 'مصنع الدلتا']);
  });

  test('a failure emits error, and watching again recovers', () async {
    cubit.watch();
    await deliver(const Left(DatabaseFailure('x')));
    final failed = opened.single;

    expect(cubit.state, const SuppliersError(failure: DatabaseFailure('x')));

    cubit.watch();

    expect(failed.hasListener, isFalse);
    await deliver(Right([_owing]));
    expect(cubit.state, SuppliersLoaded(accounts: [_owing]));
  });

  test('close cancels the subscription', () async {
    cubit.watch();
    await cubit.close();

    expect(opened.single.hasListener, isFalse);
  });
}
