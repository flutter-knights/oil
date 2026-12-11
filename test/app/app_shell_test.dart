import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:oil/app/app.dart';
import 'package:oil/app/theme/app_colors.dart';
import 'package:oil/core/constants/app_locales.dart';
import 'package:oil/core/database/app_database.dart';
import 'package:oil/core/di/dependency_injection.dart';
import 'package:oil/core/presentation/manager/locale/locale_cubit.dart';
import 'package:oil/features/backup/view_model/backup_cubit.dart';
import 'package:oil/features/backup/view_model/backup_state.dart';
import 'package:oil/features/home/view/home_view.dart';
import 'package:oil/features/sales/view_model/reminders_cubit.dart';
import 'package:oil/features/sales/view_model/reminders_state.dart';
import 'package:oil/features/settings/model/shop_settings.dart';
import 'package:oil/features/settings/view_model/settings_cubit.dart';
import 'package:oil/features/settings/view_model/settings_state.dart';

import '../support/backup.dart';
import '../support/dependencies.dart';
import '../support/reminders.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    await initTestDependencies();
  });

  test('the locale cubit is registered as a shared singleton', () {
    expect(sl<LocaleCubit>(), same(sl<LocaleCubit>()));
  });

  test('the settings cubit is registered as a shared singleton', () {
    expect(sl<SettingsCubit>(), same(sl<SettingsCubit>()));
  });

  test('the backup cubit is registered as a shared singleton', () {
    expect(sl<BackupCubit>(), same(sl<BackupCubit>()));
  });

  test('the reminders cubit is registered as a shared singleton', () {
    expect(sl<RemindersCubit>(), same(sl<RemindersCubit>()));
  });

  test('the database is one shared instance', () {
    expect(sl<AppDatabase>(), same(sl<AppDatabase>()));
  });

  testWidgets('the app carries the design theme', (tester) async {
    await tester.pumpWidget(const OilApp());
    await tester.pumpAndSettle();

    final app = tester.widget<MaterialApp>(find.byType(MaterialApp));

    expect(app.theme!.colorScheme.primary, AppColors.blue600);
    expect(app.theme!.scaffoldBackgroundColor, AppColors.grey050);
  });

  testWidgets('the app is localized and starts in Arabic', (tester) async {
    await tester.pumpWidget(const OilApp());
    await tester.pumpAndSettle();

    final app = tester.widget<MaterialApp>(find.byType(MaterialApp));

    expect(app.locale, AppLocales.arabic);
    expect(app.supportedLocales, AppLocales.all);
  });

  testWidgets('the app provides the stored settings to every route', (
    tester,
  ) async {
    await tester.pumpWidget(const OilApp());
    await tester.pumpAndSettle();

    final settings = tester
        .element(find.byType(HomeView))
        .read<SettingsCubit>();

    expect(settings, same(sl<SettingsCubit>()));
    expect(
      settings.state,
      const SettingsLoaded(
        settings: ShopSettings(
          shopName: 'محل الجنزوري للزيوت',
          defaultMinSealed: 3,
        ),
      ),
    );
  });

  testWidgets(
    'the app provides the backup cubit and forwards pause and resume',
    (tester) async {
      final backup = FakeBackupCubit(
        BackupState(today: DateTime(2026, 10, 10)),
      );
      addTearDown(backup.close);
      await sl.unregister<BackupCubit>();
      sl.registerSingleton<BackupCubit>(backup);

      await tester.pumpWidget(const OilApp());
      await tester.pumpAndSettle();

      expect(
        tester.element(find.byType(HomeView)).read<BackupCubit>(),
        same(backup),
      );

      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
      expect(backup.calls, isEmpty);

      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      expect(backup.calls, ['appPaused']);

      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      expect(backup.calls, ['appPaused', 'appResumed']);
    },
  );

  testWidgets(
    'the app provides the reminders cubit and refreshes its day on resume, beside the backup',
    (tester) async {
      final backup = FakeBackupCubit(
        BackupState(today: DateTime(2026, 10, 10)),
      );
      addTearDown(backup.close);
      await sl.unregister<BackupCubit>();
      sl.registerSingleton<BackupCubit>(backup);
      final reminders = FakeRemindersCubit(
        RemindersState(today: DateTime(2026, 10, 10)),
      );
      addTearDown(reminders.close);
      await sl.unregister<RemindersCubit>();
      sl.registerSingleton<RemindersCubit>(reminders);

      await tester.pumpWidget(const OilApp());
      await tester.pumpAndSettle();

      expect(
        tester.element(find.byType(HomeView)).read<RemindersCubit>(),
        same(reminders),
      );

      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      expect(reminders.calls, isNot(contains('refreshDay')));
      expect(backup.calls, ['appPaused']);

      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      expect(
        reminders.calls.where((call) => call == 'refreshDay'),
        hasLength(1),
      );
      expect(backup.calls, ['appPaused', 'appResumed']);
    },
  );

  testWidgets('the app tells Android when a backup is due', (tester) async {
    const channel = MethodChannel('com.flutterknights.oil/backup');
    final calls = <Object?>[];
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async {
          calls.add(call.arguments);
          return null;
        });
    addTearDown(
      () => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, null),
    );
    final backup = FakeBackupCubit(
      BackupState(today: DateTime(2026, 10, 10), linked: true, pending: true),
    );
    addTearDown(backup.close);
    await sl.unregister<BackupCubit>();
    sl.registerSingleton<BackupCubit>(backup);

    await tester.pumpWidget(const OilApp());
    await tester.pumpAndSettle();

    expect(calls, [
      {
        'due': true,
        'uploading': false,
        'title': 'النسخ الاحتياطي · Google Drive',
        'text': 'بيتنسخ دلوقتي…',
      },
    ]);
  });
}
