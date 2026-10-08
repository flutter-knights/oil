import '../../core/di/dependency_injection.dart';
import 'data/sales_local_data_source.dart';
import 'data/sales_repository.dart';

void initSales() {
  sl.registerLazySingleton(() => SalesLocalDataSource(db: sl()));
  sl.registerLazySingleton(() => SalesRepository(local: sl()));
}
