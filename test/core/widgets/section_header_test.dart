import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:oil/app/theme/app_tone.dart';
import 'package:oil/core/widgets/custom_badge.dart';
import 'package:oil/core/widgets/custom_segmented_control.dart';
import 'package:oil/core/widgets/section_header.dart';

import '../../support/pump_app.dart';

void main() {
  setUpAll(loadAppFonts);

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

      testWidgets('a long title ellipsizes and keeps its badge and action', (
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

      testWidgets('large text moves a trailing control below the title', (
        tester,
      ) async {
        await tester.pumpWidget(
          testApp(
            SizedBox(
              width: 260,
              child: SectionHeader(
                title: 'طريقة الدفع',
                trailing: CustomSegmentedControl(
                  compact: true,
                  selected: 'cash',
                  segments: const [('cash', 'كاش'), ('deferred', 'آجل')],
                  onSegmentChanged: (_) {},
                ),
              ),
            ),
            locale: locale,
            textScale: 2,
          ),
        );

        final title = tester.renderObject<RenderParagraph>(
          find.text('طريقة الدفع'),
        );
        expect(title.didExceedMaxLines, isFalse);
        expect(
          tester.getTopLeft(find.byType(CustomSegmentedControl<String>)).dy,
          greaterThan(tester.getBottomLeft(find.text('طريقة الدفع')).dy),
        );
      });

      testWidgets('with a trailing control it still spans a loose width', (
        tester,
      ) async {
        await tester.pumpWidget(
          testApp(
            SizedBox(
              width: 328,
              child: Column(
                children: [
                  SectionHeader(
                    title: 'طريقة الدفع',
                    trailing: TextButton(
                      onPressed: () {},
                      child: const Text('عرض الكل'),
                    ),
                  ),
                ],
              ),
            ),
            locale: locale,
          ),
        );

        expect(tester.getSize(find.byType(SectionHeader)).width, 328);
      });
    });
  }
}
