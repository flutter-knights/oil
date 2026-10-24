import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:oil/app/theme/app_colors.dart';
import 'package:oil/features/products/view/widgets/product_tile.dart';

import '../../../../support/products.dart';
import '../../../../support/pump_app.dart';

void main() {
  setUpAll(loadAppFonts);

  for (final locale in testLocales) {
    group(locale.languageCode, () {
      testWidgets('holds at 320 wide and 1.3x text', (tester) async {
        await tester.pumpWidget(
          testApp(
            SizedBox(
              width: 288,
              child: ProductTile(
                product: sampleProduct(name: 'Mobil Super 5W-30'),
                onMenu: () {},
              ),
            ),
            locale: locale,
            textScale: 1.3,
          ),
        );

        expect(tester.takeException(), isNull);
      });
    });
  }

  testWidgets('a piece shows its badge, identity, pieces and piece price', (
    tester,
  ) async {
    await tester.pumpWidget(
      testApp(
        SizedBox(
          width: 328,
          child: ProductTile(product: samplePiece(), onMenu: () {}),
        ),
      ),
    );

    expect(find.text('فلتر زيت'), findsOneWidget);
    expect(find.text('بالقطعة'), findsOneWidget);
    expect(find.text('سعر وتكلفة متوسطين'), findsOneWidget);
    expect(find.text('12 قطعة'), findsOneWidget);
    expect(find.text('القطعة 150'), findsOneWidget);
  });

  testWidgets('negative stock is red and a long-press fires', (tester) async {
    var presses = 0;
    await tester.pumpWidget(
      testApp(
        SizedBox(
          width: 328,
          child: ProductTile(
            product: sampleProduct(sealedQty: 0, looseMl: -2000),
            onMenu: () => presses++,
          ),
        ),
      ),
    );

    final stock = tester.widget<Text>(
      find.text('0 جركن · سالب 2 لتر · راجع العدّ'),
    );
    expect(stock.style!.color, AppColors.red700);
    await tester.longPress(find.text('0 جركن · سالب 2 لتر · راجع العدّ'));
    expect(presses, 1);
  });

  testWidgets('the visible menu button fires onMenu', (tester) async {
    var taps = 0;
    await tester.pumpWidget(
      testApp(
        SizedBox(
          width: 328,
          child: ProductTile(
            product: sampleProduct(name: 'Mobil Super 5W-30'),
            onMenu: () => taps++,
          ),
        ),
      ),
    );

    await tester.tap(find.byTooltip('إجراءات المنتج'));
    expect(taps, 1);
  });

  testWidgets('used oil shows its badge, size and price, and no stock line', (
    tester,
  ) async {
    final price = find.text('جركن 300');
    await tester.pumpWidget(
      testApp(
        SizedBox(
          width: 328,
          child: ProductTile(product: sampleUsedOil(), onMenu: () {}),
        ),
      ),
    );

    expect(find.text('زيت مستعمل'), findsOneWidget);
    expect(find.text('جركن بس'), findsOneWidget);
    expect(find.text('20 لتر · من غير مخزون'), findsOneWidget);
    expect(find.text('0 جركن'), findsNothing);
    expect(
      tester.getTopLeft(price).dx,
      tester
          .getTopLeft(find.ancestor(of: price, matching: find.byType(Wrap)))
          .dx,
    );
  });
}
