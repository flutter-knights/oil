import 'dart:async';

import 'package:dartz/dartz.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:mocktail/mocktail.dart';
import 'package:oil/core/constants/app_locales.dart';
import 'package:oil/core/di/dependency_injection.dart';
import 'package:oil/core/error/failures.dart';
import 'package:oil/core/utils/money.dart';
import 'package:oil/core/widgets/custom_elevated_button.dart';
import 'package:oil/core/widgets/custom_numeric_input.dart';
import 'package:oil/core/widgets/summary_row.dart';
import 'package:oil/features/debts/model/statement.dart';
import 'package:oil/features/debts/view/widgets/collection_sheet.dart';
import 'package:oil/features/debts/view/widgets/payment_allocation_preview.dart';
import 'package:oil/features/debts/view_model/collection_cubit.dart';

import '../../../../support/debts.dart';
import '../../../../support/pump_app.dart';

final _field = find.descendant(
  of: find.byType(CustomNumericInput),
  matching: find.byType(TextField),
);

Finder _after(String amount) =>
    find.descendant(of: find.byType(SummaryRow), matching: find.text(amount));

void main() {
  late MockDebtsRepository repository;
  late List<CollectionOutcome?> outcomes;

  setUpAll(() async {
    await loadAppFonts();
    await initializeDateFormatting();
    registerFallbackValue(Money.zero);
  });

  setUp(() async {
    repository = MockDebtsRepository();
    outcomes = [];
    await sl.reset();
    sl.registerFactory(() => CollectionCubit(repository: repository));
  });

  tearDown(() => sl.reset());

  Future<void> open(
    WidgetTester tester, {
    Statement? statement,
    Locale locale = AppLocales.arabic,
    double textScale = 1,
  }) async {
    await tester.pumpWidget(
      testApp(
        Builder(
          builder: (context) => TextButton(
            onPressed: () async => outcomes.add(
              await showCollectionSheet(
                context,
                statement: statement ?? sampleStatement(),
                today: sampleToday,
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

  void answer(Money amount, Either<Failure, List<int>> result) => when(
    () => repository.addCollection(12, amount),
  ).thenAnswer((_) async => result);

  String amountText(WidgetTester tester) =>
      tester.widget<TextField>(_field).controller!.text;

  bool selected(WidgetTester tester, String pill) =>
      tester.widget<ChoiceChip>(find.widgetWithText(ChoiceChip, pill)).selected;

  testWidgets('shows who pays and what they owe, with no preview yet', (
    tester,
  ) async {
    await open(tester);

    expect(find.text('تسجيل دفعة'), findsOneWidget);
    expect(find.text('\u2068أحمد سعيد\u2069 · عليه 1,300 ج.م'), findsOneWidget);
    expect(find.text('المبلغ'), findsOneWidget);
    expect(find.text('كل المتبقي · 1,300'), findsOneWidget);
    expect(find.text('500'), findsOneWidget);
    expect(find.text('1,000'), findsOneWidget);
    expect(find.text('تأكيد الدفعة'), findsOneWidget);
    expect(find.byType(PaymentAllocationPreview), findsNothing);
    expect(find.byType(SummaryRow), findsNothing);
  });

  testWidgets('a pill fills the amount grouped and previews the split', (
    tester,
  ) async {
    await open(tester);

    await tester.tap(find.text('1,000'));
    await tester.pump();

    expect(amountText(tester), '1,000');
    expect(selected(tester, '1,000'), isTrue);
    expect(selected(tester, '500'), isFalse);
    expect(find.text('12 سبتمبر · متبقي 300'), findsOneWidget);
    expect(find.text('هتتقفل'), findsOneWidget);
    expect(find.text('20 سبتمبر · متبقي 1,000'), findsOneWidget);
    expect(find.text('يفضل 300 ج.م'), findsOneWidget);
    expect(find.text('المتبقي عليه بعد الدفعة'), findsOneWidget);
    expect(_after('300'), findsOneWidget);
  });

  testWidgets('typing 1000 groups it and selects the 1,000 pill', (
    tester,
  ) async {
    await open(tester);

    await tester.enterText(_field, '1000');
    await tester.pump();

    expect(amountText(tester), '1,000');
    expect(selected(tester, '1,000'), isTrue);
    expect(find.byType(PaymentAllocationPreview), findsOneWidget);
  });

  testWidgets(
    'all of the remaining closes both invoices, leaves 0 and pops the outcome',
    (tester) async {
      answer(const Money.pounds(1300), const Right([1042, 1057]));
      await open(tester);

      await tester.tap(find.text('كل المتبقي · 1,300'));
      await tester.pump();

      expect(amountText(tester), '1,300');
      expect(selected(tester, 'كل المتبقي · 1,300'), isTrue);
      expect(find.text('هتتقفل'), findsNWidgets(2));
      expect(_after('0'), findsOneWidget);

      await tester.tap(find.text('تأكيد الدفعة'));
      await tester.pumpAndSettle();

      verify(
        () => repository.addCollection(12, const Money.pounds(1300)),
      ).called(1);
      expect(outcomes.single?.amount, const Money.pounds(1300));
      expect(outcomes.single?.closed, [1042, 1057]);
      expect(find.text('تسجيل دفعة'), findsNothing);
    },
  );

  testWidgets('saving part of it pops the amount and the invoice it closed', (
    tester,
  ) async {
    answer(const Money.pounds(1000), const Right([1042]));
    await open(tester);

    await tester.enterText(_field, '1000');
    await tester.tap(find.text('تأكيد الدفعة'));
    await tester.pumpAndSettle();

    expect(outcomes.single?.amount, const Money.pounds(1000));
    expect(outcomes.single?.closed, [1042]);
  });

  testWidgets('a pill shows only below what the customer owes', (tester) async {
    await open(
      tester,
      statement: sampleStatement(
        open: [sampleDebtInvoice(total: const Money.pounds(1200))],
      ),
    );

    expect(find.text('كل المتبقي · 1,000'), findsOneWidget);
    expect(find.text('500'), findsOneWidget);
    expect(find.text('1,000'), findsNothing);
    expect(find.byType(ChoiceChip), findsNWidgets(2));
  });

  testWidgets('owing under 500 leaves only «كل المتبقي»', (tester) async {
    await open(tester, statement: sampleStatement(open: [sampleDebtInvoice()]));

    expect(find.text('كل المتبقي · 300'), findsOneWidget);
    expect(find.byType(ChoiceChip), findsOneWidget);
  });

  testWidgets(
    'confirming asks for an amount, then refuses more than the remaining',
    (tester) async {
      await open(tester);

      await tester.tap(find.text('تأكيد الدفعة'));
      await tester.pump();
      expect(find.text('مطلوب'), findsOneWidget);

      await tester.enterText(_field, '1301');
      await tester.pump();
      expect(find.text('مطلوب'), findsNothing);
      expect(find.byType(PaymentAllocationPreview), findsNothing);

      await tester.tap(find.text('تأكيد الدفعة'));
      await tester.pump();
      expect(find.text('أكبر من المتبقي عليه'), findsOneWidget);
      expect(find.text('تسجيل دفعة'), findsOneWidget);
      verifyNever(() => repository.addCollection(any(), any()));
    },
  );

  testWidgets(
    'the amount is locked while saving and the outcome is what was saved',
    (tester) async {
      final saving = Completer<Either<Failure, List<int>>>();
      when(
        () => repository.addCollection(12, const Money.pounds(1000)),
      ).thenAnswer((_) => saving.future);
      await open(tester);

      await tester.tap(find.text('1,000'));
      await tester.pump();
      await tester.tap(find.text('تأكيد الدفعة'));
      await tester.pump();

      expect(tester.widget<TextField>(_field).enabled, isFalse);
      tester.widget<TextField>(_field).controller!.text = '';
      await tester.tap(find.text('500'));
      await tester.pump();
      expect(amountText(tester), '');
      expect(selected(tester, '500'), isFalse);

      saving.complete(const Right([1042]));
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(outcomes.single?.amount, const Money.pounds(1000));
      expect(outcomes.single?.closed, [1042]);
    },
  );

  testWidgets('a failed save shows the failure and stays open', (tester) async {
    answer(const Money.pounds(500), const Left(DatabaseFailure('x')));
    await open(tester);

    await tester.tap(find.text('500'));
    await tester.tap(find.text('تأكيد الدفعة'));
    await tester.pumpAndSettle();

    expect(find.text('حصلت مشكلة في بيانات المحل، حاول تاني'), findsOneWidget);
    expect(find.text('تسجيل دفعة'), findsOneWidget);
    expect(amountText(tester), '500');
    expect(outcomes, isEmpty);
    await settleSnackBar(tester);
  });

  for (final locale in testLocales) {
    testWidgets('holds at 320 wide and 1.3x text, ${locale.languageCode}', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      final arabic = locale.languageCode == 'ar';
      await open(tester, locale: locale, textScale: 1.3);
      await tester.tap(
        find.text(arabic ? 'كل المتبقي · 1,300' : 'All of it · 1,300'),
      );
      await tester.pump();

      expect(find.text(arabic ? 'هتتقفل' : 'Closes'), findsNWidgets(2));
      expect(tester.takeException(), isNull);
    });
  }

  group('choosing an invoice', () {
    CustomElevatedButton confirm(WidgetTester tester) =>
        tester.widget<CustomElevatedButton>(
          find.widgetWithText(CustomElevatedButton, 'تأكيد الدفعة'),
        );

    testWidgets('a single open invoice offers no choice', (tester) async {
      await open(
        tester,
        statement: sampleStatement(open: [sampleDebtInvoice()]),
      );

      expect(find.text('اختار فاتورة'), findsNothing);
    });

    testWidgets('choose mode waits for an invoice, then pays only it', (
      tester,
    ) async {
      when(
        () =>
            repository.addCollection(12, const Money.pounds(500), saleId: 1057),
      ).thenAnswer((_) async => const Right([]));
      await open(tester);

      expect(find.text('الأقدم الأول'), findsOneWidget);
      await tester.tap(find.text('اختار فاتورة'));
      await tester.pump();

      expect(confirm(tester).onPressed, isNull);
      expect(find.text('كل المتبقي · 1,300'), findsNothing);

      await tester.tap(
        find.widgetWithText(
          ChoiceChip,
          'فاتورة 1057 · 20 سبتمبر · متبقي 1,000',
        ),
      );
      await tester.pump();

      expect(find.text('على فاتورة 1057'), findsOneWidget);
      expect(find.text('كل المتبقي · 1,000'), findsOneWidget);

      await tester.enterText(_field, '500');
      await tester.pump();
      expect(_after('800'), findsOneWidget);

      await tester.tap(find.text('تأكيد الدفعة'));
      await tester.pumpAndSettle();

      verify(
        () =>
            repository.addCollection(12, const Money.pounds(500), saleId: 1057),
      ).called(1);
      expect(outcomes.single?.amount, const Money.pounds(500));
    });

    testWidgets('the preview shows the chosen invoice, not the oldest', (
      tester,
    ) async {
      await open(tester);

      await tester.tap(find.text('اختار فاتورة'));
      await tester.pump();
      await tester.tap(
        find.widgetWithText(
          ChoiceChip,
          'فاتورة 1057 · 20 سبتمبر · متبقي 1,000',
        ),
      );
      await tester.pump();
      await tester.enterText(_field, '500');
      await tester.pump();

      final preview = find.byType(PaymentAllocationPreview);
      expect(
        find.descendant(
          of: preview,
          matching: find.text('التوزيع · على الفاتورة المختارة'),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(of: preview, matching: find.text('فاتورة 1057')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: preview, matching: find.text('فاتورة 1042')),
        findsNothing,
      );
    });

    testWidgets(
      'an amount typed before choosing shows no preview until a pick',
      (tester) async {
        await open(tester);
        await tester.enterText(_field, '1,000');
        await tester.pump();
        expect(find.byType(PaymentAllocationPreview), findsOneWidget);

        await tester.tap(find.text('اختار فاتورة'));
        await tester.pump();

        expect(find.byType(PaymentAllocationPreview), findsNothing);
        expect(find.byType(SummaryRow), findsNothing);
      },
    );

    testWidgets('back to oldest first drops the chosen invoice', (
      tester,
    ) async {
      await open(tester);

      await tester.tap(find.text('اختار فاتورة'));
      await tester.pump();
      await tester.tap(
        find.widgetWithText(
          ChoiceChip,
          'فاتورة 1057 · 20 سبتمبر · متبقي 1,000',
        ),
      );
      await tester.pump();
      await tester.tap(find.text('الأقدم الأول'));
      await tester.pump();

      expect(find.text('على فاتورة 1057'), findsNothing);
      expect(find.text('كل المتبقي · 1,300'), findsOneWidget);
    });
  });
}
