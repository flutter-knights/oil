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
import 'package:oil/core/utils/app_format.dart';
import 'package:oil/features/sales/model/reminder.dart';
import 'package:oil/features/sales/view/widgets/reminder_text.dart';
import 'package:oil/features/sales/view/widgets/reminder_tile.dart';
import 'package:oil/features/sales/view/widgets/reminders_card.dart';
import 'package:oil/features/sales/view_model/reminder_cubit.dart';
import 'package:oil/features/sales/view_model/reminders_cubit.dart';
import 'package:oil/features/settings/view_model/settings_cubit.dart';
import 'package:oil/features/settings/view_model/settings_state.dart';
import 'package:oil/l10n/gen/app_localizations.dart';

import '../../../../support/pump_app.dart';
import '../../../../support/sales.dart';
import '../../../../support/settings.dart';
import '../../../../support/whatsapp.dart';

const _launcher = MethodChannel('plugins.flutter.io/url_launcher');
const _whatsapp = MethodChannel('com.flutterknights.oil/whatsapp');

final _clock = DateTime(2026, 7, 10, 15, 30);

final _reminder = sampleReminder(
  phone: '010 1234 5678',
  remindOn: DateTime(2026, 7, 11),
);

const _failure = DatabaseFailure('x');

String _opened(String name) => 'فتحنا واتساب لـ ${AppFormat.isolate(name)}';

void main() {
  final ar = lookupAppLocalizations(const Locale('ar'));
  late MockSalesRepository repository;
  late StreamController<Either<Failure, List<Reminder>>> stream;
  late RemindersCubit cubit;

  setUpAll(() async {
    await loadAppFonts();
    await initializeDateFormatting();
    registerFallbackValue(DateTime(2026));
  });

  setUp(() async {
    repository = MockSalesRepository();
    stream = StreamController();
    when(() => repository.watchReminders()).thenAnswer((_) => stream.stream);
    when(
      () => repository.markSent(any(), any()),
    ).thenAnswer((_) async => const Right(unit));
    when(
      () => repository.unmarkSent(any()),
    ).thenAnswer((_) async => const Right(unit));
    when(
      () => repository.setReminder(any(), any()),
    ).thenAnswer((_) async => const Right(unit));
    cubit = RemindersCubit(repository: repository, now: () => _clock)..watch();
    await sl.reset();
    sl.registerFactory(() => ReminderCubit(repository: repository));
  });

  tearDown(() async {
    await cubit.close();
    unawaited(stream.close());
    await sl.reset();
  });

  Future<void> settle(WidgetTester tester) async {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 50)),
    );
    await tester.pump();
    await tester.pumpAndSettle();
  }

  Future<void> pumpCard(
    WidgetTester tester, {
    List<Reminder>? rows,
    SettingsState? settings,
    Locale locale = AppLocales.arabic,
  }) async {
    final settingsCubit = FakeSettingsCubit(
      settings ?? SettingsLoaded(settings: sampleSettings()),
    );
    addTearDown(settingsCubit.close);
    await tester.pumpWidget(
      MultiBlocProvider(
        providers: [
          BlocProvider<RemindersCubit>.value(value: cubit),
          BlocProvider<SettingsCubit>.value(value: settingsCubit),
        ],
        child: testApp(const RemindersCard(), locale: locale),
      ),
    );
    stream.add(
      Right([
        ...(rows ?? [_reminder]),
      ]),
    );
    await settle(tester);
  }

  void rowLeavesOnWrite() {
    when(() => repository.markSent(any(), any())).thenAnswer((_) async {
      stream.add(const Right([]));
      return const Right(unit);
    });
  }

  void launcherRefuses() {
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(_launcher, (call) async => false);
    addTearDown(() => messenger.setMockMethodCallHandler(_launcher, null));
  }

  group('«واتساب»', () {
    testWidgets('opens the Arabic message on the normalised number', (
      tester,
    ) async {
      final sends = mockWhatsapp();
      await pumpCard(tester);

      await tester.tap(find.text('واتساب'));
      await settle(tester);

      expect(sends, hasLength(1));
      expect(sends.single.method, 'sendText');
      expect(sends.single.arguments, {
        'text': _reminder.message(ar, 'زيوت التحرير'),
        'phone': '201012345678',
      });
      await settleSnackBar(tester);
    });

    testWidgets('the shop is «appTitle» while settings have not loaded', (
      tester,
    ) async {
      final sends = mockWhatsapp();
      await pumpCard(tester, settings: const SettingsLoading());

      await tester.tap(find.text('واتساب'));
      await settle(tester);

      expect(
        (sends.single.arguments as Map)['text'],
        _reminder.message(ar, ar.appTitle),
      );
      await settleSnackBar(tester);
    });

    testWidgets('marks the sale sent with the clock and offers an undo', (
      tester,
    ) async {
      mockWhatsapp();
      await pumpCard(tester);

      await tester.tap(find.text('واتساب'));
      await settle(tester);

      verify(() => repository.markSent(1078, _clock)).called(1);
      expect(find.text(_opened('أحمد سعيد')), findsOneWidget);
      expect(find.text('تراجع'), findsOneWidget);
      await expectMeetsGuidelines(tester);
      await settleSnackBar(tester);
      expect(find.text(_opened('أحمد سعيد')), findsNothing);
    });

    testWidgets('the English snackbar reads in English', (tester) async {
      mockWhatsapp();
      await pumpCard(tester, locale: AppLocales.english);

      await tester.tap(find.text('WhatsApp'));
      await settle(tester);

      expect(
        find.text('Opened WhatsApp for ${AppFormat.isolate('أحمد سعيد')}'),
        findsOneWidget,
      );
      expect(find.text('Undo'), findsOneWidget);
      await settleSnackBar(tester);
    });

    testWidgets('a double tap opens WhatsApp once and marks it once', (
      tester,
    ) async {
      final sends = <MethodCall>[];
      final gate = Completer<bool>();
      final messenger =
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      messenger.setMockMethodCallHandler(_whatsapp, (call) {
        sends.add(call);
        return gate.future;
      });
      addTearDown(() => messenger.setMockMethodCallHandler(_whatsapp, null));
      await pumpCard(tester);

      await tester.tap(find.text('واتساب'));
      await tester.tap(find.text('واتساب'));
      await tester.pump();
      expect(
        tester.widget<ReminderTile>(find.byType(ReminderTile)).onAction,
        isNull,
      );
      await tester.tap(find.text('واتساب'), warnIfMissed: false);
      gate.complete(true);
      await settle(tester);

      expect(sends, hasLength(1));
      verify(() => repository.markSent(any(), any())).called(1);
      await settleSnackBar(tester);
    });

    testWidgets('a refused open leaves the row and shows no success', (
      tester,
    ) async {
      final sends = mockWhatsapp(reply: false);
      launcherRefuses();
      await pumpCard(tester);

      await tester.tap(find.text('واتساب'));
      await settle(tester);

      expect(sends, hasLength(1));
      verifyNever(() => repository.markSent(any(), any()));
      expect(find.text(ar.genericError), findsOneWidget);
      expect(find.text('تراجع'), findsNothing);
      expect(find.byType(ReminderTile), findsOneWidget);
      await settleSnackBar(tester);
    });

    testWidgets('after a refused open the button works again', (tester) async {
      final sends = mockWhatsapp(reply: false);
      launcherRefuses();
      await pumpCard(tester);
      await tester.tap(find.text('واتساب'));
      await settle(tester);
      await settleSnackBar(tester);

      await tester.tap(find.text('واتساب'));
      await settle(tester);

      expect(sends, hasLength(2));
      await settleSnackBar(tester);
    });

    testWidgets('a failed write shows the failure, not a success', (
      tester,
    ) async {
      mockWhatsapp();
      when(
        () => repository.markSent(any(), any()),
      ).thenAnswer((_) async => const Left(_failure));
      await pumpCard(tester);

      await tester.tap(find.text('واتساب'));
      await settle(tester);

      expect(find.text(ar.databaseError), findsOneWidget);
      expect(find.text(_opened('أحمد سعيد')), findsNothing);
      expect(find.text('تراجع'), findsNothing);
      await settleSnackBar(tester);
    });

    testWidgets('the snackbar and its undo outlive the row that left', (
      tester,
    ) async {
      mockWhatsapp();
      rowLeavesOnWrite();
      await pumpCard(tester);

      await tester.tap(find.text('واتساب'));
      await settle(tester);

      expect(find.byType(ReminderTile), findsNothing);
      expect(find.text(_opened('أحمد سعيد')), findsOneWidget);

      await tester.tap(find.text('تراجع'));
      await settle(tester);

      verify(() => repository.unmarkSent(1078)).called(1);
      expect(find.text(_opened('أحمد سعيد')), findsNothing);
      await settleSnackBar(tester);
    });

    testWidgets('a failed undo shows the failure', (tester) async {
      mockWhatsapp();
      rowLeavesOnWrite();
      when(
        () => repository.unmarkSent(any()),
      ).thenAnswer((_) async => const Left(_failure));
      await pumpCard(tester);
      await tester.tap(find.text('واتساب'));
      await settle(tester);

      await tester.tap(find.text('تراجع'));
      await settle(tester);

      expect(find.text(ar.databaseError), findsOneWidget);
      await settleSnackBar(tester);
    });
  });

  group('the menu', () {
    Future<void> openMenu(WidgetTester tester) async {
      await tester.longPress(find.text('أحمد سعيد'));
      await tester.pumpAndSettle();
    }

    testWidgets('a long press offers to change the date or remove', (
      tester,
    ) async {
      await pumpCard(tester);

      await openMenu(tester);

      expect(find.text('غيّر المعاد'), findsOneWidget);
      expect(find.text('شيل'), findsOneWidget);
      await expectMeetsGuidelines(tester);
    });

    testWidgets('a tap on the row opens it too', (tester) async {
      await pumpCard(tester);

      await tester.tap(find.text('أحمد سعيد'));
      await tester.pumpAndSettle();

      expect(find.text('شيل'), findsOneWidget);
    });

    testWidgets('«غيّر المعاد» opens the reminder sheet', (tester) async {
      await pumpCard(tester);
      await openMenu(tester);

      await tester.tap(find.text('غيّر المعاد'));
      await tester.pumpAndSettle();

      expect(find.text('تذكير تغيير الزيت'), findsOneWidget);
      expect(find.text('شيل'), findsNothing);
    });

    testWidgets('«شيل» deletes the reminder and offers an undo', (
      tester,
    ) async {
      await pumpCard(tester);
      await openMenu(tester);

      await tester.tap(find.text('شيل'));
      await settle(tester);

      verify(() => repository.setReminder(1078, null)).called(1);
      expect(
        find.text('شلنا تذكير ${AppFormat.isolate('أحمد سعيد')}'),
        findsOneWidget,
      );
      expect(find.text('تراجع'), findsOneWidget);
      await settleSnackBar(tester);
    });

    testWidgets('undoing a removal puts the date back', (tester) async {
      await pumpCard(tester);
      await openMenu(tester);
      await tester.tap(find.text('شيل'));
      await settle(tester);

      await tester.tap(find.text('تراجع'));
      await settle(tester);

      verify(() => repository.setReminder(1078, _reminder.remindOn)).called(1);
      await settleSnackBar(tester);
    });

    testWidgets('the undo works after the row left the list', (tester) async {
      when(() => repository.setReminder(any(), null)).thenAnswer((_) async {
        stream.add(const Right([]));
        return const Right(unit);
      });
      await pumpCard(tester);
      await openMenu(tester);

      await tester.tap(find.text('شيل'));
      await settle(tester);
      expect(find.byType(ReminderTile), findsNothing);
      expect(find.text('تراجع'), findsOneWidget);

      await tester.tap(find.text('تراجع'));
      await settle(tester);

      verify(() => repository.setReminder(1078, _reminder.remindOn)).called(1);
      await settleSnackBar(tester);
    });

    testWidgets('a failed removal shows the failure, not a success', (
      tester,
    ) async {
      when(
        () => repository.setReminder(any(), any()),
      ).thenAnswer((_) async => const Left(_failure));
      await pumpCard(tester);
      await openMenu(tester);

      await tester.tap(find.text('شيل'));
      await settle(tester);

      expect(find.text(ar.databaseError), findsOneWidget);
      expect(find.text('تراجع'), findsNothing);
      await settleSnackBar(tester);
    });

    testWidgets('a failed restore shows the failure', (tester) async {
      await pumpCard(tester);
      await openMenu(tester);
      await tester.tap(find.text('شيل'));
      await settle(tester);
      when(
        () => repository.setReminder(any(), any()),
      ).thenAnswer((_) async => const Left(_failure));

      await tester.tap(find.text('تراجع'));
      await settle(tester);

      expect(find.text(ar.databaseError), findsOneWidget);
      await settleSnackBar(tester);
    });
  });
}
