import 'package:flutter_test/flutter_test.dart';
import 'package:oil/app/app.dart';
import 'package:oil/core/di/dependency_injection.dart';
import 'package:oil/features/home/view/home_view.dart';

import 'support/hydrated_storage_stub.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    installHydratedStorageStub();
    await sl.reset();
    await initializeDependencies();
  });

  testWidgets('boots at the home route', (tester) async {
    await tester.pumpWidget(const OilApp());
    await tester.pumpAndSettle();

    expect(find.byType(HomeView), findsOneWidget);
  });
}
