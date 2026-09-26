import 'package:get_it/get_it.dart';
import 'package:intl/date_symbol_data_local.dart';

import '../presentation/manager/locale/locale_cubit.dart';

final sl = GetIt.instance;

Future<void> initializeDependencies() async {
  await initializeDateFormatting();

  sl.registerLazySingleton<LocaleCubit>(() => LocaleCubit());
}
