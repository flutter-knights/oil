import 'package:get_it/get_it.dart';
import 'package:intl/date_symbol_data_local.dart';

import '../../features/backup/backup_di.dart';
import '../../features/debts/debts_di.dart';
import '../../features/export/export_di.dart';
import '../../features/home/home_di.dart';
import '../../features/products/products_di.dart';
import '../../features/profits/profits_di.dart';
import '../../features/reminders/reminders_di.dart';
import '../../features/sales/sales_di.dart';
import '../../features/settings/settings_di.dart';
import '../database/app_database.dart';
import '../presentation/manager/locale/locale_cubit.dart';

final sl = GetIt.instance;

Future<void> initializeDependencies({AppDatabase? database}) async {
  await initializeDateFormatting();

  sl.registerLazySingleton(() => LocaleCubit());
  if (database == null) {
    sl.registerLazySingleton(AppDatabase.new, dispose: (db) => db.close());
  } else {
    sl.registerSingleton(database, dispose: (db) => db.close());
  }

  initSettings();
  initProducts();
  initSales();
  initDebts();
  initHome();
  initExport();
  initProfits();
  initReminders();
  initBackup();
}
