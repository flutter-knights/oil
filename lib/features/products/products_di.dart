import '../../core/di/dependency_injection.dart';
import 'data/products_local_data_source.dart';
import 'data/products_repository.dart';
import 'view_model/edit_product_cubit.dart';
import 'view_model/new_product_cubit.dart';
import 'view_model/products_cubit.dart';
import 'view_model/recount_cubit.dart';
import 'view_model/restock_cubit.dart';

void initProducts() {
  sl.registerLazySingleton(() => ProductsLocalDataSource(db: sl()));
  sl.registerLazySingleton(() => ProductsRepository(local: sl()));
  sl.registerFactory(() => ProductsCubit(repository: sl()));
  sl.registerFactory(
    () => NewProductCubit(repository: sl(), settingsRepository: sl()),
  );
  sl.registerFactory(() => RestockCubit(repository: sl()));
  sl.registerFactory(() => EditProductCubit(repository: sl()));
  sl.registerFactory(() => RecountCubit(repository: sl()));
}
