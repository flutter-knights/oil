import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:oil/app/theme/light_theme.dart';
import 'package:oil/core/constants/app_locales.dart';
import 'package:oil/core/widgets/custom_snackbar.dart';
import 'package:oil/l10n/gen/app_localizations.dart';

import '../../support/pump_app.dart';

Widget _host(Locale locale, void Function(BuildContext context) onTap) {
  return testApp(
    Builder(
      builder: (context) => TextButton(
        onPressed: () => onTap(context),
        child: const Text('احفظ'),
      ),
    ),
    locale: locale,
  );
}

Future<void> _settle(WidgetTester tester) async {
  await tester.pump(const Duration(seconds: 3));
  await tester.pumpAndSettle();
}

void main() {
  for (final locale in testLocales) {
    group(locale.languageCode, () {
      testWidgets('shows a message and dismisses itself', (tester) async {
        await tester.pumpWidget(
          _host(
            locale,
            (context) =>
                CustomSnackBar.showSuccess(context, message: 'اتسجلت الدفعة'),
          ),
        );

        await tester.tap(find.text('احفظ'));
        await tester.pumpAndSettle();
        expect(find.text('اتسجلت الدفعة'), findsOneWidget);
        await expectMeetsGuidelines(tester);

        await _settle(tester);
        expect(find.text('اتسجلت الدفعة'), findsNothing);
      });

      testWidgets('a second message replaces the first', (tester) async {
        var count = 0;
        await tester.pumpWidget(
          _host(
            locale,
            (context) =>
                CustomSnackBar.showError(context, message: 'خطأ ${++count}'),
          ),
        );

        await tester.tap(find.text('احفظ'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('احفظ'));
        await tester.pumpAndSettle();
        expect(find.text('خطأ 1'), findsNothing);
        expect(find.text('خطأ 2'), findsOneWidget);
        expect(tester.takeException(), isNull);

        await _settle(tester);
      });

      testWidgets('the close button dismisses it', (tester) async {
        await tester.pumpWidget(
          _host(
            locale,
            (context) => CustomSnackBar.showSuccess(context, message: 'تم'),
          ),
        );

        await tester.tap(find.text('احفظ'));
        await tester.pumpAndSettle();
        final close = MaterialLocalizations.of(
          tester.element(find.text('تم')),
        ).closeButtonTooltip;
        await tester.tap(find.byTooltip(close));
        await tester.pumpAndSettle();
        expect(find.text('تم'), findsNothing);
      });

      testWidgets('is announced as its own live region under a router', (
        tester,
      ) async {
        final router = GoRouter(
          routes: [
            GoRoute(
              path: '/',
              builder: (context, state) => Scaffold(
                body: Center(
                  child: TextButton(
                    onPressed: () =>
                        CustomSnackBar.showSuccess(context, message: 'تم'),
                    child: const Text('احفظ'),
                  ),
                ),
              ),
            ),
          ],
        );
        addTearDown(router.dispose);
        await tester.pumpWidget(
          MaterialApp.router(
            routerConfig: router,
            locale: locale,
            supportedLocales: AppLocales.all,
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            theme: lightTheme,
          ),
        );

        await tester.tap(find.text('احفظ'));
        await tester.pumpAndSettle();
        final node = tester.getSemantics(find.text('تم'));
        expect(node, isSemantics(label: 'تم', isLiveRegion: true));
        expect(node.rect.height, lessThan(100));

        await _settle(tester);
      });
    });
  }
}
