import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:google_sign_in/google_sign_in.dart';

import '../../core/di/dependency_injection.dart';
import 'data/backup_local_data_source.dart';
import 'data/backup_remote_data_source.dart';
import 'data/backup_repository.dart';
import 'view_model/backup_cubit.dart';

void initBackup() {
  sl.registerLazySingleton(() => BackupLocalDataSource(db: sl()));
  sl.registerLazySingleton(
    () => BackupRemoteDataSource(
      signIn: GoogleSignIn.instance,
      connectivity: Connectivity(),
    ),
  );
  sl.registerLazySingleton(() => BackupRepository(local: sl(), remote: sl()));
  sl.registerLazySingleton(
    () => BackupCubit(repository: sl())..start(),
    dispose: (cubit) => cubit.close(),
  );
}
