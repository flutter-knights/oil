import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:oil/app/theme/app_colors.dart';
import 'package:oil/app/theme/color_scheme.dart';
import 'package:oil/core/constants/app_locales.dart';
import 'package:oil/core/utils/money.dart';
import 'package:oil/core/widgets/app_list_tile.dart';
import 'package:oil/features/debts/model/allocation.dart';
import 'package:oil/features/debts/model/debt_invoice.dart';
import 'package:oil/features/debts/view/widgets/payment_allocation_preview.dart';

import '../../../../support/debts.dart';
import '../../../../support/pump_app.dart';

final _open = sampleStatement().open;

void main() {
  setUpAll(() async {
    await loadAppFonts();
    await initializeDateFormatting();
  });

  Widget preview(
    Money amount, {
    List<DebtInvoice>? open,
    Locale locale = AppLocales.arabic,
    double textScale = 1,
  }) => testApp(
    SizedBox(
      width: 280,
      child: PaymentAllocationPreview(
        open: open ?? _open,
        allocations: allocate(amount, open ?? _open),
        today: sampleToday,
      ),
    ),
    locale: locale,
    textScale: textScale,
  );

  Color? colorOf(WidgetTester tester, String text) =>
      tester.widget<Text>(find.text(text)).style!.color;

  testWidgets('1,000 closes 1042 with 300 and leaves 300 on 1057 after 700', (
    tester,
  ) async {
    await tester.pumpWidget(preview(const Money.pounds(1000)));

    expect(find.text('التوزيع · الأقدم الأول'), findsOneWidget);
    expect(find.text('فاتورة 1042'), findsOneWidget);
    expect(find.text('12 سبتمبر · متبقي 300'), findsOneWidget);
    expect(colorOf(tester, '300 ج.م'), AppColors.green700);
    expect(find.text('هتتقفل'), findsOneWidget);
    expect(find.text('فاتورة 1057'), findsOneWidget);
    expect(find.text('20 سبتمبر · متبقي 1,000'), findsOneWidget);
    expect(colorOf(tester, '700 ج.م'), AppColors.green700);
    expect(colorOf(tester, 'يفضل 300 ج.م'), AppColors.red700);
    expect(find.byType(Divider), findsOneWidget);

    final panel = tester.widget<Container>(
      find
          .descendant(
            of: find.byType(PaymentAllocationPreview),
            matching: find.byType(Container),
          )
          .first,
    );
    final decoration = panel.decoration! as BoxDecoration;
    expect(decoration.color, lightColorScheme.surface);
    expect(decoration.border, isNull);
  });

  testWidgets('an invoice the payment does not reach is left out', (
    tester,
  ) async {
    await tester.pumpWidget(preview(const Money.pounds(200)));

    expect(find.byType(AppListTile), findsOneWidget);
    expect(find.text('فاتورة 1042'), findsOneWidget);
    expect(find.text('200 ج.م'), findsOneWidget);
    expect(find.text('يفضل 100 ج.م'), findsOneWidget);
    expect(find.text('فاتورة 1057'), findsNothing);
    expect(find.byType(Divider), findsNothing);
  });

  testWidgets('an invoice from today reads «النهارده»', (tester) async {
    await tester.pumpWidget(
      preview(
        const Money.pounds(300),
        open: [sampleDebtInvoice(createdAt: sampleToday)],
      ),
    );

    expect(find.text('النهارده · متبقي 300'), findsOneWidget);
    expect(find.text('هتتقفل'), findsOneWidget);
  });

  testWidgets('a row reads as one node', (tester) async {
    final semantics = tester.ensureSemantics();
    await tester.pumpWidget(preview(const Money.pounds(1000)));

    expect(
      tester.getSemantics(find.byType(AppListTile).last).label,
      allOf(
        contains('فاتورة 1057'),
        contains('700 جنيه'),
        contains('يفضل 300 ج.م'),
      ),
    );
    semantics.dispose();
  });

  testWidgets('English', (tester) async {
    await tester.pumpWidget(
      preview(const Money.pounds(1000), locale: AppLocales.english),
    );

    expect(find.text('Allocation · oldest first'), findsOneWidget);
    expect(find.text('Invoice 1042'), findsOneWidget);
    expect(find.text('12 September · 300 left'), findsOneWidget);
    expect(find.text('Closes'), findsOneWidget);
    expect(find.text('700 EGP'), findsOneWidget);
    expect(find.text('300 EGP left'), findsOneWidget);
  });

  for (final locale in testLocales) {
    testWidgets(
      'holds in a 320-wide sheet at 1.3x text, ${locale.languageCode}',
      (tester) async {
        await tester.pumpWidget(
          preview(const Money.pounds(1000), locale: locale, textScale: 1.3),
        );

        expect(tester.takeException(), isNull);
      },
    );
  }
}
