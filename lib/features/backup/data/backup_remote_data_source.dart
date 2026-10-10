import 'dart:io';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:googleapis/drive/v3.dart' as drive;
import 'package:http/http.dart' as http;

import '../../../core/error/failures.dart';
import '../../../core/utils/app_format.dart';
import '../model/backup_copy.dart';

class BackupRemoteDataSource {
  static const scopes = [drive.DriveApi.driveAppdataScope];

  final GoogleSignIn signIn;
  final Connectivity connectivity;
  final http.Client Function() httpClient;
  final Duration requestTimeout;
  Future<void>? _initialized;

  BackupRemoteDataSource({
    required this.signIn,
    required this.connectivity,
    this.httpClient = http.Client.new,
    this.requestTimeout = const Duration(minutes: 2),
  });

  Future<BackupCopy> upload(
    File file, {
    required int schemaVersion,
    required bool interactive,
  }) => _withDrive(
    (api) async => _copy(
      await api.files.create(
        drive.File(
          name: 'oil_${AppFormat.fileStamp(DateTime.now())}.sqlite',
          parents: ['appDataFolder'],
          appProperties: {'schemaVersion': '$schemaVersion'},
        ),
        uploadMedia: drive.Media(
          file.openRead(),
          await file.length(),
          contentType: 'application/vnd.sqlite3',
        ),
        uploadOptions: drive.ResumableUploadOptions(),
        $fields: 'id,createdTime,size',
      ),
    ),
    interactive: interactive,
  );

  Future<List<BackupCopy>> copies({required bool interactive}) =>
      _withDrive(_list, interactive: interactive);

  Future<void> prune({required int keep}) => _withDrive((api) async {
    for (final copy in (await _list(api)).skip(keep)) {
      await api.files.delete(copy.id);
    }
  }, interactive: false);

  Future<void> download(BackupCopy copy, File into) => _withDrive((api) async {
    final media =
        await api.files.get(
              copy.id,
              downloadOptions: drive.DownloadOptions.fullMedia,
            )
            as drive.Media;
    final sink = into.openWrite();
    var length = 0;
    try {
      await for (final bytes in media.stream) {
        length += bytes.length;
        sink.add(bytes);
      }
    } finally {
      await sink.close();
    }
    if (length != copy.size) {
      throw const InvalidBackupFailure('The download is not the copy\'s size.');
    }
  }, interactive: false);

  Stream<bool> watchOnline() => connectivity.onConnectivityChanged
      .map((results) => !results.contains(ConnectivityResult.none))
      .distinct();

  Future<T> _withDrive<T>(
    Future<T> Function(drive.DriveApi api) call, {
    required bool interactive,
  }) async {
    final network = await connectivity.checkConnectivity();
    if (network.contains(ConnectivityResult.none)) {
      throw const NetworkFailure('No internet connection.');
    }
    final authorization = await _authorize(interactive: interactive);
    try {
      return await _send(call, authorization.accessToken);
    } on drive.DetailedApiRequestError catch (error) {
      if (error.status != 401) rethrow;
      await signIn.authorizationClient.clearAuthorizationToken(
        accessToken: authorization.accessToken,
      );
      final renewed = await _authorize(interactive: interactive);
      return _send(call, renewed.accessToken);
    }
  }

  Future<T> _send<T>(
    Future<T> Function(drive.DriveApi api) call,
    String token,
  ) async {
    final client = _BearerClient(token, httpClient(), requestTimeout);
    try {
      return await call(drive.DriveApi(client));
    } finally {
      client.close();
    }
  }

  Future<GoogleSignInClientAuthorization> _authorize({
    required bool interactive,
  }) async {
    await (_initialized ??= signIn.initialize());
    final client = signIn.authorizationClient;
    final authorization =
        await client.authorizationForScopes(scopes) ??
        (interactive ? await client.authorizeScopes(scopes) : null);
    return authorization ??
        (throw const UnauthorizedFailure('Drive is not authorized.'));
  }

  Future<List<BackupCopy>> _list(drive.DriveApi api) async {
    final list = await api.files.list(
      spaces: 'appDataFolder',
      orderBy: 'createdTime desc',
      $fields: 'files(id,createdTime,size)',
    );
    return list.files?.map(_copy).toList() ?? [];
  }

  BackupCopy _copy(drive.File file) => BackupCopy(
    id: file.id!,
    createdAt: file.createdTime!.toLocal(),
    size: int.parse(file.size!),
  );
}

class _BearerClient extends http.BaseClient {
  final String token;
  final http.Client inner;
  final Duration timeout;

  _BearerClient(this.token, this.inner, this.timeout);

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    request.headers['Authorization'] = 'Bearer $token';
    final response = await inner.send(request).timeout(timeout);
    return http.StreamedResponse(
      response.stream.timeout(timeout),
      response.statusCode,
      contentLength: response.contentLength,
      request: response.request,
      headers: response.headers,
      isRedirect: response.isRedirect,
      persistentConnection: response.persistentConnection,
      reasonPhrase: response.reasonPhrase,
    );
  }

  @override
  void close() => inner.close();
}
