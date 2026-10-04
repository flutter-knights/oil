import 'package:dio/dio.dart';
import 'package:drift/drift.dart'
    show DriftWrappedException, InvalidDataException;
import 'package:drift/remote.dart' show DriftRemoteException;
import 'package:sqlite3/common.dart' show SqliteException;

import '../utils/dio_error_handler.dart';

abstract class Failure {
  final String message;
  const Failure(this.message);
  factory Failure.fromException(dynamic exception) {
    if (exception is DioException) return DioErrorHandler.handle(exception);
    if (exception is SqliteException ||
        exception is DriftRemoteException ||
        exception is DriftWrappedException ||
        exception is InvalidDataException) {
      return const DatabaseFailure('Database error.');
    }
    return UnknownFailure("Unexpected error occurred.");
  }
}

class ServerFailure extends Failure {
  const ServerFailure(super.message);
}

class NetworkFailure extends Failure {
  const NetworkFailure(super.message);
}

class TimeoutFailure extends Failure {
  const TimeoutFailure(super.message);
}

class BadRequestFailure extends Failure {
  const BadRequestFailure(super.message);
}

class UnauthorizedFailure extends Failure {
  const UnauthorizedFailure(super.message);
}

class NotFoundFailure extends Failure {
  const NotFoundFailure(super.message);
}

class UnknownFailure extends Failure {
  const UnknownFailure(super.message);
}

class CacheFailure extends Failure {
  const CacheFailure(super.message);
}

class PermissionDeniedFailure extends Failure {
  const PermissionDeniedFailure(super.message);
}

class PlatformNotSupportedFailure extends Failure {
  const PlatformNotSupportedFailure(super.message);
}

class UnknownNotificationFailure extends Failure {
  const UnknownNotificationFailure(super.message);
}

class DatabaseFailure extends Failure {
  const DatabaseFailure(super.message);
}
