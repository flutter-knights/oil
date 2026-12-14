import 'package:intl/intl.dart';

import '../constants/app_locales.dart';
import 'money.dart';

abstract final class AppFormat {
  static const _datePattern = 'EEEE d MMMM y';
  static const _dayMonthPattern = 'd MMMM';
  static const _dayMonthYearPattern = 'd MMMM y';
  static const _monthPattern = 'MMMM';
  static const _monthYearPattern = 'MMMM y';
  static const _timePattern = 'h:mm a';
  static const _numericDatePattern = 'dd/MM/yyyy';
  static const _fileMonthPattern = 'MMMM_y';
  static const _fileDatePattern = 'dd-MM-yyyy';
  static const _fileStampPattern = 'yyyy-MM-dd_HH-mm-ss';
  static final _wholeMoney = NumberFormat('#,##0', 'en');
  static final _fractionMoney = NumberFormat('#,##0.00', 'en');
  static final _decimal = NumberFormat.decimalPattern('en');

  static String money(Money value) {
    final pounds = value.piasters.abs() / 100;
    final text = value.piasters % 100 == 0
        ? _wholeMoney.format(pounds)
        : _fractionMoney.format(pounds);
    return value.isNegative ? '\u200E-$text' : text;
  }

  static String isolate(String value) => '\u2068$value\u2069';

  static String decimal(num value) => _decimal.format(value);

  static String date(DateTime value, String languageCode) =>
      _latin(_datePattern, languageCode).format(value);

  static String dayMonth(DateTime value, String languageCode) =>
      _latin(_dayMonthPattern, languageCode).format(value);

  static String dayMonthYear(DateTime value, String languageCode) =>
      _latin(_dayMonthYearPattern, languageCode).format(value);

  static String dayMonthFrom(
    DateTime value,
    String languageCode, {
    required DateTime from,
  }) => value.year == from.year
      ? dayMonth(value, languageCode)
      : dayMonthYear(value, languageCode);

  static String month(DateTime value, String languageCode) =>
      _latin(_monthPattern, languageCode).format(value);

  static String monthYear(DateTime value, String languageCode) =>
      _latin(_monthYearPattern, languageCode).format(value);

  static String time(DateTime value, String languageCode) =>
      _latin(_timePattern, languageCode).format(value);

  static String numericDate(DateTime value) =>
      DateFormat(_numericDatePattern, 'en').format(value);

  static String fileMonth(DateTime value) =>
      _latin(_fileMonthPattern, 'ar').format(value);

  static String fileDate(DateTime value) =>
      DateFormat(_fileDatePattern, 'en').format(value);

  static String fileStamp(DateTime value) =>
      DateFormat(_fileStampPattern, 'en').format(value.toUtc());

  static DateFormat _latin(String pattern, String languageCode) =>
      DateFormat(pattern, _resolve(languageCode))..useNativeDigits = false;

  static String _resolve(String languageCode) =>
      AppLocales.isSupported(languageCode)
      ? languageCode
      : AppLocales.fallback.languageCode;
}
