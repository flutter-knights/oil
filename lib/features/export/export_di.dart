import '../../core/di/dependency_injection.dart';
import 'view_model/export_cubit.dart';

void initExport() {
  sl.registerFactory(
    () => ExportCubit(
      salesRepository: sl(),
      productsRepository: sl(),
      debtsRepository: sl(),
    ),
  );
}
