import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:oil/core/utils/app_format.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:oil/app/routes/app_routes.dart';
import 'package:oil/core/constants/app_locales.dart';
import 'package:oil/core/widgets/custom_badge.dart';
import 'package:oil/core/widgets/divided_list.dart';
import 'package:oil/features/products/model/oil_change.dart';
import 'package:oil/features/reminders/model/reminders.dart';
import 'package:oil/features/reminders/view/widgets/reminder_tile.dart';
import 'package:oil/features/reminders/view/widgets/reminders_card.dart';
import 'package:oil/features/reminders/view_model/reminders_cubit.dart';
import 'package:oil/features/reminders/view_model/reminders_state.dart';
import 'package:oil/features/settings/view_model/settings_cubit.dart';
import 'package:oil/features/settings/view_model/settings_state.dart';

import '../../../../support/pump_app.dart';
import '../../../../support/reminders.dart';
import '../../../../support/settings.dart';
import '../../../../support/whatsapp.dart';

const _launcher = MethodChannel('plugins.flutter.io/url_launcher');
final _today = DateTime(2026, 12, 12);

final _khaled = sampleReminder();
final _hassan = sampleReminder(
  key: 'b',
  customerId: 2,
  name: 'حسن إبراهيم',
  phone: '01123456789',
  plate: 'ص ع ف 8830',
  lastVisit: DateTime(2026, 9, 6, 11),
  due: DateTime(2026, 12, 6, 11),
  status: OilStatus.late,
);
final _magdy = sampleReminder(
  key: 'c',
  customerId: 3,
  name: 'مجدي فتحي',
  plate: 'ب ص ك 7745',
  due: DateTime(2026, 12, 20, 10),
  status: OilStatus.soon,
);
final _sami = sampleReminder(
  key: 'd',
  customerId: 4,
  name: 'سامي حسين',
  phone: '01234567890',
  plate: 'أ ن ر 1122',
  ownGap: true,
);
final _yasser = sampleReminder(
  key: 'e',
  customerId: 5,
  name: 'ياسر عادل',
  phone: '01555555555',
  plate: null,
);
final _noPhone = sampleReminder(
  key: 'f',
  customerId: 6,
  name: 'نبيل صلاح',
  phone: null,
);
final _recent = sampleReminder(
  key: 'g',
  customerId: 7,
  name: 'وليد سمير',
  reminded: 1,
  remindedAt: DateTime(2026, 12, 10, 11),
);

RemindersState _state([Reminders? reminders]) => RemindersState(
  today: _today,
  startedOn: DateTime(2026, 12, 1),
  reminders: reminders,
);

RemindersState _due(List<Reminder> due) => _state(Reminders(due: due));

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
  }) async {
    final cubit = FakeRemindersCubit(state);
    final settings = FakeSettingsCubit(
      SettingsLoaded(settings: sampleSettings()),
    );
    addTearDown(cubit.close);
    addTearDown(settings.close);
    final router = GoRouter(
      routes: [
        GoRoute(
          path: '/',
          builder: (context, _) => MultiBlocProvider(
            providers: [
              BlocProvider<RemindersCubit>.value(value: cubit),
              BlocProvider<SettingsCubit>.value(value: settings),
            ],
            child: const Scaffold(
              body: SafeArea(
                child: SingleChildScrollView(
                  padding: EdgeInsets.all(16),
                  child: RemindersCard(),
                ),
              ),
            ),
          ),
        ),
        GoRoute(
          path: AppRoutes.oilRemindersPath,
          builder: (context, _) => const Text('all reminders'),
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      testRouterApp(router, locale: locale, textScale: textScale),
    );
    return cubit;
  }

  List<MethodCall> stubLauncher({bool launches = true}) {
    final calls = <MethodCall>[];
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(_launcher, (call) async {
      calls.add(call);
      return launches;
    });
    addTearDown(() => messenger.setMockMethodCallHandler(_launcher, null));
    return calls;
  }

  Future<void> waitForChannels(WidgetTester tester) async {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 50)),
    );
    await tester.pump();
  }

  testWidgets('nothing shows while the reminders load', (tester) async {
    await pump(tester, _state());

    expect(find.byType(DividedList), findsNothing);
    expect(find.text('معادهم للتغيير'), findsNothing);
  });

  testWidgets('nothing shows when nobody is due', (tester) async {
    await pump(tester, _state(const Reminders()));

    expect(find.byType(DividedList), findsNothing);
  });

  testWidgets('only people without a phone or reminded lately show nothing', (
    tester,
  ) async {
    await pump(
      tester,
      _state(Reminders(noPhone: [_noPhone], recent: [_recent])),
    );

    expect(find.byType(DividedList), findsNothing);
    expect(find.text('نبيل صلاح'), findsNothing);
    expect(find.text('وليد سمير'), findsNothing);
  });

  testWidgets('three of five show with the badge counting all five', (
    tester,
  ) async {
    await pump(tester, _due([_hassan, _khaled, _magdy, _sami, _yasser]));

    expect(find.text('معادهم للتغيير'), findsOneWidget);
    expect(find.widgetWithText(CustomBadge, '5'), findsOneWidget);
    expect(find.byType(ReminderTile), findsNWidgets(3));
    expect(find.text('حسن إبراهيم'), findsOneWidget);
    expect(find.text('خالد منصور'), findsOneWidget);
    expect(find.text('مجدي فتحي'), findsOneWidget);
    expect(find.text('سامي حسين'), findsNothing);
    expect(find.text('ياسر عادل'), findsNothing);
    final order = [
      for (final name in ['حسن إبراهيم', 'خالد منصور', 'مجدي فتحي'])
        tester.getTopLeft(find.text(name)).dy,
    ];
    expect(order, [...order]..sort());
  });

  testWidgets('the rows without a phone or reminded lately stay off the card', (
    tester,
  ) async {
    await pump(
      tester,
      _state(Reminders(due: [_khaled], noPhone: [_noPhone], recent: [_recent])),
    );

    expect(find.byType(ReminderTile), findsOneWidget);
    expect(find.widgetWithText(CustomBadge, '1'), findsOneWidget);
    expect(find.text('نبيل صلاح'), findsNothing);
    expect(find.text('وليد سمير'), findsNothing);
  });

  testWidgets('the title and the button read in English', (tester) async {
    await pump(tester, _due([_khaled]), locale: AppLocales.english);

    expect(find.text('Due for an oil change'), findsOneWidget);
    expect(find.text('View all'), findsOneWidget);
    expect(
      find.byTooltip('Send to ${AppFormat.isolate('خالد منصور')}'),
      findsOneWidget,
    );
  });

  testWidgets('«عرض الكل» pushes the whole list', (tester) async {
    await pump(tester, _due([_khaled]));

    await tester.tap(find.text('عرض الكل'));
    await tester.pumpAndSettle();

    expect(find.text('all reminders'), findsOneWidget);
    expect(find.byType(RemindersCard), findsNothing);
  });

  testWidgets('a row opens the exits sheet and an exit goes to the cubit', (
    tester,
  ) async {
    final cubit = await pump(tester, _due([_khaled, _hassan]));

    await tester.tap(find.text('خالد منصور'));
    await tester.pumpAndSettle();

    expect(find.text('غيّرها عند حد تاني'), findsOneWidget);
    expect(find.text('فكّرني بعد أسبوعين'), findsOneWidget);
    expect(find.text('العربية دي مش هترجع'), findsOneWidget);
    expect(cubit.calls, isEmpty);

    await tester.tap(find.text('فكّرني بعد أسبوعين'));
    await tester.pumpAndSettle();

    expect(cubit.calls, ['snoozed a']);
    expect(
      find.text('${AppFormat.isolate('خالد منصور')} هيرجع للقايمة بعد أسبوعين'),
      findsOneWidget,
    );

    await tester.tap(find.text('تراجع'));
    expect(cubit.calls, ['snoozed a', 'restore a']);
    await settleSnackBar(tester);
  });

  testWidgets('closing the exits sheet changes nothing', (tester) async {
    final cubit = await pump(tester, _due([_khaled]));

    await tester.tap(find.text('خالد منصور'));
    await tester.pumpAndSettle();
    await tester.tapAt(const Offset(10, 10));
    await tester.pumpAndSettle();

    expect(find.text('غيّرها عند حد تاني'), findsNothing);
    expect(cubit.calls, isEmpty);
  });

  testWidgets('the send button opens that customer\'s chat and logs it', (
    tester,
  ) async {
    final sends = mockWhatsapp();
    stubLauncher();
    final cubit = await pump(tester, _due([_hassan, _khaled]));

    await tester.tap(
      find.byTooltip('ابعت لـ ${AppFormat.isolate('خالد منصور')}'),
    );
    await waitForChannels(tester);

    expect(sends, hasLength(1));
    expect(sends.single.method, 'sendText');
    final arguments = sends.single.arguments as Map;
    expect(arguments['phone'], '201012345678');
    expect(
      arguments['text'],
      allOf(contains('خالد منصور'), contains('زيوت التحرير')),
    );
    expect(cubit.calls, ['opened a']);
    expect(
      find.text('فتحنا واتساب لـ ${AppFormat.isolate('خالد منصور')}'),
      findsOneWidget,
    );

    await tester.pump(const Duration(milliseconds: 500));
    await tester.tap(find.text('تراجع'));
    expect(cubit.calls, ['opened a', 'restore a']);
    await settleSnackBar(tester);
  });

  testWidgets('a send that opens nothing logs nothing and says so', (
    tester,
  ) async {
    mockWhatsapp(reply: false);
    stubLauncher(launches: false);
    final cubit = await pump(tester, _due([_khaled]));

    await tester.tap(
      find.byTooltip('ابعت لـ ${AppFormat.isolate('خالد منصور')}'),
    );
    await waitForChannels(tester);

    expect(cubit.calls, isEmpty);
    expect(find.text('حصلت مشكلة، حاول تاني'), findsOneWidget);
    await settleSnackBar(tester);
  });

  testWidgets('the card follows the cubit and ignores unrelated changes', (
    tester,
  ) async {
    final cubit = await pump(tester, _due([_khaled]));
    final list = tester.widget(find.byType(DividedList));

    cubit.push(_due([_khaled]).copyWith(startedOn: DateTime(2026, 11, 1)));
    await tester.pumpAndSettle();

    expect(tester.widget(find.byType(DividedList)), same(list));

    cubit.push(_due([_hassan, _khaled]));
    await tester.pumpAndSettle();

    expect(find.byType(ReminderTile), findsNWidgets(2));
    expect(find.widgetWithText(CustomBadge, '2'), findsOneWidget);

    cubit.push(_state(const Reminders()));
    await tester.pumpAndSettle();

    expect(find.byType(DividedList), findsNothing);
  });

  testWidgets('a new day redraws the rows', (tester) async {
    final cubit = await pump(tester, _due([_hassan]));

    expect(find.textContaining('المعاد كان يوم'), findsOneWidget);

    cubit.push(_due([_hassan]).copyWith(today: DateTime(2026, 12, 13)));
    await tester.pumpAndSettle();

    expect(find.byType(ReminderTile), findsOneWidget);
    expect(
      tester.widget<ReminderTile>(find.byType(ReminderTile)).today,
      DateTime(2026, 12, 13),
    );
  });

  for (final locale in testLocales) {
    testWidgets(
      'holds at 320 wide and 1.3x text with five due, ${locale.languageCode}',
      (tester) async {
        tester.view.physicalSize = const Size(320, 900);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);

        await pump(
          tester,
          _due([
            sampleReminder(
              name: 'عبد الرحمن أبو العلا الشناوي',
              plate: 'ع ب د 1234',
              ownGap: true,
              status: OilStatus.late,
            ),
            _hassan,
            _khaled,
            _magdy,
            _sami,
          ]),
          locale: locale,
          textScale: 1.3,
        );

        expect(tester.takeException(), isNull);
        expect(find.byType(ReminderTile), findsNWidgets(3));
        await expectMeetsGuidelines(tester, contrast: true);
      },
    );

    testWidgets(
      'holds at 320 wide and 2x text with the sheet open, ${locale.languageCode}',
      (tester) async {
        tester.view.physicalSize = const Size(320, 900);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);

        await pump(tester, _due([_khaled]), locale: locale, textScale: 2);

        expect(tester.takeException(), isNull);

        await tester.tap(find.text('خالد منصور'));
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        await expectMeetsGuidelines(tester);
      },
    );
  }
}
