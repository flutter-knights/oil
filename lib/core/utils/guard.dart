import 'dart:async';

import 'package:dartz/dartz.dart';
import '../error/failures.dart';

/// Guard function that wraps async operations and converts exceptions to Failures.
///
/// This utility function provides a clean way to handle errors in repositories
/// by automatically catching exceptions and converting them to appropriate Failure types.
///
/// Example usage:
/// ```dart
/// @override
/// Future<Either<Failure, User>> getUser() {
///   return guard(() async {
///     final user = await remoteDataSource.fetchUser();
///     return user;
///   });
/// }
/// ```
Future<Either<Failure, T>> guard<T>(Future<T> Function() action) async {
  try {
    return Right(await action());
  } catch (e) {
    return Left(Failure.fromException(e));
  }
}

Stream<Either<Failure, T>> guardStream<T>(Stream<T> Function() source) {
  try {
    return source().transform(
      StreamTransformer<T, Either<Failure, T>>.fromHandlers(
        handleData: (data, sink) => sink.add(Right(data)),
        handleError: (error, _, sink) =>
            sink.add(Left(Failure.fromException(error))),
      ),
    );
  } catch (e) {
    return Stream.value(Left(Failure.fromException(e)));
  }
}
