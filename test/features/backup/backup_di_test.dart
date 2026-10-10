import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:drift/drift.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:oil/core/database/app_database.dart';
import 'package:oil/core/di/dependency_injection.dart';
import 'package:oil/features/backup/data/backup_local_data_source.dart';
import 'package:oil/features/backup/data/backup_remote_data_source.dart';
import 'package:oil/features/backup/data/backup_repository.dart';
import 'package:oil/features/backup/view_model/backup_cubit.dart';

import '../../support/dependencies.dart';

void main() {
  setUp(() async {
    await initTestDependencies();
  });

  test('one backup repository over one local and one remote data source', () {
    expect(sl<BackupRepository>(), same(sl<BackupRepository>()));
    expect(sl<BackupRepository>().local, same(sl<BackupLocalDataSource>()));
    expect(sl<BackupRepository>().remote, same(sl<BackupRemoteDataSource>()));
    expect(sl<BackupLocalDataSource>().db, same(sl<AppDatabase>()));
    expect(sl<BackupRemoteDataSource>().signIn, same(GoogleSignIn.instance));
    expect(sl<BackupRemoteDataSource>().connectivity, same(Connectivity()));
  });

  test(
    'one BackupCubit on the shared repository, unlinked and watching changes '
    'from its registration',
    () async {
      final cubit = sl<BackupCubit>();
      final db = sl<AppDatabase>();

      expect(cubit, same(sl<BackupCubit>()));
      expect(cubit.repository, same(sl<BackupRepository>()));
      expect(cubit.state.linked, isFalse);
      expect(cubit.state.pending, isFalse);

      final pending = cubit.stream.firstWhere((state) => state.pending);
      await db
          .update(db.settings)
          .write(const SettingsCompanion(defaultMinSealed: Value(4)));

      expect((await pending).linked, isFalse);
    },
  );

  test('a reset closes the BackupCubit', () async {
    final cubit = sl<BackupCubit>();

    await sl.reset();

    expect(cubit.isClosed, isTrue);
  });
}
