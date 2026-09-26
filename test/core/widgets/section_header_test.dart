import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:oil/app/theme/app_tone.dart';
import 'package:oil/core/widgets/custom_badge.dart';
import 'package:oil/core/widgets/section_header.dart';

import '../../support/pump_app.dart';

void main() {
  for (final locale in testLocales) {
    group(locale.languageCode, () {
      testWidgets('the title is a semantic header', (tester) async {
        await tester.pumpWidget(
          testApp(const SectionHeader(title: 'قرب يخلص'), locale: locale),
        );

        expect(
          tester.getSemantics(find.text('قرب يخلص')),
          isSemantics(label: 'قرب يخلص', isHeader: true),
        );
      });

      testWidgets('a long title ellipsizes beside a badge and an action', (
        tester,
      ) async {
        await tester.pumpWidget(
          testApp(
            SizedBox(
              width: 288,
              child: SectionHeader(
                title: 'عنوان طويل جدًا جدًا جدًا علشان نتأكد إنه بيتقطع صح',
                badge: const CustomBadge(text: '3', tone: AppTone.danger),
                trailing: TextButton(
                  onPressed: () {},
                  child: const Text('عرض الكل'),
                ),
              ),
            ),
            locale: locale,
          ),
        );

        expect(tester.takeException(), isNull);
        expect(find.text('3'), findsOneWidget);
        expect(find.text('عرض الكل'), findsOneWidget);
      });
    });
  }
}
