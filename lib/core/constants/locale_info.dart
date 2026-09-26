import 'package:flutter/widgets.dart';

import '../../l10n/gen/app_localizations.dart';

extension LocaleExtension on BuildContext {
  String get locale => Localizations.localeOf(this).languageCode;
  bool get isArabic => Localizations.localeOf(this).languageCode == 'ar';
  AppLocalizations get l10n => AppLocalizations.of(this);
}
