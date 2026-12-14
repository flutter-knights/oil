import 'dart:async';

import 'package:dartz/dartz.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:mocktail/mocktail.dart';
import 'package:oil/core/constants/app_locales.dart';
import 'package:oil/core/di/dependency_injection.dart';
import 'package:oil/core/error/failures.dart';
import 'package:oil/core/utils/app_format.dart';
import 'package:oil/core/widgets/app_bottom_sheet.dart';
import 'package:oil/core/widgets/contact_phone_button.dart';
import 'package:oil/core/widgets/custom_elevated_button.dart';
import 'package:oil/core/widgets/custom_text_input.dart';
import 'package:oil/features/products/model/oil_change.dart';
import 'package:oil/features/sales/model/reminder.dart';
import 'package:oil/features/sales/view/widgets/reminder_sheet.dart';
import 'package:oil/features/sales/view_model/reminder_cubit.dart';
import 'package:oil/l10n/gen/app_localizations.dart';

import '../../../../support/pump_app.dart';
import '../../../../support/sales.dart';

final _fourMonths = DateTime(2026, 7, 10);

Finder _phoneField() => find.descendant(
  of: find.byType(CustomTextInput),
  matching: find.byType(TextField),
);

bool _selected(WidgetTester tester, String label) =>
    tester.widget<ChoiceChip>(find.widgetWithText(ChoiceChip, label)).selected;

void main() {
  late MockSalesRepository repository;
  late List<bool> results;

  setUpAll(() async {
    await loadAppFonts();
    await initializeDateFormatting();
    registerFallbackValue(DateTime(2026));
    registerFallbackValue(OilKind.engine);
    registerFallbackValue(sampleReminderDraft());
  });

  setUp(() async {
    repository = MockSalesRepository();
    stubReminderWrites(repository);
    results = [];
    await sl.reset();
    sl.registerFactory(() => ReminderCubit(repository: repository));
  });

  tearDown(() => sl.reset());

  Future<void> open(
    WidgetTester tester,
    ReminderTarget target, {
    Locale locale = AppLocales.arabic,
    double textScale = 1,
    String? picked,
  }) async {
    await tester.pumpWidget(
      testApp(
        Builder(
          builder: (context) => TextButton(
            onPressed: () async => results.add(
              await showReminderSheet(
                context,
                target,
                pickPhone: () async => picked,
              ),
            ),
            child: const Text('افتح'),
          ),
        ),
        locale: locale,
        textScale: textScale,
      ),
    );
    await tester.tap(find.text('افتح'));
    await tester.pumpAndSettle();
  }

  testWidgets('a gearbox target titles the sheet «تذكير تغيير زيت الفتيس»', (
    tester,
  ) async {
    await open(
      tester,
      sampleReminderTarget(kind: OilKind.gearbox, oilGrade: '80W-90'),
    );

    expect(find.text('تذكير تغيير زيت الفتيس'), findsOneWidget);
    expect(find.text('تذكير تغيير الزيت'), findsNothing);
  });

  testWidgets('opens on, at the grade’s months, with the day it makes', (
    tester,
  ) async {
    await open(tester, sampleReminderTarget(oilGrade: '5W-30'));

    expect(find.text('تذكير تغيير الزيت'), findsOneWidget);
    expect(tester.widget<Switch>(find.byType(Switch)).value, isTrue);
    expect(find.byType(ChoiceChip), findsNWidgets(7));
    expect(_selected(tester, '6 شهور'), isTrue);
    expect(_selected(tester, '4 شهور'), isFalse);
    expect(
      find.text('معاد التغيير الجاي: يوم 10 سبتمبر تقريبًا'),
      findsOneWidget,
    );
    expect(find.text('حفظ'), findsOneWidget);
    expect(find.byType(ContactPhoneButton), findsNothing);
  });

  testWidgets('a gearbox target opens with the gearbox switch', (tester) async {
    await open(tester, sampleReminderTarget(kind: OilKind.gearbox));

    expect(find.text('فكّرني بتغيير زيت الفتيس'), findsOneWidget);
    expect(find.text('فكّرني بتغيير الزيت'), findsNothing);
  });

  testWidgets('a stored date a chip makes preselects that chip', (
    tester,
  ) async {
    await open(tester, sampleReminderTarget(remindOn: _fourMonths));

    expect(_selected(tester, '4 شهور'), isTrue);
    expect(find.text('اختار يوم'), findsOneWidget);
  });

  testWidgets('a stored date no chip makes shows on the day button', (
    tester,
  ) async {
    await open(tester, sampleReminderTarget(remindOn: DateTime(2026, 5, 1)));

    for (final label in ['أسبوعين', 'شهر', 'شهرين', '3 شهور', '4 شهور']) {
      expect(_selected(tester, label), isFalse, reason: label);
    }
    expect(find.text('اختار يوم'), findsNothing);
    expect(find.text('1 مايو'), findsOneWidget);
  });

  testWidgets('«حفظ» writes the date for the sale and returns true', (
    tester,
  ) async {
    await open(tester, sampleReminderTarget(oilGrade: '5W-30'));

    await tester.tap(find.text('3 شهور'));
    await tester.pump();
    await tester.tap(find.text('حفظ'));
    await tester.pumpAndSettle();

    verify(
      () => repository.setReminder(1078, OilKind.engine, DateTime(2026, 6, 10)),
    ).called(1);
    expect(results, [true]);
    expect(find.text('تذكير تغيير الزيت'), findsNothing);
  });

  testWidgets('the switch off saves no date', (tester) async {
    await open(tester, sampleReminderTarget(remindOn: _fourMonths));

    await tester.tap(find.byType(Switch));
    await tester.pump();

    expect(find.byType(ChoiceChip), findsNothing);

    await tester.tap(find.text('حفظ'));
    await tester.pumpAndSettle();

    verify(() => repository.setReminder(1078, OilKind.engine, null)).called(1);
    expect(results, [true]);
  });

  testWidgets('the calendar runs from the day after the sale to a year on', (
    tester,
  ) async {
    await open(tester, sampleReminderTarget());

    await tester.tap(find.text('اختار يوم'));
    await tester.pumpAndSettle();

    final calendar = tester.widget<CalendarDatePicker>(
      find.byType(CalendarDatePicker),
    );
    expect(calendar.firstDate, DateTime(2026, 3, 11));
    expect(calendar.lastDate, DateTime(2027, 3, 10));
  });

  testWidgets('a picked day is what «حفظ» writes', (tester) async {
    await open(tester, sampleReminderTarget(), locale: AppLocales.english);

    await tester.tap(find.text('Pick a day'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('20'));
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();

    expect(find.text('20 July'), findsOneWidget);
    expect(_selected(tester, '4 months'), isFalse);

    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    verify(
      () => repository.setReminder(1078, OilKind.engine, DateTime(2026, 7, 20)),
    ).called(1);
  });

  group('the phone', () {
    testWidgets('a customer without one is asked for it, with a warning', (
      tester,
    ) async {
      await open(tester, sampleReminderTarget(hasPhone: false));

      expect(find.text('رقم التليفون'), findsOneWidget);
      expect(find.byType(ContactPhoneButton), findsOneWidget);
      expect(find.text('من غير رقم مش هنقدر نبعتله تذكير'), findsOneWidget);

      await tester.enterText(_phoneField(), '01012345678');
      await tester.pump();

      expect(find.text('من غير رقم مش هنقدر نبعتله تذكير'), findsNothing);
    });

    testWidgets('a typed number is written with the reminder', (tester) async {
      await open(tester, sampleReminderTarget(hasPhone: false));

      await tester.enterText(_phoneField(), '٠١٠١٢٣٤٥٦٧٨');
      await tester.tap(find.text('حفظ'));
      await tester.pumpAndSettle();

      verify(
        () => repository.setReminder(
          1078,
          OilKind.engine,
          _fourMonths,
          phone: '01012345678',
        ),
      ).called(1);
      expect(results, [true]);
    });

    testWidgets('a picked contact fills the field', (tester) async {
      await open(
        tester,
        sampleReminderTarget(hasPhone: false),
        picked: '01199887766',
      );

      await tester.tap(find.byType(ContactPhoneButton));
      await tester.pumpAndSettle();

      expect(
        tester.widget<TextField>(_phoneField()).controller!.text,
        '01199887766',
      );
      expect(find.text('من غير رقم مش هنقدر نبعتله تذكير'), findsNothing);
    });

    testWidgets('a customer who has one sees no field', (tester) async {
      await open(tester, sampleReminderTarget());

      expect(find.byType(CustomTextInput), findsNothing);
      expect(find.byType(ContactPhoneButton), findsNothing);
    });
  });

  testWidgets('a failed save says so, stays open and saves on a retry', (
    tester,
  ) async {
    when(
      () => repository.setReminder(any(), any(), any()),
    ).thenAnswer((_) async => const Left(DatabaseFailure('x')));
    await open(tester, sampleReminderTarget());

    await tester.tap(find.text('حفظ'));
    await tester.pump();
    await tester.pump();

    expect(find.text('حصلت مشكلة في بيانات المحل، حاول تاني'), findsOneWidget);
    expect(find.text('تذكير تغيير الزيت'), findsOneWidget);
    expect(results, isEmpty);
    await settleSnackBar(tester);

    when(
      () => repository.setReminder(any(), any(), any()),
    ).thenAnswer((_) async => const Right(unit));
    await tester.tap(find.text('حفظ'));
    await tester.pumpAndSettle();

    expect(results, [true]);
  });

  testWidgets(
    'while it saves the sheet cannot be dragged, backed or tapped away',
    (tester) async {
      final gate = Completer<Either<Failure, Unit>>();
      when(
        () => repository.setReminder(any(), any(), any()),
      ).thenAnswer((_) => gate.future);
      await open(tester, sampleReminderTarget());

      expect(
        tester.widget<BottomSheet>(find.byType(BottomSheet)).enableDrag,
        isFalse,
      );
      expect(find.byType(SheetDragHandle), findsNothing);

      await tester.tap(find.text('حفظ'));
      await tester.pump();
      await tester.binding.handlePopRoute();
      await tester.pump();
      await tester.tapAt(const Offset(5, 5));
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.text('تذكير تغيير الزيت'), findsOneWidget);
      expect(results, isEmpty);

      gate.complete(const Right(unit));
      await tester.pumpAndSettle();

      expect(results, [true]);
      expect(find.text('تذكير تغيير الزيت'), findsNothing);
    },
  );

  testWidgets(
    'closing the sheet without saving returns false and writes none',
    (tester) async {
      await open(tester, sampleReminderTarget());

      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();

      expect(results, [false]);
      verifyNever(
        () => repository.setReminder(
          any(),
          any(),
          any(),
          phone: any(named: 'phone'),
        ),
      );
    },
  );

  testWidgets('«رجوع» closes the sheet unsaved, and waits while it saves', (
    tester,
  ) async {
    await open(tester, sampleReminderTarget());

    await tester.tap(find.text('رجوع'));
    await tester.pumpAndSettle();

    expect(results, [false]);
    expect(find.text('تذكير تغيير الزيت'), findsNothing);
    verifyNever(
      () => repository.setReminder(
        any(),
        any(),
        any(),
        phone: any(named: 'phone'),
      ),
    );

    final gate = Completer<Either<Failure, Unit>>();
    when(
      () => repository.setReminder(any(), any(), any()),
    ).thenAnswer((_) => gate.future);
    await tester.tap(find.text('افتح'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('حفظ'));
    await tester.pump();

    expect(
      tester
          .widget<CustomElevatedButton>(
            find.widgetWithText(CustomElevatedButton, 'رجوع'),
          )
          .onPressed,
      isNull,
    );

    gate.complete(const Right(unit));
    await tester.pumpAndSettle();

    expect(results, [false, true]);
  });

  for (final locale in testLocales) {
    final l10n = lookupAppLocalizations(locale);

    testWidgets(
      'holds at 320 wide and 1.3x text with the phone field, ${locale.languageCode}',
      (tester) async {
        tester.view.physicalSize = const Size(320, 640);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);

        await open(
          tester,
          sampleReminderTarget(hasPhone: false, remindOn: DateTime(2026, 5, 1)),
          locale: locale,
          textScale: 1.3,
        );

        expect(find.text(l10n.reminderSheetTitle), findsOneWidget);
        expect(
          find.text(
            AppFormat.dayMonth(DateTime(2026, 5, 1), locale.languageCode),
          ),
          findsOneWidget,
        );
        expect(tester.takeException(), isNull);
        await expectMeetsGuidelines(tester);
      },
    );
  }
}
