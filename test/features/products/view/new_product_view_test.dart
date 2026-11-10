import 'package:dartz/dartz.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';
import 'package:oil/core/constants/app_locales.dart';
import 'package:oil/core/widgets/app_list_tile.dart';
import 'package:oil/features/products/model/product.dart';
import 'package:oil/features/products/model/product_draft.dart';
import 'package:oil/features/products/view/new_product_view.dart';
import 'package:oil/features/products/view_model/new_product_cubit.dart';
import 'package:oil/features/products/view_model/new_product_state.dart';

import '../../../support/products.dart';
import '../../../support/pump_app.dart';
import '../../../support/settings.dart';

void main() {
  late MockProductsRepository repository;
  late MockSettingsRepository settingsRepository;

  setUpAll(() async {
    await loadAppFonts();
    registerFallbackValue(sampleDraft());
  });

  setUp(() {
    repository = MockProductsRepository();
    when(() => repository.getAll()).thenAnswer(
      (_) async => Right([
        sampleProduct(
          id: 7,
          stoppedAt: DateTime(2026, 9, 10),
          barcode: '6220000000017',
        ),
      ]),
    );
    settingsRepository = MockSettingsRepository();
    when(
      () => settingsRepository.get(),
    ).thenAnswer((_) async => Right(sampleSettings(defaultMinSealed: 5)));
  });

  Future<GoRouter> pump(
    WidgetTester tester, {
    Locale locale = AppLocales.arabic,
    double textScale = 1,
    String? scanned,
  }) async {
    final router = GoRouter(
      routes: [
        GoRoute(path: '/', builder: (context, state) => const Text('home')),
        GoRoute(
          path: '/new',
          builder: (context, state) => BlocProvider(
            create: (_) => NewProductCubit(
              repository: repository,
              settingsRepository: settingsRepository,
            )..start(),
            child: NewProductView(scan: (_) async => scanned),
          ),
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      testRouterApp(router, locale: locale, textScale: textScale),
    );
    router.push('/new');
    await tester.pumpAndSettle();
    return router;
  }

  Finder column(String label) =>
      find.ancestor(of: find.text(label), matching: find.byType(Column)).first;

  Finder field(String label) =>
      find.descendant(of: column(label), matching: find.byType(TextField));

  Future<void> type(WidgetTester tester, String label, String text) =>
      tester.enterText(field(label), text);

  String textOf(WidgetTester tester, String label) =>
      tester.widget<TextField>(field(label)).controller!.text;

  Finder toggle(String title) => find.descendant(
    of: find.ancestor(of: find.text(title), matching: find.byType(AppListTile)),
    matching: find.byType(Switch),
  );

  testWidgets('an empty save marks the required fields', (tester) async {
    await pump(tester);

    await tester.tap(find.text('حفظ المنتج'));
    await tester.pump();

    expect(find.text('مطلوب'), findsNWidgets(7));
  });

  testWidgets('«حد النقص» opens on the default, and typing replaces it', (
    tester,
  ) async {
    await pump(tester);

    final controller = tester.widget<TextField>(field('حد النقص')).controller!;
    expect(controller.text, '5');
    expect(controller.selection.baseOffset, 1);

    await type(tester, 'حد النقص', '12');

    expect(
      tester
          .element(find.byType(NewProductView))
          .read<NewProductCubit>()
          .state
          .input[ProductField.minSealed],
      '12',
    );
  });

  testWidgets('sealed-only hides the litre price and loose litres', (
    tester,
  ) async {
    await pump(tester);

    await tester.ensureVisible(find.text('جركن بس'));
    await tester.tap(find.text('جركن بس'));
    await tester.pump();

    expect(find.text('سعر اللتر'), findsNothing);
    expect(find.text('لتر سايب'), findsNothing);
    expect(find.text('سعر الجركن'), findsOneWidget);
  });

  testWidgets('a matching stopped product offers itself and reactivates', (
    tester,
  ) async {
    when(
      () => repository.reactivate(7),
    ).thenAnswer((_) async => const Right(unit));
    await pump(tester);

    await type(tester, 'الماركة', 'Mobil');
    await type(tester, 'اللزوجة', '5W-30');
    await type(tester, 'الحجم', '4');
    await tester.pump();
    expect(find.text('في منتج موقوف بنفس البيانات'), findsOneWidget);

    await tester.ensureVisible(find.text('تفعيل المنتج'));
    await tester.tap(find.text('تفعيل المنتج'));
    await tester.pumpAndSettle();

    expect(find.text('home'), findsOneWidget);
    await settleSnackBar(tester);
  });

  testWidgets('a valid product saves and closes the screen', (tester) async {
    when(() => repository.add(any())).thenAnswer((_) async => const Right(1));
    await pump(tester);

    await type(tester, 'الماركة', 'Shell');
    await type(tester, 'اللزوجة', '5W-40');
    await type(tester, 'الحجم', '4');
    await type(tester, 'التكلفة', '700');
    await type(tester, 'سعر الجركن', '900');
    await type(tester, 'سعر اللتر', '260');
    await type(tester, 'جراكن مقفولة', '6');
    await tester.tap(find.text('حفظ المنتج'));
    await tester.pumpAndSettle();

    expect(find.text('home'), findsOneWidget);
    expect(find.text('اتحفظ المنتج'), findsOneWidget);
    await settleSnackBar(tester);
  });

  testWidgets('a cost above the jerrycan price is refused under the cost', (
    tester,
  ) async {
    await pump(tester);

    await type(tester, 'الماركة', 'Shell');
    await type(tester, 'اللزوجة', '5W-40');
    await type(tester, 'الحجم', '4');
    await type(tester, 'التكلفة', '1000');
    await type(tester, 'سعر الجركن', '900');
    await type(tester, 'سعر اللتر', '260');
    await type(tester, 'جراكن مقفولة', '6');
    await tester.tap(find.text('حفظ المنتج'));
    await tester.pump();

    expect(
      find.descendant(
        of: column('التكلفة'),
        matching: find.text('التكلفة أعلى من سعر البيع'),
      ),
      findsOneWidget,
    );
    verifyNever(() => repository.add(any()));
  });

  testWidgets('a used product already there keeps the used switch', (
    tester,
  ) async {
    when(
      () => repository.getAll(),
    ).thenAnswer((_) async => Right([sampleUsedOil()]));
    await pump(tester);

    expect(find.text('مستعمل (هالك)'), findsOneWidget);
    expect(find.text('بيتباع بالقطعة'), findsOneWidget);
  });

  testWidgets('a used piece asks for a name and a piece price, then saves', (
    tester,
  ) async {
    when(() => repository.add(any())).thenAnswer((_) async => const Right(1));
    await pump(tester);

    await tester.tap(toggle('مستعمل (هالك)'));
    await tester.pump();
    await tester.tap(find.text('بالقطعة'));
    await tester.pump();

    expect(find.text('الحجم'), findsNothing);
    expect(find.text('سعر الجركن'), findsNothing);
    await type(tester, 'اسم المنتج', 'فلاتر مستعملة');
    await type(tester, 'سعر القطعة', '15');
    await tester.tap(find.text('حفظ المنتج'));
    await tester.pumpAndSettle();

    final draft =
        verify(() => repository.add(captureAny())).captured.single
            as ProductDraft;
    expect(
      (draft.name, draft.sizeMl, draft.usedOil),
      ('فلاتر مستعملة', pieceSizeMl, true),
    );
    await settleSnackBar(tester);
  });

  testWidgets('used oil asks for a name, a size and a price, then saves', (
    tester,
  ) async {
    when(() => repository.add(any())).thenAnswer((_) async => const Right(1));
    await pump(tester);
    expect(
      find.text('زيت أو فلاتر مستعملة: من غير مخزون ولا تكلفة، وسعره كله ربح'),
      findsOneWidget,
    );
    expect(find.text('اختياري'), findsNWidgets(2));
    expect(find.text('تلقائي من الماركة واللزوجة والحجم'), findsOneWidget);

    await tester.tap(toggle('مستعمل (هالك)'));
    await tester.pump();

    expect(find.text('اختياري'), findsNothing);
    expect(find.text('تلقائي من الماركة واللزوجة والحجم'), findsNothing);
    expect(find.text('*'), findsNWidgets(4));
    expect(find.text('بالجركن'), findsOneWidget);
    for (final label in [
      'الباركود',
      'الماركة',
      'اللزوجة',
      'التكلفة',
      'سعر اللتر',
      'جراكن مقفولة',
      'لتر سايب',
      'حد النقص',
    ]) {
      expect(find.text(label), findsNothing, reason: label);
    }
    await type(tester, 'اسم المنتج', 'زيت مستعمل');
    await type(tester, 'الحجم', '20');
    await type(tester, 'سعر الجركن', '300');
    await tester.tap(find.text('حفظ المنتج'));
    await tester.pumpAndSettle();

    verify(() => repository.add(usedOilDraft())).called(1);
    expect(find.text('home'), findsOneWidget);
    await settleSnackBar(tester);
  });

  testWidgets('a piece asks for a name, averages and a count, then saves', (
    tester,
  ) async {
    when(() => repository.add(any())).thenAnswer((_) async => const Right(1));
    await pump(tester);
    expect(
      find.text('زي الفلاتر: اسم عام بسعر وتكلفة متوسطين'),
      findsOneWidget,
    );

    await tester.tap(toggle('بيتباع بالقطعة'));
    await tester.pump();

    expect(find.text('مستعمل (هالك)'), findsNothing);
    for (final label in [
      'اسم المنتج',
      'متوسط التكلفة',
      'متوسط السعر',
      'العدد',
      'حد النقص',
    ]) {
      expect(find.text(label), findsOneWidget, reason: label);
    }
    for (final label in [
      'الباركود',
      'الماركة',
      'اللزوجة',
      'الحجم',
      'طريقة البيع',
      'التكلفة',
      'سعر الجركن',
      'سعر اللتر',
      'جراكن مقفولة',
      'لتر سايب',
    ]) {
      expect(find.text(label), findsNothing, reason: label);
    }
    await type(tester, 'اسم المنتج', 'فلتر زيت');
    await type(tester, 'متوسط التكلفة', '100');
    await type(tester, 'متوسط السعر', '150');
    await type(tester, 'العدد', '12');
    await type(tester, 'حد النقص', '3');
    await tester.tap(find.text('حفظ المنتج'));
    await tester.pumpAndSettle();

    verify(() => repository.add(pieceDraft())).called(1);
    expect(find.text('home'), findsOneWidget);
    await settleSnackBar(tester);
  });

  testWidgets('used oil on hides the piece switch until it is off', (
    tester,
  ) async {
    await pump(tester);

    await tester.tap(toggle('مستعمل (هالك)'));
    await tester.pump();
    expect(find.text('بيتباع بالقطعة'), findsNothing);

    await tester.tap(toggle('مستعمل (هالك)'));
    await tester.pump();
    expect(find.text('بيتباع بالقطعة'), findsOneWidget);
  });

  testWidgets('switching back brings the ordinary fields with their text', (
    tester,
  ) async {
    await pump(tester);
    await type(tester, 'اللزوجة', '5W-30');

    await tester.tap(toggle('مستعمل (هالك)'));
    await tester.pump();
    await tester.tap(toggle('مستعمل (هالك)'));
    await tester.pump();

    expect(
      tester.widget<TextField>(field('اللزوجة')).controller!.text,
      '5W-30',
    );
    expect(find.text('حد النقص'), findsOneWidget);
  });

  for (final locale in testLocales) {
    testWidgets('the barcode follows the name, optional and left to right, '
        '${locale.languageCode}', (tester) async {
      final arabic = locale.languageCode == 'ar';
      final label = arabic ? 'الباركود' : 'Barcode';
      await pump(tester, locale: locale);

      final top = tester.getTopLeft(find.text(label)).dy;
      expect(
        top,
        greaterThan(
          tester
              .getTopLeft(find.text(arabic ? 'اسم المنتج' : 'Product name'))
              .dy,
        ),
      );
      expect(
        top,
        lessThan(tester.getTopLeft(find.text(arabic ? 'الماركة' : 'Brand')).dy),
      );
      final input = tester.widget<TextField>(field(label));
      expect(input.textDirection, TextDirection.ltr);
      expect(input.keyboardType, TextInputType.number);
      expect(
        find.descendant(
          of: column(label),
          matching: find.text(arabic ? 'اختياري' : 'Optional'),
        ),
        findsOneWidget,
      );
      expect(
        find.byTooltip(arabic ? 'امسح الباركود' : 'Scan barcode'),
        findsOneWidget,
      );
      await expectMeetsGuidelines(tester);
    });
  }

  testWidgets('«امسح الباركود» fills the field, and the save carries it', (
    tester,
  ) async {
    when(() => repository.add(any())).thenAnswer((_) async => const Right(1));
    await pump(tester, scanned: '6221234567890');

    await tester.tap(find.byTooltip('امسح الباركود'));
    await tester.pump();

    final controller = tester.widget<TextField>(field('الباركود')).controller!;
    expect(controller.text, '6221234567890');
    expect(controller.selection.baseOffset, 13);

    await type(tester, 'الماركة', 'Shell');
    await type(tester, 'اللزوجة', '5W-40');
    await type(tester, 'الحجم', '4');
    await type(tester, 'التكلفة', '700');
    await type(tester, 'سعر الجركن', '900');
    await type(tester, 'سعر اللتر', '260');
    await type(tester, 'جراكن مقفولة', '6');
    await tester.tap(find.text('حفظ المنتج'));
    await tester.pumpAndSettle();

    final draft =
        verify(() => repository.add(captureAny())).captured.single
            as ProductDraft;
    expect(draft.barcode, '6221234567890');
    await settleSnackBar(tester);
  });

  testWidgets('a closed scanner keeps what was typed', (tester) async {
    await pump(tester);
    await type(tester, 'الباركود', '622');

    await tester.tap(find.byTooltip('امسح الباركود'));
    await tester.pump();

    expect(textOf(tester, 'الباركود'), '622');
  });

  testWidgets(
    'Arabic-Indic digits typed by hand read as a scanner reads them',
    (tester) async {
      await pump(tester);

      await type(tester, 'الباركود', '٦٢٢١٢٣٤٥٦٧٨٩٠');

      expect(textOf(tester, 'الباركود'), '6221234567890');
      expect(
        tester
            .element(find.byType(NewProductView))
            .read<NewProductCubit>()
            .state
            .input[ProductField.barcode],
        '6221234567890',
      );
    },
  );

  testWidgets('a barcode on another product is refused on save', (
    tester,
  ) async {
    await pump(tester);
    await type(tester, 'الباركود', '6220000000017');

    await tester.tap(find.text('حفظ المنتج'));
    await tester.pump();

    expect(find.text('الباركود ده على منتج تاني'), findsOneWidget);
    verifyNever(() => repository.add(any()));
  });

  for (final locale in testLocales) {
    testWidgets('holds at 320 wide and 1.3x text, ${locale.languageCode}', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      final arabic = locale.languageCode == 'ar';
      await pump(tester, locale: locale, textScale: 1.3);
      await type(tester, arabic ? 'الماركة' : 'Brand', 'Mobil');
      await type(tester, arabic ? 'اللزوجة' : 'Grade', '5W-30');
      await type(tester, arabic ? 'الحجم' : 'Size', '4');
      await tester.tap(find.text(arabic ? 'حفظ المنتج' : 'Save product'));
      await tester.pump();

      expect(
        find.text(
          arabic
              ? 'في منتج موقوف بنفس البيانات'
              : 'A stopped product has the same details',
        ),
        findsOneWidget,
      );
      expect(find.text(arabic ? 'مطلوب' : 'Required'), findsWidgets);
      expect(tester.takeException(), isNull);
    });

    testWidgets(
      'a piece holds at 320 wide and 1.3x text and meets the guidelines, ${locale.languageCode}',
      (tester) async {
        tester.view.physicalSize = const Size(320, 640);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);

        final arabic = locale.languageCode == 'ar';
        await pump(tester, locale: locale, textScale: 1.3);
        await tester.tap(
          toggle(arabic ? 'بيتباع بالقطعة' : 'Sold by the piece'),
        );
        await tester.pump();
        await tester.tap(find.text(arabic ? 'حفظ المنتج' : 'Save product'));
        await tester.pump();

        expect(find.text(arabic ? 'مطلوب' : 'Required'), findsNWidgets(4));
        expect(tester.takeException(), isNull);
        await expectMeetsGuidelines(tester);
      },
    );

    testWidgets(
      'used oil holds at 320 wide and 1.3x text and meets the guidelines, ${locale.languageCode}',
      (tester) async {
        tester.view.physicalSize = const Size(320, 640);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);

        final arabic = locale.languageCode == 'ar';
        await pump(tester, locale: locale, textScale: 1.3);
        await tester.tap(toggle(arabic ? 'مستعمل (هالك)' : 'Used (scrap)'));
        await tester.pump();
        await tester.tap(find.text(arabic ? 'حفظ المنتج' : 'Save product'));
        await tester.pump();

        expect(find.text(arabic ? 'مطلوب' : 'Required'), findsNWidgets(3));
        expect(tester.takeException(), isNull);
        await expectMeetsGuidelines(tester);
      },
    );
  }
}
