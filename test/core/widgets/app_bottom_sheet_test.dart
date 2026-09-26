import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:oil/app/theme/app_icons.dart';
import 'package:oil/app/theme/app_tone.dart';
import 'package:oil/core/widgets/app_bottom_sheet.dart';

import '../../support/pump_app.dart';

void main() {
  for (final locale in testLocales) {
    group(locale.languageCode, () {
      testWidgets('returns the value the sheet pops with', (tester) async {
        bool? result;
        await tester.pumpWidget(
          testApp(
            Builder(
              builder: (context) => TextButton(
                onPressed: () async {
                  result = await showAppBottomSheet<bool>(
                    context: context,
                    builder: (sheetContext) => AppBottomSheet(
                      title: 'المخزون مش كفاية',
                      child: TextButton(
                        onPressed: () => Navigator.of(sheetContext).pop(true),
                        child: const Text('تأكيد'),
                      ),
                    ),
                  );
                },
                child: const Text('افتح'),
              ),
            ),
            locale: locale,
          ),
        );

        await tester.tap(find.text('افتح'));
        await tester.pumpAndSettle();
        expect(find.text('المخزون مش كفاية'), findsOneWidget);
        await tester.tap(find.text('تأكيد'));
        await tester.pumpAndSettle();
        expect(result, isTrue);
      });

      testWidgets('the header shows the tone halo and a labelled close', (
        tester,
      ) async {
        await tester.pumpWidget(
          testApp(
            Builder(
              builder: (context) => TextButton(
                onPressed: () => showAppBottomSheet<void>(
                  context: context,
                  builder: (_) => const AppBottomSheet(
                    title: 'المخزون مش كفاية',
                    subtitle: 'Castrol GTX 20W-50',
                    icon: AppIcons.warning,
                    tone: AppTone.danger,
                    showClose: true,
                    child: Text('البيع هيتسجّل عادي'),
                  ),
                ),
                child: const Text('افتح'),
              ),
            ),
            locale: locale,
          ),
        );

        await tester.tap(find.text('افتح'));
        await tester.pumpAndSettle();
        final close = MaterialLocalizations.of(
          tester.element(find.byType(AppBottomSheet)),
        ).closeButtonTooltip;
        expect(find.byIcon(AppIcons.warning), findsOneWidget);
        expect(find.byTooltip(close), findsOneWidget);
        await expectMeetsGuidelines(tester);

        await tester.tap(find.byTooltip(close));
        await tester.pumpAndSettle();
        expect(find.byType(AppBottomSheet), findsNothing);
      });
    });
  }

  testWidgets('opens on the root navigator, above nested ones', (tester) async {
    await tester.pumpWidget(
      testApp(
        Navigator(
          onGenerateRoute: (_) => MaterialPageRoute<void>(
            builder: (context) => TextButton(
              onPressed: () => showAppBottomSheet<void>(
                context: context,
                builder: (_) =>
                    const AppBottomSheet(title: 'ورقة', child: SizedBox()),
              ),
              child: const Text('افتح'),
            ),
          ),
        ),
        framed: false,
      ),
    );

    await tester.tap(find.text('افتح'));
    await tester.pumpAndSettle();
    expect(
      find.ancestor(of: find.text('ورقة'), matching: find.byType(Navigator)),
      findsOneWidget,
    );
  });
}
