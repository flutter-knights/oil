import 'package:dartz/dartz.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:oil/core/constants/app_locales.dart';
import 'package:oil/core/di/dependency_injection.dart';
import 'package:oil/core/error/failures.dart';
import 'package:oil/core/utils/money.dart';
import 'package:oil/core/widgets/app_list_tile.dart';
import 'package:oil/core/widgets/custom_numeric_input.dart';
import 'package:oil/core/widgets/summary_row.dart';
import 'package:oil/features/suppliers/view/widgets/supplier_payment_sheet.dart';
import 'package:oil/features/suppliers/view_model/supplier_payment_cubit.dart';

import '../../../../support/pump_app.dart';
import '../../../../support/suppliers.dart';

final _field = find.descendant(
  of: find.byType(CustomNumericInput),
  matching: find.byType(TextField),
);

Finder _after(String amount) =>
    find.descendant(of: find.byType(SummaryRow), matching: find.text(amount));

Finder _row(String title) =>
    find.ancestor(of: find.text(title), matching: find.byType(AppListTile));

void main() {
  late MockSuppliersRepository repository;
  late List<bool?> results;

  setUpAll(() async {
    await loadAppFonts();
    registerFallbackValue(Money.zero);
  });

  setUp(() async {
    repository = MockSuppliersRepository();
    when(
      () => repository.addPayment(any(), any()),
    ).thenAnswer((_) async => const Right(unit));
    results = [];
    await sl.reset();
    sl.registerFactory(() => SupplierPaymentCubit(repository: repository));
  });

  tearDown(() => sl.reset());

  Future<void> open(
    WidgetTester tester, {
    Locale locale = AppLocales.arabic,
    double textScale = 1,
  }) async {
    await tester.pumpWidget(
      testApp(
        Builder(
          builder: (context) => TextButton(
            onPressed: () async => results.add(
              await showSupplierPaymentSheet(
                context,
                account: sampleSupplierAccount(),
                today: supplierToday,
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

  testWidgets('the subtitle reads the name and «علينا 32,000 ج.م»', (
    tester,
  ) async {
    await open(tester);

    expect(find.text('دفعة'), findsOneWidget);
    expect(
      find.text('\u2068شركة النيل لتوزيع الزيوت\u2069 · علينا 32,000 ج.م'),
      findsOneWidget,
    );
    expect(find.text('المبلغ'), findsOneWidget);
    expect(find.text('كل المتبقي · 32,000'), findsOneWidget);
    expect(find.text('تأكيد الدفعة'), findsOneWidget);
    expect(find.byType(SummaryRow), findsNothing);
    expect(find.byType(AppListTile), findsNothing);
  });

  testWidgets('the preview pays the opening balance first', (tester) async {
    await open(tester);

    await tester.enterText(_field, '10000');
    await tester.pump();

    expect(find.text('التوزيع · الأقدم الأول'), findsOneWidget);
    expect(find.text('المديونية القديمة'), findsOneWidget);
    expect(find.text('فاتورة 10 سبتمبر'), findsOneWidget);
    expect(find.text('متبقي 7,000'), findsOneWidget);
    expect(find.text('متبقي 25,000'), findsOneWidget);
    expect(
      find.descendant(
        of: _row('المديونية القديمة'),
        matching: find.text('هتتقفل'),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: _row('فاتورة 10 سبتمبر'),
        matching: find.text('يفضل 22,000 ج.م'),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: _row('المديونية القديمة'),
        matching: find.text('7,000'),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: _row('فاتورة 10 سبتمبر'),
        matching: find.text('3,000'),
      ),
      findsOneWidget,
    );
    expect(find.text('فاضل علينا بعد الدفعة'), findsOneWidget);
    expect(_after('22,000'), findsOneWidget);
  });

  testWidgets('above what is owed shows «أكبر من اللي علينا»', (tester) async {
    await open(tester);

    await tester.enterText(_field, '40000');
    await tester.pump();
    await tester.tap(find.text('تأكيد الدفعة'));
    await tester.pumpAndSettle();

    expect(find.text('أكبر من اللي علينا'), findsOneWidget);
    expect(find.byType(AppListTile), findsNothing);
    verifyNever(() => repository.addPayment(any(), any()));
    expect(results, isEmpty);
  });

  testWidgets('a blank amount is required and nothing is saved', (
    tester,
  ) async {
    await open(tester);

    await tester.tap(find.text('تأكيد الدفعة'));
    await tester.pumpAndSettle();

    expect(find.text('مطلوب'), findsOneWidget);
    verifyNever(() => repository.addPayment(any(), any()));
  });

  testWidgets('«كل المتبقي · 32,000» fills the amount and closes both', (
    tester,
  ) async {
    await open(tester);

    await tester.tap(find.text('كل المتبقي · 32,000'));
    await tester.pump();

    expect(tester.widget<TextField>(_field).controller!.text, '32,000');
    expect(
      tester
          .widget<ChoiceChip>(
            find.widgetWithText(ChoiceChip, 'كل المتبقي · 32,000'),
          )
          .selected,
      isTrue,
    );
    expect(find.text('هتتقفل'), findsNWidgets(2));
    expect(_after('0'), findsOneWidget);
  });

  testWidgets('confirm saves and pops true', (tester) async {
    await open(tester);

    await tester.enterText(_field, '10000');
    await tester.tap(find.text('تأكيد الدفعة'));
    await tester.pumpAndSettle();

    verify(() => repository.addPayment(3, const Money.pounds(10000))).called(1);
    expect(results, [true]);
    expect(find.text('المبلغ'), findsNothing);
  });

  testWidgets('a failure shows a snackbar and keeps the sheet', (tester) async {
    when(
      () => repository.addPayment(any(), any()),
    ).thenAnswer((_) async => const Left(DatabaseFailure('x')));
    await open(tester);

    await tester.enterText(_field, '10000');
    await tester.tap(find.text('تأكيد الدفعة'));
    await tester.pumpAndSettle();

    expect(find.text('حصلت مشكلة في بيانات المحل، حاول تاني'), findsOneWidget);
    expect(find.text('تأكيد الدفعة'), findsOneWidget);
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
      await open(tester, locale: locale, textScale: 1.3);
      await tester.enterText(_field, '10000');
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      await expectMeetsGuidelines(tester);
    });
  }
}
