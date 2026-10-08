import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:oil/app/theme/app_colors.dart';
import 'package:oil/core/utils/money.dart';
import 'package:oil/features/sales/view/widgets/struck_price.dart';

import '../../../../support/pump_app.dart';

void main() {
  for (final locale in testLocales) {
    final arabic = locale.languageCode == 'ar';

    testWidgets(
      'the list price is struck through and read as the old price, ${locale.languageCode}',
      (tester) async {
        await tester.pumpWidget(
          testApp(const StruckPrice(amount: Money.pounds(950)), locale: locale),
        );

        final style = tester.widget<Text>(find.text('950')).style!;
        expect(style.decoration, TextDecoration.lineThrough);
        expect(style.color, AppColors.grey500);
        expect(
          find.bySemanticsLabel(arabic ? 'كان 950' : 'was 950'),
          findsOneWidget,
        );
      },
    );
  }
}
