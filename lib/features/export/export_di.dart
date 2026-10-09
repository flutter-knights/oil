import '../../core/di/dependency_injection.dart';
import 'data/export_local_data_source.dart';
import 'data/export_repository.dart';
import 'view_model/export_cubit.dart';

void initExport() {
  sl.registerLazySingleton(() => ExportLocalDataSource(db: sl()));
  sl.registerLazySingleton(() => ExportRepository(local: sl()));
  sl.registerFactory(
    () => ExportCubit(
      repository: sl(),
      productsRepository: sl(),
      debtsRepository: sl(),
    ),
  );
}
