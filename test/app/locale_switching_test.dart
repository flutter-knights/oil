import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:oil/app/app.dart';
import 'package:oil/app/routes/app_router.dart';
import 'package:oil/app/routes/app_routes.dart';
import 'package:oil/core/database/app_database.dart';
import 'package:oil/core/di/dependency_injection.dart';

import '../support/hydrated_storage_stub.dart';
import '../support/pump_app.dart';

TextDirection _direction(WidgetTester tester) =>
    Directionality.of(tester.element(find.byType(NavigationBar)));

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late InMemoryStorage storage;

  setUp(() async {
    storage = installHydratedStorageStub();
    await sl.reset();
    await initializeDependencies(
      database: AppDatabase(NativeDatabase.memory()),
    );
    AppRouter.router.go(AppRoutes.homePath);
  });

  Future<void> openSettings(WidgetTester tester) async {
    await tester.pumpWidget(const OilApp());
    await tester.pumpAndSettle();
    await tester.tap(navLabel('الإعدادات'));
    await tester.pumpAndSettle();
  }

  testWidgets('starts in Arabic and right-to-left', (tester) async {
    await tester.pumpWidget(const OilApp());
    await tester.pumpAndSettle();

    expect(_direction(tester), TextDirection.rtl);
    expect(navLabel('الرئيسية'), findsOneWidget);
  });

  testWidgets('switching to English flips direction and copy', (tester) async {
    await openSettings(tester);

    await tester.tap(find.text('English'));
    await tester.pumpAndSettle();

    expect(_direction(tester), TextDirection.ltr);
    expect(navLabel('Home'), findsOneWidget);
    expect(find.text('الرئيسية'), findsNothing);
  });

  testWidgets('the chosen language is persisted', (tester) async {
    await openSettings(tester);

    await tester.tap(find.text('English'));
    await tester.pumpAndSettle();

    expect(storage.read('LocaleCubit'), {'code': 'en'});
  });

  testWidgets('switching back to Arabic restores RTL', (tester) async {
    await openSettings(tester);

    await tester.tap(find.text('English'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('العربية'));
    await tester.pumpAndSettle();

    expect(_direction(tester), TextDirection.rtl);
    expect(navLabel('الرئيسية'), findsOneWidget);
  });
}
