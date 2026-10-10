import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:googleapis/drive/v3.dart'
    show ApiRequestError, DetailedApiRequestError;
import 'package:http/http.dart' show ClientException;
import 'package:oil/core/error/failures.dart';

void main() {
  test('a failure a data source throws passes through', () {
    const failure = InvalidBackupFailure('Not a copy.');

    expect(Failure.fromException(failure), same(failure));
  });

  test('a dismissed picker or consent is a CancelledFailure', () {
    expect(
      Failure.fromException(
        const GoogleSignInException(code: GoogleSignInExceptionCode.canceled),
      ),
      isA<CancelledFailure>(),
    );
    expect(
      Failure.fromException(
        const GoogleSignInException(
          code: GoogleSignInExceptionCode.unknownError,
          description: 'SDK reported an exception: 16: Cancelled by user.',
        ),
      ),
      isA<CancelledFailure>(),
    );
  });

  test('any other authorization error is an UnauthorizedFailure', () {
    expect(
      Failure.fromException(
        const GoogleSignInException(
          code: GoogleSignInExceptionCode.unknownError,
          description: 'SDK reported an exception: 7: Network error.',
        ),
      ),
      isA<UnauthorizedFailure>(),
    );
    expect(
      Failure.fromException(
        const GoogleSignInException(
          code: GoogleSignInExceptionCode.unknownError,
          description: 'Authorization failed: 16: Cancelled.',
        ),
      ),
      isA<UnauthorizedFailure>(),
    );
    expect(
      Failure.fromException(
        const GoogleSignInException(
          code: GoogleSignInExceptionCode.uiUnavailable,
        ),
      ),
      isA<UnauthorizedFailure>(),
    );
  });

  test('Drive refusing the token is an UnauthorizedFailure', () {
    expect(
      Failure.fromException(
        DetailedApiRequestError(401, 'Invalid Credentials'),
      ),
      isA<UnauthorizedFailure>(),
    );
  });

  test('any other Drive error is a ServerFailure', () {
    expect(
      Failure.fromException(DetailedApiRequestError(500, 'Backend Error')),
      isA<ServerFailure>(),
    );
    expect(
      Failure.fromException(DetailedApiRequestError(403, 'Storage quota')),
      isA<ServerFailure>(),
    );
    expect(
      Failure.fromException(ApiRequestError('Unable to read the response.')),
      isA<ServerFailure>(),
    );
  });

  test('a request that never answers is a TimeoutFailure', () {
    expect(
      Failure.fromException(TimeoutException('No answer.')),
      isA<TimeoutFailure>(),
    );
  });

  test('a network that cannot reach Drive is a NetworkFailure', () {
    expect(
      Failure.fromException(const SocketException('Failed host lookup.')),
      isA<NetworkFailure>(),
    );
    expect(
      Failure.fromException(const HandshakeException('Bad certificate.')),
      isA<NetworkFailure>(),
    );
    expect(
      Failure.fromException(ClientException('Connection closed.')),
      isA<NetworkFailure>(),
    );
  });
}
