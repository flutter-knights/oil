import 'package:dartz/dartz.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';
import 'package:oil/app/routes/app_routes.dart';
import 'package:oil/core/constants/app_locales.dart';
import 'package:oil/features/debts/view/opening_debt_view.dart';
import 'package:oil/features/debts/view_model/opening_debt_cubit.dart';

import '../../../support/pump_app.dart';
import '../../../support/sales.dart';

void main() {
  late MockSalesRepository repository;

  setUpAll(loadAppFonts);

  setUp(() {
    repository = MockSalesRepository();
    when(() => repository.getCustomers()).thenAnswer(
      (_) async => Right([
        sampleCustomer(
          id: 4,
          phone: '01012345678',
          plates: ['ن ص ق 7310', 'س ب ع 2190'],
        ),
      ]),
    );
  });

  Future<void> pump(
    WidgetTester tester, {
    Locale locale = AppLocales.arabic,
    double textScale = 1,
  }) async {
    final router = GoRouter(
      routes: [
        GoRoute(path: '/', builder: (context, state) => const Text('home')),
        GoRoute(
          path: '/old',
          builder: (context, state) => BlocProvider(
            create: (_) => OpeningDebtCubit(
              repository: repository,
              now: () => DateTime(2026, 11, 14, 15),
            )..start(),
            child: OpeningDebtView(pickPhone: () async => null),
          ),
        ),
        GoRoute(
          path: AppRoutes.customerStatementPath,
          builder: (context, state) => Text('statement ${state.extra}'),
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      testRouterApp(router, locale: locale, textScale: textScale),
    );
    router.push('/old');
    await tester.pumpAndSettle();
  }

  testWidgets('a saved customer brings their phone into the field', (
    tester,
  ) async {
    await pump(tester);

    await tester.enterText(find.byType(EditableText).at(0), 'محمد فتحي');
    await tester.pumpAndSettle();

    expect(find.text('01012345678'), findsOneWidget);
    expect(find.text('السبت 14 نوفمبر 2026'), findsOneWidget);
  });

  testWidgets('a matched customer\'s earlier plates fill the plate on a tap', (
    tester,
  ) async {
    await pump(tester);
    expect(find.text('لوحات العميل اللي فاتت'), findsNothing);

    await tester.enterText(find.byType(EditableText).at(0), 'محمد فتحي');
    await tester.pumpAndSettle();
    expect(find.text('لوحات العميل اللي فاتت'), findsOneWidget);

    await tester.tap(find.text('س ب ع 2190'));
    await tester.pumpAndSettle();

    expect(
      tester
          .widget<EditableText>(find.byType(EditableText).at(2))
          .controller
          .text,
      'س ب ع 2190',
    );
  });

  testWidgets('an empty save marks the name and the amount', (tester) async {
    await pump(tester);

    await tester.tap(find.text('حفظ'));
    await tester.pumpAndSettle();

    expect(find.text('مطلوب'), findsNWidgets(2));
  });

  for (final locale in testLocales) {
    testWidgets(
      'holds at 320 wide and 1.3x text and meets the guidelines, ${locale.languageCode}',
      (tester) async {
        tester.view.physicalSize = const Size(320, 640);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);

        await pump(tester, locale: locale, textScale: 1.3);

        expect(tester.takeException(), isNull);
        await expectMeetsGuidelines(tester);
      },
    );
  }
}
