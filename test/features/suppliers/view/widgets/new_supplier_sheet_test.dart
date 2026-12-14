import 'package:dartz/dartz.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:oil/core/constants/app_locales.dart';
import 'package:oil/core/di/dependency_injection.dart';
import 'package:oil/core/error/failures.dart';
import 'package:oil/core/utils/contact_phone.dart';
import 'package:oil/core/utils/money.dart';
import 'package:oil/core/widgets/custom_text_input.dart';
import 'package:oil/features/suppliers/model/supplier_drafts.dart';
import 'package:oil/features/suppliers/view/widgets/new_supplier_sheet.dart';
import 'package:oil/features/suppliers/view_model/new_supplier_cubit.dart';

import '../../../../support/pump_app.dart';
import '../../../../support/suppliers.dart';

Finder _field(String label) => find.descendant(
  of: find.ancestor(
    of: find.text(label),
    matching: find.byType(CustomTextInput),
  ),
  matching: find.byType(TextField),
);

void main() {
  late MockSuppliersRepository repository;
  late List<int?> results;

  setUpAll(() async {
    await loadAppFonts();
    registerFallbackValue(SupplierDraft(name: '', owedSince: DateTime(2026)));
  });

  setUp(() async {
    repository = MockSuppliersRepository();
    when(
      () => repository.addSupplier(any()),
    ).thenAnswer((_) async => const Right(9));
    results = [];
    await sl.reset();
    sl.registerFactory(
      () => NewSupplierCubit(
        repository: repository,
        now: () => DateTime(2026, 12, 13, 15, 20),
      ),
    );
  });

  tearDown(() => sl.reset());

  Future<void> open(
    WidgetTester tester, {
    List<String> names = const ['شركة النيل'],
    Locale locale = AppLocales.arabic,
    String? picked,
  }) async {
    await tester.pumpWidget(
      launcherApp(
        (context) async => results.add(
          await showNewSupplierSheet(
            context,
            names: names,
            pickPhone: () async => picked,
          ),
        ),
        locale: locale,
      ),
    );
    await tester.tap(find.text('افتح'));
    await tester.pumpAndSettle();
  }

  String textOf(WidgetTester tester, String label) =>
      tester.widget<TextField>(_field(label)).controller!.text;

  testWidgets('shows the fields, the helper and today as the day', (
    tester,
  ) async {
    await open(tester);

    expect(find.text('مورد جديد'), findsOneWidget);
    expect(find.text('اسم المورد'), findsOneWidget);
    expect(find.text('التليفون'), findsOneWidget);
    expect(find.text('مديونية قديمة'), findsOneWidget);
    expect(find.text('لو علينا فلوس للشركة دي من قبل التطبيق'), findsOneWidget);
    expect(find.text('من يوم 13 ديسمبر 2026'), findsOneWidget);
    expect(find.text('حفظ المورد'), findsOneWidget);
  });

  testWidgets(
    'the phone is typed left to right on the phone keyboard, in Latin digits',
    (tester) async {
      await open(tester);

      final phone = tester.widget<TextField>(_field('التليفون'));
      expect(phone.textDirection, TextDirection.ltr);
      expect(phone.keyboardType, TextInputType.phone);

      await tester.enterText(_field('التليفون'), '٠١٠١٢٣٤٥٦٧٨');
      expect(textOf(tester, 'التليفون'), '01012345678');
    },
  );

  testWidgets('saves the name, phone and opening and pops the new id', (
    tester,
  ) async {
    await open(tester);

    await tester.enterText(_field('اسم المورد'), '  شركة الهرم  ');
    await tester.enterText(_field('التليفون'), '01001234567');
    await tester.enterText(_field('مديونية قديمة'), '18000');
    await tester.tap(find.text('حفظ المورد'));
    await tester.pumpAndSettle();

    verify(
      () => repository.addSupplier(
        SupplierDraft(
          name: 'شركة الهرم',
          phone: '01001234567',
          opening: const Money.pounds(18000),
          owedSince: DateTime(2026, 12, 13),
        ),
      ),
    ).called(1);
    expect(results, [9]);
    expect(find.text('اسم المورد'), findsNothing);
  });

  testWidgets('a blank phone and opening save as none', (tester) async {
    await open(tester);

    await tester.enterText(_field('اسم المورد'), 'شركة الهرم');
    await tester.tap(find.text('حفظ المورد'));
    await tester.pumpAndSettle();

    verify(
      () => repository.addSupplier(
        SupplierDraft(name: 'شركة الهرم', owedSince: DateTime(2026, 12, 13)),
      ),
    ).called(1);
  });

  testWidgets('a blank name is required and nothing is saved', (tester) async {
    await open(tester);

    await tester.tap(find.text('حفظ المورد'));
    await tester.pumpAndSettle();

    expect(find.text('مطلوب'), findsOneWidget);
    verifyNever(() => repository.addSupplier(any()));
    expect(results, isEmpty);
  });

  testWidgets('a duplicate name shows «فيه مورد بالاسم ده»', (tester) async {
    await open(tester);

    await tester.enterText(_field('اسم المورد'), ' شركه  النيل ');
    await tester.tap(find.text('حفظ المورد'));
    await tester.pumpAndSettle();

    expect(find.text('فيه مورد بالاسم ده'), findsOneWidget);
    verifyNever(() => repository.addSupplier(any()));
    expect(results, isEmpty);
  });

  testWidgets('a zero opening shows the number error under its field', (
    tester,
  ) async {
    await open(tester);

    await tester.enterText(_field('اسم المورد'), 'شركة الهرم');
    await tester.enterText(_field('مديونية قديمة'), '0');
    await tester.tap(find.text('حفظ المورد'));
    await tester.pumpAndSettle();

    expect(find.text('رقم مش صحيح'), findsOneWidget);
    verifyNever(() => repository.addSupplier(any()));
  });

  testWidgets('a failed save shows the failure and keeps the sheet open', (
    tester,
  ) async {
    when(
      () => repository.addSupplier(any()),
    ).thenAnswer((_) async => const Left(DatabaseFailure('x')));
    await open(tester);

    await tester.enterText(_field('اسم المورد'), 'شركة الهرم');
    await tester.tap(find.text('حفظ المورد'));
    await tester.pumpAndSettle();

    expect(find.text('حصلت مشكلة في بيانات المحل، حاول تاني'), findsOneWidget);
    expect(find.text('حفظ المورد'), findsOneWidget);
    expect(results, isEmpty);
    await settleSnackBar(tester);
  });

  testWidgets('the contact button writes the picked number', (tester) async {
    await open(tester, picked: contactPhone('+20 100 123 4567'));

    await tester.tap(find.byTooltip('اختار من جهات الاتصال'));
    await tester.pumpAndSettle();

    expect(textOf(tester, 'التليفون'), '01001234567');
  });

  testWidgets('the day button opens a calendar that ends today', (
    tester,
  ) async {
    await open(tester);

    await tester.tap(find.text('من يوم 13 ديسمبر 2026'));
    await tester.pumpAndSettle();

    final calendar = tester.widget<CalendarDatePicker>(
      find.byType(CalendarDatePicker),
    );
    expect(calendar.firstDate, DateTime(2000));
    expect(calendar.lastDate, DateTime(2026, 12, 13));
    expect(calendar.initialDate, DateTime(2026, 12, 13));
  });

  testWidgets('a picked day is what the sheet saves, and the button shows it', (
    tester,
  ) async {
    await open(tester, locale: AppLocales.english);

    await tester.tap(find.text('Since 13 December 2026'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('10'));
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();

    expect(find.text('Since 10 December 2026'), findsOneWidget);

    await tester.enterText(_field('Supplier name'), 'Al Haram');
    await tester.tap(find.text('Save supplier'));
    await tester.pumpAndSettle();

    verify(
      () => repository.addSupplier(
        SupplierDraft(name: 'Al Haram', owedSince: DateTime(2026, 12, 10)),
      ),
    ).called(1);
  });

  for (final locale in testLocales) {
    testWidgets('holds at 320 wide and 1.3x text, ${locale.languageCode}', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        testApp(
          Builder(
            builder: (context) => TextButton(
              onPressed: () => showNewSupplierSheet(context, names: const []),
              child: const Text('open'),
            ),
          ),
          locale: locale,
          textScale: 1.3,
        ),
      );
      await tester.tap(find.byType(TextButton));
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      await expectMeetsGuidelines(tester);
    });
  }
}
