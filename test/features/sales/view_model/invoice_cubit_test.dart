import 'dart:async';

import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:oil/core/error/failures.dart';
import 'package:oil/features/sales/model/invoice.dart';
import 'package:oil/features/sales/view_model/invoice_cubit.dart';
import 'package:oil/features/sales/view_model/invoice_state.dart';

import '../../../support/sales.dart';

final _invoice = sampleInvoice();

void main() {
  late MockSalesRepository repository;
  late InvoiceCubit cubit;
  late List<InvoiceState> states;

  setUp(() {
    repository = MockSalesRepository();
    cubit = InvoiceCubit(repository: repository);
    states = [];
    cubit.stream.listen(states.add);
  });

  tearDown(() => cubit.close());

  Future<void> settle() => Future<void>.delayed(Duration.zero);

  void answer(Either<Failure, Invoice> result) =>
      when(() => repository.getInvoice(1065)).thenAnswer((_) async => result);

  test('starts loading, then shows the invoice it read', () async {
    answer(Right(_invoice));
    expect(cubit.state, const InvoiceLoading());

    await cubit.load(1065);
    await settle();

    expect(states, [const InvoiceLoading(), InvoiceLoaded(invoice: _invoice)]);
    verify(() => repository.getInvoice(1065)).called(1);
  });

  test('a failed read shows the failure', () async {
    answer(const Left(DatabaseFailure('x')));

    await cubit.load(1065);

    expect(cubit.state, const InvoiceError(failure: DatabaseFailure('x')));
  });

  test('retry loads again from the error', () async {
    answer(const Left(DatabaseFailure('x')));
    await cubit.load(1065);
    answer(Right(_invoice));

    await cubit.load(1065);
    await settle();

    expect(states, [
      const InvoiceLoading(),
      const InvoiceError(failure: DatabaseFailure('x')),
      const InvoiceLoading(),
      InvoiceLoaded(invoice: _invoice),
    ]);
  });

  test('a read that lands after close emits nothing', () async {
    final read = Completer<Either<Failure, Invoice>>();
    when(() => repository.getInvoice(1065)).thenAnswer((_) => read.future);

    final loading = cubit.load(1065);
    await cubit.close();
    read.complete(Right(_invoice));
    await loading;

    expect(states, [const InvoiceLoading()]);
    expect(cubit.state, const InvoiceLoading());
  });

  test('refresh keeps the invoice until the new one lands', () async {
    answer(Right(_invoice));
    await cubit.load(1065);
    await settle();
    final updated = sampleInvoice(remindOn: DateTime(2027, 1, 25));
    answer(Right(updated));
    states.clear();

    await cubit.refresh(1065);
    await settle();

    expect(states, [InvoiceLoaded(invoice: updated)]);
  });

  test('a failed refresh shows the failure', () async {
    answer(Right(_invoice));
    await cubit.load(1065);
    answer(const Left(DatabaseFailure('x')));
    await settle();
    states.clear();

    await cubit.refresh(1065);
    await settle();

    expect(states, [const InvoiceError(failure: DatabaseFailure('x'))]);
  });
}
