import 'package:intl/intl.dart';

import '../constants/app_locales.dart';

abstract final class AppFormat {
  static const _datePattern = 'EEEE d MMMM y';

  static String decimal(num value) =>
      NumberFormat.decimalPattern('en').format(value);

  static String date(DateTime value, String languageCode) =>
      DateFormat(_datePattern, _resolve(languageCode)).format(value);

  static String _resolve(String languageCode) =>
      AppLocales.isSupported(languageCode)
          ? languageCode
          : AppLocales.fallback.languageCode;
}
