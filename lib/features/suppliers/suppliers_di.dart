import '../../core/di/dependency_injection.dart';
import 'data/suppliers_local_data_source.dart';
import 'data/suppliers_repository.dart';
import 'view_model/new_supplier_cubit.dart';
import 'view_model/supplier_cubit.dart';
import 'view_model/supplier_invoice_cubit.dart';
import 'view_model/supplier_payment_cubit.dart';
import 'view_model/suppliers_cubit.dart';
import 'view_model/void_supplier_invoice_cubit.dart';
import 'view_model/void_supplier_payment_cubit.dart';

void initSuppliers() {
  sl.registerLazySingleton(() => SuppliersLocalDataSource(db: sl()));
  sl.registerLazySingleton(() => SuppliersRepository(local: sl()));
  sl.registerFactory(() => SuppliersCubit(repository: sl()));
  sl.registerFactory(() => SupplierCubit(repository: sl()));
  sl.registerFactory(() => NewSupplierCubit(repository: sl()));
  sl.registerFactory(() => SupplierInvoiceCubit(repository: sl()));
  sl.registerFactory(() => SupplierPaymentCubit(repository: sl()));
  sl.registerFactory(() => VoidSupplierInvoiceCubit(repository: sl()));
  sl.registerFactory(() => VoidSupplierPaymentCubit(repository: sl()));
}
