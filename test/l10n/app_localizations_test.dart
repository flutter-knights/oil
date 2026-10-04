import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:oil/l10n/gen/app_localizations.dart';

void main() {
  test('generated localizations expose exactly Arabic and English', () {
    final codes = AppLocalizations.supportedLocales
        .map((locale) => locale.languageCode)
        .toSet();

    expect(codes, {'ar', 'en'});
  });

  test('Arabic delegate loads the Arabic copy', () async {
    final l10n = await AppLocalizations.delegate.load(const Locale('ar'));

    expect(l10n.appTitle, 'محل الجنزوري للزيوت');
    expect(l10n.navHome, 'الرئيسية');
  });

  test('English delegate loads the English copy', () async {
    final l10n = await AppLocalizations.delegate.load(const Locale('en'));

    expect(l10n.appTitle, 'El Ganzory Oil Shop');
    expect(l10n.navHome, 'Home');
  });
}
