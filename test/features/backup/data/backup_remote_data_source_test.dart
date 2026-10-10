import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:googleapis/drive/v3.dart' as drive;
import 'package:http/http.dart' as http;
import 'package:intl/date_symbol_data_local.dart';
import 'package:mocktail/mocktail.dart';
import 'package:oil/core/error/failures.dart';
import 'package:oil/core/utils/app_format.dart';
import 'package:oil/features/backup/data/backup_remote_data_source.dart';
import 'package:oil/features/backup/model/backup_copy.dart';

import '../../../support/backup.dart';

const _session =
    'https://www.googleapis.com/upload/drive/v3/files?uploadType=resumable&upload_id=session-1';

http.StreamedResponse _json(Object body, {int status = 200}) =>
    http.StreamedResponse(
      Stream.value(utf8.encode(jsonEncode(body))),
      status,
      headers: {'content-type': 'application/json; charset=UTF-8'},
    );

http.StreamedResponse _empty(
  int status, {
  Map<String, String> headers = const {},
}) => http.StreamedResponse(const Stream.empty(), status, headers: headers);

http.StreamedResponse _media(Stream<List<int>> bytes) => http.StreamedResponse(
  bytes,
  200,
  headers: {'content-type': 'application/octet-stream'},
);

http.StreamedResponse _refused() => _json({
  'error': {'code': 401, 'message': 'Invalid Credentials'},
}, status: 401);

Map<String, Object> _file(String id, DateTime createdTime, int size) => {
  'id': id,
  'createdTime': createdTime.toIso8601String(),
  'size': '$size',
};

List<String?> _tokens(RecordingClient client) => [
  for (final request in client.requests) request.headers['authorization'],
];

void main() {
  late MockGoogleSignIn signIn;
  late MockAuthorizationClient authorization;
  late MockConnectivity connectivity;
  late Directory directory;

  setUpAll(() => initializeDateFormatting());

  setUp(() {
    signIn = MockGoogleSignIn();
    authorization = MockAuthorizationClient();
    connectivity = MockConnectivity();
    directory = Directory.systemTemp.createTempSync('oil_remote_');
    when(() => signIn.initialize()).thenAnswer((_) async {});
    when(() => signIn.authorizationClient).thenReturn(authorization);
    when(() => authorization.authorizationForScopes(any())).thenAnswer(
      (_) async =>
          const GoogleSignInClientAuthorization(accessToken: 'token-1'),
    );
    when(
      () => authorization.clearAuthorizationToken(
        accessToken: any(named: 'accessToken'),
      ),
    ).thenAnswer((_) async {});
    when(
      () => connectivity.checkConnectivity(),
    ).thenAnswer((_) async => [ConnectivityResult.wifi]);
  });
  tearDown(() => directory.deleteSync(recursive: true));

  BackupRemoteDataSource source(RecordingClient client) =>
      BackupRemoteDataSource(
        signIn: signIn,
        connectivity: connectivity,
        httpClient: () => client,
        requestTimeout: const Duration(milliseconds: 200),
      );

  RecordingClient listing(List<Map<String, Object>> files) =>
      RecordingClient((_) async => _json({'files': files}));

  test('asks only for the hidden app folder', () {
    expect(BackupRemoteDataSource.scopes, [
      'https://www.googleapis.com/auth/drive.appdata',
    ]);
  });

  test('initializes Google sign-in once, on the first call', () async {
    final remote = source(listing([]));

    verifyNever(() => signIn.initialize());

    await remote.copies(interactive: false);
    await remote.copies(interactive: false);

    verify(() => signIn.initialize()).called(1);
  });

  test('no network fails before any authorization or request', () async {
    when(
      () => connectivity.checkConnectivity(),
    ).thenAnswer((_) async => [ConnectivityResult.none]);
    final client = listing([]);

    await expectLater(
      source(client).copies(interactive: true),
      throwsA(isA<NetworkFailure>()),
    );
    verifyNever(() => signIn.initialize());
    verifyNever(() => authorization.authorizationForScopes(any()));
    verifyNever(() => authorization.authorizeScopes(any()));
    expect(client.requests, isEmpty);
  });

  test('a silent call the user must approve fails without a prompt', () async {
    when(
      () => authorization.authorizationForScopes(any()),
    ).thenAnswer((_) async => null);
    final client = listing([]);

    await expectLater(
      source(client).copies(interactive: false),
      throwsA(isA<UnauthorizedFailure>()),
    );
    verifyNever(() => authorization.authorizeScopes(any()));
    expect(client.requests, isEmpty);
  });

  test('a tapped call prompts when the silent one cannot answer', () async {
    when(
      () => authorization.authorizationForScopes(any()),
    ).thenAnswer((_) async => null);
    when(() => authorization.authorizeScopes(any())).thenAnswer(
      (_) async =>
          const GoogleSignInClientAuthorization(accessToken: 'token-2'),
    );
    final client = listing([]);

    expect(await source(client).copies(interactive: true), isEmpty);
    verify(
      () => authorization.authorizeScopes(BackupRemoteDataSource.scopes),
    ).called(1);
    expect(_tokens(client), ['Bearer token-2']);
  });

  test('a tapped upload prompts when the silent one cannot answer, and '
      'sends every request with the prompted token', () async {
    when(
      () => authorization.authorizationForScopes(any()),
    ).thenAnswer((_) async => null);
    when(() => authorization.authorizeScopes(any())).thenAnswer(
      (_) async =>
          const GoogleSignInClientAuthorization(accessToken: 'token-2'),
    );
    final file = File('${directory.path}/snapshot.sqlite')
      ..writeAsBytesSync([1, 2, 3]);
    final client = RecordingClient(
      (request) async => request.method == 'POST'
          ? _empty(200, headers: {'location': _session})
          : _json(_file('copy-9', DateTime.utc(2026, 10, 10, 9, 14), 3)),
    );

    final copy = await source(
      client,
    ).upload(file, schemaVersion: 1, interactive: true);

    expect(copy.id, 'copy-9');
    verify(
      () => authorization.authorizeScopes(BackupRemoteDataSource.scopes),
    ).called(1);
    expect(
      [for (final request in client.requests) request.method],
      ['POST', 'PUT'],
    );
    expect(_tokens(client), ['Bearer token-2', 'Bearer token-2']);
  });

  test('prune and download never prompt', () async {
    when(
      () => authorization.authorizationForScopes(any()),
    ).thenAnswer((_) async => null);
    final client = listing([]);
    final remote = source(client);

    await expectLater(
      remote.prune(keep: 3),
      throwsA(isA<UnauthorizedFailure>()),
    );
    await expectLater(
      remote.download(sampleCopy(), File('${directory.path}/copy.sqlite')),
      throwsA(isA<UnauthorizedFailure>()),
    );
    verifyNever(() => authorization.authorizeScopes(any()));
    expect(client.requests, isEmpty);
  });

  test(
    'upload starts a resumable session, then sends 1 MB chunks with 308 between',
    () async {
      final bytes = List.generate(1572864, (index) => index % 251);
      final file = File('${directory.path}/snapshot.sqlite')
        ..writeAsBytesSync(bytes);
      final client = RecordingClient(
        (request) async => switch (request.method) {
          'POST' => _empty(200, headers: {'location': _session}),
          _ when request.headers['content-range']!.startsWith('bytes 0-') =>
            _empty(308),
          _ => _json(
            _file('copy-9', DateTime.utc(2026, 10, 10, 9, 14), 1572864),
          ),
        },
      );
      final before = DateTime.now();

      final copy = await source(
        client,
      ).upload(file, schemaVersion: 1, interactive: false);

      final after = DateTime.now();
      expect(
        copy,
        BackupCopy(
          id: 'copy-9',
          createdAt: DateTime.utc(2026, 10, 10, 9, 14).toLocal(),
          size: 1572864,
        ),
      );
      expect(
        [for (final request in client.requests) request.method],
        ['POST', 'PUT', 'PUT'],
      );
      final [start, first, last] = client.requests;
      expect(start.url.path, '/resumable/upload/drive/v3/files');
      expect(start.url.queryParameters, {
        'uploadType': 'resumable',
        'fields': 'id,createdTime,size',
        'alt': 'json',
      });
      expect(start.headers['x-upload-content-type'], 'application/vnd.sqlite3');
      expect(start.headers['x-upload-content-length'], '1572864');
      expect(jsonDecode(start.body), {
        'name': anyOf(
          'oil_${AppFormat.fileStamp(before)}.sqlite',
          'oil_${AppFormat.fileStamp(after)}.sqlite',
        ),
        'parents': ['appDataFolder'],
        'appProperties': {'schemaVersion': '1'},
      });
      expect(
        [first.url, first.headers['content-range']],
        [Uri.parse(_session), 'bytes 0-1048575/1572864'],
      );
      expect(
        [last.url, last.headers['content-range']],
        [Uri.parse(_session), 'bytes 1048576-1572863/1572864'],
      );
      expect([...first.bodyBytes, ...last.bodyBytes], bytes);
      expect(_tokens(client), List.filled(3, 'Bearer token-1'));
      expect(client.closes, 1);
    },
  );

  test('copies lists the app folder newest first, in local time', () async {
    final client = listing([
      _file('copy-2', DateTime.utc(2026, 10, 10, 9, 14), 8192),
      _file('copy-1', DateTime.utc(2026, 10, 9, 21), 4096),
    ]);

    final copies = await source(client).copies(interactive: false);

    expect(copies, [
      BackupCopy(
        id: 'copy-2',
        createdAt: DateTime.utc(2026, 10, 10, 9, 14).toLocal(),
        size: 8192,
      ),
      BackupCopy(
        id: 'copy-1',
        createdAt: DateTime.utc(2026, 10, 9, 21).toLocal(),
        size: 4096,
      ),
    ]);
    expect(copies.first.createdAt.isUtc, isFalse);
    final request = client.requests.single;
    expect(request.method, 'GET');
    expect(request.url.path, '/drive/v3/files');
    expect(request.url.queryParameters, {
      'spaces': 'appDataFolder',
      'orderBy': 'createdTime desc',
      'fields': 'files(id,createdTime,size)',
      'alt': 'json',
    });
    expect(_tokens(client), ['Bearer token-1']);
    expect(client.closes, 1);
  });

  test('prune keeps the newest three and deletes the rest', () async {
    final files = [
      for (var index = 1; index <= 5; index++)
        _file('copy-$index', DateTime.utc(2026, 10, 11 - index), 4096),
    ];
    final client = RecordingClient(
      (request) async =>
          request.method == 'GET' ? _json({'files': files}) : _empty(204),
    );

    await source(client).prune(keep: 3);

    expect(
      [
        for (final request in client.requests)
          '${request.method} ${request.url.path}',
      ],
      [
        'GET /drive/v3/files',
        'DELETE /drive/v3/files/copy-4',
        'DELETE /drive/v3/files/copy-5',
      ],
    );
    expect(_tokens(client), List.filled(3, 'Bearer token-1'));
    expect(client.closes, 1);
  });

  test('prune deletes nothing with three copies', () async {
    final client = listing([
      for (var index = 1; index <= 3; index++)
        _file('copy-$index', DateTime.utc(2026, 10, 11 - index), 4096),
    ]);

    await source(client).prune(keep: 3);

    expect(client.requests.single.method, 'GET');
  });

  test('download writes the copy\'s bytes into the file', () async {
    final bytes = List.generate(4096, (index) => index % 256);
    final client = RecordingClient((_) async => _media(Stream.value(bytes)));
    final into = File('${directory.path}/copy.sqlite');

    await source(client).download(sampleCopy(id: 'copy-3'), into);

    expect(into.readAsBytesSync(), bytes);
    final request = client.requests.single;
    expect(request.url.path, '/drive/v3/files/copy-3');
    expect(request.url.queryParameters, {'alt': 'media'});
    expect(_tokens(client), ['Bearer token-1']);
    expect(client.closes, 1);
  });

  test('a download shorter than the copy is not a valid copy', () async {
    final client = RecordingClient(
      (_) async => _media(Stream.value(List.filled(4000, 1))),
    );

    await expectLater(
      source(
        client,
      ).download(sampleCopy(), File('${directory.path}/copy.sqlite')),
      throwsA(isA<InvalidBackupFailure>()),
    );
    expect(client.closes, 1);
  });

  test('a download longer than the copy is not a valid copy', () async {
    final client = RecordingClient(
      (_) async => _media(Stream.value(List.filled(5000, 1))),
    );

    await expectLater(
      source(
        client,
      ).download(sampleCopy(), File('${directory.path}/copy.sqlite')),
      throwsA(isA<InvalidBackupFailure>()),
    );
    expect(client.closes, 1);
  });

  test('a request that never answers times out', () async {
    final client = RecordingClient(
      (_) => Completer<http.StreamedResponse>().future,
    );

    await expectLater(
      source(client).copies(interactive: false),
      throwsA(isA<TimeoutException>()),
    );
    expect(client.closes, 1);
  });

  test('a listing that stalls mid-body times out', () async {
    final body = StreamController<List<int>>()..add(utf8.encode('{"files": ['));
    final client = RecordingClient(
      (_) async => http.StreamedResponse(
        body.stream,
        200,
        headers: {'content-type': 'application/json; charset=UTF-8'},
      ),
    );

    await expectLater(
      source(client).copies(interactive: false),
      throwsA(isA<TimeoutException>()),
    );
    expect(client.closes, 1);
  });

  test('a download that stalls mid-file times out', () async {
    final body = StreamController<List<int>>()..add([1, 2, 3]);
    final client = RecordingClient((_) async => _media(body.stream));

    await expectLater(
      source(
        client,
      ).download(sampleCopy(), File('${directory.path}/copy.sqlite')),
      throwsA(isA<TimeoutException>()),
    );
    expect(client.closes, 1);
  });

  test('a refused token is cleared and the call retried once', () async {
    final tokens = ['token-1', 'token-2'];
    when(() => authorization.authorizationForScopes(any())).thenAnswer(
      (_) async =>
          GoogleSignInClientAuthorization(accessToken: tokens.removeAt(0)),
    );
    final client = RecordingClient(
      (request) async => request.headers['authorization'] == 'Bearer token-1'
          ? _refused()
          : _json({'files': []}),
    );

    expect(await source(client).copies(interactive: false), isEmpty);
    verifyInOrder([
      () => authorization.authorizationForScopes(BackupRemoteDataSource.scopes),
      () => authorization.clearAuthorizationToken(accessToken: 'token-1'),
      () => authorization.authorizationForScopes(BackupRemoteDataSource.scopes),
    ]);
    verifyNoMoreInteractions(authorization);
    expect(_tokens(client), ['Bearer token-1', 'Bearer token-2']);
    expect(client.closes, 2);
  });

  test('a refused upload starts again and sends the whole file', () async {
    final bytes = List.generate(1572864, (index) => index % 251);
    final file = File('${directory.path}/snapshot.sqlite')
      ..writeAsBytesSync(bytes);
    final tokens = ['token-1', 'token-2'];
    when(() => authorization.authorizationForScopes(any())).thenAnswer(
      (_) async =>
          GoogleSignInClientAuthorization(accessToken: tokens.removeAt(0)),
    );
    final client = RecordingClient(
      (request) async => switch (request.method) {
        'POST' => _empty(200, headers: {'location': _session}),
        _ when request.headers['content-range']!.startsWith('bytes 0-') =>
          _empty(308),
        _ when request.headers['authorization'] == 'Bearer token-1' =>
          _refused(),
        _ => _json(_file('copy-9', DateTime.utc(2026, 10, 10, 9, 14), 1572864)),
      },
    );

    final copy = await source(
      client,
    ).upload(file, schemaVersion: 1, interactive: false);

    expect(copy.id, 'copy-9');
    expect(
      [
        for (final request in client.requests)
          '${request.method} ${request.headers['authorization']}',
      ],
      [
        'POST Bearer token-1',
        'PUT Bearer token-1',
        'PUT Bearer token-1',
        'POST Bearer token-2',
        'PUT Bearer token-2',
        'PUT Bearer token-2',
      ],
    );
    final [..., first, last] = client.requests;
    expect([...first.bodyBytes, ...last.bodyBytes], bytes);
    expect(client.closes, 2);
  });

  test('after a refusal a tapped call may prompt again', () async {
    final silent = [
      const GoogleSignInClientAuthorization(accessToken: 'token-1'),
      null,
    ];
    when(
      () => authorization.authorizationForScopes(any()),
    ).thenAnswer((_) async => silent.removeAt(0));
    when(() => authorization.authorizeScopes(any())).thenAnswer(
      (_) async =>
          const GoogleSignInClientAuthorization(accessToken: 'token-2'),
    );
    final client = RecordingClient(
      (request) async => request.headers['authorization'] == 'Bearer token-1'
          ? _refused()
          : _json({'files': []}),
    );

    expect(await source(client).copies(interactive: true), isEmpty);
    verify(
      () => authorization.authorizeScopes(BackupRemoteDataSource.scopes),
    ).called(1);
    expect(_tokens(client), ['Bearer token-1', 'Bearer token-2']);
  });

  test('after a refusal a silent call fails without a prompt', () async {
    final silent = [
      const GoogleSignInClientAuthorization(accessToken: 'token-1'),
      null,
    ];
    when(
      () => authorization.authorizationForScopes(any()),
    ).thenAnswer((_) async => silent.removeAt(0));
    final client = RecordingClient((_) async => _refused());

    await expectLater(
      source(client).copies(interactive: false),
      throwsA(isA<UnauthorizedFailure>()),
    );
    verifyNever(() => authorization.authorizeScopes(any()));
    expect(client.requests, hasLength(1));
    expect(client.closes, 1);
  });

  test('a second refusal is thrown', () async {
    final client = RecordingClient((_) async => _refused());

    await expectLater(
      source(client).copies(interactive: false),
      throwsA(
        isA<drive.DetailedApiRequestError>().having(
          (error) => error.status,
          'status',
          401,
        ),
      ),
    );
    verify(
      () => authorization.clearAuthorizationToken(accessToken: 'token-1'),
    ).called(1);
    expect(client.requests, hasLength(2));
    expect(client.closes, 2);
  });

  test('any other Drive error is thrown without a retry', () async {
    final client = RecordingClient(
      (_) async => _json({
        'error': {'code': 500, 'message': 'Backend Error'},
      }, status: 500),
    );

    await expectLater(
      source(client).copies(interactive: false),
      throwsA(
        isA<drive.DetailedApiRequestError>().having(
          (error) => error.status,
          'status',
          500,
        ),
      ),
    );
    verifyNever(
      () => authorization.clearAuthorizationToken(
        accessToken: any(named: 'accessToken'),
      ),
    );
    expect(client.requests, hasLength(1));
    expect(client.closes, 1);
  });

  test('watchOnline says whether a network is up, once per change', () {
    final changes = StreamController<List<ConnectivityResult>>();
    when(
      () => connectivity.onConnectivityChanged,
    ).thenAnswer((_) => changes.stream);

    expect(
      source(listing([])).watchOnline(),
      emitsInOrder([true, false, true, emitsDone]),
    );
    changes
      ..add([ConnectivityResult.wifi])
      ..add([ConnectivityResult.wifi, ConnectivityResult.mobile])
      ..add([ConnectivityResult.none])
      ..add([ConnectivityResult.none])
      ..add([ConnectivityResult.mobile])
      ..close();
  });
}
