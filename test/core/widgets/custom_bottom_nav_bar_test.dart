import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:oil/core/widgets/custom_bottom_nav_bar.dart';

import '../../support/pump_app.dart';

void main() {
  for (final locale in testLocales) {
    final labels = locale.languageCode == 'ar'
        ? ['الرئيسية', 'المبيعات', 'المنتجات', 'المديونيات', 'الإعدادات']
        : ['Home', 'Sales', 'Products', 'Debts', 'Settings'];

    group(locale.languageCode, () {
      Widget bar(ValueChanged<int> onTap) => testApp(
        Scaffold(
          bottomNavigationBar: CustomBottomNavBar(
            currentIndex: 0,
            onDestinationTap: onTap,
          ),
        ),
        locale: locale,
        framed: false,
      );

      testWidgets('lists the five tabs, Home first in reading order', (
        tester,
      ) async {
        await tester.pumpWidget(bar((_) {}));

        final xs = [
          for (final label in labels) tester.getCenter(find.text(label)).dx,
        ];
        final ordered = [...xs]..sort();
        expect(
          xs,
          locale.languageCode == 'ar' ? ordered.reversed.toList() : ordered,
        );
      });

      testWidgets('reports the tapped destination', (tester) async {
        final taps = <int>[];
        await tester.pumpWidget(bar(taps.add));

        await tester.tap(find.text(labels[3]));
        expect(taps, [3]);
        await expectMeetsGuidelines(tester);
      });
    });
  }
}
