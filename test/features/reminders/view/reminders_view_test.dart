import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:oil/core/utils/app_format.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:oil/app/theme/app_icons.dart';
import 'package:oil/core/constants/app_locales.dart';
import 'package:oil/core/error/failures.dart';
import 'package:oil/features/products/model/oil_change.dart';
import 'package:oil/features/reminders/model/reminders.dart';
import 'package:oil/features/reminders/view/reminders_view.dart';
import 'package:oil/features/reminders/view_model/reminders_cubit.dart';
import 'package:oil/features/reminders/view_model/reminders_state.dart';
import 'package:oil/features/settings/view_model/settings_cubit.dart';
import 'package:oil/features/settings/view_model/settings_state.dart';

import '../../../support/pump_app.dart';
import '../../../support/reminders.dart';
import '../../../support/settings.dart';
import '../../../support/whatsapp.dart';

const _launcher = MethodChannel('plugins.flutter.io/url_launcher');
const _genericError = 'حصلت مشكلة، حاول تاني';
final _today = DateTime(2026, 12, 12);
final _startedOn = DateTime(2026, 12, 1);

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
  phone: null,
  plate: 'ب ص ك 7745',
  lastVisit: DateTime(2026, 8, 25, 10),
  due: DateTime(2026, 12, 25, 10),
  status: OilStatus.soon,
);
final _sami = sampleReminder(
  key: 'd',
  customerId: 4,
  name: 'سامي حسين',
  phone: '01234567890',
  plate: 'أ ن ر 1122',
  reminded: 1,
  remindedAt: DateTime(2026, 12, 10, 11),
);

RemindersState _listWith(Reminder recent) => RemindersState(
  today: _today,
  startedOn: _startedOn,
  reminders: Reminders(
    due: [_hassan, _khaled],
    noPhone: [_magdy],
    recent: [recent],
  ),
);

final _full = _listWith(_sami);
final _remindedToday = _listWith(
  sampleReminder(
    key: 'd',
    customerId: 4,
    name: 'سامي حسين',
    phone: '01234567890',
    plate: 'أ ن ر 1122',
    reminded: 1,
    remindedAt: DateTime(2026, 12, 12, 9),
  ),
);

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
    await tester.pumpWidget(
      testApp(
        MultiBlocProvider(
          providers: [
            BlocProvider<RemindersCubit>.value(value: cubit),
            BlocProvider<SettingsCubit>.value(value: settings),
          ],
          child: const RemindersView(),
        ),
        framed: false,
        locale: locale,
        textScale: textScale,
      ),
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

  testWidgets('loading shows a spinner and no summary', (tester) async {
    await pump(tester, RemindersState(today: _today));

    expect(find.text('معادهم للتغيير'), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    expect(find.textContaining('المواعيد تقريبية'), findsNothing);
  });

  testWidgets('a failure shows the message and retry starts the cubit', (
    tester,
  ) async {
    final cubit = await pump(
      tester,
      RemindersState(
        today: _today,
        reminders: const Reminders(),
        failure: const DatabaseFailure('x'),
      ),
    );

    expect(find.text('حصلت مشكلة في بيانات المحل، حاول تاني'), findsOneWidget);
    await tester.tap(find.text('حاول تاني'));
    expect(cubit.calls, ['start']);
  });

  testWidgets('nobody due shows the empty state and the footer', (
    tester,
  ) async {
    await pump(
      tester,
      RemindersState(
        today: _today,
        startedOn: _startedOn,
        reminders: const Reminders(),
      ),
    );

    expect(find.text('محدش معاده دلوقتي'), findsOneWidget);
    expect(find.text('لما يقرّب معاد حد هيظهر هنا'), findsOneWidget);
    expect(
      find.text('بنعرض من 1 ديسمبر، اللي معاده قبل كده مش ظاهر'),
      findsOneWidget,
    );
    expect(find.byIcon(AppIcons.droplet), findsOneWidget);
    expect(find.textContaining('المواعيد تقريبية'), findsNothing);
  });

  testWidgets('without a start day the footer is left out', (tester) async {
    await pump(
      tester,
      RemindersState(today: _today, reminders: const Reminders()),
    );

    expect(find.textContaining('بنعرض من'), findsNothing);
  });

  testWidgets(
    'the list shows due rows, a no-phone section without a send button and a recent section',
    (tester) async {
      await pump(tester, _full);

      expect(find.text('3 عملاء · المواعيد تقريبية'), findsOneWidget);
      expect(find.text('حسن إبراهيم'), findsOneWidget);
      expect(find.text('خالد منصور'), findsOneWidget);
      expect(find.text('متأخر'), findsOneWidget);
      expect(find.text('معاده'), findsOneWidget);
      expect(find.text('مش هنقدر نبعتلهم من هنا'), findsOneWidget);
      expect(find.text('مجدي فتحي'), findsOneWidget);
      expect(
        find.byTooltip('ابعت لـ ${AppFormat.isolate('مجدي فتحي')}'),
        findsNothing,
      );
      expect(find.text('اتفكّروا قريب'), findsOneWidget);
      expect(find.text('ظاهرين تاني بعد 14 يوم من التذكير'), findsOneWidget);
      expect(find.text('سامي حسين'), findsOneWidget);
      expect(find.text('اتفكّر 10 ديسمبر'), findsOneWidget);
      expect(find.byIcon(AppIcons.whatsapp), findsNWidgets(3));
      expect(
        find.text('بنعرض من 1 ديسمبر، اللي معاده قبل كده مش ظاهر'),
        findsOneWidget,
      );
      expect(
        tester.getTopLeft(find.text('حسن إبراهيم')).dy,
        lessThan(tester.getTopLeft(find.text('خالد منصور')).dy),
      );
      expect(
        tester.getTopLeft(find.text('خالد منصور')).dy,
        lessThan(tester.getTopLeft(find.text('مجدي فتحي')).dy),
      );
      expect(
        tester.getTopLeft(find.text('مجدي فتحي')).dy,
        lessThan(tester.getTopLeft(find.text('سامي حسين')).dy),
      );
      await expectMeetsGuidelines(tester);
    },
  );

  testWidgets('only recent customers leave the summary out', (tester) async {
    await pump(
      tester,
      RemindersState(
        today: _today,
        startedOn: _startedOn,
        reminders: Reminders(recent: [_sami]),
      ),
    );

    expect(find.text('سامي حسين'), findsOneWidget);
    expect(find.textContaining('المواعيد تقريبية'), findsNothing);
  });

  testWidgets('the English list reads in English', (tester) async {
    await pump(tester, _full, locale: AppLocales.english);

    expect(find.text('Due for an oil change'), findsOneWidget);
    expect(find.text('3 customers · dates are approximate'), findsOneWidget);
    expect(find.text('Reminded lately'), findsOneWidget);
    expect(find.text('We cannot send to them from here'), findsOneWidget);
    expect(
      find.text('Showing from 1 December; older dates are hidden'),
      findsOneWidget,
    );
  });

  testWidgets(
    'a new state replaces the list: a snoozed customer leaves and the summary follows',
    (tester) async {
      final cubit = await pump(tester, _full);

      cubit.push(
        RemindersState(
          today: _today,
          startedOn: _startedOn,
          reminders: Reminders(due: [_hassan], recent: [_sami]),
        ),
      );
      await tester.pump();

      expect(find.text('خالد منصور'), findsNothing);
      expect(find.text('عميل واحد · المواعيد تقريبية'), findsOneWidget);
    },
  );

  testWidgets(
    'a row opens the exits sheet, a snooze is applied and its undo restores the entry',
    (tester) async {
      final cubit = await pump(tester, _full);

      await tester.tap(find.text('خالد منصور'));
      await tester.pumpAndSettle();
      expect(find.text('فكّرني بعد أسبوعين'), findsOneWidget);
      expect(find.text('غيّرها عند حد تاني'), findsOneWidget);
      expect(find.text('العربية دي مش هترجع'), findsOneWidget);

      await tester.tap(find.text('فكّرني بعد أسبوعين'));
      await tester.pumpAndSettle();

      expect(cubit.calls, ['snoozed a']);
      expect(find.text('فكّرني بعد أسبوعين'), findsNothing);
      expect(
        find.text(
          '${AppFormat.isolate('خالد منصور')} هيرجع للقايمة بعد أسبوعين',
        ),
        findsOneWidget,
      );

      await tester.tap(find.text('تراجع'));
      await tester.pump();

      expect(cubit.calls, ['snoozed a', 'restore a']);
      await settleSnackBar(tester);
    },
  );

  for (final (label, call) in [
    ('غيّرها عند حد تاني', 'elsewhere a'),
    ('العربية دي مش هترجع', 'stopped a'),
  ]) {
    testWidgets('«$label» on the sheet calls $call', (tester) async {
      final cubit = await pump(tester, _full);

      await tester.tap(find.text('خالد منصور'));
      await tester.pumpAndSettle();
      await tester.tap(find.text(label));
      await tester.pumpAndSettle();

      expect(cubit.calls, [call]);
      await settleSnackBar(tester);
    });
  }

  testWidgets('closing the sheet changes nothing', (tester) async {
    final cubit = await pump(tester, _full);

    await tester.tap(find.text('خالد منصور'));
    await tester.pumpAndSettle();
    await tester.tapAt(const Offset(10, 10));
    await tester.pumpAndSettle();

    expect(cubit.calls, isEmpty);
    expect(find.text('فكّرني بعد أسبوعين'), findsNothing);
  });

  testWidgets('a no-phone row opens the same sheet', (tester) async {
    final cubit = await pump(tester, _full);

    await tester.tap(find.text('مجدي فتحي'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('العربية دي مش هترجع'));
    await tester.pumpAndSettle();

    expect(cubit.calls, ['stopped c']);
    await settleSnackBar(tester);
  });

  testWidgets(
    'the WhatsApp button sends the message, marks it opened and offers an undo',
    (tester) async {
      final sends = mockWhatsapp();
      final cubit = await pump(tester, _full);

      await tester.tap(
        find.byTooltip('ابعت لـ ${AppFormat.isolate('خالد منصور')}'),
      );
      await waitForChannels(tester);
      await tester.pumpAndSettle();

      expect(sends, hasLength(1));
      expect(sends.single.method, 'sendText');
      final sent = sends.single.arguments as Map;
      expect(sent['phone'], '201012345678');
      expect(sent['text'], contains('خالد منصور'));
      expect(sent['text'], contains('زيوت التحرير'));
      expect(cubit.calls, ['opened a']);
      expect(
        find.text('فتحنا واتساب لـ ${AppFormat.isolate('خالد منصور')}'),
        findsOneWidget,
      );

      await tester.tap(find.text('تراجع'));
      await tester.pump();

      expect(cubit.calls, ['opened a', 'restore a']);
      await settleSnackBar(tester);
    },
  );

  testWidgets('a recent row sends from its own button', (tester) async {
    final sends = mockWhatsapp();
    final cubit = await pump(tester, _full);

    await tester.tap(
      find.byTooltip('ابعت لـ ${AppFormat.isolate('سامي حسين')}'),
    );
    await waitForChannels(tester);

    expect((sends.single.arguments as Map)['phone'], '201234567890');
    expect(cubit.calls, ['opened d']);
    await settleSnackBar(tester);
  });

  testWidgets('a send nothing can open changes nothing and shows the error', (
    tester,
  ) async {
    mockWhatsapp(reply: false);
    final launches = stubLauncher(launches: false);
    final cubit = await pump(tester, _full);

    await tester.tap(
      find.byTooltip('ابعت لـ ${AppFormat.isolate('خالد منصور')}'),
    );
    await waitForChannels(tester);

    expect(launches, hasLength(1));
    expect(cubit.calls, isEmpty);
    expect(
      find.text('فتحنا واتساب لـ ${AppFormat.isolate('خالد منصور')}'),
      findsNothing,
    );
    expect(find.text(_genericError), findsOneWidget);
    await settleSnackBar(tester);
  });

  final states = {
    'loading': RemindersState(today: _today),
    'failure': RemindersState(
      today: _today,
      reminders: const Reminders(),
      failure: const DatabaseFailure('x'),
    ),
    'empty': RemindersState(
      today: _today,
      startedOn: _startedOn,
      reminders: const Reminders(),
    ),
    'full': _remindedToday,
  };

  for (final locale in testLocales) {
    for (final entry in states.entries) {
      testWidgets(
        'holds at 320 wide and 1.3x text and meets the guidelines, ${entry.key}, ${locale.languageCode}',
        (tester) async {
          tester.view.physicalSize = const Size(320, 640);
          tester.view.devicePixelRatio = 1;
          addTearDown(tester.view.reset);

          await pump(tester, entry.value, locale: locale, textScale: 1.3);

          expect(tester.takeException(), isNull);
          await expectMeetsGuidelines(tester);
        },
      );
    }
  }
  testWidgets(
    'the reminded-on badge holds at 320 wide and 1.3x text in English',
    (tester) async {
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      await pump(tester, _full, locale: AppLocales.english, textScale: 1.3);

      expect(tester.takeException(), isNull);
    },
  );
}
