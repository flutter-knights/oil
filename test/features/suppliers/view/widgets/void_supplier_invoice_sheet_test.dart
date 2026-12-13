import 'dart:async';

import 'package:dartz/dartz.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:oil/app/theme/app_tone.dart';
import 'package:oil/core/constants/app_locales.dart';
import 'package:oil/core/di/dependency_injection.dart';
import 'package:oil/core/error/failures.dart';
import 'package:oil/core/utils/money.dart';
import 'package:oil/core/widgets/form_footer.dart';
import 'package:oil/core/widgets/summary_row.dart';
import 'package:oil/features/suppliers/model/supplier_account.dart';
import 'package:oil/features/suppliers/model/supplier_invoice.dart';
import 'package:oil/features/suppliers/model/supplier_payment.dart';
import 'package:oil/features/suppliers/view/widgets/void_supplier_invoice_sheet.dart';
import 'package:oil/features/suppliers/view_model/void_supplier_invoice_cubit.dart';

import '../../../../support/pump_app.dart';
import '../../../../support/suppliers.dart';

Finder _after(String amount) =>
    find.descendant(of: find.byType(SummaryRow), matching: find.text(amount));

final _opening = sampleSupplierInvoice(
  id: 1,
  createdAt: DateTime(2026, 9, 1),
  isOpening: true,
  total: const Money.pounds(25000),
  paid: const Money.pounds(25000),
);

final _invoice = sampleSupplierInvoice(
  createdAt: DateTime(2026, 11, 8, 10),
  paid: const Money.pounds(18000),
);

final _paidNow = sampleSupplierPayment(
  id: 6,
  createdAt: DateTime(2026, 11, 8, 10),
  amount: const Money.pounds(12000),
  withInvoice: true,
  shares: [
    SupplierShare(
      invoiceId: 2,
      invoiceAt: DateTime(2026, 11, 8, 10),
      amount: const Money.pounds(12000),
    ),
  ],
);

final _payment = sampleSupplierPayment(
  id: 7,
  createdAt: DateTime(2026, 11, 15),
  amount: const Money.pounds(31000),
  shares: [
    SupplierShare(
      invoiceId: 1,
      invoiceAt: DateTime(2026, 9, 1),
      isOpening: true,
      amount: const Money.pounds(25000),
    ),
    SupplierShare(
      invoiceId: 2,
      invoiceAt: DateTime(2026, 11, 8, 10),
      amount: const Money.pounds(6000),
    ),
  ],
);

final _account = sampleSupplierAccount(
  open: [_invoice],
  paidOff: [_opening],
  payments: [_payment, _paidNow],
);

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
    sl.registerFactory(() => VoidSupplierInvoiceCubit(repository: repository));
  });

  tearDown(() => sl.reset());

  Future<void> open(
    WidgetTester tester, {
    SupplierAccount? account,
    SupplierInvoice? invoice,
    Locale locale = AppLocales.arabic,
    double textScale = 1,
  }) async {
    await tester.pumpWidget(
      testApp(
        Builder(
          builder: (context) => TextButton(
            onPressed: () async => results.add(
              await showVoidSupplierInvoiceSheet(
                context,
                account: account ?? _account,
                invoice: invoice ?? _invoice,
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

  testWidgets('says each consequence in its own sentence', (tester) async {
    await open(tester);

    expect(find.text('إلغاء فاتورة 8 نوفمبر'), findsOneWidget);
    expect(find.text('8 نوفمبر'), findsOneWidget);
    expect(find.text('الإجمالي 32,000 ج.م'), findsOneWidget);
    expect(find.text('الدفع 18,000 من 32,000'), findsOneWidget);
    expect(
      find.text(
        'الفاتورة هتتشال من الحساب ومش هتتحسب علينا، ودفعاتها هتفضل في سجل الدفعات مكتوب عليها ملغاة.',
      ),
      findsOneWidget,
    );
    expect(
      find.text('اللي دفعته مع الفاتورة هيتلغي: 12,000 ج.م'),
      findsOneWidget,
    );
    expect(find.text('دفعة 15 نوفمبر هتتلغي كلها: 31,000 ج.م'), findsOneWidget);
    expect(
      find.text('المديونية القديمة هترجع علينا 25,000 ج.م'),
      findsOneWidget,
    );
    expect(find.text('فاضل علينا بعد الإلغاء'), findsOneWidget);
    expect(_after('25,000'), findsOneWidget);
    final footer = tester.widget<FormFooter>(find.byType(FormFooter));
    expect(footer.primaryLabel, 'إلغاء الفاتورة');
    expect(footer.primaryTone, AppTone.danger);
    expect(footer.secondaryLabel, 'رجوع');
  });

  testWidgets('a reopened invoice names its day', (tester) async {
    final other = sampleSupplierInvoice(
      id: 3,
      createdAt: DateTime(2026, 10, 2),
      total: const Money.pounds(9000),
      paid: const Money.pounds(9000),
    );
    final payment = sampleSupplierPayment(
      id: 8,
      createdAt: DateTime(2026, 11, 15),
      amount: const Money.pounds(10000),
      shares: [
        SupplierShare(
          invoiceId: 3,
          invoiceAt: DateTime(2026, 10, 2),
          amount: const Money.pounds(4000),
        ),
        SupplierShare(
          invoiceId: 2,
          invoiceAt: DateTime(2026, 11, 8, 10),
          amount: const Money.pounds(6000),
        ),
      ],
    );
    await open(
      tester,
      account: sampleSupplierAccount(
        open: [_invoice],
        paidOff: [other],
        payments: [payment],
      ),
    );

    expect(find.text('فاتورة 2 أكتوبر هترجع علينا 4,000 ج.م'), findsOneWidget);
    expect(find.text('دفعة 15 نوفمبر هتتلغي كلها: 10,000 ج.م'), findsOneWidget);
    expect(_after('4,000'), findsOneWidget);
  });

  testWidgets('an invoice with no payments says only that it stays', (
    tester,
  ) async {
    final unpaid = sampleSupplierInvoice(paid: Money.zero);
    await open(
      tester,
      account: sampleSupplierAccount(open: [unpaid], payments: const []),
      invoice: unpaid,
    );

    expect(
      find.text(
        'الفاتورة هتتشال من الحساب ومش هتتحسب علينا، ودفعاتها هتفضل في سجل الدفعات مكتوب عليها ملغاة.',
      ),
      findsOneWidget,
    );
    expect(find.textContaining('هيتلغي'), findsNothing);
    expect(find.textContaining('هتتلغي كلها'), findsNothing);
    expect(find.textContaining('هترجع علينا'), findsNothing);
    expect(_after('0'), findsOneWidget);
  });

  testWidgets('an opening balance is titled as the old debt', (tester) async {
    final opening = sampleSupplierInvoice(
      id: 1,
      createdAt: DateTime(2026, 9, 1),
      isOpening: true,
      total: const Money.pounds(25000),
      paid: Money.zero,
    );
    await open(
      tester,
      account: sampleSupplierAccount(open: [opening], payments: const []),
      invoice: opening,
    );

    expect(find.text('إلغاء المديونية القديمة'), findsOneWidget);
    expect(find.text('1 سبتمبر 2026'), findsOneWidget);
  });

  testWidgets('confirm voids and pops true; back does nothing while it runs', (
    tester,
  ) async {
    final held = Completer<Either<Failure, Unit>>();
    when(() => repository.voidInvoice(2)).thenAnswer((_) => held.future);
    await open(tester);

    await tester.tap(find.text('إلغاء الفاتورة'));
    await tester.pump();
    await tester.binding.handlePopRoute();
    await tester.pump(const Duration(seconds: 1));

    expect(find.text('إلغاء فاتورة 8 نوفمبر'), findsOneWidget);
    expect(results, isEmpty);

    held.complete(const Right(unit));
    await tester.pumpAndSettle();

    verify(() => repository.voidInvoice(2)).called(1);
    expect(results, [true]);
    expect(find.text('إلغاء فاتورة 8 نوفمبر'), findsNothing);
  });

  testWidgets('a failure shows a snackbar and keeps the sheet', (tester) async {
    when(
      () => repository.voidInvoice(2),
    ).thenAnswer((_) async => const Left(DatabaseFailure('x')));
    await open(tester);

    await tester.tap(find.text('إلغاء الفاتورة'));
    await tester.pumpAndSettle();

    expect(find.text('حصلت مشكلة في بيانات المحل، حاول تاني'), findsOneWidget);
    expect(find.text('إلغاء فاتورة 8 نوفمبر'), findsOneWidget);
    expect(results, isEmpty);
    await settleSnackBar(tester);
  });

  testWidgets('back closes with false and voids nothing', (tester) async {
    await open(tester);

    await tester.tap(find.text('رجوع'));
    await tester.pumpAndSettle();

    expect(results, [false]);
    verifyNever(() => repository.voidInvoice(any()));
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
