import 'package:flutter/material.dart';

extension LocaleExtension on BuildContext {
  String get locale => Localizations.localeOf(this).languageCode;
  bool get isArabic => Localizations.localeOf(this).languageCode == 'ar';
}
