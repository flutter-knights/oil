import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:oil/core/constants/app_locales.dart';
import 'package:oil/core/error/failures.dart';
import 'package:oil/core/utils/app_format.dart';
import 'package:oil/features/reminders/model/reminder_entry.dart';
import 'package:oil/features/reminders/model/reminders.dart';
import 'package:oil/features/reminders/view/widgets/reminder_actions.dart';
import 'package:oil/features/reminders/view_model/reminders_cubit.dart';
import 'package:oil/features/reminders/view_model/reminders_state.dart';
import 'package:oil/features/settings/view_model/settings_cubit.dart';
import 'package:oil/features/settings/view_model/settings_state.dart';

import '../../../../support/pump_app.dart';
import '../../../../support/reminders.dart';
import '../../../../support/settings.dart';
import '../../../../support/whatsapp.dart';

const _launcher = MethodChannel('plugins.flutter.io/url_launcher');
const _whatsapp = MethodChannel('com.flutterknights.oil/whatsapp');

final _today = DateTime(2026, 12, 12);

final _previous = ReminderEntry(visitAt: DateTime(2026, 8, 12, 15), count: 1);

class _Cubit extends FakeRemindersCubit {
  _Cubit([DateTime? today]) : super(RemindersState(today: today ?? _today));

  ReminderEntry? restoredWith;

  @override
  ReminderEntry? opened(Reminder reminder) {
    super.opened(reminder);
    return _previous;
  }

  @override
  ReminderEntry? changedElsewhere(Reminder reminder) {
    super.changedElsewhere(reminder);
    return _previous;
  }

  @override
  ReminderEntry? snoozed(Reminder reminder) {
    super.snoozed(reminder);
    return _previous;
  }

  @override
  ReminderEntry? stopped(Reminder reminder) {
    super.stopped(reminder);
    return _previous;
  }

  @override
  void restore(String key, ReminderEntry? previous) {
    super.restore(key, previous);
    restoredWith = previous;
  }
}

List<MethodCall> _stubLauncher({bool launches = true}) {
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

Widget _host(
  _Cubit cubit,
  void Function(BuildContext context) onPressed, {
  SettingsState? settings,
  Locale locale = AppLocales.arabic,
}) => MultiBlocProvider(
  providers: [
    BlocProvider<RemindersCubit>.value(value: cubit),
    BlocProvider<SettingsCubit>.value(
      value: FakeSettingsCubit(
        settings ?? SettingsLoaded(settings: sampleSettings()),
      ),
    ),
  ],
  child: launcherApp(onPressed, locale: locale),
);

Future<void> _settle(WidgetTester tester) async {
  await tester.runAsync(
    () => Future<void>.delayed(const Duration(milliseconds: 50)),
  );
  await tester.pump();
  await tester.pumpAndSettle();
}

Future<void> _tapLauncher(WidgetTester tester) async {
  await tester.tap(find.text('افتح'));
  await _settle(tester);
}

String _firstMessage({String shop = 'زيوت التحرير'}) =>
    'أهلًا يا ${AppFormat.isolate('خالد منصور')}، معاك ${AppFormat.isolate(shop)}. آخر مرة غيّرنا زيت عربية ${AppFormat.isolate('ح د ر 3306')} كانت في شهر أغسطس، ومعاد التغيير الجاي قرّب تقريبًا. تنوّرنا في أي وقت.';

String _secondMessage() =>
    'أهلًا يا ${AppFormat.isolate('خالد منصور')}، تذكير بسيط من ${AppFormat.isolate('زيوت التحرير')}: آخر تغيير زيت لعربية ${AppFormat.isolate('ح د ر 3306')} كان في شهر أغسطس. لو غيّرته في مكان تاني، قولّنا ومش هنفكّرك تاني.';

void main() {
  setUpAll(() async {
    await initializeDateFormatting();
    await loadAppFonts();
  });

  group('sendReminder', () {
    for (final locale in testLocales) {
      final (opened, undo) = locale == AppLocales.arabic
          ? ('فتحنا واتساب لـ ${AppFormat.isolate('خالد منصور')}', 'تراجع')
          : ('Opened WhatsApp for ${AppFormat.isolate('خالد منصور')}', 'Undo');

      group(locale.languageCode, () {
        testWidgets('sends the Arabic first message to the normalised number', (
          tester,
        ) async {
          final sends = mockWhatsapp();
          final cubit = _Cubit();
          await tester.pumpWidget(
            _host(
              cubit,
              (context) =>
                  sendReminder(context, sampleReminder(phone: '010 1234 5678')),
              locale: locale,
            ),
          );

          await _tapLauncher(tester);

          expect(sends, hasLength(1));
          expect(sends.single.method, 'sendText');
          expect(sends.single.arguments, {
            'text': _firstMessage(),
            'phone': '201012345678',
          });
          await settleSnackBar(tester);
        });

        testWidgets('a reminder already sent once gets the second message', (
          tester,
        ) async {
          final sends = mockWhatsapp();
          final cubit = _Cubit();
          await tester.pumpWidget(
            _host(
              cubit,
              (context) => sendReminder(context, sampleReminder(reminded: 1)),
              locale: locale,
            ),
          );

          await _tapLauncher(tester);

          expect((sends.single.arguments as Map)['text'], _secondMessage());
          await settleSnackBar(tester);
        });

        testWidgets('a car with no plate is «عربيتك» in the message', (
          tester,
        ) async {
          final sends = mockWhatsapp();
          final cubit = _Cubit();
          await tester.pumpWidget(
            _host(
              cubit,
              (context) => sendReminder(context, sampleReminder(plate: null)),
              locale: locale,
            ),
          );

          await _tapLauncher(tester);

          final text = (sends.single.arguments as Map)['text'] as String;
          expect(text, contains('عربيتك'));
          expect(text, isNot(contains('3306')));
          await settleSnackBar(tester);
        });

        testWidgets('opening WhatsApp records it and offers an undo', (
          tester,
        ) async {
          mockWhatsapp();
          final cubit = _Cubit();
          await tester.pumpWidget(
            _host(
              cubit,
              (context) => sendReminder(context, sampleReminder()),
              locale: locale,
            ),
          );

          await _tapLauncher(tester);

          expect(cubit.calls, ['opened a']);
          expect(find.text(opened), findsOneWidget);
          expect(find.text(undo), findsOneWidget);
          await expectMeetsGuidelines(tester, contrast: true);

          await settleSnackBar(tester);
          expect(find.text(opened), findsNothing);
          expect(cubit.calls, ['opened a']);
        });

        testWidgets('undo restores the entry the send replaced', (
          tester,
        ) async {
          mockWhatsapp();
          final cubit = _Cubit();
          await tester.pumpWidget(
            _host(
              cubit,
              (context) => sendReminder(context, sampleReminder(key: 'k1')),
              locale: locale,
            ),
          );
          await _tapLauncher(tester);

          await tester.tap(find.text(undo));
          await tester.pumpAndSettle();

          expect(cubit.calls, ['opened k1', 'restore k1']);
          expect(cubit.restoredWith, _previous);
          expect(find.text(opened), findsNothing);
        });

        testWidgets(
          'a wa.me fallback that opens counts as sent and offers the undo',
          (tester) async {
            mockWhatsapp(reply: false);
            final launches = _stubLauncher();
            final cubit = _Cubit();
            await tester.pumpWidget(
              _host(
                cubit,
                (context) => sendReminder(context, sampleReminder()),
                locale: locale,
              ),
            );

            await _tapLauncher(tester);

            expect(launches, hasLength(1));
            expect(cubit.calls, ['opened a']);
            expect(find.text(undo), findsOneWidget);
            await settleSnackBar(tester);
          },
        );

        testWidgets(
          'nothing opening WhatsApp records nothing and offers no undo',
          (tester) async {
            mockWhatsapp(reply: false);
            _stubLauncher(launches: false);
            final cubit = _Cubit();
            await tester.pumpWidget(
              _host(
                cubit,
                (context) => sendReminder(context, sampleReminder()),
                locale: locale,
              ),
            );

            await _tapLauncher(tester);

            expect(cubit.calls, isEmpty);
            expect(find.text(opened), findsNothing);
            expect(find.text(undo), findsNothing);
            expect(
              find.text(
                locale == AppLocales.arabic
                    ? 'حصلت مشكلة، حاول تاني'
                    : 'Something went wrong. Try again.',
              ),
              findsOneWidget,
            );
            await settleSnackBar(tester);
          },
        );
      });
    }

    testWidgets('the message is Arabic whatever the app language is', (
      tester,
    ) async {
      final sends = mockWhatsapp();
      final cubit = _Cubit();
      await tester.pumpWidget(
        _host(
          cubit,
          (context) => sendReminder(context, sampleReminder()),
          locale: AppLocales.english,
        ),
      );

      await _tapLauncher(tester);

      expect((sends.single.arguments as Map)['text'], _firstMessage());
      await settleSnackBar(tester);
    });

    for (final (name, settings) in [
      ('is still loading', const SettingsLoading()),
      ('failed to load', const SettingsError(failure: DatabaseFailure('x'))),
    ]) {
      testWidgets(
        'the shop name falls back to the app title when settings $name',
        (tester) async {
          final sends = mockWhatsapp();
          final cubit = _Cubit();
          await tester.pumpWidget(
            _host(
              cubit,
              (context) => sendReminder(context, sampleReminder()),
              settings: settings,
            ),
          );

          await _tapLauncher(tester);

          expect(
            (sends.single.arguments as Map)['text'],
            _firstMessage(shop: 'محل الجنزوري للزيوت'),
          );
          await settleSnackBar(tester);
        },
      );
    }

    testWidgets(
      'a second tap while WhatsApp is opening sends and records once',
      (tester) async {
        final answer = Completer<bool>();
        var sent = 0;
        final messenger =
            TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
        messenger.setMockMethodCallHandler(_whatsapp, (_) {
          sent++;
          return answer.future;
        });
        addTearDown(() => messenger.setMockMethodCallHandler(_whatsapp, null));
        final cubit = _Cubit();
        await tester.pumpWidget(
          _host(cubit, (context) => sendReminder(context, sampleReminder())),
        );

        await tester.tap(find.text('افتح'));
        await tester.pump();
        await tester.tap(find.text('افتح'));
        await tester.pump();
        answer.complete(true);
        await _settle(tester);

        expect(sent, 1);
        expect(cubit.calls, ['opened a']);
        await settleSnackBar(tester);
      },
    );

    testWidgets('a send can be tried again once the first one is over', (
      tester,
    ) async {
      mockWhatsapp();
      final cubit = _Cubit();
      await tester.pumpWidget(
        _host(cubit, (context) => sendReminder(context, sampleReminder())),
      );

      await _tapLauncher(tester);
      await settleSnackBar(tester);
      await _tapLauncher(tester);

      expect(cubit.calls, ['opened a', 'opened a']);
      await settleSnackBar(tester);
    });

    testWidgets('the undo is still there ten seconds after WhatsApp opened', (
      tester,
    ) async {
      mockWhatsapp();
      final cubit = _Cubit();
      await tester.pumpWidget(
        _host(cubit, (context) => sendReminder(context, sampleReminder())),
      );
      await _tapLauncher(tester);

      await tester.pump(const Duration(seconds: 10));

      expect(find.text('تراجع'), findsOneWidget);
      await settleSnackBar(tester);
      expect(find.text('تراجع'), findsNothing);
    });

    testWidgets('a screen gone before WhatsApp answers records nothing', (
      tester,
    ) async {
      final answer = Completer<bool>();
      final messenger =
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      messenger.setMockMethodCallHandler(_whatsapp, (_) => answer.future);
      addTearDown(() => messenger.setMockMethodCallHandler(_whatsapp, null));
      final cubit = _Cubit();
      await tester.pumpWidget(
        _host(cubit, (context) => sendReminder(context, sampleReminder())),
      );

      await tester.tap(find.text('افتح'));
      await tester.pumpWidget(const SizedBox());
      answer.complete(true);
      await _settle(tester);

      expect(cubit.calls, isEmpty);
      expect(tester.takeException(), isNull);
    });
  });

  group('openReminderExits', () {
    for (final locale in testLocales) {
      final isArabic = locale == AppLocales.arabic;
      final undo = isArabic ? 'تراجع' : 'Undo';

      group(locale.languageCode, () {
        for (final (option, call, message) in [
          (
            isArabic ? 'غيّرها عند حد تاني' : 'Changed elsewhere',
            'elsewhere k1',
            isArabic
                ? 'بدأنا العدّاد لـ ${AppFormat.isolate('خالد منصور')} من النهارده'
                : 'Started the clock for ${AppFormat.isolate('خالد منصور')} from today',
          ),
          (
            isArabic ? 'فكّرني بعد أسبوعين' : 'Remind me in two weeks',
            'snoozed k1',
            isArabic
                ? '${AppFormat.isolate('خالد منصور')} هيرجع للقايمة بعد أسبوعين'
                : '${AppFormat.isolate('خالد منصور')} is back on the list in two weeks',
          ),
          (
            isArabic ? 'العربية دي مش هترجع' : 'This car will not be back',
            'stopped k1',
            isArabic
                ? 'بطّلنا نفكّر ${AppFormat.isolate('خالد منصور')} بالعربية دي'
                : 'Stopped reminding ${AppFormat.isolate('خالد منصور')} about this car',
          ),
        ]) {
          testWidgets('«$option» calls the cubit and says so, with an undo', (
            tester,
          ) async {
            final cubit = _Cubit();
            await tester.pumpWidget(
              _host(
                cubit,
                (context) =>
                    openReminderExits(context, sampleReminder(key: 'k1')),
                locale: locale,
              ),
            );
            await _tapLauncher(tester);

            await tester.tap(find.text(option));
            await tester.pumpAndSettle();

            expect(cubit.calls, [call]);
            expect(find.text(message), findsOneWidget);
            expect(find.text(undo), findsOneWidget);
            await expectMeetsGuidelines(tester, contrast: true);

            await settleSnackBar(tester);
            expect(find.text(message), findsNothing);
            expect(cubit.calls, [call]);
          });

          testWidgets('undoing «$option» restores the entry it replaced', (
            tester,
          ) async {
            final cubit = _Cubit();
            await tester.pumpWidget(
              _host(
                cubit,
                (context) =>
                    openReminderExits(context, sampleReminder(key: 'k1')),
                locale: locale,
              ),
            );
            await _tapLauncher(tester);
            await tester.tap(find.text(option));
            await tester.pumpAndSettle();

            await tester.tap(find.text(undo));
            await tester.pumpAndSettle();

            expect(cubit.calls, [call, 'restore k1']);
            expect(cubit.restoredWith, _previous);
            expect(find.text(message), findsNothing);
          });
        }

        testWidgets('a dismissed sheet changes nothing and says nothing', (
          tester,
        ) async {
          final cubit = _Cubit();
          await tester.pumpWidget(
            _host(
              cubit,
              (context) => openReminderExits(context, sampleReminder()),
              locale: locale,
            ),
          );
          await _tapLauncher(tester);

          await tester.tapAt(const Offset(20, 20));
          await tester.pumpAndSettle();

          expect(cubit.calls, isEmpty);
          expect(find.text(undo), findsNothing);
          expect(tester.takeException(), isNull);
        });

        testWidgets('the snooze hint is two weeks after the cubit\'s today', (
          tester,
        ) async {
          final cubit = _Cubit();
          await tester.pumpWidget(
            _host(
              cubit,
              (context) => openReminderExits(context, sampleReminder()),
              locale: locale,
            ),
          );

          await _tapLauncher(tester);

          expect(
            find.text(
              isArabic
                  ? 'يرجع للقايمة يوم 26 ديسمبر'
                  : 'Back on the list on 26 December',
            ),
            findsOneWidget,
          );
        });

        testWidgets('two weeks after the 25th lands in the next month', (
          tester,
        ) async {
          final cubit = _Cubit(DateTime(2026, 12, 25));
          await tester.pumpWidget(
            _host(
              cubit,
              (context) => openReminderExits(context, sampleReminder()),
              locale: locale,
            ),
          );

          await _tapLauncher(tester);

          expect(
            find.text(
              isArabic
                  ? 'يرجع للقايمة يوم 8 يناير'
                  : 'Back on the list on 8 January',
            ),
            findsOneWidget,
          );
        });
      });
    }
  });
}
