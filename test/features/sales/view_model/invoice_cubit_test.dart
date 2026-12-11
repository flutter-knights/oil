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

  test('names the next oil change from the clock it was given', () async {
    final oilChange = sampleInvoice(lines: [sampleInvoiceLine(qty: 1)]);
    when(
      () => repository.getInvoice(1065),
    ).thenAnswer((_) async => Right(oilChange));
    final clocked = InvoiceCubit(
      repository: repository,
      now: () => DateTime(2026, 9, 26),
    );
    addTearDown(clocked.close);

    await clocked.load(1065);

    expect(
      clocked.state,
      InvoiceLoaded(
        invoice: oilChange,
        nextChange: DateTime(2027, 3, 25, 15, 40),
      ),
    );
  });

  test('an invoice with no engine oil has no next change', () async {
    answer(Right(_invoice));

    await cubit.load(1065);

    expect((cubit.state as InvoiceLoaded).nextChange, isNull);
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
}
