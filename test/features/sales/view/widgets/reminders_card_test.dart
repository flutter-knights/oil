import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:oil/app/routes/app_routes.dart';
import 'package:oil/core/constants/app_locales.dart';
import 'package:oil/features/sales/view/widgets/reminder_tile.dart';
import 'package:oil/features/sales/view/widgets/reminders_card.dart';
import 'package:oil/features/sales/view_model/reminders_cubit.dart';
import 'package:oil/features/sales/view_model/reminders_state.dart';

import '../../../../support/pump_app.dart';
import '../../../../support/reminders.dart';

void main() {
  setUpAll(() async {
    await loadAppFonts();
    await initializeDateFormatting();
  });

  Future<FakeRemindersCubit> pump(
    WidgetTester tester,
    RemindersState state, {
    Locale locale = AppLocales.arabic,
    double textScale = 1,
    bool settled = false,
  }) async {
    final cubit = FakeRemindersCubit(state);
    addTearDown(cubit.close);
    await tester.pumpWidget(
      testApp(
        BlocProvider<RemindersCubit>.value(
          value: cubit,
          child: RemindersCard(settled: settled),
        ),
        locale: locale,
        textScale: textScale,
      ),
    );
    return cubit;
  }

  group('settled, at the end of home', () {
    testWidgets('with nobody left to send, it lists the notified', (
      tester,
    ) async {
      await pump(
        tester,
        remindersState([
          dueReminder(1, sentDaysAgo: 0),
          dueReminder(2, sentDaysAgo: 3),
        ]),
        settled: true,
      );

      expect(find.text('معادهم للتغيير'), findsOneWidget);
      expect(find.text('2'), findsOneWidget);
      expect(find.text('تم التنبيه'), findsNWidgets(2));
      await expectMeetsGuidelines(tester);
    });

    testWidgets('hidden while anyone is left to send', (tester) async {
      await pump(
        tester,
        remindersState([dueReminder(1, sentDaysAgo: 0), dueReminder(2)]),
        settled: true,
      );

      expect(find.byType(ReminderTile), findsNothing);
    });

    testWidgets('the top card hides once everyone is notified', (tester) async {
      await pump(tester, remindersState([dueReminder(1, sentDaysAgo: 0)]));

      expect(find.byType(ReminderTile), findsNothing);
    });
  });

  testWidgets('nothing loaded draws nothing', (tester) async {
    await pump(tester, RemindersState(today: remindersToday));

    expect(find.byType(ReminderTile), findsNothing);
    expect(find.text('معادهم للتغيير'), findsNothing);
  });

  testWidgets('only rows without a phone leave the card hidden', (
    tester,
  ) async {
    await pump(tester, remindersState([dueReminder(1, phone: null)]));

    expect(find.byType(ReminderTile), findsNothing);
    expect(find.text('معادهم للتغيير'), findsNothing);
  });

  testWidgets('rows beyond the window leave it hidden too', (tester) async {
    await pump(tester, remindersState([dueReminder(1, days: 4)]));

    expect(find.text('معادهم للتغيير'), findsNothing);
  });

  testWidgets('the sendable rows show with their count and «واتساب»', (
    tester,
  ) async {
    await pump(
      tester,
      remindersState([dueReminder(1), dueReminder(2, days: 2)]),
    );

    expect(find.text('معادهم للتغيير'), findsOneWidget);
    expect(find.text('2'), findsOneWidget);
    expect(find.byType(ReminderTile), findsNWidgets(2));
    expect(find.text('واتساب'), findsNWidgets(2));
    expect(find.text('عرض الكل'), findsOneWidget);
    await expectMeetsGuidelines(tester);
  });

  testWidgets('a no-phone row is never drawn, nor counted', (tester) async {
    await pump(
      tester,
      remindersState([dueReminder(1), dueReminder(2, phone: null, days: 0)]),
    );

    expect(find.byType(ReminderTile), findsOneWidget);
    expect(find.text('عميل 1'), findsOneWidget);
    expect(find.text('عميل 2'), findsNothing);
    expect(find.text('1'), findsOneWidget);
  });

  testWidgets('three rows at most, the badge counting them all', (
    tester,
  ) async {
    await pump(
      tester,
      remindersState([
        for (var id = 1; id <= 5; id++) dueReminder(id, days: id - 1),
      ]),
    );

    expect(find.byType(ReminderTile), findsNWidgets(3));
    expect(find.text('عميل 1'), findsOneWidget);
    expect(find.text('عميل 3'), findsOneWidget);
    expect(find.text('عميل 4'), findsNothing);
    expect(find.text('4'), findsOneWidget);
  });

  testWidgets('a row in flight has its button disabled', (tester) async {
    await pump(
      tester,
      remindersState([dueReminder(1), dueReminder(2)], sending: {1}),
    );

    final buttons = tester
        .widgetList<ReminderTile>(find.byType(ReminderTile))
        .map((tile) => tile.onAction == null)
        .toList();
    expect(buttons, [true, false]);
  });

  testWidgets('the card follows its cubit', (tester) async {
    final cubit = await pump(tester, remindersState([dueReminder(1)]));
    expect(find.byType(ReminderTile), findsOneWidget);

    cubit.push(remindersState([]));
    await tester.pumpAndSettle();
    expect(find.byType(ReminderTile), findsNothing);
    expect(find.text('معادهم للتغيير'), findsNothing);

    cubit.push(remindersState([dueReminder(1), dueReminder(2)]));
    await tester.pumpAndSettle();
    expect(find.byType(ReminderTile), findsNWidgets(2));
  });

  testWidgets('«عرض الكل» pushes the list screen', (tester) async {
    final cubit = FakeRemindersCubit(remindersState([dueReminder(1)]));
    addTearDown(cubit.close);
    final router = GoRouter(
      routes: [
        GoRoute(
          path: '/',
          builder: (context, _) => Scaffold(
            body: BlocProvider<RemindersCubit>.value(
              value: cubit,
              child: const RemindersCard(),
            ),
          ),
        ),
        GoRoute(
          path: AppRoutes.oilRemindersPath,
          builder: (context, _) => const Text('the list'),
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(testRouterApp(router));

    await tester.tap(find.text('عرض الكل'));
    await tester.pumpAndSettle();

    expect(find.text('the list'), findsOneWidget);
  });

  for (final locale in testLocales) {
    testWidgets('${locale.languageCode} holds at 1.3 text with no overflow', (
      tester,
    ) async {
      await pump(
        tester,
        remindersState([
          sampleReminder(
            saleId: 1,
            name: 'عبد الرحمن أبو العلا الشناوي',
            phone: '01012345678',
            remindOn: DateTime(2026, 7, 5),
          ),
          dueReminder(2),
        ]),
        locale: locale,
        textScale: 1.3,
      );

      expect(tester.takeException(), isNull);
      await expectMeetsGuidelines(tester);
    });
  }
}
