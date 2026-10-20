import 'package:dartz/dartz.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:mocktail/mocktail.dart';
import 'package:oil/app/theme/app_tone.dart';
import 'package:oil/core/constants/app_locales.dart';
import 'package:oil/core/di/dependency_injection.dart';
import 'package:oil/core/error/failures.dart';
import 'package:oil/core/utils/money.dart';
import 'package:oil/core/widgets/custom_badge.dart';
import 'package:oil/core/widgets/form_footer.dart';
import 'package:oil/core/widgets/summary_row.dart';
import 'package:oil/features/debts/model/allocation.dart';
import 'package:oil/features/debts/model/payment.dart';
import 'package:oil/features/debts/model/statement.dart';
import 'package:oil/features/debts/view/widgets/void_collection_sheet.dart';
import 'package:oil/features/debts/view_model/void_collection_cubit.dart';

import '../../../../support/debts.dart';
import '../../../../support/pump_app.dart';

Finder _after(String amount) =>
    find.descendant(of: find.byType(SummaryRow), matching: find.text(amount));

final _paidOffCollection = samplePayment(
  id: 9,
  amount: const Money.pounds(500),
  allocations: const [Allocation(saleId: 1042, amount: Money.pounds(500))],
);

final _paidOff = sampleStatement(
  open: const [],
  paidOff: [sampleDebtInvoice(paid: const Money.pounds(500))],
  payments: [_paidOffCollection],
);

void main() {
  late MockDebtsRepository repository;
  late List<bool?> outcomes;

  setUpAll(() async {
    await loadAppFonts();
    await initializeDateFormatting();
  });

  setUp(() async {
    repository = MockDebtsRepository();
    outcomes = [];
    await sl.reset();
    sl.registerFactory(() => VoidCollectionCubit(repository: repository));
  });

  tearDown(() => sl.reset());

  Future<void> open(
    WidgetTester tester, {
    Payment? payment,
    Statement? statement,
    Locale locale = AppLocales.arabic,
    double textScale = 1,
  }) async {
    await tester.pumpWidget(
      testApp(
        Builder(
          builder: (context) => TextButton(
            onPressed: () async => outcomes.add(
              await showVoidCollectionSheet(
                context,
                payment: payment ?? samplePayment(),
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

  testWidgets('a still-open invoice grows and the balance goes back up', (
    tester,
  ) async {
    await open(tester);

    expect(find.text('إلغاء التحصيل'), findsOneWidget);
    expect(find.text('200 ج.م · 15 سبتمبر'), findsOneWidget);
    expect(find.text('فاتورة 1042'), findsOneWidget);
    expect(find.text('يبقى عليها 500 ج.م'), findsOneWidget);
    expect(find.byType(CustomBadge), findsNothing);
    expect(_after('1,500'), findsOneWidget);
    final footer = tester.widget<FormFooter>(find.byType(FormFooter));
    expect(footer.primaryLabel, 'ألغِ التحصيل');
    expect(footer.primaryTone, AppTone.danger);
  });

  testWidgets('a paid-off invoice re-opens', (tester) async {
    await open(tester, payment: _paidOffCollection, statement: _paidOff);

    final badge = tester.widget<CustomBadge>(find.byType(CustomBadge));
    expect(badge.text, 'هتتفتح تاني');
    expect(badge.tone, AppTone.warning);
    expect(_after('500'), findsOneWidget);
  });

  testWidgets('confirming voids the collection and closes with true', (
    tester,
  ) async {
    when(
      () => repository.voidCollection(7),
    ).thenAnswer((_) async => const Right(unit));
    await open(tester);

    await tester.tap(find.text('ألغِ التحصيل'));
    await tester.pumpAndSettle();

    verify(() => repository.voidCollection(7)).called(1);
    expect(outcomes, [true]);
  });

  testWidgets('a failed void shows the error and stays open', (tester) async {
    when(
      () => repository.voidCollection(7),
    ).thenAnswer((_) async => const Left(DatabaseFailure('x')));
    await open(tester);

    await tester.tap(find.text('ألغِ التحصيل'));
    await tester.pumpAndSettle();

    expect(find.text('حصلت مشكلة في بيانات المحل، حاول تاني'), findsOneWidget);
    expect(find.text('ألغِ التحصيل'), findsOneWidget);
    expect(outcomes, isEmpty);
  });

  testWidgets('cancelling voids nothing', (tester) async {
    await open(tester);

    await tester.tap(find.text('رجوع'));
    await tester.pumpAndSettle();

    expect(outcomes, [false]);
    verifyNever(() => repository.voidCollection(any()));
  });

  for (final locale in testLocales) {
    testWidgets('holds at 320 wide and 1.3x text, ${locale.languageCode}', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await open(tester, locale: locale, textScale: 1.3);

      expect(tester.takeException(), isNull);
    });
  }
}
