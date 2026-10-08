import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:oil/app/theme/app_icons.dart';
import 'package:oil/app/theme/app_tone.dart';
import 'package:oil/core/widgets/app_list_tile.dart';
import 'package:oil/core/widgets/custom_badge.dart';

import '../../support/pump_app.dart';

void main() {
  for (final locale in testLocales) {
    group(locale.languageCode, () {
      testWidgets('shows title, subtitle and meta', (tester) async {
        await tester.pumpWidget(
          testApp(
            const SizedBox(
              width: 328,
              child: AppListTile(
                title: 'محمود عبد الله',
                subtitle: '01122334455 · 1 فاتورة',
                meta: Text('meta'),
              ),
            ),
            locale: locale,
          ),
        );

        expect(find.text('محمود عبد الله'), findsOneWidget);
        expect(find.text('01122334455 · 1 فاتورة'), findsOneWidget);
        expect(find.text('meta'), findsOneWidget);
        expect(find.byIcon(AppIcons.forward), findsNothing);
        await expectMeetsGuidelines(tester);
      });

      testWidgets('a tappable row shows a chevron and fires', (tester) async {
        var taps = 0;
        await tester.pumpWidget(
          testApp(
            SizedBox(
              width: 328,
              child: AppListTile(title: 'كريم مصطفى', onTap: () => taps++),
            ),
            locale: locale,
          ),
        );

        expect(find.byIcon(AppIcons.forward), findsOneWidget);
        await tester.tap(find.text('كريم مصطفى'));
        expect(taps, 1);
        expect(
          tester.getSize(find.byType(AppListTile)).height,
          greaterThanOrEqualTo(48),
        );
        await expectMeetsGuidelines(tester);
      });

      testWidgets('a row without its chevron still fires as a button', (
        tester,
      ) async {
        final handle = tester.ensureSemantics();
        var taps = 0;
        await tester.pumpWidget(
          testApp(
            SizedBox(
              width: 328,
              child: AppListTile(
                title: 'محمد فتحي',
                subtitle: 'فاتورة 1065 · 3:40 م',
                onTap: () => taps++,
                showChevron: false,
              ),
            ),
            locale: locale,
          ),
        );

        expect(find.byIcon(AppIcons.forward), findsNothing);
        await tester.tap(find.text('محمد فتحي'));
        expect(taps, 1);
        expect(
          tester.getSemantics(find.byType(AppListTile)),
          isSemantics(isButton: true, hasTapAction: true),
        );
        await expectMeetsGuidelines(tester);
        handle.dispose();
      });

      testWidgets('a badge ends the title line', (tester) async {
        await tester.pumpWidget(
          testApp(
            const SizedBox(
              width: 328,
              child: AppListTile(
                title: 'محمد فتحي',
                subtitle: 'فاتورة 1065 · 3:40 م',
                badge: CustomBadge(text: 'آجل جزئي', tone: AppTone.warning),
              ),
            ),
            locale: locale,
          ),
        );

        final title = tester.getRect(find.text('محمد فتحي'));
        final badge = tester.getRect(find.byType(CustomBadge));
        expect(badge.center.dy, closeTo(title.center.dy, 4));
        expect(
          locale.languageCode == 'ar'
              ? badge.left < title.left
              : badge.left > title.right,
          isTrue,
        );
        final tile = tester.getRect(find.byType(AppListTile));
        expect(
          locale.languageCode == 'ar'
              ? badge.left - tile.left
              : tile.right - badge.right,
          lessThan(1),
        );
      });

      testWidgets(
        'a long-press fires, shows no chevron and is offered to screen readers',
        (tester) async {
          final handle = tester.ensureSemantics();
          var presses = 0;
          await tester.pumpWidget(
            testApp(
              SizedBox(
                width: 328,
                child: AppListTile(
                  title: 'Mobil',
                  onLongPress: () => presses++,
                ),
              ),
              locale: locale,
            ),
          );

          await tester.longPress(find.text('Mobil'));

          expect(presses, 1);
          expect(find.byIcon(AppIcons.forward), findsNothing);
          expect(
            tester.getSemantics(find.byType(AppListTile)),
            isSemantics(hasLongPressAction: true),
          );
          handle.dispose();
        },
      );

      testWidgets('a long title does not overflow at 320 wide', (tester) async {
        await tester.pumpWidget(
          testApp(
            SizedBox(
              width: 288,
              child: AppListTile(
                title:
                    'اسم عميل طويل جدًا علشان نتأكد إن السطر بيتقطع صح من غير ما يطلع برا الكارت خالص',
                trailing: const Text('4,850 ج.م'),
                onTap: () {},
              ),
            ),
            locale: locale,
          ),
        );

        expect(tester.takeException(), isNull);
      });
    });
  }
}
