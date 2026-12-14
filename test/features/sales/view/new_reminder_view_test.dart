import 'package:dartz/dartz.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:mocktail/mocktail.dart';
import 'package:oil/core/constants/app_locales.dart';
import 'package:oil/core/widgets/app_switch_tile.dart';
import 'package:oil/core/widgets/choice_chips.dart';
import 'package:oil/core/widgets/custom_segmented_control.dart';
import 'package:oil/features/products/model/oil_change.dart';
import 'package:oil/features/sales/model/reminder.dart';
import 'package:oil/features/sales/view/new_reminder_view.dart';
import 'package:oil/features/sales/view_model/new_reminder_cubit.dart';

import '../../../support/pump_app.dart';
import '../../../support/sales.dart';

void main() {
  late MockSalesRepository repository;

  setUpAll(() async {
    await loadAppFonts();
    await initializeDateFormatting();
    registerFallbackValue(sampleReminderDraft());
  });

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
    when(
      () => repository.addReminder(any()),
    ).thenAnswer((_) async => const Right(9));
  });

  Future<NewReminderCubit> pump(
    WidgetTester tester, {
    Locale locale = AppLocales.arabic,
    double textScale = 1,
  }) async {
    final cubit = NewReminderCubit(
      repository: repository,
      now: () => DateTime(2026, 7, 10, 15),
    );
    final router = GoRouter(
      routes: [
        GoRoute(path: '/', builder: (context, state) => const Text('home')),
        GoRoute(
          path: '/new',
          builder: (context, state) => BlocProvider(
            create: (_) => cubit..start(customerId: 4),
            child: NewReminderView(pickPhone: () async => null),
          ),
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      testRouterApp(router, locale: locale, textScale: textScale),
    );
    router.push('/new');
    await tester.pumpAndSettle();
    return cubit;
  }

  testWidgets('the kind control reads «زيت ماتور» then «زيت فتيس»', (
    tester,
  ) async {
    await pump(tester);

    final control = tester.widget<CustomSegmentedControl<OilKind>>(
      find.byType(CustomSegmentedControl<OilKind>),
    );
    expect(control.segments, [
      (OilKind.engine, 'زيت ماتور'),
      (OilKind.gearbox, 'زيت فتيس'),
    ]);
    expect(control.selected, OilKind.engine);
    expect(find.text('محمد فتحي'), findsOneWidget);
    expect(find.text('01012345678'), findsOneWidget);
  });

  testWidgets('there is no switch row', (tester) async {
    await pump(tester);

    expect(find.byType(AppSwitchTile), findsNothing);
    expect(find.byType(ChoiceChips<ReminderSpan>), findsOneWidget);
    expect(find.text('يوم التغيير'), findsOneWidget);
    expect(find.text('المعاد بعد 123 يوم'), findsOneWidget);
  });

  testWidgets('a past date shows «المعاد عدّى من …»', (tester) async {
    final cubit = await pump(tester);

    cubit.changedOnPicked(DateTime(2025, 8, 1));
    await tester.pumpAndSettle();

    expect(find.text('المعاد عدّى من 221 يوم'), findsOneWidget);
  });

  testWidgets('save pops and shows «اتسجل التذكير»', (tester) async {
    await pump(tester);

    await tester.tap(find.text('حفظ'));
    await tester.pumpAndSettle();

    expect(find.text('home'), findsOneWidget);
    expect(find.text('اتسجل التذكير'), findsOneWidget);
    verify(() => repository.addReminder(any())).called(1);
    await settleSnackBar(tester);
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
