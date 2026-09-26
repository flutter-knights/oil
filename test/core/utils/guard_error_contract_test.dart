import 'package:dartz/dartz.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:oil/core/error/failures.dart';
import 'package:oil/core/utils/guard.dart';

DioException badRequestWith(dynamic body) {
  final options = RequestOptions(path: '/x');
  return DioException(
    requestOptions: options,
    type: DioExceptionType.badResponse,
    response: Response(requestOptions: options, statusCode: 400, data: body),
  );
}

void main() {
  group('guard holds the Either contract on malformed 400 bodies', () {
    final bodies = <String, dynamic>{
      'null body': null,
      'plain text body': '<html>bad request</html>',
      'list body': ['a'],
      'non-string message': {
        'message': {
          'email': ['taken'],
        },
      },
    };

    bodies.forEach((name, body) {
      test('returns Left, never throws, for a $name', () async {
        final result = await guard<int>(() async => throw badRequestWith(body));

        expect(result, isA<Left<Failure, int>>());
        result.fold(
          (failure) => expect(failure.message, isNotEmpty),
          (_) => fail('expected a Failure'),
        );
      });
    });

    test('still surfaces a well-formed message', () async {
      final result = await guard<int>(
        () async => throw badRequestWith({'message': 'Plate already used'}),
      );

      result.fold(
        (failure) => expect(failure.message, 'Plate already used'),
        (_) => fail('expected a Failure'),
      );
    });
  });
}
