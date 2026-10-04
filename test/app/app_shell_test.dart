import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:oil/app/app.dart';
import 'package:oil/app/theme/app_colors.dart';
import 'package:oil/core/constants/app_locales.dart';
import 'package:oil/core/database/app_database.dart';
import 'package:oil/core/di/dependency_injection.dart';
import 'package:oil/core/presentation/manager/locale/locale_cubit.dart';

import '../support/hydrated_storage_stub.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    installHydratedStorageStub();
    await sl.reset();
    await initializeDependencies(
      database: AppDatabase(NativeDatabase.memory()),
    );
  });

  test('the locale cubit is registered as a shared singleton', () {
    expect(sl<LocaleCubit>(), same(sl<LocaleCubit>()));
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
}
