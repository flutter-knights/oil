import 'dart:async';

import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:oil/core/error/failures.dart';
import 'package:oil/features/debts/model/statement.dart';
import 'package:oil/features/debts/view_model/statement_cubit.dart';
import 'package:oil/features/debts/view_model/statement_state.dart';

import '../../../support/debts.dart';

void main() {
  late MockDebtsRepository repository;
  late StreamController<Either<Failure, Statement>> statement;
  late DateTime clock;
  late StatementCubit cubit;
  late List<StatementState> states;

  setUp(() {
    repository = MockDebtsRepository();
    statement = StreamController();
    when(
      () => repository.watchStatement(12),
    ).thenAnswer((_) => statement.stream);
    clock = DateTime(2026, 9, 25, 15, 40);
    cubit = StatementCubit(repository: repository, now: () => clock);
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
}
