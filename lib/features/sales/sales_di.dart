import '../../core/di/dependency_injection.dart';
import 'data/sales_local_data_source.dart';
import 'data/sales_repository.dart';
import 'view_model/expense_cubit.dart';
import 'view_model/invoice_cubit.dart';
import 'view_model/new_reminder_cubit.dart';
import 'view_model/new_sale_cubit.dart';
import 'view_model/reminder_cubit.dart';
import 'view_model/reminders_cubit.dart';
import 'view_model/sale_line_cubit.dart';
import 'view_model/sales_cubit.dart';
import 'view_model/void_sale_cubit.dart';

void initSales() {
  sl.registerLazySingleton(() => SalesLocalDataSource(db: sl()));
  sl.registerLazySingleton(() => SalesRepository(local: sl()));
  sl.registerFactory(() => SalesCubit(repository: sl()));
  sl.registerFactory(() => ExpenseCubit(repository: sl()));
  sl.registerFactory(SaleLineCubit.new);
  sl.registerFactory(
    () => NewSaleCubit(repository: sl(), productsRepository: sl()),
  );
  sl.registerFactory(() => InvoiceCubit(repository: sl()));
  sl.registerFactory(() => VoidSaleCubit(repository: sl()));
  sl.registerFactory(() => ReminderCubit(repository: sl()));
  sl.registerFactory(() => NewReminderCubit(repository: sl()));
  sl.registerLazySingleton(
    () => RemindersCubit(repository: sl())..watch(),
    dispose: (cubit) => cubit.close(),
  );
}
