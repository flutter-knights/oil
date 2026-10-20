import 'dart:async';

import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:oil/core/error/failures.dart';
import 'package:oil/core/utils/money.dart';
import 'package:oil/features/debts/data/debts_local_data_source.dart';
import 'package:oil/features/debts/data/debts_repository.dart';
import 'package:oil/features/debts/model/statement.dart';
import 'package:sqlite3/common.dart' show SqliteException;

import '../../../support/debts.dart';

class _MockSource extends Mock implements DebtsLocalDataSource {}

final _sqlite = SqliteException(
  extendedResultCode: 787,
  message: 'FOREIGN KEY constraint failed',
);

Matcher _failed<T, F extends Failure>() => isA<Left<Failure, T>>().having(
  (left) => left.fold((failure) => failure, (_) => null),
  'failure',
  isA<F>(),
);

void main() {
  late _MockSource source;
  late DebtsRepository repository;

  setUp(() {
    source = _MockSource();
    repository = DebtsRepository(local: source);
  });

  test(
    'watchDebtors passes debtors, turns errors into Lefts and stays open',
    () {
      final debtors = [sampleStatement()];
      final rows = StreamController<List<Statement>>();
      when(() => source.watchDebtors()).thenAnswer((_) => rows.stream);
      final guarded = repository.watchDebtors();
      rows
        ..add(debtors)
        ..addError(_sqlite)
        ..add(debtors)
        ..close();

      expect(
        guarded,
        emitsInOrder([
          Right<Failure, List<Statement>>(debtors),
          _failed<List<Statement>, DatabaseFailure>(),
          Right<Failure, List<Statement>>(debtors),
          emitsDone,
        ]),
      );
    },
  );

  test(
    'watchStatement turns an unknown id into an UnknownFailure and stays open',
    () {
      final statement = sampleStatement();
      final rows = StreamController<Statement>();
      when(() => source.watchStatement(12)).thenAnswer((_) => rows.stream);
      final guarded = repository.watchStatement(12);
      rows
        ..addError(StateError('No element'))
        ..add(statement)
        ..close();

      expect(
        guarded,
        emitsInOrder([
          _failed<Statement, UnknownFailure>(),
          Right<Failure, Statement>(statement),
          emitsDone,
        ]),
      );
    },
  );

  test('getStatements returns every statement or a failure', () async {
    final statements = [sampleStatement()];
    when(() => source.getStatements()).thenAnswer((_) async => statements);

    expect(
      await repository.getStatements(),
      Right<Failure, List<Statement>>(statements),
    );

    when(() => source.getStatements()).thenThrow(_sqlite);

    expect(
      await repository.getStatements(),
      _failed<List<Statement>, DatabaseFailure>(),
    );
  });

  test('addCollection returns the closed ids or a failure', () async {
    const amount = Money.pounds(1000);
    final closed = [1042];
    when(
      () => source.addCollection(12, amount),
    ).thenAnswer((_) async => closed);

    expect(
      await repository.addCollection(12, amount),
      Right<Failure, List<int>>(closed),
    );

    when(() => source.addCollection(12, amount)).thenThrow(_sqlite);

    expect(
      await repository.addCollection(12, amount),
      _failed<List<int>, DatabaseFailure>(),
    );

    when(() => source.addCollection(12, amount)).thenThrow(ArgumentError());

    expect(
      await repository.addCollection(12, amount),
      _failed<List<int>, UnknownFailure>(),
    );
  });

  test('a directed addCollection passes the saleId or a failure', () async {
    const amount = Money.pounds(300);
    final closed = [1042];
    when(
      () => source.addCollection(12, amount, saleId: 1042),
    ).thenAnswer((_) async => closed);

    expect(
      await repository.addCollection(12, amount, saleId: 1042),
      Right<Failure, List<int>>(closed),
    );

    when(
      () => source.addCollection(12, amount, saleId: 1042),
    ).thenThrow(const InvoiceClosedFailure('closed'));

    expect(
      await repository.addCollection(12, amount, saleId: 1042),
      _failed<List<int>, InvoiceClosedFailure>(),
    );
  });

  test('voidCollection returns unit or a failure', () async {
    when(() => source.voidCollection(7)).thenAnswer((_) async {});

    expect(await repository.voidCollection(7), Right<Failure, Unit>(unit));

    when(() => source.voidCollection(7)).thenThrow(_sqlite);

    expect(
      await repository.voidCollection(7),
      _failed<Unit, DatabaseFailure>(),
    );
  });
}
