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
          launcherApp((context) async {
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
          }, locale: locale),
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
          launcherApp(
            (context) => showAppBottomSheet<void>(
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

  testWidgets('a sheet drags closed unless enableDrag is false', (
    tester,
  ) async {
    for (final enableDrag in [true, false]) {
      await tester.pumpWidget(
        launcherApp(
          (context) => showAppBottomSheet<void>(
            context: context,
            enableDrag: enableDrag,
            builder: (_) => const AppBottomSheet(child: Text('ورقة')),
          ),
        ),
      );
      await tester.tap(find.text('افتح'));
      await tester.pumpAndSettle();

      expect(
        tester.widget<BottomSheet>(find.byType(BottomSheet)).enableDrag,
        enableDrag,
      );
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
    }
  });

  testWidgets('closing a sheet does not focus the field typed in before it', (
    tester,
  ) async {
    final field = FocusNode();
    addTearDown(field.dispose);
    await tester.pumpWidget(
      testApp(
        Builder(
          builder: (context) => Column(
            children: [
              TextField(focusNode: field),
              TextButton(
                onPressed: () => showAppBottomSheet<void>(
                  context: context,
                  builder: (_) => const AppBottomSheet(child: Text('ورقة')),
                ),
                child: const Text('افتح'),
              ),
            ],
          ),
        ),
      ),
    );
    await tester.tap(find.byType(TextField));
    await tester.pump();
    expect(field.hasFocus, isTrue);

    await tester.tap(find.text('افتح'));
    await tester.pumpAndSettle();
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();

    expect(field.hasFocus, isFalse);
  });

  testWidgets('showHandle: false draws no drag handle', (tester) async {
    await tester.pumpWidget(
      testApp(const AppBottomSheet(showHandle: false, child: Text('ورقة'))),
    );

    expect(find.byType(SheetDragHandle), findsNothing);
    expect(find.text('ورقة'), findsOneWidget);
  });

  testWidgets('a tall sheet stays below the status bar', (tester) async {
    tester.view.padding = const FakeViewPadding(top: 141);
    tester.view.viewPadding = const FakeViewPadding(top: 141);
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      launcherApp(
        (context) => showAppBottomSheet<void>(
          context: context,
          builder: (_) => AppBottomSheet(
            title: 'ورقة',
            child: Column(
              children: [
                for (var row = 0; row < 40; row++)
                  SizedBox(height: 48, child: Text('$row')),
              ],
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('افتح'));
    await tester.pumpAndSettle();
    expect(
      tester.getTopLeft(find.byType(SheetDragHandle)).dy,
      greaterThanOrEqualTo(141 / tester.view.devicePixelRatio),
    );
  });
}
