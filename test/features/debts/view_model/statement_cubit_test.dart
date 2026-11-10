import 'dart:async';

import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:oil/core/error/failures.dart';
import 'package:oil/core/utils/money.dart';
import 'package:oil/features/debts/model/statement.dart';
import 'package:oil/features/debts/view_model/statement_cubit.dart';
import 'package:oil/features/debts/view_model/statement_state.dart';
import 'package:oil/features/sales/model/invoice.dart';

import '../../../support/debts.dart';
import '../../../support/sales.dart';

void main() {
  late MockDebtsRepository repository;
  late MockSalesRepository sales;
  late StreamController<Either<Failure, Statement>> statement;
  late DateTime clock;
  late StatementCubit cubit;
  late List<StatementState> states;

  setUp(() {
    repository = MockDebtsRepository();
    sales = MockSalesRepository();
    statement = StreamController();
    when(
      () => repository.watchStatement(12),
    ).thenAnswer((_) => statement.stream);
    clock = DateTime(2026, 9, 25, 15, 40);
    cubit = StatementCubit(
      repository: repository,
      sales: sales,
      now: () => clock,
    );
    states = [];
    cubit.stream.listen(states.add);
  });

  tearDown(() async {
    await cubit.close();
    await statement.close();
  });

  Future<void> settle() => Future<void>.delayed(Duration.zero);

  test('starts loading, then shows the statement dated by the clock', () async {
    expect(cubit.state, const StatementLoading());

    cubit.watch(12);
    statement.add(Right(sampleStatement()));
    await settle();

    expect(states, [
      StatementLoaded(statement: sampleStatement(), today: sampleToday),
    ]);
    verify(() => repository.watchStatement(12)).called(1);
  });

  test('a failing stream shows the error', () async {
    cubit.watch(12);
    statement.add(const Left(DatabaseFailure('x')));
    await settle();

    expect(states, [const StatementError(failure: DatabaseFailure('x'))]);
  });

  test('a later statement replaces the error on the same stream', () async {
    cubit.watch(12);
    statement.add(const Left(DatabaseFailure('x')));
    statement.add(Right(sampleStatement()));
    await settle();

    expect(states, [
      const StatementError(failure: DatabaseFailure('x')),
      StatementLoaded(statement: sampleStatement(), today: sampleToday),
    ]);
  });

  test('each emission reads the clock, so a later one moves today', () async {
    cubit.watch(12);
    statement.add(Right(sampleStatement()));
    await settle();

    clock = DateTime(2026, 9, 26, 0, 5);
    final paidOff = sampleStatement(open: const []);
    statement.add(Right(paidOff));
    await settle();

    expect(
      states.last,
      StatementLoaded(statement: paidOff, today: DateTime(2026, 9, 26)),
    );
  });

  test('retry swaps the subscription and drops the old stream', () async {
    final retried = StreamController<Either<Failure, Statement>>();
    addTearDown(retried.close);
    cubit.watch(12);
    statement.add(const Left(DatabaseFailure('x')));
    await settle();
    when(() => repository.watchStatement(12)).thenAnswer((_) => retried.stream);

    cubit.watch(12);
    retried.add(Right(sampleStatement()));
    await settle();

    expect(statement.hasListener, isFalse);
    expect(states, [
      const StatementError(failure: DatabaseFailure('x')),
      StatementLoaded(statement: sampleStatement(), today: sampleToday),
    ]);
  });

  test('close cancels the subscription', () async {
    cubit.watch(12);
    await cubit.close();

    expect(statement.hasListener, isFalse);
  });

  group('send', () {
    Either<Failure, Invoice> invoiceFor(Invocation call) =>
        Right(sampleInvoice(id: call.positionalArguments.first as int));

    Future<void> load([Statement? value]) async {
      cubit.watch(12);
      statement.add(Right(value ?? sampleStatement()));
      await settle();
      states.clear();
    }

    List<StatementSend> sends() =>
        states.map((state) => (state as StatementLoaded).send).toList();

    test(
      'open: emits inProgress then ready with the open invoices, in order',
      () async {
        when(
          () => sales.getInvoice(any()),
        ).thenAnswer((call) async => invoiceFor(call));
        await load();

        await cubit.send(full: false);
        await settle();

        expect(sends(), [StatementSend.inProgress, StatementSend.ready]);
        final ready = states.last as StatementLoaded;
        expect(ready.full, isFalse);
        expect(ready.invoices.map((invoice) => invoice.id), [1042, 1057]);
        verifyInOrder([
          () => sales.getInvoice(1042),
          () => sales.getInvoice(1057),
        ]);
      },
    );

    test('full: reads every invoice oldest first', () async {
      when(
        () => sales.getInvoice(any()),
      ).thenAnswer((call) async => invoiceFor(call));
      final paidOff = sampleDebtInvoice(
        id: 1001,
        createdAt: DateTime(2026, 9, 10),
        paid: const Money.pounds(500),
      );
      await load(sampleStatement(paidOff: [paidOff]));

      await cubit.send(full: true);
      await settle();

      final ready = states.last as StatementLoaded;
      expect(ready.full, isTrue);
      expect(ready.invoices.map((invoice) => invoice.id), [1001, 1042, 1057]);
      verifyInOrder([
        () => sales.getInvoice(1001),
        () => sales.getInvoice(1042),
        () => sales.getInvoice(1057),
      ]);
    });

    test('one car: reads only that plate\'s open invoices', () async {
      when(
        () => sales.getInvoice(any()),
      ).thenAnswer((call) async => invoiceFor(call));
      await load();

      await cubit.send(full: true, plate: 'ط م ر 441');
      await settle();

      final ready = states.last as StatementLoaded;
      expect((ready.full, ready.plate), (false, 'ط م ر 441'));
      expect(ready.invoices.map((invoice) => invoice.id), [1057]);
      verifyNever(() => sales.getInvoice(1042));

      cubit.done();
      expect((cubit.state as StatementLoaded).plate, isNull);
    });

    test('failure: a Left emits failed and reads no further', () async {
      when(
        () => sales.getInvoice(1042),
      ).thenAnswer((_) async => const Left(DatabaseFailure('x')));
      await load();

      await cubit.send(full: false);
      await settle();

      expect(sends(), [StatementSend.inProgress, StatementSend.failed]);
      expect(
        (states.last as StatementLoaded).sendFailure,
        const DatabaseFailure('x'),
      );
      verify(() => sales.getInvoice(1042)).called(1);
      verifyNever(() => sales.getInvoice(1057));
    });

    test('a second send while in progress reads nothing more', () async {
      final gates = <Completer<Either<Failure, Invoice>>>[];
      when(() => sales.getInvoice(any())).thenAnswer((_) {
        final completer = Completer<Either<Failure, Invoice>>();
        gates.add(completer);
        return completer.future;
      });
      await load();

      final first = cubit.send(full: false);
      await settle();
      expect(gates, hasLength(1));
      clearInteractions(sales);

      await cubit.send(full: false);
      await settle();

      expect(gates, hasLength(1));
      verifyNever(() => sales.getInvoice(any()));

      gates[0].complete(invoiceFor(Invocation.method(#getInvoice, [1042])));
      await settle();
      gates[1].complete(invoiceFor(Invocation.method(#getInvoice, [1057])));
      await settle();
      await first;
    });

    test('a send while already ready does nothing', () async {
      when(
        () => sales.getInvoice(any()),
      ).thenAnswer((call) async => invoiceFor(call));
      await load();
      await cubit.send(full: false);
      await settle();
      states.clear();
      clearInteractions(sales);

      await cubit.send(full: false);
      await settle();

      expect(states, isEmpty);
      verifyNever(() => sales.getInvoice(any()));
    });

    test('done returns to idle with no invoices or failure', () async {
      when(
        () => sales.getInvoice(any()),
      ).thenAnswer((call) async => invoiceFor(call));
      await load();
      await cubit.send(full: false);
      await settle();
      states.clear();

      cubit.done();
      await settle();

      final idle = states.single as StatementLoaded;
      expect(idle.send, StatementSend.idle);
      expect(idle.invoices, isEmpty);
      expect(idle.sendFailure, isNull);
    });

    test(
      'a statement emission mid-send keeps the send and still reaches ready',
      () async {
        final gates = <Completer<Either<Failure, Invoice>>>[];
        when(() => sales.getInvoice(any())).thenAnswer((_) {
          final completer = Completer<Either<Failure, Invoice>>();
          gates.add(completer);
          return completer.future;
        });
        await load();

        final sending = cubit.send(full: true);
        await settle();
        expect(gates, hasLength(1));

        statement.add(Right(sampleStatement()));
        await settle();
        final mid = states.last as StatementLoaded;
        expect(mid.send, StatementSend.inProgress);
        expect(mid.full, isTrue);

        gates[0].complete(invoiceFor(Invocation.method(#getInvoice, [1042])));
        await settle();
        expect(gates, hasLength(2));
        gates[1].complete(invoiceFor(Invocation.method(#getInvoice, [1057])));
        await settle();
        await sending;

        final ready = states.last as StatementLoaded;
        expect(ready.send, StatementSend.ready);
        expect(ready.invoices.map((invoice) => invoice.id), [1042, 1057]);
      },
    );

    test('after close, a send emits nothing', () async {
      when(
        () => sales.getInvoice(any()),
      ).thenAnswer((call) async => invoiceFor(call));
      await load();
      await cubit.close();

      await cubit.send(full: false);
      await settle();

      expect(states, isEmpty);
    });
  });
}
