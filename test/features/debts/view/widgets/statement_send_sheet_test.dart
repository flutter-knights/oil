import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:oil/core/constants/app_locales.dart';
import 'package:oil/features/debts/view/widgets/statement_send_sheet.dart';

import '../../../../support/pump_app.dart';

const _arabic = (
  title: 'تبعت إيه على واتساب؟',
  open: 'الفواتير اللي عليه',
  full: 'كشف حساب كامل',
);

const _english = (
  title: 'What to send on WhatsApp?',
  open: 'Invoices still owed',
  full: 'Full statement',
);

Future<List<bool?>> _open(
  WidgetTester tester, {
  Locale locale = AppLocales.arabic,
}) async {
  final results = <bool?>[];
  await tester.pumpWidget(
    launcherApp(
      (context) async => results.add(await showStatementSendSheet(context)),
      locale: locale,
    ),
  );
  await tester.tap(find.text('افتح'));
  await tester.pumpAndSettle();
  return results;
}

void main() {
  setUpAll(loadAppFonts);

  for (final locale in testLocales) {
    final text = locale.languageCode == 'ar' ? _arabic : _english;

    testWidgets(
      'the sheet shows the title and both options, ${locale.languageCode}',
      (tester) async {
        await _open(tester, locale: locale);

        expect(find.text(text.title), findsOneWidget);
        expect(find.text(text.open), findsOneWidget);
        expect(find.text(text.full), findsOneWidget);
        await expectMeetsGuidelines(tester);
      },
    );
  }

  for (final (label, expected) in [
    (_arabic.open, false),
    (_arabic.full, true),
  ]) {
    testWidgets('«$label» closes the sheet with $expected', (tester) async {
      final results = await _open(tester);

      await tester.tap(find.text(label));
      await tester.pumpAndSettle();

      expect(results, [expected]);
    });
  }

  testWidgets('dismissing the sheet returns null', (tester) async {
    final results = await _open(tester);

    await tester.tapAt(const Offset(400, 10));
    await tester.pumpAndSettle();

    expect(results, [null]);
  });
}
