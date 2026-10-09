import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:oil/app/theme/app_colors.dart';
import 'package:oil/app/theme/app_icons.dart';
import 'package:oil/app/theme/app_tone.dart';
import 'package:oil/core/constants/app_locales.dart';
import 'package:oil/core/utils/app_format.dart';
import 'package:oil/core/widgets/app_list_tile.dart';
import 'package:oil/core/widgets/custom_badge.dart';
import 'package:oil/features/home/view/widgets/low_stock_card.dart';
import 'package:oil/features/products/model/sale_mode.dart';

import '../../../../support/products.dart';
import '../../../../support/pump_app.dart';

final _castrol = sampleProduct(
  id: 1,
  brand: 'Castrol',
  grade: 'GTX 20W-50',
  sealedQty: 0,
  looseMl: -2000,
);
final _mobil = sampleProduct(
  id: 2,
  brand: 'Mobil 1',
  grade: '0W-20',
  sizeMl: 1000,
  saleMode: SaleMode.whole,
  sealedQty: 2,
  looseMl: 0,
  minSealed: 5,
);
final _valvoline = sampleProduct(
  id: 3,
  brand: 'Valvoline',
  grade: '10W-40',
  sealedQty: 2,
  looseMl: 1500,
);

final _castrolTitle = '${AppFormat.isolate('Castrol GTX 20W-50')} — 4 لتر';
final _mobilTitle = '${AppFormat.isolate('Mobil 1 0W-20')} — 1 لتر';
final _valvolineTitle = '${AppFormat.isolate('Valvoline 10W-40')} — 4 لتر';
const _footer = 'النقص بالجراكن المقفولة · «بالسالب» = راجع العدّ';

void main() {
  setUpAll(loadAppFonts);

  Future<List<String>> pump(
    WidgetTester tester, {
    Locale locale = AppLocales.arabic,
  }) async {
    final taps = <String>[];
    await tester.pumpWidget(
      testApp(
        SizedBox(
          width: 328,
          child: LowStockCard(
            products: [_castrol, _mobil, _valvoline],
            onViewAll: () => taps.add('view all'),
          ),
        ),
        locale: locale,
      ),
    );
    return taps;
  }

  Color? colorOf(WidgetTester tester, String text) =>
      tester.widget<Text>(find.text(text)).style!.color;

  CustomBadge badge(WidgetTester tester, String text) =>
      tester.widget(find.widgetWithText(CustomBadge, text));

  testWidgets('the pill counts the rows, which keep their order', (
    tester,
  ) async {
    await pump(tester);

    expect(find.text('قرب يخلص'), findsOneWidget);
    expect(badge(tester, '3').tone, AppTone.danger);
    expect(badge(tester, '3').solid, isFalse);
    expect(find.byType(AppListTile), findsNWidgets(3));
    final castrol = tester.getTopLeft(find.text(_castrolTitle)).dy;
    final mobil = tester.getTopLeft(find.text(_mobilTitle)).dy;
    final valvoline = tester.getTopLeft(find.text(_valvolineTitle)).dy;
    expect(castrol, lessThan(mobil));
    expect(mobil, lessThan(valvoline));
  });

  testWidgets('the rows keep the order they are handed, not the names', (
    tester,
  ) async {
    await tester.pumpWidget(
      testApp(
        SizedBox(
          width: 328,
          child: LowStockCard(
            products: [_valvoline, _castrol, _mobil],
            onViewAll: () {},
          ),
        ),
      ),
    );

    final valvoline = tester.getTopLeft(find.text(_valvolineTitle)).dy;
    final castrol = tester.getTopLeft(find.text(_castrolTitle)).dy;
    final mobil = tester.getTopLeft(find.text(_mobilTitle)).dy;
    expect(valvoline, lessThan(castrol));
    expect(castrol, lessThan(mobil));
  });

  testWidgets('a negative row is red with a solid «بالسالب»', (tester) async {
    await pump(tester);

    expect(
      colorOf(tester, '0 جركن · سالب 2 لتر · راجع العدّ'),
      AppColors.red700,
    );
    expect(badge(tester, 'بالسالب').tone, AppTone.danger);
    expect(badge(tester, 'بالسالب').solid, isTrue);
  });

  testWidgets('a row at or below its threshold is grey with a tinted «الحد»', (
    tester,
  ) async {
    await pump(tester);

    expect(colorOf(tester, 'عبوتين'), AppColors.grey500);
    expect(colorOf(tester, 'جركنين · 1.5 لتر سايب'), AppColors.grey500);
    expect(badge(tester, 'الحد 5').tone, AppTone.danger);
    expect(badge(tester, 'الحد 5').solid, isFalse);
    expect(badge(tester, 'الحد 3').tone, AppTone.danger);
    expect(badge(tester, 'الحد 3').solid, isFalse);
  });

  testWidgets('the footer comes last, under a rule, in the caption size', (
    tester,
  ) async {
    await pump(tester);

    expect(find.byType(Divider), findsNWidgets(3));
    expect(
      tester.getTopLeft(find.text(_footer)).dy,
      greaterThan(tester.getBottomLeft(find.byType(Divider).last).dy),
    );
    expect(
      tester.getTopLeft(find.byType(Divider).last).dy,
      greaterThanOrEqualTo(
        tester.getBottomLeft(find.byType(AppListTile).last).dy,
      ),
    );
    final style = tester.widget<Text>(find.text(_footer)).style!;
    expect(style.fontSize, 11);
    expect(style.fontWeight, FontWeight.w400);
    expect(style.color, AppColors.grey500);
  });

  testWidgets('«عرض الكل» asks for all products; a row is not a button', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    final taps = await pump(tester);

    await tester.tap(find.text('عرض الكل'));

    expect(taps, ['view all']);
    expect(find.byIcon(AppIcons.forward), findsNothing);
    for (final title in [_castrolTitle, _mobilTitle, _valvolineTitle]) {
      expect(
        tester.getSemantics(find.text(title)),
        isSemantics(isButton: false, hasTapAction: false),
      );
    }
    handle.dispose();
  });

  testWidgets('a row is one stop: title, stock line and badge', (tester) async {
    final handle = tester.ensureSemantics();
    await pump(tester);

    final row = tester.getSemantics(find.text(_mobilTitle));
    expect(tester.getSemantics(find.text('الحد 5')), same(row));
    expect(
      row.label,
      allOf(contains(_mobilTitle), contains('عبوتين'), contains('الحد 5')),
    );
    handle.dispose();
  });

  for (final locale in testLocales) {
    testWidgets(
      'holds at 320 wide and 1.3x text and meets the guidelines, ${locale.languageCode}',
      (tester) async {
        tester.view.physicalSize = const Size(320, 640);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);

        await tester.pumpWidget(
          testApp(
            LowStockCard(
              products: [_castrol, _mobil, _valvoline],
              onViewAll: () {},
            ),
            locale: locale,
            textScale: 1.3,
          ),
        );

        expect(tester.takeException(), isNull);
        await expectMeetsGuidelines(tester);
      },
    );
  }

  testWidgets('reads in English', (tester) async {
    await pump(tester, locale: AppLocales.english);

    expect(find.text('Running low'), findsOneWidget);
    expect(find.text('View all'), findsOneWidget);
    expect(find.text('Negative'), findsOneWidget);
    expect(find.text('Min 5'), findsOneWidget);
    expect(find.text('Min 3'), findsOneWidget);
    expect(find.text('0 jerrycans · minus 2 L · recount'), findsOneWidget);
    expect(
      find.text('Counted in sealed containers · “Negative” = recount'),
      findsOneWidget,
    );
  });
}
