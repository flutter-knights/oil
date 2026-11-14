import '../../core/di/dependency_injection.dart';
import 'data/debts_local_data_source.dart';
import 'data/debts_repository.dart';
import 'view_model/collection_cubit.dart';
import 'view_model/debts_cubit.dart';
import 'view_model/opening_debt_cubit.dart';
import 'view_model/statement_cubit.dart';
import 'view_model/void_collection_cubit.dart';

void initDebts() {
  sl.registerLazySingleton(() => DebtsLocalDataSource(db: sl()));
  sl.registerLazySingleton(() => DebtsRepository(local: sl()));
  sl.registerFactory(() => DebtsCubit(repository: sl()));
  sl.registerFactory(() => StatementCubit(repository: sl(), sales: sl()));
  sl.registerFactory(() => CollectionCubit(repository: sl()));
  sl.registerFactory(() => VoidCollectionCubit(repository: sl()));
  sl.registerFactory(() => OpeningDebtCubit(repository: sl()));
}
