import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:oil/core/constants/app_locales.dart';
import 'package:oil/core/constants/locale_info.dart';
import 'package:oil/l10n/gen/app_localizations.dart';

Future<BuildContext> pumpWithLocale(WidgetTester tester, Locale locale) async {
  late BuildContext captured;

  await tester.pumpWidget(
    MaterialApp(
      locale: locale,
      supportedLocales: AppLocales.all,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      home: Builder(
        builder: (context) {
          captured = context;
          return const SizedBox.shrink();
        },
      ),
    ),
  );

  return captured;
}

void main() {
  testWidgets('reads Arabic from the ambient locale', (tester) async {
    final context = await pumpWithLocale(tester, AppLocales.arabic);

    expect(context.locale, 'ar');
    expect(context.isArabic, isTrue);
    expect(context.l10n.appTitle, 'محل الجنزوري للزيوت');
  });

  testWidgets('reads English from the ambient locale', (tester) async {
    final context = await pumpWithLocale(tester, AppLocales.english);

    expect(context.locale, 'en');
    expect(context.isArabic, isFalse);
    expect(context.l10n.appTitle, 'El Ganzory Oil Shop');
  });
}
