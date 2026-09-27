import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:oil/app/gallery/gallery_view.dart';
import 'package:oil/app/routes/app_router.dart';
import 'package:oil/app/routes/app_routes.dart';
import 'package:oil/app/routes/route_error_view.dart';
import 'package:oil/app/theme/light_theme.dart';
import 'package:oil/app/widgets/main_nav_scaffold.dart';
import 'package:oil/core/constants/app_locales.dart';
import 'package:oil/core/di/dependency_injection.dart';
import 'package:oil/core/presentation/manager/locale/locale_cubit.dart';
import 'package:oil/features/home/view/home_view.dart';
import 'package:oil/features/sales/view/sales_view.dart';
import 'package:oil/l10n/gen/app_localizations.dart';

import '../../support/hydrated_storage_stub.dart';

Finder _navLabel(String text) =>
    find.descendant(of: find.byType(NavigationBar), matching: find.text(text));

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    installHydratedStorageStub();
    await sl.reset();
    await initializeDependencies();
  });

  Future<GoRouter> pumpRouter(WidgetTester tester) async {
    final router = AppRouter.create();
    addTearDown(router.dispose);
    await tester.pumpWidget(
      BlocProvider.value(
        value: sl<LocaleCubit>(),
        child: MaterialApp.router(
          routerConfig: router,
          theme: lightTheme,
          locale: AppLocales.arabic,
          supportedLocales: AppLocales.all,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
        ),
      ),
    );
    await tester.pumpAndSettle();
    return router;
  }

  testWidgets('boots into five tabs, Home first in reading order', (
    tester,
  ) async {
    await pumpRouter(tester);

    final xs = [
      for (final label in [
        'الرئيسية',
        'المبيعات',
        'المنتجات',
        'المديونيات',
        'الإعدادات',
      ])
        tester.getCenter(_navLabel(label)).dx,
    ];
    expect(xs, [...xs]..sort((a, b) => b.compareTo(a)));
    expect(find.byType(HomeView), findsOneWidget);
  });

  testWidgets('switching tabs keeps the other branches alive', (tester) async {
    await pumpRouter(tester);

    await tester.tap(_navLabel('المبيعات'));
    await tester.pumpAndSettle();
    expect(find.byType(SalesView), findsOneWidget);
    await tester.tap(_navLabel('الرئيسية'));
    await tester.pumpAndSettle();
    expect(find.byType(HomeView), findsOneWidget);
    expect(find.byType(SalesView, skipOffstage: false), findsOneWidget);
  });

  testWidgets('routes are MaterialPages, so pushes animate', (tester) async {
    await pumpRouter(tester);

    expect(
      ModalRoute.of(tester.element(find.byType(HomeView)))!.settings,
      isA<MaterialPage<void>>(),
    );
    expect(
      ModalRoute.of(tester.element(find.byType(MainNavScaffold)))!.settings,
      isA<MaterialPage<void>>(),
    );
  });

  testWidgets('the gallery covers the bar', (tester) async {
    final router = await pumpRouter(tester);

    router.push(AppRoutes.galleryPath);
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(find.byType(GalleryView), findsOneWidget);
    expect(find.byType(NavigationBar).hitTestable(), findsNothing);
    expect(
      ModalRoute.of(tester.element(find.byType(GalleryView)))!.settings,
      isA<MaterialPage<void>>(),
    );
  });

  testWidgets('settings opens the gallery in debug builds', (tester) async {
    await pumpRouter(tester);

    await tester.tap(_navLabel('الإعدادات'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('معرض المكونات'));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(find.byType(GalleryView), findsOneWidget);
  });

  testWidgets('an unknown location shows the error view', (tester) async {
    final router = await pumpRouter(tester);

    router.go('/nowhere');
    await tester.pumpAndSettle();
    expect(find.byType(RouteErrorView), findsOneWidget);
  });
}
