import 'package:dartz/dartz.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:oil/app/theme/app_tone.dart';
import 'package:oil/core/constants/app_locales.dart';
import 'package:oil/core/di/dependency_injection.dart';
import 'package:oil/core/error/failures.dart';
import 'package:oil/core/widgets/app_list_tile.dart';
import 'package:oil/core/widgets/custom_badge.dart';
import 'package:oil/core/widgets/form_footer.dart';
import 'package:oil/core/widgets/summary_row.dart';
import 'package:oil/features/suppliers/view/widgets/void_supplier_payment_sheet.dart';
import 'package:oil/features/suppliers/view_model/void_supplier_payment_cubit.dart';

import '../../../../support/pump_app.dart';
import '../../../../support/suppliers.dart';

Finder _after(String amount) =>
    find.descendant(of: find.byType(SummaryRow), matching: find.text(amount));

Finder _row(String title) =>
    find.ancestor(of: find.text(title), matching: find.byType(AppListTile));

void main() {
  late MockSuppliersRepository repository;
  late List<bool?> results;

  setUpAll(() async {
    await loadAppFonts();
  });

  setUp(() async {
    repository = MockSuppliersRepository();
    results = [];
    await sl.reset();
    sl.registerFactory(() => VoidSupplierPaymentCubit(repository: repository));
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
              await showVoidSupplierPaymentSheet(
                context,
                account: paidOffOpening,
                payment: sampleSupplierPayment(),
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

  testWidgets('names each invoice it paid', (tester) async {
    await open(tester);

    expect(find.text('إلغاء الدفعة'), findsNWidgets(2));
    expect(find.text('20 سبتمبر'), findsOneWidget);
    expect(
      find.descendant(
        of: _row('المديونية القديمة'),
        matching: find.text('هتتفتح تاني'),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: _row('فاتورة 10 سبتمبر'),
        matching: find.text('يبقى عليها 32,000 ج.م'),
      ),
      findsOneWidget,
    );
    final reopens = tester.widget<CustomBadge>(
      find.descendant(
        of: _row('المديونية القديمة'),
        matching: find.byType(CustomBadge),
      ),
    );
    expect(reopens.tone, AppTone.danger);
    final keeps = tester.widget<CustomBadge>(
      find.descendant(
        of: _row('فاتورة 10 سبتمبر'),
        matching: find.byType(CustomBadge),
      ),
    );
    expect(keeps.tone, AppTone.neutral);
  });

  testWidgets('the summary is the remaining without it', (tester) async {
    await open(tester);

    expect(find.text('فاضل علينا بعد الإلغاء'), findsOneWidget);
    expect(_after('50,000'), findsOneWidget);
    final footer = tester.widget<FormFooter>(find.byType(FormFooter));
    expect(footer.primaryLabel, 'إلغاء الدفعة');
    expect(footer.primaryTone, AppTone.danger);
    expect(footer.secondaryLabel, 'رجوع');
  });

  testWidgets('confirm voids and pops true', (tester) async {
    when(
      () => repository.voidPayment(5),
    ).thenAnswer((_) async => const Right(unit));
    await open(tester);

    await tester.tap(
      find.descendant(
        of: find.byType(FormFooter),
        matching: find.text('إلغاء الدفعة'),
      ),
    );
    await tester.pumpAndSettle();

    verify(() => repository.voidPayment(5)).called(1);
    expect(results, [true]);
  });

  testWidgets('a failure shows a snackbar and keeps the sheet', (tester) async {
    when(
      () => repository.voidPayment(5),
    ).thenAnswer((_) async => const Left(DatabaseFailure('x')));
    await open(tester);

    await tester.tap(
      find.descendant(
        of: find.byType(FormFooter),
        matching: find.text('إلغاء الدفعة'),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('حصلت مشكلة في بيانات المحل، حاول تاني'), findsOneWidget);
    expect(find.byType(FormFooter), findsOneWidget);
    expect(results, isEmpty);
    await settleSnackBar(tester);
  });

  testWidgets('back closes with false and voids nothing', (tester) async {
    await open(tester);

    await tester.tap(find.text('رجوع'));
    await tester.pumpAndSettle();

    expect(results, [false]);
    verifyNever(() => repository.voidPayment(any()));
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
      await expectMeetsGuidelines(tester);
    });
  }
}
