import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:oil/app/theme/app_colors.dart';
import 'package:oil/app/theme/app_icons.dart';
import 'package:oil/app/theme/app_tone.dart';
import 'package:oil/core/widgets/callout_panel.dart';

import '../../support/pump_app.dart';

void main() {
  for (final locale in testLocales) {
    group(locale.languageCode, () {
      testWidgets('shows title, body, child and actions on the tone', (
        tester,
      ) async {
        await tester.pumpWidget(
          testApp(
            SizedBox(
              width: 358,
              child: CalloutPanel(
                tone: AppTone.warning,
                title: 'في منتج موقوف بنفس البيانات',
                icon: AppIcons.warning,
                body: 'تفعله بدل ما تضيف منتج جديد؟',
                actions: [
                  FilledButton(onPressed: () {}, child: const Text('تفعيل')),
                ],
                child: const Text('child'),
              ),
            ),
            locale: locale,
          ),
        );

        final panel = tester.widget<Container>(
          find
              .descendant(
                of: find.byType(CalloutPanel),
                matching: find.byType(Container),
              )
              .first,
        );
        final decoration = panel.decoration! as BoxDecoration;
        expect(decoration.color, AppColors.amber050);
        expect(
          tester
              .widget<Text>(find.text('في منتج موقوف بنفس البيانات'))
              .style!
              .color,
          AppColors.amber700,
        );
        expect(find.text('child'), findsOneWidget);
        expect(find.text('تفعيل'), findsOneWidget);
        await expectMeetsGuidelines(tester);
      });

      testWidgets('the icon sits at the start', (tester) async {
        await tester.pumpWidget(
          testApp(
            const SizedBox(
              width: 358,
              child: CalloutPanel(
                tone: AppTone.danger,
                title: 'تحذير',
                icon: AppIcons.warning,
              ),
            ),
            locale: locale,
          ),
        );

        final icon = tester.getCenter(find.byIcon(AppIcons.warning)).dx;
        final title = tester.getCenter(find.text('تحذير')).dx;
        expect(
          locale.languageCode == 'ar' ? icon > title : icon < title,
          isTrue,
        );
      });
    });
  }
}
