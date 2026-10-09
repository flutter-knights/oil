import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:oil/l10n/gen/app_localizations.dart';

void main() {
  final ar = lookupAppLocalizations(const Locale('ar'));
  final en = lookupAppLocalizations(const Locale('en'));

  test('the shop row joins the name and the phone', () {
    expect(
      ar.settingsShopSubtitle('زيوت التحرير', '01000000000'),
      'زيوت التحرير · 01000000000',
    );
    expect(
      en.settingsShopSubtitle('Tahrir Oils', '01000000000'),
      'Tahrir Oils · 01000000000',
    );
  });

  test('the currency is the Egyptian pound', () {
    expect(ar.settingsCurrencyValue, 'جنيه مصري · ج.م');
    expect(en.settingsCurrencyValue, 'Egyptian pound · EGP');
  });

  test('the threshold row names a default', () {
    expect(ar.settingsMinSealed, 'حد النقص الافتراضي');
    expect(en.settingsMinSealed, 'Default low-stock threshold');
  });
}
