import 'dart:async';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:drift/drift.dart'
    show DriftWrappedException, InvalidDataException;
import 'package:google_sign_in/google_sign_in.dart'
    show GoogleSignInException, GoogleSignInExceptionCode;
import 'package:googleapis/drive/v3.dart'
    show ApiRequestError, DetailedApiRequestError;
import 'package:http/http.dart' show ClientException;
import 'package:sqlite3/common.dart' show SqliteException;

import '../utils/dio_error_handler.dart';

abstract class Failure {
  final String message;
  const Failure(this.message);
  factory Failure.fromException(dynamic exception) {
    if (exception is Failure) return exception;
    if (exception is DioException) return DioErrorHandler.handle(exception);
    if (exception is SqliteException ||
        exception is DriftWrappedException ||
        exception is InvalidDataException) {
      return const DatabaseFailure('Database error.');
    }
    if (exception is GoogleSignInException) {
      return exception.code == GoogleSignInExceptionCode.canceled ||
              (exception.description ?? '').startsWith(
                'SDK reported an exception: 16:',
              )
          ? const CancelledFailure('Authorization cancelled.')
          : const UnauthorizedFailure('Google authorization failed.');
    }
    if (exception is DetailedApiRequestError && exception.status == 401) {
      return const UnauthorizedFailure('Drive refused the token.');
    }
    if (exception is ApiRequestError) {
      return const ServerFailure('Drive error.');
    }
    if (exception is TimeoutException) {
      return const TimeoutFailure('Drive timed out.');
    }
    if (exception is SocketException ||
        exception is TlsException ||
        exception is ClientException) {
      return const NetworkFailure('No internet connection.');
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

class CancelledFailure extends Failure {
  const CancelledFailure(super.message);
}

class IncompatibleBackupFailure extends Failure {
  const IncompatibleBackupFailure(super.message);
}

class InvalidBackupFailure extends Failure {
  const InvalidBackupFailure(super.message);
}

class InvoiceClosedFailure extends Failure {
  const InvoiceClosedFailure(super.message);
}
