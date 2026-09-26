import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:oil/app/app.dart';
import 'package:oil/core/di/dependency_injection.dart';

import '../support/hydrated_storage_stub.dart';

TextDirection directionOf(WidgetTester tester) =>
    Directionality.of(tester.element(find.byType(Scaffold)));

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late InMemoryStorage storage;

  setUp(() async {
    storage = installHydratedStorageStub();
    await sl.reset();
    await initializeDependencies();
  });

  testWidgets('starts in Arabic and right-to-left', (tester) async {
    await tester.pumpWidget(const OilApp());
    await tester.pumpAndSettle();

    expect(directionOf(tester), TextDirection.rtl);
    expect(find.text('الرئيسية'), findsOneWidget);
  });

  testWidgets('switching to English flips direction and copy', (tester) async {
    await tester.pumpWidget(const OilApp());
    await tester.pumpAndSettle();

    await tester.tap(find.text('English'));
    await tester.pumpAndSettle();

    expect(directionOf(tester), TextDirection.ltr);
    expect(find.text('Home'), findsOneWidget);
    expect(find.text('الرئيسية'), findsNothing);
  });

  testWidgets('the chosen language is persisted', (tester) async {
    await tester.pumpWidget(const OilApp());
    await tester.pumpAndSettle();

    await tester.tap(find.text('English'));
    await tester.pumpAndSettle();

    expect(storage.read('LocaleCubit'), {'code': 'en'});
  });

  testWidgets('switching back to Arabic restores RTL', (tester) async {
    await tester.pumpWidget(const OilApp());
    await tester.pumpAndSettle();

    await tester.tap(find.text('English'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('العربية'));
    await tester.pumpAndSettle();

    expect(directionOf(tester), TextDirection.rtl);
    expect(find.text('الرئيسية'), findsOneWidget);
  });
}
