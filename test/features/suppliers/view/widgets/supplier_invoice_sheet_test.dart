import 'package:dartz/dartz.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:oil/core/constants/app_locales.dart';
import 'package:oil/core/di/dependency_injection.dart';
import 'package:oil/core/error/failures.dart';
import 'package:oil/core/utils/money.dart';
import 'package:oil/core/widgets/custom_numeric_input.dart';
import 'package:oil/core/widgets/summary_row.dart';
import 'package:oil/features/suppliers/model/supplier_drafts.dart';
import 'package:oil/features/suppliers/view/widgets/supplier_invoice_sheet.dart';
import 'package:oil/features/suppliers/view_model/supplier_invoice_cubit.dart';

import '../../../../support/pump_app.dart';
import '../../../../support/suppliers.dart';

Finder _field(String label) => find.descendant(
  of: find.ancestor(
    of: find.text(label),
    matching: find.byType(CustomNumericInput),
  ),
  matching: find.byType(TextField),
);

Finder _left(String amount) =>
    find.descendant(of: find.byType(SummaryRow), matching: find.text(amount));

void main() {
  late MockSuppliersRepository repository;
  late List<bool?> results;

  setUpAll(() async {
    await loadAppFonts();
    registerFallbackValue(
      SupplierInvoiceDraft(
        supplierId: 0,
        createdAt: DateTime(2026),
        total: Money.zero,
      ),
    );
  });

  setUp(() async {
    repository = MockSuppliersRepository();
    when(
      () => repository.addInvoice(any()),
    ).thenAnswer((_) async => const Right(7));
    results = [];
    await sl.reset();
    sl.registerFactory(
      () => SupplierInvoiceCubit(
        repository: repository,
        now: () => DateTime(2026, 12, 13, 15),
      ),
    );
  });

  tearDown(() => sl.reset());

  Future<void> open(
    WidgetTester tester, {
    Locale locale = AppLocales.arabic,
  }) async {
    await tester.pumpWidget(
      launcherApp(
        (context) async => results.add(
          await showSupplierInvoiceSheet(
            context,
            supplier: sampleSupplierAccount().supplier,
          ),
        ),
        locale: locale,
      ),
    );
    await tester.tap(find.text('افتح'));
    await tester.pumpAndSettle();
  }

  testWidgets('shows the title, the supplier and today as the day', (
    tester,
  ) async {
    await open(tester);

    expect(find.text('فاتورة جديدة'), findsOneWidget);
    expect(find.text('شركة النيل لتوزيع الزيوت'), findsOneWidget);
    expect(find.text('اليوم'), findsOneWidget);
    expect(find.text('إجمالي الفاتورة'), findsOneWidget);
    expect(find.text('دفعت كام دلوقتي'), findsOneWidget);
    expect(find.text('لو ما دفعتش حاجة سيبها 0'), findsOneWidget);
    expect(find.text('حفظ الفاتورة'), findsOneWidget);
    expect(find.byType(SummaryRow), findsNothing);
  });

  testWidgets('the day button reads «النهارده، 13 ديسمبر»', (tester) async {
    await open(tester);

    expect(find.text('النهارده، 13 ديسمبر'), findsOneWidget);
  });

  testWidgets('the day button opens a calendar that ends today', (
    tester,
  ) async {
    await open(tester);

    await tester.tap(find.text('النهارده، 13 ديسمبر'));
    await tester.pumpAndSettle();

    final calendar = tester.widget<CalendarDatePicker>(
      find.byType(CalendarDatePicker),
    );
    expect(calendar.firstDate, DateTime(2000));
    expect(calendar.lastDate, DateTime(2026, 12, 13));
    expect(calendar.initialDate, DateTime(2026, 12, 13));
  });

  testWidgets('a picked day replaces «النهارده» and is what the sheet saves', (
    tester,
  ) async {
    await open(tester, locale: AppLocales.english);

    await tester.tap(find.text('Today, 13 December'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('10'));
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();

    expect(find.text('10 December'), findsOneWidget);

    await tester.enterText(_field('Invoice total'), '5000');
    await tester.tap(find.text('Save invoice'));
    await tester.pumpAndSettle();

    verify(
      () => repository.addInvoice(
        SupplierInvoiceDraft(
          supplierId: 3,
          createdAt: DateTime(2026, 12, 10, 15),
          total: const Money.pounds(5000),
        ),
      ),
    ).called(1);
  });

  testWidgets('saves the day, total and paid-now and pops true', (
    tester,
  ) async {
    await open(tester);

    await tester.enterText(_field('إجمالي الفاتورة'), '32000');
    await tester.enterText(_field('دفعت كام دلوقتي'), '12000');
    await tester.pump();

    expect(find.text('هيفضل علينا من الفاتورة دي'), findsOneWidget);
    expect(_left('20,000'), findsOneWidget);

    await tester.tap(find.text('حفظ الفاتورة'));
    await tester.pumpAndSettle();

    verify(
      () => repository.addInvoice(
        SupplierInvoiceDraft(
          supplierId: 3,
          createdAt: DateTime(2026, 12, 13, 15),
          total: const Money.pounds(32000),
          paidNow: const Money.pounds(12000),
        ),
      ),
    ).called(1);
    expect(results, [true]);
    expect(find.text('إجمالي الفاتورة'), findsNothing);
  });

  testWidgets('a blank paid-now saves as nothing paid', (tester) async {
    await open(tester);

    await tester.enterText(_field('إجمالي الفاتورة'), '32000');
    await tester.tap(find.text('حفظ الفاتورة'));
    await tester.pumpAndSettle();

    verify(
      () => repository.addInvoice(
        SupplierInvoiceDraft(
          supplierId: 3,
          createdAt: DateTime(2026, 12, 13, 15),
          total: const Money.pounds(32000),
        ),
      ),
    ).called(1);
  });

  testWidgets('a blank total is required and nothing is saved', (tester) async {
    await open(tester);

    await tester.tap(find.text('حفظ الفاتورة'));
    await tester.pumpAndSettle();

    expect(find.text('مطلوب'), findsOneWidget);
    verifyNever(() => repository.addInvoice(any()));
    expect(results, isEmpty);
  });

  testWidgets(
    'paid-now above the total shows «أكبر من إجمالي الفاتورة» and saves nothing',
    (tester) async {
      await open(tester);

      await tester.enterText(_field('إجمالي الفاتورة'), '32000');
      await tester.enterText(_field('دفعت كام دلوقتي'), '40000');
      await tester.tap(find.text('حفظ الفاتورة'));
      await tester.pumpAndSettle();

      expect(find.text('أكبر من إجمالي الفاتورة'), findsOneWidget);
      verifyNever(() => repository.addInvoice(any()));
      expect(results, isEmpty);
    },
  );

  testWidgets('«كله · 32,000» fills paid-now and the summary reads 0', (
    tester,
  ) async {
    await open(tester);

    expect(find.text('كله · 32,000'), findsNothing);

    await tester.enterText(_field('إجمالي الفاتورة'), '32000');
    await tester.pump();

    expect(find.text('كله · 32,000'), findsOneWidget);
    expect(_left('32,000'), findsOneWidget);

    await tester.tap(find.text('كله · 32,000'));
    await tester.pump();

    expect(
      tester.widget<TextField>(_field('دفعت كام دلوقتي')).controller!.text,
      '32,000',
    );
    expect(
      tester
          .widget<ChoiceChip>(find.widgetWithText(ChoiceChip, 'كله · 32,000'))
          .selected,
      isTrue,
    );
    expect(_left('0'), findsOneWidget);
  });

  testWidgets('a failure shows a snackbar and keeps the sheet', (tester) async {
    when(
      () => repository.addInvoice(any()),
    ).thenAnswer((_) async => const Left(DatabaseFailure('x')));
    await open(tester);

    await tester.enterText(_field('إجمالي الفاتورة'), '32000');
    await tester.tap(find.text('حفظ الفاتورة'));
    await tester.pumpAndSettle();

    expect(find.text('حصلت مشكلة في بيانات المحل، حاول تاني'), findsOneWidget);
    expect(find.text('حفظ الفاتورة'), findsOneWidget);
    expect(results, isEmpty);
    await settleSnackBar(tester);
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
              onPressed: () => showSupplierInvoiceSheet(
                context,
                supplier: sampleSupplierAccount().supplier,
              ),
              child: const Text('open'),
            ),
          ),
          locale: locale,
          textScale: 1.3,
        ),
      );
      await tester.tap(find.byType(TextButton));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField).first, '32000');
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      await expectMeetsGuidelines(tester);
    });
  }
}
