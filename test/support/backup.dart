import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:mocktail/mocktail.dart';
import 'package:oil/features/backup/data/backup_local_data_source.dart';
import 'package:oil/features/backup/data/backup_remote_data_source.dart';
import 'package:oil/features/backup/data/backup_repository.dart';
import 'package:oil/features/backup/model/backup_copy.dart';

BackupCopy sampleCopy({
  String id = 'copy-1',
  DateTime? createdAt,
  int size = 4096,
}) => BackupCopy(
  id: id,
  createdAt: createdAt ?? DateTime(2026, 10, 10, 14, 14),
  size: size,
);

class MockBackupLocalDataSource extends Mock implements BackupLocalDataSource {}

class MockBackupRemoteDataSource extends Mock
    implements BackupRemoteDataSource {}

class MockBackupRepository extends Mock implements BackupRepository {}

class MockGoogleSignIn extends Mock implements GoogleSignIn {}

class MockAuthorizationClient extends Mock
    implements GoogleSignInAuthorizationClient {}

class MockConnectivity extends Mock implements Connectivity {}

class RecordingClient extends MockClient {
  final List<http.Request> requests;
  var closes = 0;

  factory RecordingClient(
    Future<http.StreamedResponse> Function(http.Request request) answer,
  ) {
    final requests = <http.Request>[];
    return RecordingClient._(requests, (request, body) async {
      final recorded = http.Request(request.method, request.url)
        ..headers.addAll(request.headers)
        ..bodyBytes = await body.toBytes();
      requests.add(recorded);
      return answer(recorded);
    });
  }

  RecordingClient._(this.requests, super.fn) : super.streaming();

  @override
  void close() => closes++;
}
