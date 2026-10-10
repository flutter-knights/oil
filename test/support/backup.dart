import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:mocktail/mocktail.dart';
import 'package:oil/features/backup/data/backup_local_data_source.dart';
import 'package:oil/features/backup/data/backup_remote_data_source.dart';
import 'package:oil/features/backup/data/backup_repository.dart';
import 'package:oil/features/backup/model/backup_copy.dart';
import 'package:oil/features/backup/view_model/backup_cubit.dart';
import 'package:oil/features/backup/view_model/backup_state.dart';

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

class FakeBackupCubit extends Cubit<BackupState> implements BackupCubit {
  FakeBackupCubit(super.initialState);

  final calls = <String>[];
  final restored = <BackupCopy>[];

  @override
  BackupRepository get repository => throw UnimplementedError();

  @override
  DateTime Function() get now => throw UnimplementedError();

  @override
  void start() => calls.add('start');

  @override
  void appResumed() => calls.add('appResumed');

  @override
  void appPaused() => calls.add('appPaused');

  @override
  Future<void> backUp() async => calls.add('backUp');

  @override
  Future<void> backUpOver() async => calls.add('backUpOver');

  @override
  void restoreInstead() => calls.add('restoreInstead');

  @override
  Future<void> chooseCopy() async => calls.add('chooseCopy');

  @override
  Future<void> restore(BackupCopy copy) async {
    calls.add('restore');
    restored.add(copy);
  }

  @override
  void cancelRestore() => calls.add('cancelRestore');

  void push(BackupState state) => emit(state);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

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
