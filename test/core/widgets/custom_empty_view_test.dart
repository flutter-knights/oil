import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:oil/app/theme/app_icons.dart';
import 'package:oil/core/widgets/custom_empty_view.dart';

import '../../support/pump_app.dart';

void main() {
  for (final locale in testLocales) {
    group(locale.languageCode, () {
      testWidgets('shows its title, message, icon and action', (tester) async {
        await tester.pumpWidget(
          testApp(
            CustomEmptyView(
              title: 'مفيش ديون',
              message: 'كل العملاء دافعين',
              action: TextButton(
                onPressed: () {},
                child: const Text('بيع جديد'),
              ),
            ),
            locale: locale,
          ),
        );

        expect(find.text('مفيش ديون'), findsOneWidget);
        expect(find.text('كل العملاء دافعين'), findsOneWidget);
        expect(find.byIcon(AppIcons.empty), findsOneWidget);
        expect(find.text('بيع جديد'), findsOneWidget);
        await expectMeetsGuidelines(tester);
      });
    });
  }
}
