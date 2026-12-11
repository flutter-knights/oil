import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:oil/core/widgets/custom_snackbar.dart';

import '../../support/pump_app.dart';

Widget _host(Locale locale, void Function(BuildContext context) onTap) =>
    launcherApp(onTap, label: 'احفظ', locale: locale);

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

        await settleSnackBar(tester);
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

        await settleSnackBar(tester);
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

      testWidgets('an action runs once and closes the message', (tester) async {
        var undone = 0;
        await tester.pumpWidget(
          _host(
            locale,
            (context) => CustomSnackBar.showSuccess(
              context,
              message: 'فتحنا واتساب',
              actionLabel: 'تراجع',
              onAction: () => undone++,
            ),
          ),
        );

        await tester.tap(find.text('احفظ'));
        await tester.pumpAndSettle();
        expect(find.text('تراجع'), findsOneWidget);
        await expectMeetsGuidelines(tester);

        await tester.tap(find.text('تراجع'));
        await tester.pumpAndSettle();

        expect(undone, 1);
        expect(find.text('فتحنا واتساب'), findsNothing);
      });

      for (final shownAway in [false, true]) {
        testWidgets(
          'its time waits while the app is away and starts over on return'
          '${shownAway ? ', shown while away' : ''}',
          (tester) async {
            var undone = 0;
            await tester.pumpWidget(
              _host(
                locale,
                (context) => CustomSnackBar.showSuccess(
                  context,
                  message: 'فتحنا واتساب',
                  duration: const Duration(seconds: 15),
                  actionLabel: 'تراجع',
                  onAction: () => undone++,
                ),
              ),
            );
            void away() {
              for (final state in [
                AppLifecycleState.inactive,
                AppLifecycleState.hidden,
                AppLifecycleState.paused,
              ]) {
                tester.binding.handleAppLifecycleStateChanged(state);
              }
            }

            if (shownAway) away();
            await tester.tap(find.text('احفظ'));
            await tester.pump();
            if (!shownAway) away();
            await tester.pump(const Duration(seconds: 20));
            for (final state in [
              AppLifecycleState.hidden,
              AppLifecycleState.inactive,
              AppLifecycleState.resumed,
            ]) {
              tester.binding.handleAppLifecycleStateChanged(state);
            }
            await tester.pump(const Duration(seconds: 14));

            expect(find.text('تراجع'), findsOneWidget);
            await tester.tap(find.text('تراجع'));
            await tester.pumpAndSettle();

            expect(undone, 1);
            expect(find.text('فتحنا واتساب'), findsNothing);
          },
        );
      }

      testWidgets('a message with no action shows no action button', (
        tester,
      ) async {
        await tester.pumpWidget(
          _host(
            locale,
            (context) => CustomSnackBar.showSuccess(context, message: 'تم'),
          ),
        );

        await tester.tap(find.text('احفظ'));
        await tester.pumpAndSettle();

        expect(find.text('تراجع'), findsNothing);
        await settleSnackBar(tester);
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
        await tester.pumpWidget(testRouterApp(router, locale: locale));

        await tester.tap(find.text('احفظ'));
        await tester.pumpAndSettle();
        final node = tester.getSemantics(find.text('تم'));
        expect(node, isSemantics(label: 'تم', isLiveRegion: true));
        expect(node.rect.height, lessThan(100));

        await settleSnackBar(tester);
      });
    });
  }
}
