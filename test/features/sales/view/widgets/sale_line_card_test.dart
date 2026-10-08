import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:oil/app/theme/app_colors.dart';
import 'package:oil/core/constants/app_locales.dart';
import 'package:oil/core/utils/money.dart';
import 'package:oil/core/widgets/custom_badge.dart';
import 'package:oil/features/products/model/sale_mode.dart';
import 'package:oil/features/sales/model/line_unit.dart';
import 'package:oil/features/sales/model/sale_line.dart';
import 'package:oil/features/sales/model/stock.dart';
import 'package:oil/features/sales/view/widgets/sale_line_card.dart';
import 'package:oil/features/sales/view/widgets/struck_price.dart';

import '../../../../support/products.dart';
import '../../../../support/pump_app.dart';
import '../../../../support/sales.dart';

void main() {
  setUpAll(loadAppFonts);

  final mobil = sampleProduct(name: 'Mobil Super 5W-30');
  final castrol = sampleProduct(
    id: 2,
    name: 'Castrol GTX 20W-50',
    brand: 'Castrol',
    grade: '20W-50',
    saleMode: SaleMode.liter,
    sealedQty: 0,
    looseMl: 4000,
  );
  final discounted = sampleLine(
    product: mobil,
    unitPrice: const Money.pounds(900),
  );
  final short = sampleLine(
    product: castrol,
    unit: LineUnit.liter,
    qty: 6000,
    listPrice: const Money.pounds(215),
  );
  const note = 'المتاح 4 لتر بس · بعد البيع هيبقى سالب 2 لتر';

  Widget card(
    SaleLine line, {
    Shortage? shortage,
    VoidCallback? onEdit,
    double width = 358,
    Locale locale = AppLocales.arabic,
    double textScale = 1,
  }) {
    return testApp(
      SizedBox(
        width: width,
        child: SaleLineCard(
          line: line,
          shortage: shortage,
          onEdit: onEdit ?? () {},
        ),
      ),
      locale: locale,
      textScale: textScale,
    );
  }

  BoxDecoration surface(WidgetTester tester) =>
      tester
              .widget<DecoratedBox>(
                find
                    .descendant(
                      of: find.byType(SaleLineCard),
                      matching: find.byType(DecoratedBox),
                    )
                    .first,
              )
              .decoration
          as BoxDecoration;

  testWidgets(
    'a discounted line shows the struck list price and the discount',
    (tester) async {
      var edits = 0;
      await tester.pumpWidget(card(discounted, onEdit: () => edits++));

      expect(
        find.text('\u2068Mobil Super 5W-30\u2069 — 4 لتر'),
        findsOneWidget,
      );
      expect(find.text('2 جركن × 900'), findsOneWidget);
      expect(find.byType(StruckPrice), findsOneWidget);
      expect(find.text('خصم 50'), findsOneWidget);
      expect(find.text('1,800'), findsOneWidget);
      expect(find.text('ج.م'), findsNothing);

      await tester.tap(find.byTooltip('تعديل الصنف'));
      expect(edits, 1);
      await expectMeetsGuidelines(tester);
    },
  );

  testWidgets('a screen reader hears one card that starts with the product', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    var edits = 0;
    await tester.pumpWidget(card(discounted, onEdit: () => edits++));

    final node = tester.getSemantics(find.byType(SaleLineCard));
    expect(node.label, startsWith('\u2068Mobil Super 5W-30\u2069 — 4 لتر'));
    expect(node.label, contains('1,800'));
    expect(node, isSemantics(hasTapAction: true));

    tester.semantics.tap(find.semantics.byLabel(node.label));
    expect(edits, 1);
    handle.dispose();
  });

  testWidgets('a line at its list price sits on the grey surface, plain', (
    tester,
  ) async {
    await tester.pumpWidget(card(sampleLine(product: mobil)));

    expect(find.byType(StruckPrice), findsNothing);
    expect(find.byType(CustomBadge), findsNothing);
    expect(find.text('1,900'), findsOneWidget);
    expect(surface(tester).color, AppColors.grey050);
    expect(surface(tester).border, isNull);
  });

  testWidgets('a short line is tinted red and says what is left', (
    tester,
  ) async {
    await tester.pumpWidget(
      card(short, shortage: shortageFor(short, const [])),
    );

    expect(find.text('6 لتر سايب × 215'), findsOneWidget);
    expect(find.text('1,290'), findsOneWidget);
    expect(tester.widget<Text>(find.text(note)).style!.color, AppColors.red700);
    expect(surface(tester).color, AppColors.red050);
    expect(surface(tester).border, Border.all(color: AppColors.red200));
  });

  testWidgets('a narrow card moves the total under the texts', (tester) async {
    await tester.pumpWidget(card(discounted));
    expect(
      tester.getRect(find.text('1,800')).top,
      lessThan(tester.getRect(find.text('2 جركن × 900')).bottom),
    );

    await tester.pumpWidget(card(discounted, width: 288));
    expect(
      tester.getRect(find.text('1,800')).top,
      greaterThanOrEqualTo(tester.getRect(find.text('2 جركن × 900')).bottom),
    );
  });

  for (final locale in testLocales) {
    testWidgets('holds at 320 wide and 1.3x text, ${locale.languageCode}', (
      tester,
    ) async {
      final line = sampleLine(
        product: castrol,
        unit: LineUnit.liter,
        qty: 6000,
        listPrice: const Money.pounds(215),
        unitPrice: const Money.pounds(200),
      );
      await tester.pumpWidget(
        card(
          line,
          shortage: shortageFor(line, const []),
          width: 260,
          locale: locale,
          textScale: 1.3,
        ),
      );

      expect(find.byType(StruckPrice), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }
}
