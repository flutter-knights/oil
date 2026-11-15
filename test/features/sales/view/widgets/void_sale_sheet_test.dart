import 'package:dartz/dartz.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:mocktail/mocktail.dart';
import 'package:oil/app/theme/app_tone.dart';
import 'package:oil/core/constants/app_locales.dart';
import 'package:oil/core/di/dependency_injection.dart';
import 'package:oil/core/error/failures.dart';
import 'package:oil/core/widgets/app_bottom_sheet.dart';
import 'package:oil/core/widgets/form_footer.dart';
import 'package:oil/features/sales/model/void_preview.dart';
import 'package:oil/features/sales/view/widgets/void_sale_sheet.dart';
import 'package:oil/features/sales/view_model/void_sale_cubit.dart';

import '../../../../support/pump_app.dart';
import '../../../../support/sales.dart';

const _stock = 'الكميات هترجع للمخزون.';
const _marked = 'الفاتورة هتفضل في المبيعات مكتوب عليها ملغاة.';
const _collections = 'التحصيل اللي اتدفع عليها هيتلغي.';
const _downPayment = 'المقدّم اللي اتدفع وقت البيع هيتلغي.';

void main() {
  late MockSalesRepository repository;
  late List<bool?> outcomes;

  setUpAll(() async {
    await loadAppFonts();
    await initializeDateFormatting();
  });

  setUp(() async {
    repository = MockSalesRepository();
    outcomes = [];
    await sl.reset();
    sl.registerFactory(() => VoidSaleCubit(repository: repository));
  });

  tearDown(() => sl.reset());

  void preview({
    bool takesStock = true,
    bool hasDownPayment = false,
    bool hasCollections = false,
    List<int> reopens = const [],
    bool isOpening = false,
  }) => when(() => repository.voidPreview(1065)).thenAnswer(
    (_) async => Right(
      VoidPreview(
        takesStock: takesStock,
        hasDownPayment: hasDownPayment,
        hasCollections: hasCollections,
        reopens: reopens,
        isOpening: isOpening,
      ),
    ),
  );

  Future<void> open(
    WidgetTester tester, {
    Locale locale = AppLocales.arabic,
    double textScale = 1,
  }) async {
    await tester.pumpWidget(
      testApp(
        Builder(
          builder: (context) => TextButton(
            onPressed: () async => outcomes.add(
              await showVoidSaleSheet(
                context,
                saleId: 1065,
                customerName: 'محمد فتحي',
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

  testWidgets('a danger sheet names the invoice and what voiding does', (
    tester,
  ) async {
    preview();
    await open(tester);

    expect(find.text('إلغاء الفاتورة'), findsOneWidget);
    expect(find.text('فاتورة 1065 · \u2068محمد فتحي\u2069'), findsOneWidget);
    expect(find.text(_stock), findsOneWidget);
    expect(find.text(_marked), findsOneWidget);
    expect(find.text(_downPayment), findsNothing);
    final footer = tester.widget<FormFooter>(find.byType(FormFooter));
    expect(footer.primaryLabel, 'ألغِ الفاتورة');
    expect(footer.primaryTone, AppTone.danger);
    expect(footer.secondaryLabel, 'سيبها');
  });

  testWidgets('a sale with a collection warns that it is voided too', (
    tester,
  ) async {
    preview(hasCollections: true);
    await open(tester);

    expect(find.text(_collections), findsOneWidget);
  });

  testWidgets('a collection that also paid other invoices names them', (
    tester,
  ) async {
    preview(hasCollections: true, reopens: [1057, 1060]);
    await open(tester);

    expect(
      find.text('وهترجع عليها فلوس تاني: فاتورة 1057 · فاتورة 1060'),
      findsOneWidget,
    );
  });

  testWidgets('a collection on this invoice alone names no other', (
    tester,
  ) async {
    preview(hasCollections: true);
    await open(tester);

    expect(find.textContaining('وهترجع عليها'), findsNothing);
  });

  testWidgets('a down-payment and a used-oil-only sale are said plainly', (
    tester,
  ) async {
    preview(takesStock: false, hasDownPayment: true);
    await open(tester);

    expect(find.text('المخزون مش هيتأثر.'), findsOneWidget);
    expect(find.text(_stock), findsNothing);
    expect(find.text(_downPayment), findsOneWidget);
  });

  testWidgets('an old debt says it leaves the account, with no stock line', (
    tester,
  ) async {
    preview(takesStock: false, isOpening: true);
    await open(tester);

    expect(
      find.text('المديونية هتتشال من حساب العميل، ومش بتظهر في المبيعات.'),
      findsOneWidget,
    );
    expect(find.text('المخزون مش هيتأثر.'), findsNothing);
    expect(find.text(_marked), findsNothing);
  });

  testWidgets('the sheet draws no drag handle', (tester) async {
    preview();
    await open(tester);

    expect(find.byType(SheetDragHandle), findsNothing);
  });

  testWidgets('confirming voids the sale and closes with true', (tester) async {
    preview();
    when(
      () => repository.voidSale(1065),
    ).thenAnswer((_) async => const Right(unit));
    await open(tester);

    await tester.tap(find.text('ألغِ الفاتورة'));
    await tester.pumpAndSettle();

    verify(() => repository.voidSale(1065)).called(1);
    expect(outcomes, [true]);
    expect(find.text('إلغاء الفاتورة'), findsNothing);
  });

  testWidgets('«سيبها» closes with false and voids nothing', (tester) async {
    preview();
    await open(tester);

    await tester.tap(find.text('سيبها'));
    await tester.pumpAndSettle();

    expect(outcomes, [false]);
    verifyNever(() => repository.voidSale(any()));
  });

  testWidgets('a failed void shows the error and stays open', (tester) async {
    preview();
    when(
      () => repository.voidSale(1065),
    ).thenAnswer((_) async => const Left(DatabaseFailure('x')));
    await open(tester);

    await tester.tap(find.text('ألغِ الفاتورة'));
    await tester.pumpAndSettle();

    expect(find.text('حصلت مشكلة في بيانات المحل، حاول تاني'), findsOneWidget);
    expect(find.text('ألغِ الفاتورة'), findsOneWidget);
    expect(outcomes, isEmpty);
  });

  testWidgets('a preview that cannot load closes with false', (tester) async {
    when(
      () => repository.voidPreview(1065),
    ).thenAnswer((_) async => const Left(DatabaseFailure('x')));
    await open(tester);

    expect(outcomes, [false]);
    verifyNever(() => repository.voidSale(any()));
  });

  for (final locale in testLocales) {
    testWidgets('holds at 320 wide and 1.3x text, ${locale.languageCode}', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      preview(hasCollections: true);
      await open(tester, locale: locale, textScale: 1.3);

      expect(tester.takeException(), isNull);
    });
  }
}
