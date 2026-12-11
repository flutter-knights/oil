import '../../core/di/dependency_injection.dart';
import 'data/settings_local_data_source.dart';
import 'data/settings_repository.dart';
import 'view_model/message_settings_cubit.dart';
import 'view_model/settings_cubit.dart';
import 'view_model/shop_cubit.dart';

void initSettings() {
  sl.registerLazySingleton(() => SettingsLocalDataSource(db: sl()));
  sl.registerLazySingleton(() => SettingsRepository(local: sl()));
  sl.registerLazySingleton(
    () => SettingsCubit(repository: sl())..watch(),
    dispose: (cubit) => cubit.close(),
  );
  sl.registerLazySingleton(
    MessageSettingsCubit.new,
    dispose: (cubit) => cubit.close(),
  );
  sl.registerFactory(() => ShopCubit(repository: sl()));
}
