import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:oil/app/app.dart';
import 'package:oil/app/routes/app_router.dart';
import 'package:oil/app/routes/app_routes.dart';
import 'package:oil/core/di/dependency_injection.dart';

import '../support/hydrated_storage_stub.dart';

TextDirection _direction(WidgetTester tester) =>
    Directionality.of(tester.element(find.byType(NavigationBar)));

Finder _navLabel(String text) =>
    find.descendant(of: find.byType(NavigationBar), matching: find.text(text));

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late InMemoryStorage storage;

  setUp(() async {
    storage = installHydratedStorageStub();
    await sl.reset();
    await initializeDependencies();
    AppRouter.router.go(AppRoutes.homePath);
  });

  Future<void> openSettings(WidgetTester tester) async {
    await tester.pumpWidget(const OilApp());
    await tester.pumpAndSettle();
    await tester.tap(_navLabel('الإعدادات'));
    await tester.pumpAndSettle();
  }

  testWidgets('starts in Arabic and right-to-left', (tester) async {
    await tester.pumpWidget(const OilApp());
    await tester.pumpAndSettle();

    expect(_direction(tester), TextDirection.rtl);
    expect(_navLabel('الرئيسية'), findsOneWidget);
  });

  testWidgets('switching to English flips direction and copy', (tester) async {
    await openSettings(tester);

    await tester.tap(find.text('English'));
    await tester.pumpAndSettle();

    expect(_direction(tester), TextDirection.ltr);
    expect(_navLabel('Home'), findsOneWidget);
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
    expect(_navLabel('الرئيسية'), findsOneWidget);
  });
}
