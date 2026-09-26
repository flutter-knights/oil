import 'package:flutter_test/flutter_test.dart';
import 'package:oil/core/constants/app_locales.dart';
import 'package:oil/l10n/gen/app_localizations.dart';

void main() {
  test('does not drift from the generated localizations', () {
    expect(
      AppLocales.all.toSet(),
      AppLocalizations.supportedLocales.toSet(),
    );
  });

  test('Arabic is first and is the fallback', () {
    expect(AppLocales.all.first, AppLocales.arabic);
    expect(AppLocales.fallback, AppLocales.arabic);
  });

  test('isSupported matches on language code alone', () {
    expect(AppLocales.isSupported('ar'), isTrue);
    expect(AppLocales.isSupported('en'), isTrue);
    expect(AppLocales.isSupported('fr'), isFalse);
    expect(AppLocales.isSupported(''), isFalse);
  });
}
