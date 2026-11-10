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

Future<List<StatementChoice?>> _open(
  WidgetTester tester, {
  Locale locale = AppLocales.arabic,
  List<String> plates = const [],
}) async {
  final results = <StatementChoice?>[];
  await tester.pumpWidget(
    launcherApp(
      (context) async => results.add(
        await showStatementSendSheet(context, plates: plates),
      ),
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
    (_arabic.open, (full: false, plate: null)),
    (_arabic.full, (full: true, plate: null)),
  ]) {
    testWidgets('«$label» closes the sheet with $expected', (tester) async {
      final results = await _open(tester);

      await tester.tap(find.text(label));
      await tester.pumpAndSettle();

      expect(results, [expected]);
    });
  }

  testWidgets('two cars add a row for each, between the two options', (
    tester,
  ) async {
    final results = await _open(tester, plates: ['س ب ع 2190', 'ط م ر 441']);

    final rows = [
      _arabic.open,
      'فواتير عربية \u2068س ب ع 2190\u2069',
      'فواتير عربية \u2068ط م ر 441\u2069',
      _arabic.full,
    ];
    final tops = [for (final row in rows) tester.getTopLeft(find.text(row)).dy];
    expect(tops, [...tops]..sort());

    await tester.tap(find.text(rows[2]));
    await tester.pumpAndSettle();

    expect(results, [(full: false, plate: 'ط م ر 441')]);
  });

  testWidgets('one car adds no row', (tester) async {
    await _open(tester, plates: ['س ب ع 2190']);

    expect(find.textContaining('فواتير عربية'), findsNothing);
  });

  testWidgets('dismissing the sheet returns null', (tester) async {
    final results = await _open(tester);

    await tester.tapAt(const Offset(400, 10));
    await tester.pumpAndSettle();

    expect(results, [null]);
  });
}
