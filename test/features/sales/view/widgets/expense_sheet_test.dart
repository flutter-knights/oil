import 'package:dartz/dartz.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:mocktail/mocktail.dart';
import 'package:oil/core/constants/app_locales.dart';
import 'package:oil/core/di/dependency_injection.dart';
import 'package:oil/core/error/failures.dart';
import 'package:oil/core/utils/money.dart';
import 'package:oil/core/widgets/custom_text_input.dart';
import 'package:oil/features/sales/model/expense.dart';
import 'package:oil/features/sales/model/expense_draft.dart';
import 'package:oil/features/sales/view/widgets/expense_sheet.dart';
import 'package:oil/features/sales/view_model/expense_cubit.dart';

import '../../../../support/pump_app.dart';
import '../../../../support/sales.dart';

final _day = DateTime(2026, 9, 25);

Finder _field(String label) => find.descendant(
  of: find.ancestor(
    of: find.text(label),
    matching: find.byType(CustomTextInput),
  ),
  matching: find.byType(TextField),
);

void main() {
  late MockSalesRepository repository;
  late List<ExpenseOutcome?> outcomes;

  setUpAll(() async {
    await loadAppFonts();
    await initializeDateFormatting();
    registerFallbackValue(ExpenseDraft(spentAt: _day, amount: Money.zero));
  });

  setUp(() async {
    repository = MockSalesRepository();
    when(() => repository.recentExpenseTitles()).thenAnswer(
      (_) async => const Right(['شاي وقهوة', 'مواصلات بضاعة', 'كهربا', 'أكل']),
    );
    outcomes = [];
    await sl.reset();
    sl.registerFactory(
      () => ExpenseCubit(
        repository: repository,
        now: () => DateTime(2026, 9, 25, 15, 40),
      ),
    );
  });

  tearDown(() => sl.reset());

  Future<void> open(
    WidgetTester tester, {
    Expense? expense,
    Locale locale = AppLocales.arabic,
    double textScale = 1,
  }) async {
    await tester.pumpWidget(
      testApp(
        Builder(
          builder: (context) => TextButton(
            onPressed: () async => outcomes.add(
              await showExpenseSheet(context, day: _day, expense: expense),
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

  String textOf(WidgetTester tester, String label) =>
      tester.widget<TextField>(_field(label)).controller!.text;

  testWidgets('a new expense shows the day and the recent titles, and saves', (
    tester,
  ) async {
    when(
      () => repository.addExpense(any()),
    ).thenAnswer((_) async => const Right(3));
    await open(tester);

    expect(find.text('مصروف جديد'), findsOneWidget);
    expect(
      find.text('الجمعة 25 سبتمبر 2026 · بيتسجل على اليوم المعروض'),
      findsOneWidget,
    );
    expect(find.text('اتكتب قبل كده'), findsOneWidget);
    expect(find.text('لو الوصف فاضي هيتسجل «مصروف»'), findsOneWidget);
    expect(find.text('حذف'), findsNothing);

    await tester.enterText(_field('المبلغ'), '50');
    await tester.tap(find.text('شاي وقهوة'));
    await tester.pump();
    expect(textOf(tester, 'الوصف'), 'شاي وقهوة');

    await tester.tap(find.text('حفظ المصروف'));
    await tester.pumpAndSettle();

    verify(
      () => repository.addExpense(
        ExpenseDraft(
          spentAt: DateTime(2026, 9, 25, 15, 40),
          amount: const Money.pounds(50),
          title: 'شاي وقهوة',
        ),
      ),
    ).called(1);
    expect(outcomes, [ExpenseOutcome.saved]);
    expect(find.text('مصروف جديد'), findsNothing);
  });

  testWidgets('an empty amount stays open and says it is required', (
    tester,
  ) async {
    await open(tester);

    await tester.tap(find.text('حفظ المصروف'));
    await tester.pump();

    expect(find.text('مطلوب'), findsOneWidget);
    expect(find.text('مصروف جديد'), findsOneWidget);
    verifyNever(() => repository.addExpense(any()));
  });

  testWidgets('editing shows the expense and deletes it', (tester) async {
    when(
      () => repository.deleteExpense(1),
    ).thenAnswer((_) async => const Right(unit));
    await open(tester, expense: sampleExpense());

    expect(find.text('تعديل المصروف'), findsOneWidget);
    expect(textOf(tester, 'المبلغ'), '50');
    expect(textOf(tester, 'الوصف'), 'شاي وقهوة');
    expect(find.text('حفظ التعديل'), findsOneWidget);

    await tester.tap(find.text('حذف'));
    await tester.pumpAndSettle();

    verify(() => repository.deleteExpense(1)).called(1);
    expect(outcomes, [ExpenseOutcome.deleted]);
  });

  testWidgets('an edit saves through the update and keeps its time', (
    tester,
  ) async {
    when(
      () => repository.updateExpense(any(), any()),
    ).thenAnswer((_) async => const Right(unit));
    await open(tester, expense: sampleExpense());

    await tester.enterText(_field('المبلغ'), '75');
    await tester.tap(find.text('حفظ التعديل'));
    await tester.pumpAndSettle();

    verify(
      () => repository.updateExpense(
        1,
        ExpenseDraft(
          spentAt: DateTime(2026, 9, 25, 11, 20),
          amount: const Money.pounds(75),
          title: 'شاي وقهوة',
        ),
      ),
    ).called(1);
    expect(outcomes, [ExpenseOutcome.saved]);
  });

  testWidgets('a failed save shows the failure and stays open', (tester) async {
    when(
      () => repository.addExpense(any()),
    ).thenAnswer((_) async => const Left(DatabaseFailure('x')));
    await open(tester);

    await tester.enterText(_field('المبلغ'), '50');
    await tester.tap(find.text('حفظ المصروف'));
    await tester.pumpAndSettle();

    expect(find.text('حصلت مشكلة في بيانات المحل، حاول تاني'), findsOneWidget);
    expect(find.text('مصروف جديد'), findsOneWidget);
    expect(outcomes, isEmpty);
    await settleSnackBar(tester);
  });

  testWidgets('without recent titles the chips are left out', (tester) async {
    when(
      () => repository.recentExpenseTitles(),
    ).thenAnswer((_) async => const Right([]));
    await open(tester);

    expect(find.text('اتكتب قبل كده'), findsNothing);
    expect(find.text('لو الوصف فاضي هيتسجل «مصروف»'), findsOneWidget);
  });

  for (final locale in testLocales) {
    testWidgets('holds at 320 wide and 1.3x text, ${locale.languageCode}', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      final arabic = locale.languageCode == 'ar';
      await open(
        tester,
        expense: sampleExpense(),
        locale: locale,
        textScale: 1.3,
      );
      await tester.enterText(_field(arabic ? 'المبلغ' : 'Amount'), '');
      await tester.tap(find.text(arabic ? 'حفظ التعديل' : 'Save changes'));
      await tester.pump();

      expect(find.text(arabic ? 'مطلوب' : 'Required'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('an amount of a thousand or more shows grouped and saves', (
    tester,
  ) async {
    when(
      () => repository.updateExpense(any(), any()),
    ).thenAnswer((_) async => const Right(unit));
    await open(
      tester,
      expense: sampleExpense(amount: const Money.pounds(1500)),
    );

    expect(textOf(tester, 'المبلغ'), '1,500');

    await tester.enterText(_field('المبلغ'), '2500');
    expect(textOf(tester, 'المبلغ'), '2,500');

    await tester.tap(find.text('حفظ التعديل'));
    await tester.pumpAndSettle();

    verify(
      () => repository.updateExpense(
        1,
        ExpenseDraft(
          spentAt: DateTime(2026, 9, 25, 11, 20),
          amount: const Money.pounds(2500),
          title: 'شاي وقهوة',
        ),
      ),
    ).called(1);
  });
}
