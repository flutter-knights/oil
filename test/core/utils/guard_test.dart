import 'dart:async';

import 'package:dartz/dartz.dart';
import 'package:drift/drift.dart' show DriftWrappedException;
import 'package:flutter_test/flutter_test.dart';
import 'package:oil/core/error/failures.dart';
import 'package:oil/core/utils/guard.dart';
import 'package:sqlite3/common.dart' show SqliteException;

final _sqlite = SqliteException(
  extendedResultCode: 275,
  message: 'CHECK constraint failed',
);

Matcher _leftOf<T>() => isA<Left<Failure, int>>().having(
  (either) => either.fold((failure) => failure, (_) => null),
  'failure',
  isA<T>(),
);

void main() {
  test('database errors become a DatabaseFailure', () {
    expect(Failure.fromException(_sqlite), isA<DatabaseFailure>());
    expect(
      Failure.fromException(DriftWrappedException(message: 'x')),
      isA<DatabaseFailure>(),
    );
  });

  test('anything else stays an UnknownFailure', () {
    expect(Failure.fromException(StateError('x')), isA<UnknownFailure>());
  });

  test('guardStream wraps each event in a Right', () {
    expect(
      guardStream(() => Stream.fromIterable([1, 2])),
      emitsInOrder([
        const Right<Failure, int>(1),
        const Right<Failure, int>(2),
        emitsDone,
      ]),
    );
  });

  test('an error becomes a Left and the stream goes on', () {
    final source = StreamController<int>();
    final guarded = guardStream(() => source.stream);
    source
      ..add(1)
      ..addError(_sqlite)
      ..add(2)
      ..close();

    expect(
      guarded,
      emitsInOrder([
        const Right<Failure, int>(1),
        _leftOf<DatabaseFailure>(),
        const Right<Failure, int>(2),
        emitsDone,
      ]),
    );
  });

  test('a throw while opening the stream is one Left', () {
    expect(
      guardStream<int>(() => throw StateError('x')),
      emitsInOrder([_leftOf<UnknownFailure>(), emitsDone]),
    );
  });
}
