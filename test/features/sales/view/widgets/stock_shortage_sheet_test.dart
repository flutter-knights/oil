import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:oil/app/theme/app_tone.dart';
import 'package:oil/core/utils/money.dart';
import 'package:oil/core/widgets/metric_tile.dart';
import 'package:oil/features/products/model/sale_mode.dart';
import 'package:oil/features/sales/model/line_unit.dart';
import 'package:oil/features/sales/model/stock.dart';
import 'package:oil/features/sales/view/widgets/stock_shortage_sheet.dart';

import '../../../../support/products.dart';
import '../../../../support/pump_app.dart';
import '../../../../support/sales.dart';

void main() {
  setUpAll(loadAppFonts);

  final castrol = sampleProduct(
    id: 2,
    name: 'Castrol GTX 20W-50',
    brand: 'Castrol',
    grade: '20W-50',
    saleMode: SaleMode.liter,
    sealedQty: 0,
    looseMl: 4000,
  );
  final shortage = shortageFor(
    sampleLine(
      product: castrol,
      unit: LineUnit.liter,
      qty: 6000,
      listPrice: const Money.pounds(215),
    ),
    const [],
  )!;

  testWidgets('shows what is asked, what is left and what the sale leaves', (
    tester,
  ) async {
    await tester.pumpWidget(
      launcherApp((context) => showStockShortageSheet(context, shortage)),
    );
    await tester.tap(find.text('افتح'));
    await tester.pumpAndSettle();

    expect(find.text('المخزون مش كفاية'), findsOneWidget);
    expect(find.text('\u2068Castrol GTX 20W-50\u2069 — 4 لتر'), findsOneWidget);
    expect(find.text('6 لتر'), findsOneWidget);
    expect(find.text('4 لتر'), findsOneWidget);
    expect(
      find.text(
        'الصنف هيتضاف عادي، وهيظهر في «قرب يخلص» بعلامة «بالسالب» لحد ما تراجع العدّ أو تزوّد المخزون.',
      ),
      findsOneWidget,
    );
    final after = tester.widget<MetricTile>(
      find.ancestor(
        of: find.text('سالب 2 لتر'),
        matching: find.byType(MetricTile),
      ),
    );
    expect(after.style, MetricTileStyle.tinted);
    expect(after.tone, AppTone.danger);
    await expectMeetsGuidelines(tester);
  });

  for (final (button, expected) in [
    ('أضِف برضه', true),
    ('عدّل الكمية', false),
  ]) {
    testWidgets('«$button» closes the sheet with $expected', (tester) async {
      bool? result;
      await tester.pumpWidget(
        launcherApp(
          (context) async =>
              result = await showStockShortageSheet(context, shortage),
        ),
      );
      await tester.tap(find.text('افتح'));
      await tester.pumpAndSettle();

      await tester.tap(find.text(button));
      await tester.pumpAndSettle();

      expect(result, expected);
    });
  }

  testWidgets('dismissing the sheet answers nothing', (tester) async {
    bool? result = true;
    var closed = false;
    await tester.pumpWidget(
      launcherApp((context) async {
        result = await showStockShortageSheet(context, shortage);
        closed = true;
      }),
    );
    await tester.tap(find.text('افتح'));
    await tester.pumpAndSettle();

    await tester.tapAt(const Offset(20, 20));
    await tester.pumpAndSettle();

    expect(closed, isTrue);
    expect(result, isNull);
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
              onPressed: () => showStockShortageSheet(context, shortage),
              child: const Text('افتح'),
            ),
          ),
          locale: locale,
          textScale: 1.3,
        ),
      );
      await tester.tap(find.text('افتح'));
      await tester.pumpAndSettle();

      expect(find.byType(MetricTile), findsNWidgets(3));
      expect(tester.takeException(), isNull);
    });
  }
}
