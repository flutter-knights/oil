import '../../core/di/dependency_injection.dart';
import 'view_model/profits_cubit.dart';

void initProfits() {
  sl.registerFactory(() => ProfitsCubit(repository: sl()));
}
