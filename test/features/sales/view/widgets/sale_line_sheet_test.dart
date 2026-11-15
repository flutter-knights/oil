import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:oil/core/constants/app_locales.dart';
import 'package:oil/core/di/dependency_injection.dart';
import 'package:oil/core/utils/money.dart';
import 'package:oil/features/products/model/product.dart';
import 'package:oil/features/products/model/sale_mode.dart';
import 'package:oil/features/sales/model/line_unit.dart';
import 'package:oil/features/sales/model/sale_line.dart';
import 'package:oil/features/sales/view/widgets/sale_line_sheet.dart';
import 'package:oil/features/sales/view/widgets/struck_price.dart';
import 'package:oil/features/sales/view_model/sale_line_cubit.dart';

import '../../../../support/products.dart';
import '../../../../support/pump_app.dart';
import '../../../../support/sales.dart';

void main() {
  final mobil = sampleProduct(
    name: 'Mobil Super 5W-30',
    barcode: '6221234567890',
  );
  final castrol = sampleProduct(
    id: 2,
    name: 'Castrol GTX 20W-50',
    brand: 'Castrol',
    grade: '20W-50',
    saleMode: SaleMode.liter,
    sealedQty: 0,
    looseMl: 4000,
    barcode: 'AB-12',
  );
  const mobilTitle = '\u2068Mobil Super 5W-30\u2069 — 4 لتر';
  const castrolTitle = '\u2068Castrol GTX 20W-50\u2069 — 4 لتر';
  final usedOil = sampleUsedOil();
  const usedOilTitle = '\u2068زيت مستعمل\u2069 — 20 لتر';
  SaleLineResult? result;
  var closed = false;

  setUpAll(loadAppFonts);

  setUp(() {
    result = null;
    closed = false;
    sl.registerFactory(SaleLineCubit.new);
  });

  tearDown(() => sl.reset());

  Future<void> open(
    WidgetTester tester, {
    List<Product>? products,
    List<SaleLine> earlierLines = const [],
    SaleLine? initial,
    bool editing = false,
    Locale locale = AppLocales.arabic,
    double textScale = 1,
    String? scanned,
    bool camera = false,
  }) async {
    await tester.pumpWidget(
      testApp(
        Builder(
          builder: (context) => TextButton(
            onPressed: () async {
              result = await showSaleLineSheet(
                context,
                products: products ?? [mobil, castrol],
                earlierLines: earlierLines,
                initial: initial,
                editing: editing,
                scan: camera
                    ? (context) => showDialog<String>(
                        context: context,
                        builder: (dialogContext) => Dialog.fullscreen(
                          child: Center(
                            child: TextButton(
                              onPressed: () =>
                                  Navigator.of(dialogContext).pop(scanned),
                              child: const Text('camera'),
                            ),
                          ),
                        ),
                      )
                    : (_) async => scanned,
              );
              closed = true;
            },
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

  Finder field(String label) => find.descendant(
    of: find
        .ancestor(of: find.text(label), matching: find.byType(Column))
        .first,
    matching: find.byType(TextField),
  );

  String textOf(WidgetTester tester, String label) =>
      tester.widget<TextField>(field(label)).controller!.text;

  Future<void> pick(WidgetTester tester, String query, String title) async {
    await tester.enterText(field('الصنف'), query);
    await tester.pumpAndSettle();
    await tester.tap(find.text(title));
    await tester.pumpAndSettle();
  }

  Future<void> scanThroughCamera(WidgetTester tester) async {
    await tester.tap(find.byTooltip('امسح الباركود'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('camera'));
    await tester.pumpAndSettle();
  }

  bool focused(WidgetTester tester) =>
      tester.widget<TextField>(field('الصنف')).focusNode!.hasFocus;

  testWidgets('a picked item comes in at its list price and is added', (
    tester,
  ) async {
    await open(tester);
    expect(find.text('إضافة صنف'), findsOneWidget);

    await pick(tester, 'Mobil', mobilTitle);

    expect(find.text('متاح: 12 جركن · 2.5 لتر سايب'), findsOneWidget);
    expect(find.text('نوع البيع'), findsOneWidget);
    expect(textOf(tester, 'سعر الجركن'), '950');
    expect(find.byType(StruckPrice), findsNothing);

    await tester.tap(find.text('إضافة للفاتورة'));
    await tester.pumpAndSettle();

    expect(closed, isTrue);
    expect(result, LineSaved(sampleLine(product: mobil, qty: 1)));
  });

  testWidgets(
    'a lower price shows the discount and goes back to the list price',
    (tester) async {
      await open(tester);
      await pick(tester, 'Mobil', mobilTitle);
      await tester.tap(find.byTooltip('زوّد'));
      await tester.enterText(field('سعر الجركن'), '900');
      await tester.pump();

      expect(find.text('السعر الأساسي'), findsOneWidget);
      expect(find.byType(StruckPrice), findsOneWidget);
      expect(find.text('خصم 50 على الجركن'), findsOneWidget);
      expect(find.text('وفّر 100'), findsOneWidget);
      expect(find.text('1,800'), findsOneWidget);
      await expectMeetsGuidelines(tester);

      await tester.tap(find.text('رجوع للأساسي'));
      await tester.pump();

      expect(textOf(tester, 'سعر الجركن'), '950');
      expect(find.text('خصم 50 على الجركن'), findsNothing);
    },
  );

  testWidgets(
    'a price below cost names the cost, per container and per litre',
    (tester) async {
      await open(tester);
      await pick(tester, 'Mobil', mobilTitle);

      await tester.enterText(field('سعر الجركن'), '800');
      await tester.tap(find.text('إضافة للفاتورة'));
      await tester.pumpAndSettle();

      expect(
        find.text('السعر أقل من التكلفة — التكلفة 820 ج.م'),
        findsOneWidget,
      );
      expect(closed, isFalse);

      await tester.tap(find.text('لتر'));
      await tester.pumpAndSettle();
      await tester.enterText(field('سعر اللتر'), '200');
      await tester.tap(find.text('إضافة للفاتورة'));
      await tester.pumpAndSettle();

      expect(
        find.text('السعر أقل من التكلفة — التكلفة 205 ج.م'),
        findsOneWidget,
      );
    },
  );

  testWidgets('switching to litres prices the litre', (tester) async {
    await open(tester);
    await pick(tester, 'Mobil', mobilTitle);
    await tester.enterText(field('سعر الجركن'), '900');
    await tester.tap(find.text('لتر'));
    await tester.pump();

    expect(textOf(tester, 'سعر اللتر'), '260');
  });

  testWidgets('an item sold only by the litre has no unit control', (
    tester,
  ) async {
    await open(tester);
    await pick(tester, 'Castrol', castrolTitle);

    expect(find.text('نوع البيع'), findsNothing);
    expect(find.text('الكمية'), findsOneWidget);
    expect(textOf(tester, 'سعر اللتر'), '260');
  });

  testWidgets('the stock offered leaves out the invoice\'s earlier lines', (
    tester,
  ) async {
    await open(tester, earlierLines: [sampleLine(product: mobil)]);
    await pick(tester, 'Mobil', mobilTitle);

    expect(find.text('متاح: 10 جراكن · 2.5 لتر سايب'), findsOneWidget);
  });

  testWidgets('used oil shows no stock and is added at the agreed price', (
    tester,
  ) async {
    await open(tester, products: [mobil, usedOil]);
    await pick(tester, 'زيت', usedOilTitle);

    expect(find.textContaining('متاح'), findsNothing);
    expect(textOf(tester, 'سعر الجركن'), '300');

    await tester.enterText(field('سعر الجركن'), '350');
    await tester.pump();
    await tester.tap(find.text('إضافة للفاتورة'));
    await tester.pumpAndSettle();

    expect(
      result,
      LineSaved(
        SaleLine(
          product: usedOil,
          unit: LineUnit.whole,
          qty: 1,
          listPrice: const Money.pounds(300),
          unitPrice: const Money.pounds(350),
        ),
      ),
    );
  });

  testWidgets('a piece reads by the piece, with its discount per piece', (
    tester,
  ) async {
    await open(tester, products: [mobil, samplePiece()]);
    await pick(tester, 'فلتر', 'فلتر زيت');

    expect(find.text('متاح: 12 قطعة'), findsOneWidget);
    expect(textOf(tester, 'سعر القطعة'), '150');
    expect(find.text('جركن'), findsNothing);

    await tester.enterText(field('سعر القطعة'), '140');
    await tester.pump();

    expect(find.text('خصم 10 على القطعة'), findsOneWidget);
  });

  testWidgets('clearing the item empties the field and its price', (
    tester,
  ) async {
    await open(tester);
    await pick(tester, 'Mobil', mobilTitle);

    await tester.tap(find.byTooltip('مسح'));
    await tester.pump();

    expect(textOf(tester, 'الصنف'), isEmpty);
    expect(textOf(tester, 'سعر الجركن'), isEmpty);
    expect(find.textContaining('متاح:'), findsNothing);
  });

  testWidgets(
    'an empty submit asks for the item and the price and stays open',
    (tester) async {
      await open(tester);

      await tester.tap(find.text('إضافة للفاتورة'));
      await tester.pump();

      expect(find.text('مطلوب'), findsNWidgets(2));
      expect(closed, isFalse);
    },
  );

  testWidgets('editing starts from the line and saves the change', (
    tester,
  ) async {
    await open(
      tester,
      initial: sampleLine(product: castrol, unit: LineUnit.liter, qty: 6000),
      editing: true,
    );

    expect(find.text('تعديل الصنف'), findsOneWidget);
    expect(textOf(tester, 'الصنف'), castrolTitle);
    expect(textOf(tester, 'سعر اللتر'), '260');
    expect(find.text('6'), findsOneWidget);
    expect(find.text('حذف'), findsOneWidget);
    expect(find.byTooltip('مسح'), findsOneWidget);
    expect(find.byTooltip('امسح الباركود'), findsNothing);

    await tester.tap(find.byTooltip('زوّد'));
    await tester.pump();
    await tester.tap(find.text('حفظ التعديل'));
    await tester.pumpAndSettle();

    expect(
      result,
      LineSaved(sampleLine(product: castrol, unit: LineUnit.liter, qty: 7000)),
    );
  });

  testWidgets('by the litre, minus steps down to a quarter and stops there', (
    tester,
  ) async {
    await open(
      tester,
      initial: sampleLine(product: castrol, unit: LineUnit.liter, qty: 1000),
      editing: true,
    );

    for (final shown in ['0.75', '0.5', '0.25']) {
      await tester.tap(find.byTooltip('قلّل'));
      await tester.pump();
      expect(find.text(shown), findsOneWidget);
    }
    final minus = tester.widget<IconButton>(
      find.ancestor(
        of: find.byTooltip('قلّل'),
        matching: find.byType(IconButton),
      ),
    );
    expect(minus.onPressed, isNull);

    await tester.tap(find.text('حفظ التعديل'));
    await tester.pumpAndSettle();

    expect(
      result,
      LineSaved(sampleLine(product: castrol, unit: LineUnit.liter, qty: 250)),
    );
  });

  testWidgets('editing a picked name drops the pick, so it cannot submit', (
    tester,
  ) async {
    await open(tester);
    await pick(tester, 'Mobil', mobilTitle);

    await tester.enterText(
      field('الصنف'),
      mobilTitle.substring(0, mobilTitle.length - 1),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('إضافة للفاتورة'));
    await tester.pumpAndSettle();

    expect(closed, isFalse);
    expect(result, isNull);
    expect(find.text('مطلوب'), findsWidgets);
    expect(find.textContaining('متاح:'), findsNothing);
  });

  testWidgets('«حذف» closes the sheet with the line removed', (tester) async {
    await open(tester, initial: sampleLine(product: mobil), editing: true);

    await tester.tap(find.text('حذف'));
    await tester.pumpAndSettle();

    expect(result, const LineRemoved());
  });

  testWidgets('dismissing the sheet answers nothing', (tester) async {
    await open(tester);

    await tester.tapAt(const Offset(20, 20));
    await tester.pumpAndSettle();

    expect(closed, isTrue);
    expect(result, isNull);
  });

  testWidgets('the picker ends in scan while empty and in ✕ once picked', (
    tester,
  ) async {
    await open(tester);
    expect(find.byTooltip('امسح الباركود'), findsOneWidget);
    expect(find.byTooltip('مسح'), findsNothing);

    await pick(tester, 'Mobil', mobilTitle);

    expect(find.byTooltip('امسح الباركود'), findsNothing);
    expect(find.byTooltip('مسح'), findsOneWidget);
  });

  testWidgets('a scanned barcode picks the item, and it is added', (
    tester,
  ) async {
    await open(tester, scanned: '6221234567890');

    await tester.tap(find.byTooltip('امسح الباركود'));
    await tester.pumpAndSettle();

    expect(textOf(tester, 'الصنف'), mobilTitle);
    expect(find.text('متاح: 12 جركن · 2.5 لتر سايب'), findsOneWidget);
    expect(textOf(tester, 'سعر الجركن'), '950');

    await tester.tap(find.text('إضافة للفاتورة'));
    await tester.pumpAndSettle();

    expect(result, LineSaved(sampleLine(product: mobil, qty: 1)));
  });

  for (final (code, shown) in [
    ('6221234567890', mobilTitle),
    ('999', 'مفيش منتج بالباركود ده'),
  ]) {
    testWidgets('a scan of $code after typing reopens no list or keyboard', (
      tester,
    ) async {
      await open(tester, scanned: code, camera: true);
      await tester.enterText(field('الصنف'), 'Cas');
      await tester.pumpAndSettle();
      expect(find.text(castrolTitle), findsOneWidget);

      await scanThroughCamera(tester);

      expect(find.text(shown), findsOneWidget);
      expect(find.text(castrolTitle), findsNothing);
      expect(focused(tester), isFalse);
      expect(tester.testTextInput.isVisible, isFalse);
    });
  }

  testWidgets('a scan after typing and tapping elsewhere lists nothing over '
      'the pick', (tester) async {
    await open(tester, scanned: '6221234567890', camera: true);
    await tester.enterText(field('الصنف'), 'Cas');
    await tester.pumpAndSettle();
    await tester.tap(find.text('إضافة صنف'));
    await tester.pumpAndSettle();

    await scanThroughCamera(tester);

    expect(textOf(tester, 'الصنف'), mobilTitle);
    expect(find.text(mobilTitle), findsOneWidget);
    expect(find.text(castrolTitle), findsNothing);
  });

  for (final locale in testLocales) {
    testWidgets('an unknown barcode says so and leaves the field empty, '
        '${locale.languageCode}', (tester) async {
      final arabic = locale.languageCode == 'ar';
      final scan = find.byTooltip(arabic ? 'امسح الباركود' : 'Scan barcode');
      final miss = find.text(
        arabic ? 'مفيش منتج بالباركود ده' : 'No product has this barcode',
      );
      await open(tester, scanned: '999', locale: locale);

      await tester.tap(scan);
      await tester.pumpAndSettle();

      expect(miss, findsOneWidget);
      expect(textOf(tester, arabic ? 'الصنف' : 'Item'), isEmpty);

      await tester.tap(scan);
      await tester.pumpAndSettle();

      expect(miss, findsOneWidget);
      await expectMeetsGuidelines(tester);
    });
  }

  testWidgets('a typed barcode lists its item, and part of one lists none', (
    tester,
  ) async {
    await open(tester);

    await tester.enterText(field('الصنف'), '6221234567890');
    await tester.pumpAndSettle();
    expect(find.text(mobilTitle), findsOneWidget);

    await tester.enterText(field('الصنف'), '622123');
    await tester.pumpAndSettle();
    expect(find.text(mobilTitle), findsNothing);
  });

  for (final (digits, typed) in [
    ('Latin', '6221234567890'),
    ('Arabic-Indic', '٦٢٢١٢٣٤٥٦٧٨٩٠'),
  ]) {
    testWidgets('a barcode typed in $digits digits lists its item, and Enter '
        'picks it', (tester) async {
      await open(tester);

      await tester.enterText(field('الصنف'), typed);
      await tester.pumpAndSettle();
      expect(find.text(mobilTitle), findsOneWidget);
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pumpAndSettle();

      expect(textOf(tester, 'الصنف'), mobilTitle);
      expect(find.text(mobilTitle), findsOneWidget);
      expect(find.text('متاح: 12 جركن · 2.5 لتر سايب'), findsOneWidget);
    });
  }

  testWidgets('a barcode matches only as written, never folded', (
    tester,
  ) async {
    await open(tester);

    for (final query in ['ab12', 'ab-12', 'AB12']) {
      await tester.enterText(field('الصنف'), query);
      await tester.pumpAndSettle();
      expect(find.text(castrolTitle), findsNothing);
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pumpAndSettle();
      expect(find.textContaining('متاح'), findsNothing);
    }

    await tester.enterText(field('الصنف'), 'AB-12');
    await tester.pumpAndSettle();
    expect(find.text(castrolTitle), findsOneWidget);
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();
    expect(textOf(tester, 'الصنف'), castrolTitle);
  });

  testWidgets('Enter after a name keeps the text and picks nothing', (
    tester,
  ) async {
    await open(tester);

    await tester.enterText(field('الصنف'), 'Mobil');
    await tester.pumpAndSettle();
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();

    expect(textOf(tester, 'الصنف'), 'Mobil');
    expect(find.textContaining('متاح'), findsNothing);
  });

  for (final locale in testLocales) {
    testWidgets('holds at 320 wide and 1.3x text, ${locale.languageCode}', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      await open(
        tester,
        earlierLines: [sampleLine(product: mobil)],
        initial: sampleLine(product: mobil, unitPrice: const Money.pounds(900)),
        editing: true,
        locale: locale,
        textScale: 1.3,
      );

      expect(find.byType(StruckPrice), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('the price shows thousands grouped, seeded, typed or reset', (
    tester,
  ) async {
    const edge = Product(
      id: 3,
      brand: 'Castrol',
      grade: 'Edge 5W-30',
      sizeMl: 4000,
      saleMode: SaleMode.whole,
      cost: Money.pounds(1100),
      wholePrice: Money.pounds(1250),
      sealedQty: 12,
      looseMl: 0,
      minSealed: 3,
    );
    await open(tester, initial: sampleLine(product: edge, qty: 1));

    expect(textOf(tester, 'سعر الجركن'), '1,250');

    await tester.enterText(field('سعر الجركن'), '1100');
    await tester.pump();
    expect(textOf(tester, 'سعر الجركن'), '1,100');

    await tester.ensureVisible(find.text('رجوع للأساسي'));
    await tester.tap(find.text('رجوع للأساسي'));
    await tester.pump();
    expect(textOf(tester, 'سعر الجركن'), '1,250');
  });
}
