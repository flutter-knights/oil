import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:oil/app/theme/light_theme.dart';
import 'package:oil/app/widgets/main_nav_scaffold.dart';
import 'package:oil/core/constants/app_locales.dart';
import 'package:oil/l10n/gen/app_localizations.dart';

GoRouter _router() => GoRouter(
  initialLocation: '/0',
  routes: [
    StatefulShellRoute.indexedStack(
      builder: (context, state, navigationShell) =>
          MainNavScaffold(navigationShell: navigationShell),
      branches: [
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: '/0',
              builder: (context, state) => const Text('root 0'),
              routes: [
                GoRoute(
                  path: 'detail',
                  builder: (context, state) => const Text('detail 0'),
                ),
              ],
            ),
          ],
        ),
        for (final index in [1, 2, 3, 4])
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/$index',
                builder: (context, state) => Text('root $index'),
              ),
            ],
          ),
      ],
    ),
  ],
);

Future<GoRouter> _pump(WidgetTester tester) async {
  final router = _router();
  addTearDown(router.dispose);
  await tester.pumpWidget(
    MaterialApp.router(
      routerConfig: router,
      theme: lightTheme,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocales.all,
      locale: AppLocales.arabic,
    ),
  );
  await tester.pumpAndSettle();
  return router;
}

void main() {
  testWidgets('tapping a destination switches branch', (tester) async {
    await _pump(tester);

    await tester.tap(find.text('المبيعات'));
    await tester.pumpAndSettle();
    expect(find.text('root 1'), findsOneWidget);
  });

  testWidgets('switching away and back keeps a branch stack', (tester) async {
    final router = await _pump(tester);

    router.go('/0/detail');
    await tester.pumpAndSettle();
    await tester.tap(find.text('المبيعات'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('الرئيسية'));
    await tester.pumpAndSettle();
    expect(find.text('detail 0'), findsOneWidget);
  });

  testWidgets('re-tapping the current tab pops it to its root', (tester) async {
    final router = await _pump(tester);

    router.go('/0/detail');
    await tester.pumpAndSettle();
    await tester.tap(find.text('الرئيسية'));
    await tester.pumpAndSettle();
    expect(find.text('root 0'), findsOneWidget);
    expect(find.text('detail 0'), findsNothing);
  });
}
