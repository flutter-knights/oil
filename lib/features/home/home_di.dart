import '../../core/di/dependency_injection.dart';
import 'view_model/home_cubit.dart';

void initHome() {
  sl.registerFactory(
    () => HomeCubit(
      productsRepository: sl(),
      debtsRepository: sl(),
      salesRepository: sl(),
    ),
  );
}
