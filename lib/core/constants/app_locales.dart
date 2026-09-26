import 'dart:ui';

abstract final class AppLocales {
  static const arabic = Locale('ar');
  static const english = Locale('en');

  static const all = [arabic, english];
  static const fallback = arabic;

  static bool isSupported(String languageCode) =>
      all.any((locale) => locale.languageCode == languageCode);
}
