import 'package:flutter_test/flutter_test.dart';
import 'package:oil/core/database/app_database.dart';
import 'package:oil/core/di/dependency_injection.dart';
import 'package:oil/features/settings/data/settings_local_data_source.dart';
import 'package:oil/features/settings/data/settings_repository.dart';
import 'package:oil/features/settings/model/shop_settings.dart';
import 'package:oil/features/settings/view_model/message_settings_cubit.dart';
import 'package:oil/features/settings/view_model/settings_cubit.dart';
import 'package:oil/features/settings/view_model/settings_state.dart';
import 'package:oil/features/settings/view_model/shop_cubit.dart';

import '../../support/dependencies.dart';

void main() {
  setUp(() async {
    await initTestDependencies();
  });

  test('one settings repository and data source share the app database', () {
    expect(sl<SettingsRepository>(), same(sl<SettingsRepository>()));
    expect(sl<SettingsRepository>().local, same(sl<SettingsLocalDataSource>()));
    expect(sl<SettingsLocalDataSource>().db, same(sl<AppDatabase>()));
  });

  test(
    'one SettingsCubit on the shared repository, watching from its registration',
    () async {
      final cubit = sl<SettingsCubit>();

      expect(cubit, same(sl<SettingsCubit>()));
      expect(cubit.repository, same(sl<SettingsRepository>()));
      await expectLater(
        cubit.stream,
        emits(
          const SettingsLoaded(
            settings: ShopSettings(
              shopName: 'محل الجنزوري للزيوت',
              defaultMinSealed: 3,
            ),
          ),
        ),
      );
    },
  );

  test('one MessageSettingsCubit is shared and a reset closes it', () async {
    final cubit = sl<MessageSettingsCubit>();

    expect(cubit, same(sl<MessageSettingsCubit>()));
    await sl.reset();
    expect(cubit.isClosed, isTrue);
  });

  test('a reset closes the SettingsCubit', () async {
    final cubit = sl<SettingsCubit>();

    await sl.reset();

    expect(cubit.isClosed, isTrue);
  });

  test('every shop sheet gets its own ShopCubit on the shared repository', () {
    final first = sl<ShopCubit>();
    final second = sl<ShopCubit>();
    addTearDown(first.close);
    addTearDown(second.close);

    expect(first, isNot(same(second)));
    expect(first.repository, same(sl<SettingsRepository>()));
  });
}
