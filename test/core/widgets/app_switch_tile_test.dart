import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:oil/core/widgets/app_switch_tile.dart';

import '../../support/pump_app.dart';

void main() {
  for (final locale in testLocales) {
    group(locale.languageCode, () {
      testWidgets('toggling the switch calls onChanged with the opposite', (
        tester,
      ) async {
        bool? changed;
        await tester.pumpWidget(
          testApp(
            SizedBox(
              width: 328,
              child: AppSwitchTile(
                title: 'فكّرني بتغيير الزيت',
                subtitle: 'بعد كام شهر',
                value: false,
                onChanged: (value) => changed = value,
              ),
            ),
            locale: locale,
          ),
        );

        expect(find.text('فكّرني بتغيير الزيت'), findsOneWidget);
        expect(find.text('بعد كام شهر'), findsOneWidget);
        await tester.tap(find.byType(Switch));
        expect(changed, isTrue);
        await expectMeetsGuidelines(tester);
      });

      testWidgets('one semantics node carries the title and the state', (
        tester,
      ) async {
        final handle = tester.ensureSemantics();
        await tester.pumpWidget(
          testApp(
            SizedBox(
              width: 328,
              child: AppSwitchTile(
                title: 'فكّرني بتغيير الزيت',
                value: true,
                onChanged: (_) {},
              ),
            ),
            locale: locale,
          ),
        );

        expect(
          tester.getSemantics(find.byType(AppSwitchTile)),
          isSemantics(
            label: 'فكّرني بتغيير الزيت',
            hasToggledState: true,
            isToggled: true,
            hasTapAction: true,
          ),
        );
        handle.dispose();
      });

      testWidgets('a null onChanged disables the switch', (tester) async {
        await tester.pumpWidget(
          testApp(
            const SizedBox(
              width: 328,
              child: AppSwitchTile(
                title: 'مستعمل (هالك)',
                value: false,
                onChanged: null,
              ),
            ),
            locale: locale,
          ),
        );

        expect(tester.widget<Switch>(find.byType(Switch)).onChanged, isNull);
      });
    });
  }
}
