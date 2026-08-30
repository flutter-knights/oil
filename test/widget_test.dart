import 'package:flutter_test/flutter_test.dart';
import 'package:oil/app/app.dart';
import 'package:oil/app/routes/app_router.dart';
import 'package:oil/app/routes/app_routes.dart';
import 'package:oil/features/home/view/home_view.dart';

void main() {
  // AppRouter.router is a shared static, so its location leaks between tests.
  tearDown(() => AppRouter.router.go(AppRoutes.homePath));

  testWidgets('boots at the home route', (tester) async {
    await tester.pumpWidget(const OilApp());
    await tester.pumpAndSettle();

    expect(find.byType(HomeView), findsOneWidget);
  });

  testWidgets('an unknown location renders the fallback error screen', (
    tester,
  ) async {
    await tester.pumpWidget(const OilApp());
    AppRouter.router.go('/does-not-exist');
    await tester.pumpAndSettle();

    expect(find.byType(HomeView), findsNothing);
    expect(find.text('Go to home page'), findsOneWidget);
  });

  testWidgets('the error screen navigates back home', (tester) async {
    await tester.pumpWidget(const OilApp());
    AppRouter.router.go('/does-not-exist');
    await tester.pumpAndSettle();

    await tester.tap(find.text('Go to home page'));
    await tester.pumpAndSettle();

    expect(find.byType(HomeView), findsOneWidget);
  });
}
