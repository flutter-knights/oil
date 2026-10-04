import '../../core/di/dependency_injection.dart';
import 'data/products_local_data_source.dart';
import 'data/products_repository.dart';

void initProducts() {
  sl.registerLazySingleton(() => ProductsLocalDataSource(db: sl()));
  sl.registerLazySingleton(() => ProductsRepository(local: sl()));
}
