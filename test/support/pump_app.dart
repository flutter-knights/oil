import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:oil/app/theme/light_theme.dart';
import 'package:oil/core/constants/app_locales.dart';
import 'package:oil/core/constants/assets_dir.dart';
import 'package:oil/l10n/gen/app_localizations.dart';

const testLocales = AppLocales.all;

Future<void> loadAppFonts() async {
  final cairo = FontLoader('Cairo');
  for (final weight in ['Regular', 'Medium', 'SemiBold', 'Bold']) {
    cairo.addFont(rootBundle.load(AssetsDir.fontsDir('Cairo-$weight'.ttf)));
  }
  await cairo.load();
  await (FontLoader(
    'Lucide',
  )..addFont(rootBundle.load(AssetsDir.fontsDir('Lucide'.ttf)))).load();
  await (FontLoader(
    'FontAwesomeBrands',
  )..addFont(rootBundle.load(AssetsDir.fontsDir('fa-brands-400'.ttf)))).load();
}

TransitionBuilder _textScaled(double textScale) =>
    (context, app) => MediaQuery(
      data: MediaQuery.of(
        context,
      ).copyWith(textScaler: TextScaler.linear(textScale)),
      child: app!,
    );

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
    builder: _textScaled(textScale),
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

Widget testRouterApp(
  RouterConfig<Object> router, {
  Locale locale = AppLocales.arabic,
  double textScale = 1,
}) {
  return MaterialApp.router(
    routerConfig: router,
    locale: locale,
    supportedLocales: AppLocales.all,
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    theme: lightTheme,
    builder: _textScaled(textScale),
  );
}

Widget launcherApp(
  void Function(BuildContext context) onPressed, {
  String label = 'افتح',
  Locale locale = AppLocales.arabic,
}) {
  return testApp(
    Builder(
      builder: (context) =>
          TextButton(onPressed: () => onPressed(context), child: Text(label)),
    ),
    locale: locale,
  );
}

Finder navLabel(String text) =>
    find.descendant(of: find.byType(NavigationBar), matching: find.text(text));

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

Future<void> settleSnackBar(WidgetTester tester) async {
  await tester.pump(const Duration(seconds: 16));
  await tester.pumpAndSettle();
}

Future<void> drainAsync(WidgetTester tester) async {
  for (var round = 0; round < 40; round++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 5)),
    );
    await tester.pump();
  }
}
