import 'dart:async';

import 'package:dartz/dartz.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:mocktail/mocktail.dart';
import 'package:oil/core/constants/app_locales.dart';
import 'package:oil/core/di/dependency_injection.dart';
import 'package:oil/core/error/failures.dart';
import 'package:oil/core/widgets/custom_empty_view.dart';
import 'package:oil/core/widgets/custom_error_view.dart';
import 'package:oil/core/widgets/section_header.dart';
import 'package:oil/features/sales/model/reminder.dart';
import 'package:oil/features/sales/view/reminders_view.dart';
import 'package:oil/features/sales/view/widgets/reminder_tile.dart';
import 'package:oil/features/sales/view_model/reminder_cubit.dart';
import 'package:oil/features/sales/view_model/reminders_cubit.dart';
import 'package:oil/features/sales/view_model/reminders_state.dart';
import 'package:oil/features/settings/view_model/settings_cubit.dart';
import 'package:oil/features/settings/view_model/settings_state.dart';

import '../../../support/pump_app.dart';
import '../../../support/reminders.dart';
import '../../../support/sales.dart';
import '../../../support/settings.dart';

final _today = DateTime(2026, 7, 10);

Reminder _reminder(
  int id, {
  String? phone = '01012345678',
  int days = 1,
  String? name,
}) => sampleReminder(
  saleId: id,
  name: name ?? 'عميل $id',
  phone: phone,
  remindOn: DateTime(2026, 7, 10 + days),
);

RemindersState _state(List<Reminder> all) =>
    RemindersState(all: all, today: _today);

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
    addTearDown(cubit.close);
    final settings = FakeSettingsCubit(
      SettingsLoaded(settings: sampleSettings()),
    );
    addTearDown(settings.close);
    await tester.pumpWidget(
      MultiBlocProvider(
        providers: [
          BlocProvider<RemindersCubit>.value(value: cubit),
          BlocProvider<SettingsCubit>.value(value: settings),
        ],
        child: testApp(
          const RemindersView(),
          framed: false,
          locale: locale,
          textScale: textScale,
        ),
      ),
    );
    return cubit;
  }

  testWidgets('loading shows a spinner under the title', (tester) async {
    await pump(tester, RemindersState(today: _today));

    expect(find.text('معادهم للتغيير'), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
  });

  testWidgets('nothing due shows the empty view', (tester) async {
    await pump(tester, _state([_reminder(1, days: 9)]));

    expect(find.byType(CustomEmptyView), findsOneWidget);
    expect(find.text('محدش معاده دلوقتي'), findsOneWidget);
    expect(find.text('لما يقرّب معاد حد هيظهر هنا'), findsOneWidget);
    expect(find.byType(ReminderTile), findsNothing);
    await expectMeetsGuidelines(tester);
  });

  testWidgets('the sendable rows come first, oldest due first', (tester) async {
    await pump(
      tester,
      _state([
        _reminder(1, days: 2),
        _reminder(2, days: -4),
        _reminder(3, days: 0),
      ]),
    );

    expect(find.byType(ReminderTile), findsNWidgets(3));
    expect(find.text('من غير رقم'), findsNothing);
    final tops = [
      for (final id in [2, 3, 1]) tester.getTopLeft(find.text('عميل $id')).dy,
    ];
    expect(tops, [...tops]..sort());
    expect(find.text('واتساب'), findsNWidgets(3));
    await expectMeetsGuidelines(tester);
  });

  testWidgets('rows with no number sit under their own header', (tester) async {
    await pump(
      tester,
      _state([
        _reminder(1, phone: null, days: 0),
        _reminder(2),
        _reminder(3, phone: null, days: -2),
      ]),
    );

    expect(find.byType(SectionHeader), findsOneWidget);
    expect(find.text('من غير رقم'), findsOneWidget);
    expect(find.text('زوّد رقمه'), findsNWidgets(2));
    expect(find.text('واتساب'), findsOneWidget);
    final header = tester.getTopLeft(find.text('من غير رقم')).dy;
    expect(tester.getTopLeft(find.text('عميل 2')).dy, lessThan(header));
    expect(tester.getTopLeft(find.text('عميل 3')).dy, greaterThan(header));
    expect(
      tester.getTopLeft(find.text('عميل 3')).dy,
      lessThan(tester.getTopLeft(find.text('عميل 1')).dy),
    );
    await expectMeetsGuidelines(tester);
  });

  testWidgets(
    'only rows with no number still list, with no phone group first',
    (tester) async {
      await pump(tester, _state([_reminder(1, phone: null)]));

      expect(find.text('من غير رقم'), findsOneWidget);
      expect(find.text('زوّد رقمه'), findsOneWidget);
      expect(find.byType(CustomEmptyView), findsNothing);
    },
  );

  testWidgets('a failure shows the error with a retry', (tester) async {
    final cubit = await pump(
      tester,
      RemindersState(today: _today, failure: const DatabaseFailure('x')),
    );

    expect(find.byType(CustomErrorView), findsOneWidget);
    expect(find.text('حصلت مشكلة في بيانات المحل، حاول تاني'), findsOneWidget);

    await tester.tap(find.text('حاول تاني'));

    expect(cubit.calls, ['watch']);
  });

  testWidgets('the screen follows its cubit', (tester) async {
    final cubit = await pump(tester, _state([_reminder(1)]));
    expect(find.byType(ReminderTile), findsOneWidget);

    cubit.push(_state([]));
    await tester.pumpAndSettle();
    expect(find.byType(CustomEmptyView), findsOneWidget);

    cubit.push(_state([_reminder(1), _reminder(2)]));
    await tester.pumpAndSettle();
    expect(find.byType(ReminderTile), findsNWidgets(2));
  });

  testWidgets('«زوّد رقمه» opens the reminder sheet for that sale', (
    tester,
  ) async {
    final repository = MockSalesRepository();
    await sl.reset();
    sl.registerFactory(() => ReminderCubit(repository: repository));
    addTearDown(sl.reset);
    await pump(tester, _state([_reminder(1, phone: null)]));

    await tester.tap(find.text('زوّد رقمه'));
    await tester.pumpAndSettle();

    expect(find.text('تذكير تغيير الزيت'), findsOneWidget);
  });

  testWidgets('a send from the screen opens WhatsApp once and marks it', (
    tester,
  ) async {
    final sends = <MethodCall>[];
    final gate = Completer<bool>();
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(
      const MethodChannel('com.flutterknights.oil/whatsapp'),
      (call) {
        sends.add(call);
        return gate.future;
      },
    );
    addTearDown(
      () => messenger.setMockMethodCallHandler(
        const MethodChannel('com.flutterknights.oil/whatsapp'),
        null,
      ),
    );
    final repository = MockSalesRepository();
    registerFallbackValue(DateTime(2026));
    when(
      () => repository.markSent(any(), any()),
    ).thenAnswer((_) async => const Right(unit));
    final real = RemindersCubit(repository: repository, now: () => _today);
    addTearDown(real.close);
    final settings = FakeSettingsCubit(
      SettingsLoaded(settings: sampleSettings()),
    );
    addTearDown(settings.close);
    await tester.pumpWidget(
      MultiBlocProvider(
        providers: [
          BlocProvider<RemindersCubit>.value(value: real),
          BlocProvider<SettingsCubit>.value(value: settings),
        ],
        child: testApp(const RemindersView(), framed: false),
      ),
    );
    final stream = Stream<Either<Failure, List<Reminder>>>.value(
      Right([_reminder(1)]),
    );
    when(() => repository.watchReminders()).thenAnswer((_) => stream);
    real.watch();
    await tester.pump();
    await tester.pump();

    await tester.tap(find.text('واتساب'));
    await tester.tap(find.text('واتساب'));
    gate.complete(true);
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 50)),
    );
    await tester.pump();
    await tester.pumpAndSettle();

    expect(sends, hasLength(1));
    verify(() => repository.markSent(1, _today)).called(1);
    await settleSnackBar(tester);
  });

  for (final locale in testLocales) {
    testWidgets('${locale.languageCode} holds at 1.3 text with no overflow', (
      tester,
    ) async {
      await pump(
        tester,
        _state([
          _reminder(1, name: 'عبد الرحمن أبو العلا الشناوي', days: -5),
          _reminder(2, phone: null),
        ]),
        locale: locale,
        textScale: 1.3,
      );

      expect(tester.takeException(), isNull);
      await expectMeetsGuidelines(tester);
    });
  }
}
