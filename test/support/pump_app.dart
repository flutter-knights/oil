import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:oil/app/theme/light_theme.dart';
import 'package:oil/core/constants/app_locales.dart';
import 'package:oil/l10n/gen/app_localizations.dart';

const testLocales = AppLocales.all;

Future<void> loadAppFonts() async {
  final cairo = FontLoader('Cairo');
  for (final weight in ['Regular', 'Medium', 'SemiBold', 'Bold']) {
    cairo.addFont(rootBundle.load('assets/fonts/Cairo-$weight.ttf'));
  }
  await cairo.load();
  await (FontLoader(
    'Lucide',
  )..addFont(rootBundle.load('assets/fonts/Lucide.ttf'))).load();
}

Widget testApp(
  Widget child, {
  Locale locale = AppLocales.arabic,
  bool framed = true,
  double textScale = 1,
}) {
  return MaterialApp(
    locale: locale,
    supportedLocales: AppLocales.all,
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    theme: lightTheme,
    builder: (context, app) => MediaQuery(
      data: MediaQuery.of(
        context,
      ).copyWith(textScaler: TextScaler.linear(textScale)),
      child: app!,
    ),
    home: framed
        ? Scaffold(
            body: SafeArea(
              child: Padding(
                padding: const EdgeInsetsDirectional.all(16),
                child: Align(
                  alignment: AlignmentDirectional.topStart,
                  child: child,
                ),
              ),
            ),
          )
        : child,
  );
}

Future<void> expectMeetsGuidelines(
  WidgetTester tester, {
  bool contrast = false,
}) async {
  await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
  await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
  await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
  if (contrast) {
    await expectLater(tester, meetsGuideline(textContrastGuideline));
  }
}
